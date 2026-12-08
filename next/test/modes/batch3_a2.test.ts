// Bundle A, round 2 of the third batch of fixes (2026-12-08): the castle and the courtyard. Logic only; layout is checked in a browser.
import { afterEach, describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import { setup, haveData } from '../game/setup';
import * as G from '../../src/gd/runtime';
import { KingdomMode } from '../../src/modes/kingdom_mode';
import { ago, castleSigns } from '../../src/modes/castle_signs';
import { courtyardTip, takeTip } from '../../src/modes/guidance';
import { readProgress, markLesson } from '../../src/modes/progress_store';
import { TradeDeskLocal } from '../../src/modes/work';
import { mins } from '../../src/ui/screens/keep';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { KingdomState } from '../../src/sim/kingdom_state';

const cast = () => JSON.parse(fs.readFileSync(new URL('../../../data/kingdom/npc_cast.json', import.meta.url), 'utf8'));
const memory = (init: Record<string, string> = {}) => { const m: Record<string, string> = { ...init }; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; return m; };
const fakeShell = () => ({ menu: { closeAll() {}, push() {} }, prepare: async () => {}, settings: { values: { hints: true } }, input: { device: 'keyboard', enabled: true, legend: () => 'P' } }) as any;
const layout = () => G.res('res://data/kingdom/courtyard.tres');
afterEach(() => { delete (globalThis as any).document; });

describe('batch 3, bundle A, round 2 (no game data)', () => {
  it('a stored progress or tip list of another shape counts as empty and never throws', () => {
    memory({ 'kf.next.progress.v1': '{"lessons":5,"tour":"x"}', 'kf.next.tips.v1': '{"a":1}' });
    expect(readProgress()).toMatchObject({ lessons: [], tour: [] });
    expect(() => markLesson(2)).not.toThrow();
    expect(readProgress().lessons).toEqual([2]);
    expect(takeTip('throne_door', true)).toMatch(/great hall/);
    expect(takeTip('throne_door', true)).toBe('');
    memory({ 'kf.next.progress.v1': '"text"' });
    expect(readProgress()).toMatchObject({ lessons: [], tour: [] });
  });

  it('a time that is missing or in the future reads "just now", and a unit does not round past its edge', () => {
    expect(ago(NaN)).toBe('just now');
    expect(ago(-500)).toBe('just now');
    expect(ago(3580)).toBe('1 h ago');
    expect(ago(47.7 * 3600)).toBe('2 days ago');
    expect(ago(600)).toBe('10 min ago');
  });

  it('build times never read "1 h 60 min", and no time reads as a negative', () => {
    expect(mins(7190)).toBe('2 h');
    expect(mins(3600 + 90 * 60)).toBe('2 h 30 min');
    expect(mins(3590)).toBe('1 h');
    expect(mins(0)).toBe('at once');
    expect(mins(NaN)).toBe('at once');
    expect(mins(45)).toBe('45 s');
  });
});

(haveData ? describe : describe.skip)('batch 3, bundle A, round 2', () => {
  it('a tip already told is skipped even when the order says it first (the clock jump of a re-read save)', () => {
    setup(); memory();
    const told = new Set<string>(['level_waiting']);
    expect(courtyardTip({ freeLevels: 2, treePoints: 1, spot: 'throne' }, (id) => told.has(id))).toBe('throne_door');
  });

  it('work paid after the clock was set back is not held for the clock to catch up', () => {
    setup(); memory();
    const chest = new AccountChest(), desk = new TradeDeskLocal(chest);
    let now = 2_000_000_000;
    desk.clock = () => now;
    desk.stroke('work_farm', true);
    now -= 5000;
    let paid = 0;
    desk.onPaid = () => { paid++; };
    desk.stroke('work_farm', true);
    expect(paid).toBe(1);
  });

  it('a feast of one serving and a store of thousands are written plainly', () => {
    setup(); memory();
    const k = new KingdomState(), trade = G.res('res://data/kingdom/trade_config.tres');
    k.feasts.push(G.dict([['dish', String([...trade.dishes.keys()][0])], ['servings', 1], ['cook', 'Ann']]));
    const cs = castleSigns(k, layout(), 2_000_000_000);
    expect(cs.signs.find((s) => s.kind === 'feast')?.line).toMatch(/, 1 serving\./);
    k.goods.set('food', 12345);
    expect(castleSigns(k, layout(), 2_000_000_000).signs.find((s) => s.id === 'pile_food')?.line).toMatch(/^12,345 of /);
  });

  it('the hearth dish can be picked by the page button (a phone has no Special button there)', () => {
    setup(); memory({ 'kf.parked': 'none' });
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    const mode = new KingdomMode(fakeShell(), cast(), {}, save);
    mode.enterCourtyard({ x: 0, y: 0 });
    expect(mode.atHearth()).toBe(false);
    const hearth = [...layout().spots()].find((s: any) => String(s.get('id')) === 'hearth');
    const r = hearth.get('area');
    (mode as any).scene.sim.fighters[0].pos = new G.V2i((r.position.x + 5) * 100, (r.position.y + 5) * 100);
    expect(mode.atHearth()).toBe(true);
    save.chest.trades.set('cook', 100000);
    const before = (mode as any).dishPick;
    mode.pickDish();
    expect((mode as any).dishPick).not.toBe(before);
  });
});
