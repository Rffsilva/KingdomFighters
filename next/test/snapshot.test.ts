import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as G from '../src/gd/runtime';
import { CombatSim } from '../src/sim/combat_sim';
import { SimInput } from '../src/sim/sim_input';
import { SnapshotBuilder } from '../src/view/snapshot';
import { haveData, setup } from './game/setup';
import { statsOf } from './golden/run_scenario';

const SCEN = path.resolve(__dirname, 'scenarios');

describe.skipIf(!haveData || !fs.existsSync(path.join(SCEN, 'boss_demon_ashwitch.json')))('SnapshotBuilder', () => {
  it('fills a Snapshot for every tick of a boss fight', () => {
    setup();
    const spec = JSON.parse(fs.readFileSync(path.join(SCEN, 'boss_demon_ashwitch.json'), 'utf8'));
    const sim = new CombatSim(G.res('res://data/sim_config.tres'), spec.seed);
    for (const f of spec.fighters) sim.add_fighter(statsOf(f), new G.V2i(f.pos[0], f.pos[1]), f.facing ?? 0);
    const sb = new SnapshotBuilder({ player: 0 });
    const seen = { action: false, hit: false, ground: false, boss: false };
    for (let t = 0; t < 600; t++) {
      const inputs = sim.fighters.map((_: any, i: number) => {
        const s = new SimInput();
        if (i === 0) { s.normal = t % 20 < 2; s.move_dir = 0; }
        return s;
      });
      sim.step(inputs);
      const snap = sb.build(sim);
      expect(snap.fighters.length).toBe(sim.fighters.length);
      expect(snap.hud).not.toBeNull();
      for (const f of snap.fighters) {
        expect(Number.isFinite(f.x) && Number.isFinite(f.y)).toBe(true);
        expect(f.facing).toBeGreaterThanOrEqual(0);
        expect(f.facing).toBeLessThan(8);
        expect(f.hp).toBeLessThanOrEqual(f.maxHp);
        if (f.action) {
          seen.action = true;
          expect(f.action.t).toBeGreaterThanOrEqual(0);
          expect(f.action.t).toBeLessThanOrEqual(1);
        }
        if (f.poise !== undefined) { expect(f.poise).toBeGreaterThanOrEqual(0); expect(f.poise).toBeLessThanOrEqual(1); }
      }
      if (snap.events.some((e) => e.type === 'hit')) seen.hit = true;
      if (snap.ground.length) seen.ground = true;
      if (snap.hud!.boss) seen.boss = true;
      for (const g of snap.ground) { expect(g.fill).toBeGreaterThanOrEqual(0); expect(g.fill).toBeLessThanOrEqual(1); }
    }
    expect(seen.action).toBe(true);
    expect(seen.boss).toBe(true);
  });
});
