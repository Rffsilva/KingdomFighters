import { describe, expect, it } from 'vitest';
import * as G from '../src/gd/runtime';
import { CombatSim } from '../src/sim/combat_sim';
import { SimInput } from '../src/sim/sim_input';
import { SnapshotBuilder } from '../src/view/snapshot';
import { haveData, setup } from './game/setup';
import { installViewData } from '../src/client/view_data';
import * as fs from 'node:fs';
import * as path from 'node:path';
const rd = (rel: string) => JSON.parse(fs.readFileSync(path.resolve(__dirname, '../data', rel + '.json'), 'utf8'));

// The impact hold (character_painter.gd `_holds`, arena_view.gd `_note_holds`): a hit holds the bodies in their hit pose for its hitstop
// frames, the one that got hit shakes and squashes, then both move on.
describe.skipIf(!haveData)('the hit hold', () => {
  it('holds the pose of a hit body, shakes it, and lets it go', () => {
    setup();
    installViewData({ 'art/style/effects.tres': rd('art/style/effects.tres'), 'art/human/rig.tres': rd('art/human/rig.tres'), 'data/audio/sound_map.tres': rd('data/audio/sound_map.tres') });
    const sim = new CombatSim(G.res('res://data/sim_config.tres'), 7);
    const a = G.res('res://data/presets/barbarian_war_hammer.tres').$duplicate(); a.team = 0;
    const b = G.res('res://data/presets/barbarian_war_hammer.tres').$duplicate(); b.team = 1;
    sim.add_fighter(a, new G.V2i(-40, 0), 2);
    sim.add_fighter(b, new G.V2i(40, 0), 6);
    const sb = new SnapshotBuilder({ player: 0, sound: false });
    let shakes = 0, heldTicks = 0, squashed = false, last: any = null, attackerHeld = 0, lastA: any = null;
    for (let t = 0; t < 240; t++) {
      const inputs = sim.fighters.map((_: any, i: number) => { const s = new SimInput(); if (i === 0) s.normal = t % 30 === 5; return s; });
      sim.step(inputs);
      const snap = sb.build(sim);
      const m = snap.fighters[1].motion!, ma = snap.fighters[0].motion!;
      if (m.shake) {
        shakes++;
        expect(Math.abs(m.shake)).toBe(3);
        if (m.squash[0] > 1 && m.squash[1] < 1) squashed = true;
        if (last && last.shake) { heldTicks++; expect(m.poses).toEqual(last.poses); expect(m.body).toEqual(last.body); }
      }
      if (lastA && ma === lastA) attackerHeld++;
      last = m; lastA = ma;
    }
    expect(shakes).toBeGreaterThan(3);
    expect(heldTicks).toBeGreaterThan(1);
    expect(squashed).toBe(true);
    expect(attackerHeld).toBeGreaterThan(1); // the melee attacker bites into the hit: its pose holds too
    expect(last.shake).toBeUndefined();      // and the hold ends
  });
});
