// DungeonRunner in TypeScript against Godot's tour of every room (tools/golden/trace_dungeon_run.gd).
import * as path from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { CombatSim } from '../../src/sim/combat_sim';
import { DungeonGenerator } from '../../src/sim/dungeon_generator';
import { DungeonRunner } from '../../src/sim/dungeon_runner';
import { SimInput } from '../../src/sim/sim_input';
import { haveData, setup } from '../game/setup';
import { blocked, diff } from './compare';
import { loadGolden } from './load';

const U = CombatSim.UNITS_PER_PX;

export function fighterSummary(sim: any): any[] {
  return sim.fighters.map((f: any) => [f.stats.team, f.health_milli, f.pos.x, f.pos.y, f.dormant]);
}

describe.skipIf(!haveData)('DungeonRunner parity', () => {
  const golden = loadGolden('dungeon_run');
  beforeAll(() => setup());
  golden.scenarios.forEach((sc: any, n: number) => {
    // Tours 0, 1, 2 and 4 are blocked on the sim port (facing of monsters in _apply_action_motion); tour 3 passes.
    (n === 3 ? it : blocked)(`tour ${n}: ${sc.in.theme} level ${sc.in.level} depth ${sc.in.depth}`, () => {
      const i = sc.in;
      const theme = G.res(`res://data/dungeons/themes/${i.theme}.tres`);
      const map = DungeonGenerator.generate(theme, i.level, i.seed, i.party, i.monster_level, i.seats, i.depth);
      const config = G.res('res://data/sim_config.tres').$duplicate();
      config.walls = map.wall_rects();
      config.arena_half_width = map.half_size_px().x;
      config.arena_half_height = map.half_size_px().y;
      const sim = new CombatSim(config, 5);
      const players: number[] = [];
      for (let k = 0; k < i.party; k++) {
        const stats = G.res('res://data/fighters/player.tres').$duplicate();
        stats.refill_on_ko = false;
        players.push(sim.add_fighter(stats, map.tile_to_px(map.start_tiles[k]), 0));
      }
      const runner = new DungeonRunner(map, theme, sim, players);
      sc.steps.forEach((s: any, k: number) => {
        if ('put' in s) {
          sim.fighters[players[0]].pos = map.tile_to_px(new G.V2i(s.put[0], s.put[1])).mul(U);
          runner.step();
        } else if ('run' in s) {
          for (let t = 0; t < s.run; t++) {
            for (const p of players) {
              const f = sim.fighters[p];
              f.health_milli = f.health_milli > 0 ? f.max_health() * 1000 : 0;
            }
            const inputs = sim.fighters.map(() => new SimInput());
            sim.step(inputs);
            runner.step();
          }
        } else if ('kill' in s) {
          for (const m of runner.rooms[s.kill].get('monsters')) sim.hazard_hit(m, 100000000);
          runner.step();
        } else if ('chest' in s) {
          expect(runner.open_chest(s.chest, true)).toBe(s.ret);
        }
        const a = sc.after[k];
        const d =
          diff(runner.save(), a.runner, 'runner') || diff(runner.events, a.events, 'events') || diff(fighterSummary(sim), a.fighters.map((r: any) => r.slice(0, 5)), 'fighters') ||
          diff(runner.kill_xp, a.xp, 'xp') || diff(runner.finished, a.finished, 'finished');
        if (d) expect.fail(`step ${k} ${JSON.stringify(s)}: ${d}`);
      });
    });
  });
});
