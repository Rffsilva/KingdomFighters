// The combat-mode fixes of 2026-12-08 (bundle B) that have logic to hold: hints name the button, what an outing earned is kept on Restart and
// Leave, the Survivor act banner names the theme, the sand clock reads as minutes.
import { describe, expect, it } from 'vitest';
import { setup, haveData } from '../game/setup';
import { SimInput } from '../../src/sim/sim_input';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { WorldMode } from '../../src/modes/world_mode';
import { BattleMode } from '../../src/modes/battle_mode';
import * as G from '../../src/gd/runtime';
import { DungeonRun } from '../../src/game/dungeon_run';
import { DungeonScene } from '../../src/modes/dungeon';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { backLabel } from '../../src/modes/mode_kit';

const memory = () => { const m: Record<string, string> = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; return m; };

(haveData ? describe : describe.skip)('combat modes', () => {
  setup();
  it('the Survivor banner names the theme, not its id', () => {
    const m = new SurvivorMode({ preset: 'barbarian', level: 10, seed: 3 });
    m.restart();
    expect(m.log[0]).toBe('Act 1: Crypt');
    m.run.act = 3;
    expect(String(m.run.themes[3].name)).toBe('Troll Caverns');
  });

  it('hints say "Press interact" so the shell can name the real button', () => {
    const m = new SurvivorMode({ preset: 'barbarian', level: 10, seed: 3 });
    m.restart();
    m.run.fell = true;
    expect((m as any).hint()).toBe('You fell. Press interact to try again');
    const b = new BattleMode({ preset: 'barbarian_war_hammer', level: 20, seed: 5 });
    b.restart();
    (b as any).bannerTicks = 0;
    expect((b as any).hint()).toContain('Order: Hold (R)');
    b.legend = () => '';
    expect((b as any).hint()).not.toContain('(');
  });

  it('the Open World keeps the XP and coins of the outing on Restart and Leave', () => {
    memory();
    const save = { sheet: newSheet('barbarian', 1), chest: new AccountChest() };
    let left = 0;
    const w = new WorldMode({ region: 'scrapmoor', save, level: 10, onLeave: () => { left++; } });
    w.restart();
    w.sim.gold = 25;
    w.restart(); // the pause menu's Restart
    expect(save.chest.gold).toBe(25);
    w.sim.gold = 7;
    w.leave();
    expect(save.chest.gold).toBe(32);
    expect(left).toBe(1);
    w.leave(); // nothing is paid twice
    expect(save.chest.gold).toBe(32);
  });

  it('a Survivor Restart mid-run pays what the run earned', () => {
    memory();
    const save = { sheet: newSheet('barbarian', 1), chest: new AccountChest() };
    const m = new SurvivorMode({ save, seed: 3 });
    m.restart();
    for (let i = 0; i < 600; i++) m.step(new SimInput());
    const xp = Number(m.run.xp);
    expect(xp).toBeGreaterThan(0);
    m.restart();
    expect(m.log.some((l) => l.startsWith('Paid:'))).toBe(true);
  });

  it('the sand clock reads as minutes and seconds, and the coins show on the HUD', () => {
    const save = { sheet: newSheet('barbarian', 12), chest: new AccountChest() };
    const run = DungeonRun.deep(1, 3, [G.dict([['name', 'Hero'], ['level', 12]])]);
    const d = new DungeonScene(run, save.sheet.to_preset(G.res('res://data/training_catalog.tres').presets, G.res('res://data/fighters/player.tres')));
    for (let i = 0; i < 160; i++) d.step(new SimInput()); // the Deep's opening line goes first
    expect(d.hint).toMatch(/^Sand left: \d+:\d\d$/);
    d.sim.gold = 41;
    expect(d.snapshot().hud?.gold).toBe(41);
  });

  it('the result card says where Back goes', () => {
    expect(backLabel()).toBe('Back');
  });
});
