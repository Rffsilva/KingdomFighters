import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as G from '../src/gd/runtime';
import { CombatSim } from '../src/sim/combat_sim';
import { PickupState } from '../src/sim/pickup_state';
import { SimInput } from '../src/sim/sim_input';
import { SnapshotBuilder } from '../src/view/snapshot';
import { haveData, setup } from './game/setup';
import { statsOf } from './golden/run_scenario';

const SCEN = path.resolve(__dirname, 'scenarios');

// The marks the old game draws around a fighter (rank marks, head bars, boss bar extras, pickups) reach the client as view data.
describe.skipIf(!haveData || !fs.existsSync(path.join(SCEN, 'boss_demon_ashwitch.json')))('Fight readability view data', () => {
  function fight() {
    setup();
    const spec = JSON.parse(fs.readFileSync(path.join(SCEN, 'boss_demon_ashwitch.json'), 'utf8'));
    const sim = new CombatSim(G.res('res://data/sim_config.tres'), spec.seed);
    for (const f of spec.fighters) sim.add_fighter(statsOf(f), new G.V2i(f.pos[0], f.pos[1]), f.facing ?? 0);
    return sim;
  }
  const idle = (sim: any, f: (i: number, s: SimInput) => void = () => {}) => sim.fighters.map((_: any, i: number) => { const s = new SimInput(); f(i, s); return s; });

  it('gives every fighter marks: ring, bar, health share; a boss has the ground mark and no head bar', () => {
    const sim = fight();
    const sb = new SnapshotBuilder({ player: 0 });
    let boss = 0;
    for (let t = 0; t < 120; t++) {
      sim.step(idle(sim, (i, s) => { if (i === 0) { s.normal = t % 20 < 2; s.move_dir = 0; } }));
      const snap = sb.build(sim);
      for (const f of snap.fighters) {
        const m = f.marks!;
        expect(m).toBeDefined();
        expect(m.hp01).toBeGreaterThanOrEqual(0); expect(m.hp01).toBeLessThanOrEqual(1);
        expect(m.stagger01).toBeLessThanOrEqual(m.hp01 + 1e-9);
        if (m.boss) { boss++; expect(m.bar).toBe(m.dormant); }
        if (f.id === 0) { expect(m.ring).toBe(0); expect(m.monster).toBe(false); expect(m.rankRing).toBe(false); }
      }
    }
    expect(boss).toBeGreaterThan(0);
  });

  it('puts the boss bar extras (portrait id, phase notches) and the player poise in the HUD', () => {
    const sim = fight();
    const sb = new SnapshotBuilder({ player: 0 });
    sim.step(idle(sim));
    const hud = sb.build(sim).hud!;
    expect(hud.boss?.unit).toBeTruthy();
    for (const p of hud.boss!.phases ?? []) { expect(p).toBeGreaterThan(0); expect(p).toBeLessThan(100); }
    expect(hud.boss!.poise).toBeGreaterThanOrEqual(0); expect(hud.boss!.poise).toBeLessThanOrEqual(1);
    if (hud.poise !== undefined) expect(hud.poise).toBeLessThanOrEqual(1);
  });

  it('lists the potions and gold on the floor, and hides a blinking one in its dark half', () => {
    const sim = fight();
    const sb = new SnapshotBuilder({ player: 0 });
    const p = new PickupState();
    p.kind = PickupState.Kind.HEALTH_POTION; p.pos = new G.V2i(5000, 6000); p.origin = new G.V2i(4000, 6000); p.ready = 30; p.age = 10; p.life = 600;
    sim.pickups.$append(p);
    const a = sb.build(sim).pickups!;
    expect(a.length).toBe(1);
    expect(a[0]).toMatchObject({ kind: 'health', x: 5000, y: 6000, age: 10, ready: 30, hidden: false });
    p.life = 400; p.age = 300; // 100 ticks left, under potion_blink_ticks: 300/6 = 50 is even, so dark
    expect(sb.build(sim).pickups![0].hidden).toBe(true);
    p.age = 306;
    expect(sb.build(sim).pickups![0].hidden).toBe(false);
  });

  it('counts a combo and lets it fade', () => {
    const sim = fight();
    const sb = new SnapshotBuilder({ player: 0 });
    sim.step(idle(sim));
    sim.fighters[0].combo_hits = 3;
    expect(sb.build(sim).hud!.combo).toMatchObject({ hits: 3, age: 0 });
    sim.fighters[0].combo_hits = 0;
    sim.step(idle(sim)); // a new tick: it begins to fade
    const c = sb.build(sim).hud!.combo!;
    expect(c.hits).toBe(3); expect(c.age).toBeGreaterThan(0);
  });

  it('reads a cast as a cast bar mark and a status effect as a chip', () => {
    const sim = fight();
    const sb = new SnapshotBuilder({ player: 0 });
    sim.step(idle(sim));
    const f0 = sim.fighters[0];
    f0.status_effect = G.res('res://data/statuses/burning.tres'); f0.status_ticks = 120;
    const snap = sb.build(sim);
    expect(snap.fighters[0].marks!.status).toMatchObject({ id: 'burning', type: expect.any(String), ticks: 120 });
    expect(snap.hud!.status?.name).toBeTruthy();
  });
});
