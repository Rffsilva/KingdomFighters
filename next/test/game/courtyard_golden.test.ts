// CourtyardLayout against Godot: every query of data/kingdom/courtyard.tres (tools/golden/trace_courtyard.gd).
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { CourtyardLayout } from '../../src/game/courtyard_layout';
import { decode, loadGolden } from '../golden/load';
import { haveData, plain, setup, sorted } from './setup';

const golden = haveData ? loadGolden('courtyard') : null;
const both = (v: any) => sorted(plain(v));
const want = (v: any) => sorted(decode(v));

(haveData ? describe : describe.skip)('CourtyardLayout against Godot', () => {
  it('answers every query like Godot', () => {
    setup();
    const g = golden!;
    const L = G.res('res://data/kingdom/courtyard.tres');
    for (const k of Object.keys(g.rects)) {
      const [kind, ...rest] = k.split('_');
      const id = rest.join('_');
      expect(both(kind === 'yard' ? L.yard_rect(id) : L.lectern_of(id)), k).toEqual(want(g.rects[k]));
    }
    g.points.forEach((p: any, i: number) => {
      const pt = new G.V2i(p.$v2[0], p.$v2[1]);
      const w = g.grid[i];
      expect({ quarter: String(L.quarter_at(pt)), hall: L.in_hall(pt), yard: String(L.yard_at(pt)) }, `at ${p.$v2}`).toEqual(w);
    });
    for (const id of Object.keys(g.quarters)) expect(both(L.quarter(id)), `quarter ${id}`).toEqual(want(g.quarters[id]));
    expect(both(L.spots())).toEqual(want(g.spots));
    for (const k of ['marshal_yard', 'pit_yard', 'great_hall', 'keep_steps', 'keep_front', 'keep_sides', 'hall_door', 'map_yard', 'hall_solid', 'stands_spot', 'fence', 'duel_fence', 'north_wall', 'east_wall', 'south_wall', 'outline_cuts', 'dressing_walls', 'open_world_lane']) {
      expect(both(L[k]()), k).toEqual(want(g[k]));
    }
    expect([CourtyardLayout.duel_mark_of('east'), CourtyardLayout.duel_mark_of('west'), CourtyardLayout.mark_ids(0), CourtyardLayout.mark_ids(1), CourtyardLayout.mark_ids(3)].map(plain)).toEqual(want(g.marks));
  });
});
