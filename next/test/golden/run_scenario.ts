// Runs a scenario (next/test/scenarios/<name>.json) in the TypeScript sim and returns the same per-tick hashes that
// tools/sim_trace.gd writes for the Godot sim.
import { createHash } from 'node:crypto';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as G from '../../src/gd/runtime';
import { installData } from '../../src/gd/data';
import { CLASSES } from '../../src/sim/_registry';
import { CombatSim } from '../../src/sim/combat_sim';
import { DungeonRunner } from '../../src/sim/dungeon_runner';
import { SimInput } from '../../src/sim/sim_input';
import { canon } from '../canon';

const HERE = path.dirname(new URL(import.meta.url).pathname);
export const DATA_ROOT = path.resolve(HERE, '../../data');
let installed = false;

class InputGen {
  private x: number;
  private cur = new Map<number, number[]>();
  constructor(seed: number, private hold: number) {
    this.x = (seed % 2147483646) + 1;
  }
  private r(): number {
    this.x = (this.x * 48271) % 2147483647;
    return this.x;
  }
  next(t: number, i: number): any {
    if (t % this.hold === 0 || !this.cur.has(i)) {
      const dir = (this.r() % 9) - 1;
      const pick = this.r() % 100;
      const holdDef = this.r() % 10 < 2 ? 1 : 0;
      this.cur.set(i, [dir, pick, holdDef]);
    }
    const c = this.cur.get(i)!;
    const input = new SimInput();
    input.move_dir = c[0];
    input.defense_held = c[2] === 1;
    if (t % this.hold === 0) {
      const p = c[1];
      if (p < 30) input.normal = true;
      else if (p < 38) input.unique = true;
      else if (p < 46) input.medium_attack = true;
      else if (p < 54) input.special_1 = true;
      else if (p < 62) input.special_2 = true;
      else if (p < 70) input.special_3 = true;
      else if (p < 76) input.super_move = true;
      else if (p < 84) input.dodge = true;
    } else if (t % this.hold < 12) {
      const p2 = c[1];
      input.special_1_held = p2 >= 46 && p2 < 54;
      input.special_2_held = p2 >= 54 && p2 < 62;
      input.special_3_held = p2 >= 62 && p2 < 70;
    }
    return input;
  }
}

function statsOf(f: any): any {
  if (f.kind === 'preset') {
    const s = G.res(f.res).$duplicate();
    s.team = f.team ?? 0;
    if (f.level !== undefined) s.level = f.level;
    return s;
  }
  if (f.kind === 'soldier') {
    const race = G.res(`res://data/races/${f.race}.tres`);
    return DungeonRunner.soldier_stats(race, f.unit, f.level, f.variant ?? 0, f.dungeon_only ?? true, f.archer ?? false);
  }
  throw new Error('fighter kind ' + f.kind);
}

export interface RunResult {
  hashes: string[];
  summary: any[];
  rng: number;
  texts?: Map<number, string>;
}

export function runScenario(spec: any, keepTicks: number[] = []): RunResult {
  if (!installed) {
    installData(DATA_ROOT, CLASSES);
    installed = true;
  }
  const config = G.res('res://data/sim_config.tres');
  const sim = new CombatSim(config, spec.seed);
  for (const f of spec.fighters) {
    sim.add_fighter(statsOf(f), new G.V2i(f.pos[0], f.pos[1]), f.facing ?? 0);
  }
  const gen = new InputGen(spec.input_seed ?? 1, spec.hold ?? 20);
  const driven: number[] = spec.driven ?? [];
  const hashes: string[] = [];
  const texts = new Map<number, string>();
  for (let t = 0; t < spec.ticks; t++) {
    const inputs: any[] = [];
    for (let i = 0; i < sim.fighters.length; i++) inputs.push(driven.includes(i) ? gen.next(t, i) : new SimInput());
    sim.step(inputs);
    const text = canon(sim.save_state()) + '|' + canon(sim.events);
    hashes.push(createHash('sha256').update(text).digest('hex').substring(0, 16));
    if (keepTicks.includes(t)) texts.set(t, text);
  }
  const summary = sim.fighters.map((f: any) => [f.health_milli, f.pos.x, f.pos.y, f.status]);
  return { hashes, summary, rng: sim.rng_state, texts };
}
