import { describe, expect, it } from "vitest";
import { SimInput } from "../src/sim/sim_input";
import { DropMode, DummyType, RACE_IDS, SuperMode, TrainingRoom, UNIT_IDS } from "../src/modes/training_room";
import { haveData, setup } from "./game/setup";

describe.skipIf(!haveData)("TrainingRoom", () => {
  it("builds the default room and runs it", () => {
    setup();
    let seed = 7;
    const room = new TrainingRoom(undefined, () => seed++);
    expect(room.sim.fighters.length).toBe(2);
    for (let t = 0; t < 200; t++) {
      const i = new SimInput();
      i.normal = t % 30 === 0;
      room.step(i);
    }
    expect(room.sim.tick).toBe(200);
  });
  it("builds every race and unit as the dummy, with the full AI, and steps", () => {
    setup();
    const room = new TrainingRoom(undefined, () => 3);
    for (let r = 0; r < RACE_IDS.length; r++) {
      for (let u = 0; u < UNIT_IDS.length; u++) {
        Object.assign(room.options, { dummyRace: r, dummyUnit: u, dummyType: DummyType.FULL_AI, dummyLevel: 10, dummyDrops: DropMode.BY_UNIT, superMode: SuperMode.EMPTY });
        room.reset();
        for (let t = 0; t < 20; t++) room.step(new SimInput());
        expect(room.sim.fighters.length).toBeGreaterThanOrEqual(2);
      }
    }
  });
  it("applies the options that need no reset", () => {
    setup();
    const room = new TrainingRoom(undefined, () => 1);
    room.options.infiniteSpecials = true;
    room.options.dummyRank = 3;
    room.applyOptions();
    expect(room.sim.fighters[0].stats.infinite_specials).toBe(true);
    expect(room.sim.fighters[1].stats.rank).toBe(3);
  });
});
