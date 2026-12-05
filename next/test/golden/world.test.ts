// WorldGenerator and WorldRunner in TypeScript against Godot (tools/golden/trace_world.gd).
import * as path from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { CombatSim } from '../../src/sim/combat_sim';
import { SimInput } from '../../src/sim/sim_input';
import { WorldGenerator } from '../../src/sim/world_generator';
import { WorldRunner } from '../../src/sim/world_runner';
import { haveData, setup } from '../game/setup';
import { blocked, diff, options } from './compare';
import { loadGolden } from './load';

const U = CombatSim.UNITS_PER_PX;

describe.skipIf(!haveData)('World parity', () => {
  const golden = loadGolden('world');
  beforeAll(() => {
    setup();
    options.extraKeys = true;
  });
  // Blocked: gd2ts reads s.rank / s.pos on dictionary elements of an untyped loop (world_runner.gd:257).
  blocked('generates the same maps as Godot', () => {
    const failures: string[] = [];
    for (const c of golden.maps) {
      const i = c.in;
      const region = G.res(`res://data/world/regions/${i.region}.tres`);
      const arena = i.region.endsWith('_arena') || i.region === 'sky_roost';
      const map = arena ? WorldGenerator.generate_arena(region, i.seed, i.party, i.monster_level) : WorldGenerator.generate(region, i.seed, i.party, i.monster_level);
      const d = diff(map, c.map);
      if (d) failures.push(`${JSON.stringify(i)} ${d}`);
    }
    expect(failures.slice(0, 5)).toEqual([]);
  });
  golden.runs.forEach((sc: any, n: number) => {
    blocked(`camp tour ${n}: ${sc.in.region}`, () => {
      const region = G.res(`res://data/world/regions/${sc.in.region}.tres`);
      const map = WorldGenerator.generate(region, sc.in.seed, 1, 3);
      const config = G.res('res://data/sim_config.tres').$duplicate();
      config.walls = map.wall_rects();
      config.arena_half_width = map.half_px;
      config.arena_half_height = map.half_px;
      const sim = new CombatSim(config, sc.in.seed);
      const player = G.res('res://data/fighters/player.tres').$duplicate();
      player.refill_on_ko = false;
      const p = sim.add_fighter(player, map.spawn, 2);
      const runner = new WorldRunner(map, sim, [p], 3);
      sc.steps.forEach((s: any, k: number) => {
        if ('put' in s) {
          sim.fighters[p].pos = new G.V2i(s.put[0], s.put[1]).mul(U);
          runner.step();
        } else if ('run' in s) {
          for (let t = 0; t < s.run; t++) {
            sim.fighters[p].health_milli = sim.fighters[p].max_health() * 1000;
            sim.step(sim.fighters.map(() => new SimInput()));
            runner.step();
          }
        } else if ('kill' in s) {
          const camp = map.camps[s.kill];
          for (let i = 0; i < sim.fighters.length; i++) {
            const f = sim.fighters[i];
            if (i !== p && f.stats.team !== sim.fighters[p].stats.team && f.pos.div(U).sub(G.mem(camp, 'center')).$length() < G.mem(camp, 'radius') * 2) sim.hazard_hit(i, 100000000);
          }
          runner.step();
        }
        const a = sc.after[k];
        const d = diff(runner.camps, a.camps, 'camps') || diff(runner.events, a.events, 'events') || diff(sim.fighters.map((f: any) => [f.stats.team, f.health_milli, f.pos.x, f.pos.y, f.dormant]), a.fighters, 'fighters');
        if (d) expect.fail(`step ${k} ${JSON.stringify(s)}: ${d}`);
      });
    });
  });
});
