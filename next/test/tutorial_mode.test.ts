import { describe, expect, it } from "vitest";
import { SimInput } from "../src/sim/sim_input";
import { TutorialMode } from "../src/modes/tutorial_mode";
import { haveData, setup } from "./game/setup";

describe.skipIf(!haveData)("TutorialMode", () => {
  it("builds every lesson, steps it and renders a snapshot", () => {
    setup();
    const mode = new TutorialMode(0, undefined);
    expect(mode.count).toBeGreaterThan(10);
    for (let i = 0; i < mode.count; i++) {
      mode.select(i);
      for (let t = 0; t < 90; t++) mode.step(new SimInput());
      expect(mode.snapshot().fighters.length).toBeGreaterThanOrEqual(2);
    }
    mode.destroy();
  });
});
