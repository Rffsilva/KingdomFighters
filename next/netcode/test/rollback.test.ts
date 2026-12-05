import { describe, expect, it } from "vitest";
import { RollbackSession, type RollbackGame } from "../src/rollbackSession.js";
import { pack, unpack, type SimInput } from "../src/netInput.js";

/** A toy deterministic game: each side's input nudges its counter; state mixes both. */
class Toy implements RollbackGame<[number, number]> {
  a = 1;
  b = 7;
  save(): [number, number] { return [this.a, this.b]; }
  load(s: [number, number]) { this.a = s[0]; this.b = s[1]; }
  step(inputs: [SimInput, SimInput]) {
    const x = pack(inputs[0]);
    const y = pack(inputs[1]);
    this.a = (this.a * 31 + x + this.b) % 1000003;
    this.b = (this.b * 17 + y + this.a) % 1000003;
  }
  checksum() { return this.a * 1009 + this.b; }
}

function run(loss: number, delayTicks: number, ticks: number) {
  let seed = 12345;
  const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
  const g = [new Toy(), new Toy()];
  const s = [new RollbackSession(g[0]!, 0), new RollbackSession(g[1]!, 1)];
  const wire: { at: number; to: number; p: string }[] = [];
  for (let t = 0; t < ticks; t++) {
    const now = t * 16.67;
    for (let i = 0; i < 2; i++) {
      const held = unpack(0);
      const input = { ...held, normal: (t + i * 3) % 7 === 0, move: undefined } as unknown as SimInput;
      s[i]!.update(pack({ ...input, normal: (t + i * 3) % 7 === 0 } as SimInput), now);
      for (const p of s[i]!.outgoing) if (rnd() >= loss) wire.push({ at: t + delayTicks + Math.floor(rnd() * 3), to: 1 - i, p });
      s[i]!.outgoing = [];
    }
    for (let k = wire.length - 1; k >= 0; k--) {
      if (wire[k]!.at <= t) { s[wire[k]!.to]!.receive(wire[k]!.p, now); wire.splice(k, 1); }
    }
  }
  return { s, g };
}

describe("RollbackSession", () => {
  it("both sides agree on a clean link", () => {
    const { s } = run(0, 2, 600);
    expect(s[0]!.desyncFrame).toBe(-1);
    expect(s[1]!.desyncFrame).toBe(-1);
    expect(s[0]!.frame).toBeGreaterThan(400);
  });
  it("rolls back and still agrees on a late, lossy link", () => {
    const { s } = run(0.2, 5, 900);
    expect(s[0]!.desyncFrame).toBe(-1);
    expect(s[1]!.desyncFrame).toBe(-1);
    expect(s[0]!.rollbacks + s[1]!.rollbacks).toBeGreaterThan(0);
  });
});
