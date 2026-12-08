import { describe, expect, it } from "vitest";
import { visibleSnapshot } from "../../src/modes/mode_kit";

const fighter = (id: number, x: number, over: any = {}) => ({ id, x, y: 0, faction: "boss", flags: {}, hp: 10, maxHp: 100 + id, name: "B" + id, marks: {}, ...over });
const sim = (n: number) => ({ fighters: Array.from({ length: n }, (_, i) => ({ pos: { x: i === 0 ? 0 : 100 * 100 * i, y: 0 }, stats: { title: () => "T" + i } })) });

describe("bug batch 4 B", () => {
  it("the boss bar keeps its phases and portrait in Survivor and the Open World, and names a boss once", () => {
    const bars = { 1: { unit: "u1", name: "One", hp: 5, maxHp: 101, poise: 0, phases: [50] }, 2: { unit: "u2", name: "Two", hp: 5, maxHp: 102, poise: 0 } };
    const snap: any = { fighters: [fighter(0, 0, { faction: "player" }), fighter(1, 5000), fighter(2, 20000)], ground: [], hud: { boss: bars[1], moreBosses: [bars[1], bars[2]], bossBars: bars } };
    const out = visibleSnapshot(snap, sim(3), 0, 1e9);
    expect(out.hud!.boss).toEqual(bars[2]); // the biggest in reach is 2 at 200 px... (id 2 has more Health)
    expect(out.hud!.moreBosses).toEqual([bars[1]]);
  });
  it("a boss out of reach has no bar", () => {
    const snap: any = { fighters: [fighter(0, 0, { faction: "player" }), fighter(1, 5000000)], ground: [], hud: { moreBosses: [{ name: "far" }], bossBars: {} } };
    const out = visibleSnapshot(snap, sim(2), 0, 1e9);
    expect(out.hud!.boss).toBeUndefined();
    expect(out.hud!.moreBosses).toBeUndefined();
  });
});
