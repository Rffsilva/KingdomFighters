import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { parseBank } from "../src/client/audio";
import { ACTIONS } from "../src/client/contract";
import { DEFAULT_KEYS } from "../src/client/input";
import { DIRECTIONS, FACING_UNIT, facingOf, toScreenX, toScreenY } from "../src/client/iso";
import { Y_SCALE } from "../src/client/style";

describe("iso", () => {
  it("maps every facing to its drawn direction and mirror like CharacterPainter.DIRECTIONS", () => {
    expect(DIRECTIONS.map((d) => d.join(":"))).toEqual(["E:false", "SE:false", "S:false", "SE:true", "E:true", "NE:true", "N:false", "NE:false"]);
  });
  it("turns a move vector into the nearest facing", () => {
    expect(facingOf(1, 0)).toBe(0);
    expect(facingOf(0, 1)).toBe(2);
    expect(facingOf(-1, 0)).toBe(4);
    expect(facingOf(0, -1)).toBe(6);
    expect(facingOf(0.7, -0.7)).toBe(7);
    expect(facingOf(0, 0)).toBe(-1);
  });
  it("agrees with FACING_UNIT", () => {
    for (let f = 0; f < 8; f++) expect(facingOf(FACING_UNIT[f][0], FACING_UNIT[f][1])).toBe(f);
  });
  it("squashes the ground plane by Y_SCALE and divides sim units by 100", () => {
    expect(toScreenX(25000)).toBe(250);
    expect(toScreenY(10000)).toBeCloseTo(100 * Y_SCALE);
  });
});

describe("input defaults", () => {
  it("keeps the repo's keyboard defaults", () => {
    expect(DEFAULT_KEYS.normal).toEqual(["KeyJ"]);
    expect(DEFAULT_KEYS.unique).toEqual(["KeyK"]);
    expect(DEFAULT_KEYS.special_1).toEqual(["KeyQ"]);
    expect(DEFAULT_KEYS.special_2).toEqual(["KeyE"]);
    expect(DEFAULT_KEYS.special_3).toEqual(["KeyF"]);
    expect(DEFAULT_KEYS.super).toEqual(["KeyI"]);
    expect(DEFAULT_KEYS.interact).toContain("KeyP");
    expect(DEFAULT_KEYS.map).toEqual(["KeyN"]);
    for (const a of ACTIONS) expect(DEFAULT_KEYS[a]).toBeDefined();
  });
});

describe("sound bank", () => {
  it("reads the game's audio/sfx.bank", () => {
    const bytes = readFileSync(new URL("../../audio/sfx.bank", import.meta.url));
    const sounds = parseBank(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer);
    expect(sounds.length).toBeGreaterThan(100);
    const [name, rate, samples] = sounds[0];
    expect(name.length).toBeGreaterThan(0);
    expect(rate).toBeGreaterThan(8000);
    expect(samples.length).toBeGreaterThan(100);
    expect(Math.max(...samples.slice(0, 2000).map(Math.abs))).toBeLessThanOrEqual(1);
  });
});
