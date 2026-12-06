import { describe, expect, it } from "vitest";
import { SettingsStore } from "../src/ui/views/settings";

describe("settings", () => {
  it("saves and reloads values, clamps sliders", () => {
    const mem: Record<string, string> = {};
    const st = { getItem: (k: string) => mem[k] ?? null, setItem: (k: string, v: string) => void (mem[k] = v) } as unknown as Storage;
    const a = new SettingsStore(st);
    let seen = 0; a.onChange = () => seen++;
    a.set("music", 5 as any); a.set("bigText", true);
    expect(a.values.music).toBe(1); expect(seen).toBe(2);
    const b = new SettingsStore(st);
    expect(b.values.bigText).toBe(true);
  });
});

import { autoMask } from "../src/ui/views/settings";
import { toSimInput, combatOptions } from "../src/client/sim_input";
import { SimInput } from "../src/sim/sim_input";
import { TrainingRoom } from "../src/modes/training_room";
import { haveData, setup } from "./game/setup";

describe("combat options", () => {
  it("maps the checkboxes to the AutoFlags bits", () => {
    const v = new SettingsStore(null).values;
    expect(autoMask(v)).toBe(0);
    expect(autoMask({ ...v, autoCombo: true, autoSupers: true })).toBe(1 | 8);
  });
  it.skipIf(!haveData)("with Combo automated and an enemy in range the fighter attacks with no button pressed", () => {
    setup();
    const run = (mask: number) => {
    combatOptions.mask = mask;
    const room = new TrainingRoom(undefined, () => 5);
    room.sim.fighters[0].pos = room.sim.fighters[1].pos.add ? room.sim.fighters[1].pos.add(new (room.sim.fighters[1].pos.constructor)(-6000, 0)) : room.sim.fighters[0].pos;
    const idle = { moveX: 0, moveY: 0, pressed: {}, held: {} } as any;
    let acted = false;
    for (let t = 0; t < 120 && !acted; t++) { room.step(toSimInput(idle, false) as SimInput); acted = !!room.sim.fighters[0].action; }
    combatOptions.mask = 0;
    return acted; };
    expect(run(0)).toBe(false);
    expect(run(1)).toBe(true);
  });
});

import { presetName } from "../src/ui/views/settings";
describe("combat option presets", () => {
  it("names Manual, Survivor, Fully and Custom, and a preset sets the boxes", () => {
    expect([0, 7, 15, 5].map(presetName)).toEqual(["Manual", "Survivor", "Fully", "Custom"]);
    const s = new SettingsStore(null); s.setMask(7);
    expect(autoMask(s.values)).toBe(7);
  });
});
