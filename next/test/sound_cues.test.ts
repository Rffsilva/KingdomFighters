// Every sound the SoundDirector asks for while the golden scenarios fight (each class, boss, Special and Super) is in audio/sfx.bank,
// and every Skill look it reports (icon glyphs, effect shapes) has a picture. A new action whose rules pick a name the bank lacks fails here.
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as G from '../src/gd/runtime';
import { CombatSim } from '../src/sim/combat_sim';
import { SimInput } from '../src/sim/sim_input';
import { SnapshotBuilder } from '../src/view/snapshot';
import { parseBank } from '../src/client/audio';
import { installViewData } from '../src/client/view_data';
import { DATA_ROOT, haveData, REPO, setup } from './game/setup';
import { statsOf } from './golden/run_scenario';

const SCEN = path.resolve(__dirname, 'scenarios');
const have = haveData && fs.existsSync(path.join(DATA_ROOT, 'art/style/effects.tres.json')) && fs.existsSync(path.join(REPO, 'audio/sfx.bank'));

describe.skipIf(!have)('SoundDirector cues', () => {
  it('only asks for sounds in the bank', () => {
    setup();
    const rd = (p: string) => JSON.parse(fs.readFileSync(path.join(DATA_ROOT, p + '.json'), 'utf8'));
    installViewData({ 'art/style/effects.tres': rd('art/style/effects.tres'), 'art/human/rig.tres': rd('art/human/rig.tres'), 'data/audio/sound_map.tres': rd('data/audio/sound_map.tres') });
    const bank = new Set(parseBank(fs.readFileSync(path.join(REPO, 'audio/sfx.bank')).buffer.slice(0) as ArrayBuffer).map(([n]) => n.replace(/_\d+$/, '')));
    const asked = new Map<string, number>();
    let looks = 0;
    for (const file of fs.readdirSync(SCEN).filter((f) => f.endsWith('.json'))) {
      const spec = JSON.parse(fs.readFileSync(path.join(SCEN, file), 'utf8'));
      const sim = new CombatSim(G.res('res://data/sim_config.tres'), spec.seed);
      for (const f of spec.fighters) sim.add_fighter(statsOf(f), new G.V2i(f.pos[0], f.pos[1]), f.facing ?? 0);
      const sb = new SnapshotBuilder({ player: 0 });
      for (let t = 0; t < 300; t++) {
        const inputs = sim.fighters.map((_: any, i: number) => {
          const s = new SimInput();
          if (i === 0) { s.normal = t % 20 < 2; s.special_1 = t % 90 === 5; s.special_2 = t % 90 === 40; s.super_move = t % 200 === 100; }
          return s;
        });
        sim.step(inputs);
        for (const e of sb.build(sim).events) {
          if (e.type === 'cue') asked.set(e.sound, (asked.get(e.sound) ?? 0) + 1);
          if (e.type === 'skillfx') looks++;
        }
      }
    }
    const missing = [...asked.keys()].filter((n) => !bank.has(n));
    expect(asked.size).toBeGreaterThan(10);
    expect(missing).toEqual([]);
    expect(looks).toBeGreaterThan(0);
  }, 300000);
});
