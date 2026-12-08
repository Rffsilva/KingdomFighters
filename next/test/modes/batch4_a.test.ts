// Bundle A of the fourth batch of fixes (2026-12-08): quests and the castle. Logic only; focus is checked in a browser.
import { afterEach, describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import { setup, haveData } from '../game/setup';
import * as G from '../../src/gd/runtime';
import { KingdomMode } from '../../src/modes/kingdom_mode';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { Game } from '../../src/ui/views/game';
import { castleData } from '../../src/ui/views/castle';

const cast = () => JSON.parse(fs.readFileSync(new URL('../../../data/kingdom/npc_cast.json', import.meta.url), 'utf8'));
const memory = () => { const m: Record<string, string> = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = String(v); }, removeItem: (k: string) => { delete m[k]; } }; };
const fakeShell = () => ({ menu: { closeAll() {}, push() {} }, prepare: async () => {}, settings: { values: { hints: true } }, input: { device: 'keyboard', enabled: true, legend: () => 'P' } }) as any;
afterEach(() => { delete (globalThis as any).document; });

(haveData ? describe : describe.skip)('batch 4, bundle A', () => {
  it('a building card names the level the next order builds, with the levels already ordered counted', () => {
    setup(); memory();
    const g = new Game(newSheet('barbarian', 5)); g.chest = new AccountChest();
    const k = g.kingdom; k.treasury = 1_000_000; for (const x of ['food', 'timber', 'stone']) k.goods.set(x, 500_000); k.renown = 10_000_000;
    const c = castleData(g);
    c.order('keep'); c.order('keep');
    const keep = c.buildings().find((b) => b.id === 'keep')!;
    expect(keep.target).toBe(keep.level + c.queue().length + 1);
  });

  it('the courtyard signs show goods the farms made while the castle was shut', () => {
    setup(); memory();
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    let now = 2_000_000_000;
    const mode = new KingdomMode(fakeShell(), cast(), {}, save);
    mode.clock = () => now;
    const k = save.chest.realm, castle = G.res('res://data/kingdom/castle_config.tres');
    k.settle(now, castle);
    k.buildings.set('farm', 3);
    const before = Number(k.goods_of('food'));
    now += 20 * 3600;
    const sc: any = { layout: G.res('res://data/kingdom/courtyard.tres'), setSigns() {}, setGrowth() {} };
    mode.refreshSigns(sc, true);
    expect(Number(k.goods_of('food'))).toBeGreaterThan(before);
  });

  it('visiting the Skill book clears the new-Skill mark so the guide arrow goes back to the quest', () => {
    setup(); memory();
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    save.sheet.quest_flags.set('book_new', 1);
    const mode = new KingdomMode(fakeShell(), cast(), {}, save);
    (mode as any).scene = { feet: () => ({ x: 0, y: 0 }) };
    try { (mode as any).useSpot({ id: 'book', name: 'book' }, (mode as any).scene); } catch { /* the screen needs a document */ }
    expect(Number(save.sheet.quest_flags.$get('book_new', 0))).toBe(0);
    expect(Number(save.sheet.quest_flags.$get('book_seen', 0))).toBe(1);
  });
});
