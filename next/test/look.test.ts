import { describe, expect, it } from "vitest";
import * as G from "../src/gd/runtime";
import { CombatSim } from "../src/sim/combat_sim";
import { lookOf } from "../src/client/look";
import * as fs from "node:fs";
import * as path from "node:path";
import { UNIT_BODY_FOLDERS } from "../src/client/unit_bodies";
import { haveData, setup } from "./game/setup";

describe.skipIf(!haveData)("lookOf", () => {
  it("gives a preset fighter the body, head and weapon texture patterns the painter draws", () => {
    setup();
    const sim = new CombatSim(G.res("res://data/sim_config.tres"), 1);
    const s = G.res("res://data/presets/barbarian_war_hammer.tres").$duplicate();
    sim.add_fighter(s, new G.V2i(0, 0), 0);
    const look = lookOf(sim, 0);
    const slots = look.parts.map((p) => p.slot);
    expect(slots).toContain("legs");
    expect(slots).toContain("body");
    expect(slots).toContain("head");
    for (const p of look.parts) expect(p.pattern).toMatch(/\{d\}/);
    expect(look.weapon?.pattern).toMatch(/^weapons\/.+\/weapon_\{d\}$/);
    expect(look.size).toBeGreaterThan(0);
  });
});

describe("unit body folders", () => {
  it("lists every art/human/<unit> folder that is not a race", () => {
    const dir = path.resolve(__dirname, "../../art/human");
    if (!fs.existsSync(dir)) return;
    const races = new Set(["demon", "dragonkin", "goblin", "orc", "skeleton", "troll"]);
    const folders = fs.readdirSync(dir).filter((n) => n.includes("_") && !races.has(n) && fs.statSync(path.join(dir, n)).isDirectory());
    expect([...UNIT_BODY_FOLDERS].sort()).toEqual(folders.sort());
  });
});
