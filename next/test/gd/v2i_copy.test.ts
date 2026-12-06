import { describe, expect, it } from "vitest";
import { V2i } from "../../src/gd/runtime";

describe("V2i constructor", () => {
  it("takes x and y", () => { const v = new V2i(3, -4); expect([v.x, v.y]).toEqual([3, -4]); });
  it("copies a V2i, like GDScript's Vector2i(v)", () => { const v = new V2i(new V2i(7, 9)); expect([v.x, v.y]).toEqual([7, 9]); });
  it("truncates a float vector toward zero", () => { const v = new V2i({ x: 2.9, y: -2.9 }); expect([v.x, v.y]).toEqual([2, -2]); });
  it("a position in sim units divided to pixels measures a distance (the dungeon chest reach check)", () => {
    const here = new V2i(new V2i(208000, 142000).div(100));
    expect(here.$distance_squared_to(new V2i(2080, 1440))).toBe(400);
  });
});
