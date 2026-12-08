// The dungeon's set dressing: placement is a pure function of the seed, fence themes draw bars, the last room has the exit gate, walls
// carry torches that throw light, and the gate's portcullis rises. View-side data only (client/dungeon_dress.ts).
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { setup, haveData } from '../game/setup';
import { DungeonRun } from '../../src/game/dungeon_run';
import { buildDress, dressHash, gateRise, gustAt, addGust, propsOf, WALL_KINDS } from '../../src/client/dungeon_dress';
import { dungeonArea } from '../../src/client/dungeon_view';

const mapOf = (themeIdx: number, seed: number, floor = 1) => {
  const t = DungeonRun.THEMES[themeIdx];
  const run = new DungeonRun(t, t.level_of_floor(floor), seed, [G.dict([['name', 'Hero'], ['level', 12]])], 0);
  return { map: run.make_map(), id: String(t.id) };
};
const ids = ['crypt', 'graveyard', 'warcamp', 'troll_caverns', 'ember_forge', 'dragons_roost'];

describe('dungeon dressing', () => {
  if (!haveData) { it.skip('needs the exported data', () => {}); return; }
  setup();
  it('is deterministic per seed and differs between seeds', () => {
    const a = mapOf(0, 12), b = mapOf(0, 12), c = mapOf(0, 99);
    const ja = JSON.stringify(buildDress(a.map, a.id)), jb = JSON.stringify(buildDress(b.map, b.id));
    expect(ja).toBe(jb);
    expect(JSON.stringify(buildDress(c.map, c.id)?.floor)).not.toBe(JSON.stringify(buildDress(a.map, a.id)?.floor));
    expect(dressHash(12, 3, 4, 5)).toBe(dressHash(12, 3, 4, 5));
    expect(dressHash(12, 3, 4, 5)).toBeGreaterThanOrEqual(0);
  });
  it('every theme has dressing; wall art and torches that light the floor, decals along the walls', () => {
    ids.forEach((id, i) => {
      const { map } = mapOf(i, 12);
      const d = buildDress(map, id)!;
      expect(propsOf(id).length, id).toBeGreaterThan(5);
      expect(d.walls.length, id).toBeGreaterThan(0);
      expect(d.wallItems.length, id).toBeGreaterThan(0);
      expect(d.floor.length, id).toBeGreaterThan(0);
      expect(d.lights.length, id).toBeGreaterThan(0);
      for (const it of d.wallItems) expect(WALL_KINDS).toContain(it.prop.kind);
    });
  });
  it('fence themes (Graveyard, Warcamp) draw bars; the others brick', () => {
    const fence = ids.map((id, i) => buildDress(mapOf(i, 12).map, id)!.look.fence);
    expect(fence).toEqual([false, true, true, false, false, false]);
    expect(dungeonArea(mapOf(1, 12).map, 'graveyard').area.dungeon!.look.fence).toBe(true);
  });
  it('the last room has the exit gate over the chests spots', () => {
    for (const i of [0, 3]) {
      const { map, id } = mapOf(i, 12);
      const d = buildDress(map, id)!;
      expect(d.gate).not.toBeNull();
      expect(d.spots.length).toBeGreaterThan(0);
      expect(d.gate!.low[0]).toBeLessThanOrEqual(d.gate!.high[0]);
      expect(d.stairs.x).not.toBe(0);
    }
  });
  it('the portcullis rises while the gate opens and torches feel a big blow', () => {
    expect(gateRise(0)).toBe(0);
    expect(gateRise(45)).toBeGreaterThan(0.5);
    expect(gateRise(500)).toBe(1);
    const g: any[] = [];
    addGust(g, 0, 0, 2, 10);
    expect(g.length).toBe(0); // a rung 2 blow is too small
    addGust(g, 0, 0, 3, 10);
    expect(gustAt(g, 50, 0, 12).dip).toBeGreaterThan(0.5);
    expect(gustAt(g, 50, 0, 12).lean).toBeGreaterThan(0); // away from the blow
    expect(gustAt(g, 500, 0, 12).dip).toBe(0);
    expect(gustAt(g, 50, 0, 80).dip).toBe(0);
  });
});
