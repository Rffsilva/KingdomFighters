// SurvivorRun and BattleRunner in TypeScript against Godot (tools/golden/trace_modes.gd).
import * as path from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { AutoFlags } from '../../src/sim/auto_flags';
import { BattleRunner } from '../../src/sim/battle_runner';
import { CombatSim } from '../../src/sim/combat_sim';
import { SimInput } from '../../src/sim/sim_input';
import { SurvivorRun } from '../../src/sim/survivor_run';
import { haveData, setup } from '../game/setup';
import { blocked, diff } from './compare';
import { loadGolden } from './load';

const EVERY = 120;
const summary = (sim: any) => sim.fighters.map((f: any) => [f.stats.team, f.health_milli, f.pos.x, f.pos.y, f.dormant, f.status]);

describe.skipIf(!haveData)('Survivor and Battles parity', () => {
  const golden = loadGolden('modes');
  beforeAll(() => setup());
  golden.survivors.forEach((sc: any, n: number) => {
    it(`survivor run ${n}: ${sc.in.preset}`, () => {
      const cfg = G.res('res://data/survivors/survivor_config.tres');
      const hero = G.res(`res://data/presets/${sc.in.preset}.tres`).$duplicate();
      hero.level = sc.in.level;
      const config = G.res('res://data/sim_config.tres').$duplicate();
      config.arena_half_width = cfg.field_half_px;
      config.arena_half_height = cfg.field_half_px;
      const sim = new CombatSim(config, sc.in.seed);
      sim.cache_stats = true;
      const seats: number[] = [];
      for (let i = 0; i < sc.in.seats; i++) seats.push(sim.add_fighter(hero.$duplicate(), new G.V2i(i * 40, 0), 2));
      const run = new SurvivorRun(cfg, sim, sc.in.seed, seats);
      let sample = 0;
      for (let t = 0; t < sc.ticks; t++) {
        for (const s of seats) sim.fighters[s].health_milli = sim.fighters[s].max_health() * 1000;
        const inputs = sim.fighters.map(() => new SimInput());
        for (const s of seats) inputs[s].auto_flags = AutoFlags.SURVIVOR;
        if (run.waiting[0] > 0) run.card_picked(0);
        run.step();
        sim.step(inputs);
        if ((t + 1) % EVERY === 0) {
          const e = sc.samples[sample++];
          const d = diff(run.save(), e.run, 'run') || diff(summary(sim), e.fighters, 'fighters');
          if (d) expect.fail(`tick ${t + 1}: ${d}`);
        }
      }
    });
  });
  golden.battles.forEach((sc: any, n: number) => {
    // Blocked: global load() inside a class that has its own load() is emitted as this.load().
    blocked(`battle ${n}: ${sc.in.mode} threat ${sc.in.threat}`, () => {
      const battle = G.res('res://data/battles/battle_config.tres');
      const hero = G.res('res://data/presets/barbarian_war_hammer.tres').$duplicate();
      hero.level = 15;
      const sim = new CombatSim(BattleRunner.sim_config(G.res('res://data/sim_config.tres'), battle), sc.in.seed);
      sim.cache_stats = true;
      const slot = sim.add_fighter(hero, G.V2i.ZERO, 0);
      const army = G.fromPlain(sc.in.army);
      const run =
        sc.in.mode === 'attack'
          ? new BattleRunner(battle, sim, sc.in.seed, sc.in.threat, army, [slot], '', new G.GDDict(), BattleRunner.MODE_ATTACK, G.fromPlain(sc.in.kit))
          : new BattleRunner(battle, sim, sc.in.seed, sc.in.threat, army, [slot], sc.in.race);
      const orders = new Map<number, number>(sc.orders.map((o: number[]) => [o[0], o[1]]));
      let sample = 0;
      for (let t = 0; t < sc.ticks; t++) {
        sim.fighters[slot].health_milli = sim.fighters[slot].max_health() * 1000;
        const input = new SimInput();
        input.auto_flags = AutoFlags.SURVIVOR;
        input.order = orders.get(t) ?? 0;
        const inputs = [input];
        for (let i = 1; i < sim.fighters.length; i++) inputs.push(new SimInput());
        run.step();
        sim.step(inputs);
        if ((t + 1) % EVERY === 0) {
          const e = sc.samples[sample++];
          const d = diff(run.save(), e.run, 'run') || diff(summary(sim), e.fighters, 'fighters');
          if (d) expect.fail(`tick ${t + 1}: ${d}`);
        }
      }
    });
  });
});
