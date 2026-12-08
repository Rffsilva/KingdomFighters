// Bundle A of the third batch of fixes (2026-12-08): the castle and the courtyard. Logic only; focus and layout are checked in a browser.
import { afterEach, describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import { setup, haveData } from '../game/setup';
import * as G from '../../src/gd/runtime';
import { KingdomMode, dishPay } from '../../src/modes/kingdom_mode';
import { castleSigns } from '../../src/modes/castle_signs';
import { courtyardTip } from '../../src/modes/guidance';
import { TradeDeskLocal } from '../../src/modes/work';
import { yardProps } from '../../src/client/courtyard_view';
import { estateTab } from '../../src/ui/screens/keep';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { KingdomState } from '../../src/sim/kingdom_state';
import { QuestBook } from '../../src/game/quest_book';

const cast = () => JSON.parse(fs.readFileSync(new URL('../../../data/kingdom/npc_cast.json', import.meta.url), 'utf8'));
const memory = (init: Record<string, string> = {}) => { const m: Record<string, string> = { ...init }; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; return m; };
const fakeShell = () => ({ menu: { closeAll() {}, push() {} }, prepare: async () => {}, settings: { values: { hints: true } }, input: { device: 'keyboard', enabled: true, legend: () => 'P' } }) as any;
const layout = () => G.res('res://data/kingdom/courtyard.tres');
afterEach(() => { delete (globalThis as any).document; });

(haveData ? describe : describe.skip)('batch 3, bundle A', () => {
  it('a fish catch older than three days is not a full drying rack', () => {
    setup(); memory({ 'kf.parked': 'none' });
    const chest = new AccountChest(), now = 2_000_000_000, week = 7 * 24 * 3600;
    const desk = new TradeDeskLocal(chest);
    desk.clock = () => now - week;
    desk.stroke('work_pond', true); desk.flush();
    expect(castleSigns(chest.realm, layout(), now).signs.some((s) => s.kind === 'fish')).toBe(false);
    const fresh = new AccountChest(), d2 = new TradeDeskLocal(fresh);
    d2.clock = () => now - 600;
    d2.stroke('work_pond', true); d2.flush();
    expect(castleSigns(fresh.realm, layout(), now).signs.find((s) => s.kind === 'fish')?.step).toBe(4);
  });

  it('the stops of a parked system leave their signs and their yards out of the castle', () => {
    setup(); memory();
    const k = new KingdomState();
    const kinds = castleSigns(k, layout(), 2_000_000_000).signs.map((s) => s.id);
    expect(kinds).not.toContain('kits'); expect(kinds).not.toContain('steel'); expect(kinds).not.toContain('crates'); expect(kinds).not.toContain('fish');
    const yards = yardProps(layout()).props.map((p) => p.texture);
    expect(yards).toContain('proc/yard_work_farm');
    expect(yards).not.toContain('proc/yard_work_forge');
    memory({ 'kf.parked': 'none' });
    expect(yardProps(layout()).props.map((p) => p.texture)).toContain('proc/yard_work_forge');
  });

  it('a tip told once does not hide the lighter tips while levels still wait', () => {
    expect(courtyardTip({ freeLevels: 3, treePoints: 0, spot: 'hearth' }, () => false)).toBe('level_waiting');
    expect(courtyardTip({ freeLevels: 3, treePoints: 0, spot: 'hearth' }, (id) => id === 'level_waiting')).toBe('first_work');
    expect(courtyardTip({ freeLevels: 3, treePoints: 0, spot: '' }, () => true)).toBe('');
  });

  it('the long table names what the dish pays, and a second helping keeps the serving', () => {
    setup(); memory();
    expect(dishPay('gold')).toBe('gold'); expect(dishPay('cart')).toBe('goods in carts'); expect(dishPay('xp')).toBe('XP'); expect(dishPay('renown')).toBe('Renown');
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    const mode = new KingdomMode(fakeShell(), cast(), {}, save);
    const trade = G.res('res://data/kingdom/trade_config.tres');
    const dish = String([...trade.dishes.keys()][0]);
    save.chest.realm.feasts.push(G.dict([['dish', dish], ['servings', 4], ['cook', 'Ann']]));
    (mode as any).eatAtTable();
    expect(mode.toasts.at(-1)).toMatch(/You ate .*% more (gold|goods in carts|XP|Renown)\./);
    const left = Number(save.chest.realm.feasts[0].get('servings'));
    (mode as any).eatAtTable();
    expect(mode.toasts.at(-1)).toMatch(/fed already/);
    expect(Number(save.chest.realm.feasts[0].get('servings'))).toBe(left);
  });

  it('a main quest that is not yet due offers no "Take this quest" button', () => {
    setup(); memory(); (globalThis as any).document = undefined;
    const sheet = newSheet('barbarian', 1);
    const chain: any[] = [...QuestBook.main_chain()];
    const future = chain[2];
    expect(QuestBook.accept(sheet, future)).toBe(false);
    expect(future.side).toBeFalsy();
  });

  it('the estate never picks an outbuilding that already stands', () => {
    setup();
    const st = { plot: 1, pick: 'mill' };
    const d: any = {
      plots: [{ index: 0, id: 'mill', name: '', icon: '', level: 1, max: 5, opensAt: 0, building: false }, { index: 1, id: '', name: '', icon: '', level: 0, max: 5, opensAt: 0, building: false }],
      outbuildings: [{ id: 'mill', name: 'Mill', icon: '', taken: true, effect: '' }, { id: 'sawmill', name: 'Sawmill', icon: '', taken: false, effect: '' }],
      keep: 6, detail: () => { throw new Error('stop'); },
    };
    try { estateTab(d, st, () => {}, () => {}); } catch { /* the page needs a document; the pick is made before it */ }
    expect(st.pick).toBe('sawmill');
  });
});
