import { describe, expect, it } from "vitest";
import { aiLine, headerLine, stateText } from "../../src/modes/frame_overlay";
import { FighterState } from "../../src/sim/fighter_state";

describe("frame overlay text", () => {
  it("names free, stun and action phases", () => {
    expect(stateText({ status: FighterState.Status.FREE })).toBe("Free");
    expect(stateText({ status: FighterState.Status.HITSTUN, stun_ticks: 7 })).toBe("HITSTUN  7");
    const a = { startup: 8, active: 4, recovery: 12, id: "strike", display_name: "Strike", frame_data_text: () => "8 / 4 / 12" };
    const f = { status: FighterState.Status.ACTION, action: a, action_tick: 2, phase: () => FighterState.Phase.STARTUP };
    expect(stateText(f)).toBe("Strike   SF 3/8   (8 / 4 / 12)");
  });
  it("counts to the dummy's next attack and heads the frame step", () => {
    expect(aiLine({ tick: 10 }, { stats: { ai: null, ai_attack_interval: 60 } })).toBe("Next attack in 49 frames");
    expect(headerLine({ tick: 5 }, true, "]")).toBe("Tick 5   FRAME BY FRAME  (step: ])");
  });
});
