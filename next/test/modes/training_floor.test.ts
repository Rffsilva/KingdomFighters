// The Training Room's arena floor: a raised duel platform inside the flags, eight pillar and brazier spots along the edge, and the area carries them.
import { describe, expect, it } from "vitest";
import { pillarSpots, platformCells, trainingGround } from "../../src/modes/training_floor";

describe("Training Room floor", () => {
  it("the duel lane is a platform of five rows, inset two cells", () => {
    expect(platformCells(7, 12)).toBeNull();
    expect(platformCells(20, 12)).toEqual([2, 4, 16, 5]);
  });
  it("eight stands, four of them braziers, inside the arena", () => {
    const s = pillarSpots(640, 420);
    expect(s.length).toBe(8);
    expect(s.filter((p) => p.brazier).length).toBe(4);
    for (const p of s) { expect(Math.abs(p.x)).toBeLessThanOrEqual(640); expect(Math.abs(p.y)).toBeLessThanOrEqual(420); }
  });
  it("cells inside are slab tiles and the void lies past the edge", () => {
    const g = trainingGround(640, 420);
    expect(g.at(0, 0).tex).toMatch(/floor_slab_[012]$/);
    expect(g.at(500, 0).tint).toBe(0x120f16);
    expect(g.at(1, 1).tint).not.toBe(g.at(500, 0).tint);
    expect(g.at(3, 2)).toEqual(g.at(3, 2));
  });
});
