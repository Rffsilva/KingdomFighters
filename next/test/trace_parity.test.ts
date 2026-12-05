// Parity gate for the spike: the TypeScript slice must reproduce Godot's trace (test/traces/walk.json,
// written by tools/trace_dump.gd) on every tick, for every fighter, exactly.
import { describe, expect, it } from "vitest";
import fs from "node:fs";
import { MoveSim, NONE, type Input } from "../src/sim";

describe("walk trace", () => {
  const trace = JSON.parse(fs.readFileSync(new URL("./traces/walk.json", import.meta.url), "utf8"));
  it("matches Godot tick by tick", () => {
    const sim = new MoveSim({ arena_half_width: trace.arena_half_width, arena_half_height: trace.arena_half_height });
    for (const f of trace.fighters) sim.addFighter(f);
    const dirs = trace.fighters.map(() => NONE);
    let firstBad = "";
    for (let t = 0; t < trace.ticks.length && !firstBad; t++) {
      for (const [at, who, dir] of trace.script) if (at === t) dirs[who] = dir;
      const inputs: Input[] = dirs.map((d: number) => ({ moveDir: d }));
      sim.step(inputs);
      sim.fighters.forEach((f, i) => {
        const want = trace.ticks[t][i];
        if (!firstBad && (f.x !== want[0] || f.y !== want[1] || f.facing !== want[2])) {
          firstBad = `tick ${t} fighter ${i}: got ${f.x},${f.y},${f.facing} want ${want.join(",")}`;
        }
      });
    }
    expect(firstBad).toBe("");
  });
});
