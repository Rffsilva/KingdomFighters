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

import { TutorialRunner } from "../src/game/tutorial_runner";
describe.skipIf(!haveData)("Show me demos", () => {
  it("every step's demo track runs and completes its step", () => {
    setup();
    const mode = new TutorialMode(0, undefined);
    let demos = 0, completed = 0;
    const failed: string[] = [];
    for (let i = 0; i < mode.count; i++) {
      const lesson = mode.course.lessons[i];
      for (let k = 0; k < lesson.steps.length; k++) {
        if (lesson.steps[k].demo.$size() === 0) continue;
        demos++;
        const r = new TutorialRunner(lesson, k);
        const track = TutorialRunner.parse_track(lesson.steps[k].demo);
        let done = false;
        for (let t = 0; t <= TutorialRunner.track_length(track) + 150 && !done; t++) done = r.step(track.$get(t, new SimInput()));
        if (done) completed++; else failed.push(`${lesson.title}#${k}`);
      }
    }
    expect(demos).toBeGreaterThan(5);
    console.log(`demos ${demos}, completing their step ${completed}`, failed.join(", "));
    expect(completed).toBeGreaterThan(demos - 0.5);
  });
});
