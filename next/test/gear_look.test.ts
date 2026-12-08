import { describe, expect, it } from "vitest";
import * as fs from "node:fs";
import * as path from "node:path";
import * as G from "../src/gd/runtime";
import { CombatSim } from "../src/sim/combat_sim";
import { SnapshotBuilder } from "../src/view/snapshot";
import { Appearance } from "../src/game/appearance";
import { lookOf } from "../src/client/look";
import { monsterLook } from "../src/modes/monster_look";
import { WRAP_ART, colorList } from "../src/client/gear_look";
import { installViewData } from "../src/client/view_data";
import { DATA_ROOT, haveData, REPO, setup } from "./game/setup";
import { statsOf } from "./golden/run_scenario";

const rd = (p: string) => JSON.parse(fs.readFileSync(path.join(DATA_ROOT, p + ".json"), "utf8"));
function sim1(preset: string, edit?: (s: any) => void) {
  setup();
  installViewData({ "art/style/effects.tres": rd("art/style/effects.tres"), "art/human/rig.tres": rd("art/human/rig.tres"), "data/audio/sound_map.tres": rd("data/audio/sound_map.tres") });
  const sim = new CombatSim(G.res("res://data/sim_config.tres"), 1);
  const s = G.res(`res://data/presets/${preset}.tres`).$duplicate();
  edit?.(s);
  sim.add_fighter(s, new G.V2i(0, 0), 0);
  return sim;
}

describe.skipIf(!haveData)("gear on the fighter (look)", () => {
  it("gives a shield class the shield in the off hand and its gloves over the arms", () => {
    const look = lookOf(sim1("barbarian_war_hammer"), 0);
    expect(look.gear?.shield?.pattern).toMatch(/^weapons\/[a-z_]+\/weapon_\{d\}$/);
    expect(look.gear?.gloves?.folder).toMatch(/^armor\/.+_gloves$|^armor\/.+/);
    expect(fs.existsSync(path.join(REPO, "art", look.gear!.gloves!.folder, "arm.png"))).toBe(true);
    expect(fs.existsSync(path.join(REPO, "art", look.gear!.shield!.pattern.replace("weapon_{d}", "weapon.png")))).toBe(true);
  });
  it("gives a class without a shield none, and a monk's wraps their arm art", () => {
    expect(lookOf(sim1("wizard_staff"), 0).gear?.shield).toBeUndefined();
    const monk = lookOf(sim1("monk_dawnfist_wraps"), 0);
    expect(monk.gear?.wrap?.folder).toMatch(/^weapons\/(dawnfist_wraps|wraps_of_light|novice_wraps|iron_lotus_fists)$/);
    for (const id of WRAP_ART) expect(fs.existsSync(path.join(REPO, "art/weapons", id, "arm.png"))).toBe(true);
  });
  it("holds a tome upright in both hands and a scroll in one", () => {
    const tome = lookOf(sim1("scholar_codex_of_ages"), 0).weapon!;
    expect(tome.book).toMatchObject({ both: true, turns: true });
    const scroll = lookOf(sim1("scholar_litany_scroll"), 0).weapon!;
    expect(scroll.book?.both).toBe(false);
    expect(lookOf(sim1("barbarian_war_hammer"), 0).weapon!.book).toBeUndefined();
  });
  it("glows from the pre-glow level, sparks from the glow level, and shines parts from +3", () => {
    expect(lookOf(sim1("barbarian_war_hammer"), 0).glow).toBeUndefined();
    const at = (n: number) => lookOf(sim1("barbarian_war_hammer", (s) => { s.chest = s.chest.$duplicate(); s.chest.gear_level = n; }), 0);
    const pre = at(6);
    expect(pre.glow).toBeTruthy();
    expect(pre.glowK).toBeLessThan(1);
    expect(pre.gear?.sparks).toBeUndefined();
    const full = at(10);
    expect(full.glow).toBe(colorList(rd("art/human/rig.tres").glow_colors)[0]);
    expect(full.glowK).toBe(1);
    expect(full.gear?.sparks).toBeDefined();
    expect(full.parts.find((p) => p.slot === "chest")?.level).toBe(10);
  });
  it("wears the family sash only with a family color", () => {
    expect(lookOf(sim1("barbarian_war_hammer"), 0).parts.some((p) => p.slot === "sash")).toBe(false);
    const look = lookOf(sim1("barbarian_war_hammer", (s) => { s.appearance = new Appearance(); s.appearance.family = new G.Color(0.8, 0.1, 0.1, 1); }), 0);
    const sash = look.parts.find((p) => p.slot === "sash");
    expect(sash?.tint).toBe(0xcc1a1a);
    expect(look.parts.findIndex((p) => p.slot === "sash")).toBeGreaterThan(look.parts.findIndex((p) => p.slot === "body"));
  });
  it("wears the form's crown on the helm and glows while in a form", () => {
    const sim = sim1("barbarian_war_hammer");
    expect(lookOf(sim, 0).parts.find((p) => p.slot === "helm")?.pattern).not.toMatch(/form_/);
    sim.fighters[0].buff = G.res("res://data/supers/forms/sun_champion_buff.tres");
    const look = lookOf(sim, 0);
    expect(look.parts.find((p) => p.slot === "helm")?.pattern).toBe("armor/form_sun_champion_crown/head_{d}");
    expect(look.glow).toBeTruthy();
  });
  it("shows a defeated skeleton as its pile of bones, and a toad god's legs follow its body", () => {
    setup();
    installViewData({ "art/style/effects.tres": rd("art/style/effects.tres"), "art/human/rig.tres": rd("art/human/rig.tres"), "data/audio/sound_map.tres": rd("data/audio/sound_map.tres") }, { "res://data/boss_builds.json": fs.readFileSync(path.join(REPO, "data/boss_builds.json"), "utf8") });
    const sim = new CombatSim(G.res("res://data/sim_config.tres"), 1);
    sim.add_fighter(statsOf({ kind: "soldier", race: "skeleton", unit: "grunt", level: 5 }), new G.V2i(0, 0), 4);
    const troll = statsOf({ kind: "soldier", race: "troll", unit: "grunt", level: 5 });
    troll.unit = G.res("res://data/units/troll_ulgrim.tres");
    sim.add_fighter(troll, new G.V2i(100, 0), 4);
    const sb = new SnapshotBuilder({ player: 0, look: monsterLook });
    expect(sb.build(sim).fighters[0].bones).toBeUndefined();
    sim.fighters[0].status = 4;
    sim.fighters[0].bones_ticks = 30;
    const snap = sb.build(sim);
    expect(snap.fighters[0].bones).toEqual({ folder: "human/skeleton", ticks: 30 });
    expect(fs.existsSync(path.join(REPO, "art/human/skeleton/pile.png"))).toBe(true);
    expect(snap.fighters[1].fusedHead).toBe(true);
    expect(snap.fighters[1].groundDrop).toBeGreaterThan(0);
  });
});
