import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { gunzipSync } from 'node:zlib';
import { MotionBuilder } from '../src/view/fighter_motion';
import { haveData } from './game/setup';
import { runScenario, DATA_ROOT } from './golden/run_scenario';

// The body's motion, tick by tick, against the Godot painter (CharacterPainter._animate): test/anim_golden/<scenario>.json is written by
//   sh tools/regen_anim_golden.sh   (tools/sim_trace.gd `anim`, the first 500 ticks, gzipped; ANIM_GOLD=<dir of plain .json> compares a wider set,
//   ANIM_ONLY=<part of a name> one, ANIM_DEBUG=1 prints the first difference per fighter and field). A row per tick, per fighter: facing, both arm poses, body, head, squash, lift, step, twist, tilt, lunge, fall,
// wrist, rest, carry, sway, legs frame.
const GOLD = process.env.ANIM_GOLD ?? path.resolve(__dirname, 'anim_golden');
const SCEN = path.resolve(__dirname, 'scenarios');
const NAMES = ['facing', 'lx', 'ly', 'lz', 'rx', 'ry', 'rz', 'bodyx', 'bodyy', 'headx', 'heady', 'sqx', 'sqy', 'lift', 'stepx', 'stepy', 'twist', 'tilt', 'lunge', 'fall', 'wrist', 'rest', 'carry', 'sway', 'legs'];
export function rowOf(m: any): number[] {
  const [l, r] = m.poses;
  return [m.facing, l[0], l[1], l[2], r[0], r[1], r[2], m.body[0], m.body[1], m.head[0], m.head[1], m.squash[0], m.squash[1], m.lift, m.step[0], m.step[1], m.twist, m.tilt, m.lunge ? 1 : 0, m.fall, m.wrist, m.rest, m.carry, m.sway, m.legFrame];
}
const files = fs.existsSync(GOLD) ? fs.readdirSync(GOLD).filter((f) => f.endsWith('.json') || f.endsWith('.json.gz')) : [];
const only = process.env.ANIM_ONLY;

describe.skipIf(!haveData || !files.length)('the body moves as in the Godot game', () => {
  for (const file of files.filter((f) => !only || f.includes(only))) {
    const name = file.replace(/\.json(\.gz)?$/, '');
    it(name, () => {
      const raw = fs.readFileSync(path.join(GOLD, file));
      const gold = JSON.parse((file.endsWith('.gz') ? gunzipSync(raw) : raw).toString('utf8'));
      const spec = JSON.parse(fs.readFileSync(path.join(SCEN, name + '.json'), 'utf8'));
      spec.ticks = Math.min(spec.ticks, gold.rows.length);
      const rd = (p: string) => JSON.parse(fs.readFileSync(path.join(DATA_ROOT, p + '.json'), 'utf8'));
      const builds = JSON.parse(fs.readFileSync(path.resolve(__dirname, '../../data/boss_builds.json'), 'utf8'));
      const mb = new MotionBuilder({ rig: rd('art/human/rig.tres'), races: rd('art/style/races.tres').looks ?? [], builds });
      let t = 0;
      const off: Record<string, number> = {};
      let first = '';
      const seen = new Set<string>();
      runScenario(spec, [], (sim) => {
        mb.step(sim);
        const want = gold.rows[t];
        mb.hitTwistSign = (i) => (want[i][16] < 0 ? -1 : 1); // Godot turns a hit body by its instance id's parity: taken from the recording
        for (let i = 0; i < sim.fighters.length; i++) {
          const got = rowOf((mb as any).motionNow(sim, i));
          for (let k = 0; k < got.length; k++) {
            if (Math.abs(got[k] - want[i][k]) > 0.02) {
              off[NAMES[k]] = (off[NAMES[k]] ?? 0) + 1;
              if (process.env.ANIM_DEBUG && !seen.has(i + NAMES[k])) { seen.add(i + NAMES[k]); const f = sim.fighters[i]; console.log(`t${t} f${i} ${NAMES[k]}: ${got[k]} vs godot ${want[i][k]} | st ${f.status} act ${f.action?.id} ph ${f.status === 1 ? f.phase() : '-'} at ${f.action_tick} race ${f.stats.race?.id} unit ${f.stats.unit?.id} wpn ${f.main_hand()?.id} fam ${f.main_hand()?.family_id()}`); }
              if (!first) first = `tick ${t} fighter ${i} ${NAMES[k]}: ${got[k]} here, ${want[i][k]} in Godot (status ${sim.fighters[i].status}, action ${sim.fighters[i].action?.id})`;
            }
          }
        }
        t++;
      });
      expect({ off, first }).toEqual({ off: {}, first: '' });
    });
  }
});
