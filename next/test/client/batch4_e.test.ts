import { describe, expect, it } from "vitest";
import { interpolate } from "../../src/client/interp";

const snap = (tick: number, x: number, teleported = false): any => ({ tick, fighters: [{ id: 0, x, y: 0, teleported }], cameraFocus: { x, y: 0 }, events: [] });

describe("batch 4 E: blending between ticks", () => {
  it("blends a normal step", () => {
    expect(interpolate(snap(10, 0), snap(11, 100), 0.5).fighters[0].x).toBe(50);
  });
  it("never blends across a teleport shorter than the jump limit", () => {
    expect(interpolate(snap(10, 0), snap(11, 20000, true), 0.5).fighters[0].x).toBe(20000);
  });
  it("never blends from another scene (a restart or a new floor starts at tick 0)", () => {
    expect(interpolate(snap(500, 0), snap(1, 100), 0.5).fighters[0].x).toBe(100);
    expect(interpolate(snap(10, 0), snap(300, 100), 0.5).fighters[0].x).toBe(100);
  });
});
