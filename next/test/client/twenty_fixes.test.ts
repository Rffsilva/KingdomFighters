// The fixes of 2026-12-08 that have logic to hold (the rest are layout, checked in a browser): hints name the real button, Restart never
// throws a dungeon run away, the chest pays once, the Reset key is for practice modes only.
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import { setup, haveData } from '../game/setup';
import { sayButtons } from '../../src/client/input';
import { Courtyard } from '../../src/modes/courtyard';
import { DungeonScene } from '../../src/modes/dungeon';
import { KingdomMode } from '../../src/modes/kingdom_mode';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { SimInput } from '../../src/sim/sim_input';

describe('hints name the button in the player\'s hands', () => {
  it('keyboard, pad and phone', () => {
    expect(sayButtons('Press interact: Armory', 'keyboard', 'P')).toBe('Press P: Armory');
    expect(sayButtons('You fell. Press interact to try again', 'gamepad', 'A')).toBe('You fell. Press A to try again');
    expect(sayButtons('Press interact at the chest to leave with your loot', 'touch', '')).toBe('Tap Use at the chest to leave with your loot');
    expect(sayButtons('Walk into the keep and press Interact at the tree.', 'touch', '')).toBe('Walk into the keep and tap Use at the tree.');
    expect(sayButtons('The floor is clear. Walk to the chest', 'keyboard', 'P')).toBe('The floor is clear. Walk to the chest');
    expect(sayButtons('', 'keyboard', 'P')).toBe('');
  });
});

const cast = () => JSON.parse(fs.readFileSync(new URL('../../../data/kingdom/npc_cast.json', import.meta.url), 'utf8'));
const memory = () => { const m: Record<string, string> = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; return m; };
/** Just enough of a document for the menu helper `h` to build a card nobody looks at. */
const fakeDocument = () => {
  const el = (): any => ({ style: {}, className: '', classList: { add() {} }, setAttribute() {}, addEventListener() {}, append() {} });
  (globalThis as any).document = { createElement: el, createTextNode: (t: string) => t };
};
const fakeShell = () => {
  const pushed: any[] = [];
  const shell: any = { pushed, menu: { closeAll() {}, push(s: any) { pushed.push(s); } }, prepare: async () => {}, settings: { values: { hints: true } },
    input: { device: 'keyboard', enabled: true, legend: () => 'P' } };
  return shell;
};

(haveData ? describe : describe.skip)('Restart and the chest in the Kingdom mode', () => {
  it('Restart tries a dungeon floor again and leaves the courtyard alone', () => {
    setup(); memory();
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    const mode = new KingdomMode(fakeShell(), cast(), {}, save);
    mode.restart();
    const yard = (mode as any).scene;
    expect(yard).toBeInstanceOf(Courtyard);
    expect(mode.restartLabel()).toBeNull();
    mode.restart();
    expect((mode as any).scene).toBe(yard); // nothing to start again: the same courtyard
    mode.enterDungeon(0, 1, 12);
    const first = (mode as any).scene;
    expect(mode.restartLabel()).toBe('Try the floor again');
    mode.restart();
    const second = (mode as any).scene;
    expect(second).toBeInstanceOf(DungeonScene);
    expect(second).not.toBe(first);
    expect(second.run.floor_number()).toBe(1);
  });

  it('the chest pays once, even when the result card was closed without an answer', () => {
    setup(); memory(); fakeDocument();
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    const shell = fakeShell();
    const mode = new KingdomMode(shell, cast(), {}, save);
    mode.enterDungeon(0, 1, 12);
    const sc = (mode as any).scene as DungeonScene;
    for (const r of sc.runner.rooms) r.set('cleared', true);
    sc.step(new SimInput());
    expect(sc.outcome).toBe('cleared');
    (mode as any).finish(sc);
    const gold = Number(save.chest.gold), xp = Number(save.sheet.xp), level = Number(save.sheet.level), gear = save.chest.gear?.length ?? save.chest.pieces?.length ?? 0;
    expect(shell.pushed).toHaveLength(1);
    expect(shell.pushed[0].modal).toBe(true);
    (mode as any).finish(sc); // Interact at the chest again
    expect(shell.pushed).toHaveLength(2); // the same card is shown again
    expect(Number(save.chest.gold)).toBe(gold);
    expect([Number(save.sheet.level), Number(save.sheet.xp)]).toEqual([level, xp]);
    expect(save.chest.gear?.length ?? save.chest.pieces?.length ?? 0).toBe(gear);
    delete (globalThis as any).document;
  });
});

describe('the Reset key', () => {
  it('belongs to the practice modes only', () => {
    // The Shell restarts on the Reset key only where a mode sets `resetKey`: the Training Room does, the Kingdom (a run in progress) does not.
    const src = (f: string) => fs.readFileSync(new URL(`../../src/${f}`, import.meta.url), 'utf8');
    expect(src('modes/training_mode.ts')).toMatch(/resetKey = true/);
    for (const f of ['modes/kingdom_mode.ts', 'modes/survivor_mode.ts', 'modes/world_mode.ts', 'modes/battle_mode.ts']) expect(src(f)).not.toMatch(/resetKey/);
    expect(src('client/shell.ts')).toMatch(/pressed\.reset && mode\.resetKey/);
  });
});
