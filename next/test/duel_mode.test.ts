import { describe, expect, it } from "vitest";
import { SimInput } from "../src/sim/sim_input";
import { DuelMode } from "../src/modes/duel_pit";
import { haveData, setup } from "./game/setup";

describe.skipIf(!haveData)("DuelMode (the Duel Pit against an AI rival)", () => {
  it("the AI rival fights and wins a duel against an idle player, round by round", () => {
    setup();
    let seed = 5;
    const d = new DuelMode(() => seed++);
    d.rivalLevel = 30;
    d.restart();
    expect(d.sim.fighters.length).toBe(2);
    const rival = () => d.sim.fighters[1];
    let acted = 0;
    for (let t = 0; t < 12000 && d.outcome === ""; t++) {
      d.step(new SimInput());
      if (rival().action) acted++;
    }
    expect(acted).toBeGreaterThan(20);
    expect(d.outcome).toBe("lost");
    expect(d.wins[1]).toBeGreaterThanOrEqual(2);
    expect(d.round).toBeGreaterThanOrEqual(2);
  });
  it("builds a rival for every preset at a level", () => {
    setup();
    const d = new DuelMode(() => 1);
    for (let i = 0; i < d.rivalNames.length; i++) { d.rivalIndex = i; d.rivalLevel = 10; d.restart(); d.step(new SimInput()); }
    expect(d.rivalNames.length).toBeGreaterThan(5);
  });
});
