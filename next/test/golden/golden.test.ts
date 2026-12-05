// The goldens are well formed and cover what the parity tests will check (this does not need the sim port).
import { describe, expect, it } from 'vitest';
import { decode, fnv1a, loadGolden } from './load';

describe('golden files', () => {
  it('dungeon: every case has a map with rooms and a floor hash', () => {
    const g = loadGolden('dungeon');
    expect(g.cases.length).toBeGreaterThan(100);
    for (const c of g.cases) {
      expect(c.map.p.rooms.length).toBeGreaterThanOrEqual(8);
      expect(c.map.p.floor_tiles.bytes_len).toBe(c.map.p.size.$v2[0] * c.map.p.size.$v2[1]);
    }
  });
  it('kingdom: ops and returns line up, checkpoints exist', () => {
    const g = loadGolden('kingdom');
    for (const s of g.scenarios) {
      expect(s.rets.length).toBe(s.ops.length);
      expect(s.checks.length).toBeGreaterThan(5);
    }
  });
  it('dungeon_run, world, modes load', () => {
    expect(loadGolden('dungeon_run').scenarios.length).toBe(5);
    const w = loadGolden('world');
    expect(w.maps.length).toBe(36);
    expect(w.runs.length).toBe(4);
    const m = loadGolden('modes');
    expect(m.survivors.length).toBe(3);
    expect(m.battles.length).toBe(3);
  });
  it('decode and fnv1a', () => {
    expect(decode({ a: { $v2: [1, 2] }, b: [{ $r2: [1, 2, 3, 4] }], c: { f: '1.5' } })).toEqual({ a: { x: 1, y: 2 }, b: [{ x: 1, y: 2, w: 3, h: 4 }], c: 1.5 });
    expect(fnv1a([])).toBe(0x811c9dc5);
    expect(fnv1a([97])).toBe(0xe40c292c);
  });
});
