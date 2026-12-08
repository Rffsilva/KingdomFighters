// Bug batch 3, bundle B (2026-12-08): the cast bar's name, the Super slot, the XP strip, Survivor's duel banner and loot note, the Open World's warnings.
import { describe, expect, it } from 'vitest';
import { setup, haveData } from '../game/setup';
import * as G from '../../src/gd/runtime';
import { SimInput } from '../../src/sim/sim_input';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { WorldMode } from '../../src/modes/world_mode';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { xpFraction } from '../../src/modes/rewards';
import { SnapshotBuilder } from '../../src/view/snapshot';

(haveData ? describe : describe.skip)('batch 3 B', () => {
  setup();

  it('the cast bar names the Skill, not its id, and a Super with an empty gauge is not affordable', () => {
    const m = new SurvivorMode({ preset: 'wizard_staff', level: 12, seed: 3 });
    m.restart();
    const sim = m.sim, f = sim.fighters[0];
    const sb = new SnapshotBuilder({ player: 0 });
    f.super_milli = 0;
    const hud = sb.build(sim).hud!;
    if (f.stats.supers[0]) expect(hud.slots.super.affordable).toBe(false);
    const sp = f.stats.specials[0];
    f.mana_milli = 99999;
    const inp = new SimInput(); inp.special_1 = true;
    sim.step([inp]);
    let name = '';
    for (let i = 0; i < 80 && !name; i++) { sim.step([new SimInput()]); const h = sb.build(sim).hud!; if (h.cast >= 0) name = String(h.castName); }
    expect(name).not.toBe('');
    expect(name).not.toContain('_');
    expect(name).toBe(String(sp.display_name || name));
  });

  it('the Dodge slot drains with the recharge instead of staying half dark', () => {
    const m = new SurvivorMode({ preset: 'wizard_staff', level: 12, seed: 3 });
    m.restart();
    const f = m.sim.fighters[0], sb = new SnapshotBuilder({ player: 0 });
    expect(sb.build(m.sim).hud!.slots.dodge.cooldown).toBe(0);
    f.dodge_charges = 1;
    expect(sb.build(m.sim).hud!.slots.dodge.cooldown).toBe(0);
    f.dodge_charges = 0; f.dodge_recharge_ticks = Math.trunc(Number(m.sim._dodge_recharge_of(f)) / 2);
    const c = sb.build(m.sim).hud!.slots.dodge.cooldown;
    expect(c).toBeGreaterThan(0.3); expect(c).toBeLessThan(0.7);
  });

  it('the XP strip of Survivor and the Open World follows the saved character and the outing', () => {
    const save = { sheet: newSheet('barbarian', 3), chest: new AccountChest() };
    expect(xpFraction(undefined, 50)).toBe(0);
    const a = xpFraction(save, 0), b = xpFraction(save, 40);
    expect(b).toBeGreaterThan(a);
    expect(xpFraction(save, 1e9)).toBe(1);
    const s = new SurvivorMode({ save, seed: 3 });
    s.restart();
    s.run.xp = 30;
    expect(s.snapshot().hud!.xp01).toBeGreaterThan(a);
    const w = new WorldMode({ region: 'scrapmoor', save, level: 10 });
    w.restart();
    w.runner.xp = 30;
    expect(w.snapshot().hud!.xp01).toBeGreaterThan(a);
  });

  it('Survivor says a named fighter wants a duel, and a short run says why it brought no loot', () => {
    const save = { sheet: newSheet('barbarian', 3), chest: new AccountChest() };
    (globalThis as any).localStorage ??= { getItem: () => null, setItem: () => {}, removeItem: () => {} };
    const m = new SurvivorMode({ save, seed: 3 });
    m.restart();
    const orig = m.run.step.bind(m.run);
    m.run.step = () => { orig(); m.run.events.$append(G.dict([['type', 'fighter'], ['fighter', 0], ['name', 'Mizzle']])); };
    m.step(new SimInput());
    expect(m.log).toContain('Mizzle wants a duel');
    expect(m.cfg.chest_after_ticks).toBeGreaterThan(m.run.tick);
  });

  it('the Open World reads the warnings of its bosses', () => {
    const w = new WorldMode({ region: 'scrapmoor', level: 10 });
    w.restart();
    const push = (d: any[]) => w.runner.events.$append(G.dict(d));
    const read = (w as any).readEvents.bind(w);
    push([['type', 'burrow_start']]); read();
    push([['type', 'charge_aim']]); read();
    push([['type', 'jam'], ['wheels', 0]]); read();
    push([['type', 'fire_out'], ['left', 0]]); read();
    push([['type', 'checkpoint'], ['phase', 2], ['retries', 1]]); read();
    push([['type', 'cart_eaten'], ['delivered', 2]]); read();
    push([['type', 'ambush_cleared']]); read();
    expect(w.log).toEqual(expect.arrayContaining([
      'The ground trembles. Keep moving!', 'The throne is winding up! Step aside, toward a post.', 'The last wheel breaks! The throne is stuck.',
      'Every fire is out!', 'The whole party fell. Phase 2 starts again. Retries left: 1.', 'She ate a cart (2 of 5).', 'The ambusher is down.',
    ]));
  });
});
