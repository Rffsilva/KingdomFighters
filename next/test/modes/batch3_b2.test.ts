// Bug batch 3, bundle B round 2 (2026-12-08): Survivor's AUTO tags, no XP promised at level 30, the boss bar's title, the god arena's retry line with Hints off.
import { describe, expect, it } from 'vitest';
import { setup, haveData } from '../game/setup';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { WorldMode } from '../../src/modes/world_mode';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { AutoFlags } from '../../src/sim/auto_flags';
import { xpGiven } from '../../src/modes/rewards';
import { bossTitle } from '../../src/view/snapshot';

(haveData ? describe : describe.skip)('batch 3 B round 2', () => {
  setup();

  it('Survivor says which kinds it fires by itself (not the Combat options)', () => {
    const m = new SurvivorMode({ preset: 'wizard_staff', level: 12, seed: 3 });
    m.restart();
    const hud: any = m.snapshot().hud;
    expect(hud.autoMask).toBe(Number(AutoFlags.SURVIVOR));
    expect(hud.autoMask & 8).toBe(0);
    expect(hud.autoMask & 4).toBe(4);
  });

  it('a result line promises no XP at the top level', () => {
    const save = { sheet: newSheet('barbarian', 3), chest: new AccountChest() };
    expect(xpGiven(save, 120)).toBe(120);
    save.sheet.level = 30;
    expect(xpGiven(save, 120)).toBe(0);
  });

  it('the boss bar names the boss by its title', () => {
    expect(bossTitle({ stats: { title: () => 'Boom the Bomb King', display_name: 'Brigand' } })).toBe('Boom the Bomb King');
    expect(bossTitle({ stats: { title: () => '', display_name: 'Brigand' } })).toBe('Brigand');
    expect(bossTitle({ stats: { title: () => { throw new Error('no unit'); }, display_name: 'Rex' } })).toBe('Rex');
  });

  it('a lost god arena keeps its retry line with Hints off', () => {
    const w = new WorldMode({ region: 'hoard_arena', preset: 'wizard_staff', level: 30, seed: 3 });
    w.restart();
    const hs = (w as any).hooks.hintIsStatus as () => boolean;
    expect(hs()).toBe(false);
    (w as any).runner.failed = true;
    expect(hs()).toBe(true);
    (w as any).runner.failed = false;
    w.say('Chest opened: +5 gold');
    expect(hs()).toBe(false);
    w.say('Chest opened: +5 gold', true);
    expect(hs()).toBe(true);
  });
});
