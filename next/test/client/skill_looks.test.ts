// The Skill stage map resolves to painters, and the impact look emits scars, trails and stage runs (view only).
import { describe, expect, it } from "vitest";
import stageMap from "../../src/client/stage_map.json";
import { ImpactLook } from "../../src/client/impact_look";
import { SkillStages, STAGE_LOOKS, kindOf } from "../../src/client/skill_stages";
import type { SkillRunView } from "../../src/client/contract";

const hit = (rung: number, element = "blunt") => ({ type: "hit" as const, x: 10000, y: 5000, z: 40, rung, amount: 5, weight: rung, targetId: 1, element, angle: 0.4 });

describe("stage looks", () => {
  it("every stage look of a Skill is a known look with a painter kind", () => {
    const looks = new Set(Object.values(stageMap.skills as Record<string, string>));
    expect(looks.size).toBeGreaterThan(100);
    for (const l of looks) {
      expect(stageMap.groups).toHaveProperty(l);
      expect(kindOf(l).kind).toBeTruthy();
    }
    expect(STAGE_LOOKS.length).toBe(Object.keys(stageMap.groups).length);
  });
  it("the five core stages have painters of their own", () => {
    for (const l of ["hourglass", "constellation", "tempest", "quarry", "new_moon"]) expect(kindOf(l).own).toBe(true);
    expect(kindOf("might_spin").own).toBe(false);
    expect(kindOf("might_spin").kind).toBe("spin");
    expect(kindOf("faith_sp_zone").group).toBe("faith");
  });
});

describe("impact look", () => {
  it("a rung 4 hit makes a burst and a scar; a rung 1 hit no scar; blocked none", () => {
    const l = new ImpactLook();
    l.addHit(hit(1));
    expect(l.made.scars).toBe(0);
    l.addHit(hit(4, "fire"));
    expect(l.made.impacts).toBe(2);
    expect(l.made.scars).toBe(1);
    l.addHit({ ...hit(5), blocked: true });
    expect(l.made.impacts).toBe(2);
    for (let i = 0; i < 30; i++) l.update(1 / 60);
  });
  it("a live swing makes a trail", () => {
    const l = new ImpactLook();
    l.fighterAt = () => ({ x: 0, y: 0 });
    for (let i = 0; i < 4; i++) { l.noteSwing(0, true, 1, 3, [0xffaa00, 0xffffff], 0, 0, 0, -30, 20 + i * 8, -50 + i * 6, 95); l.update(1 / 60); }
    expect(l.made.trails).toBe(1);
  });
  it("a Super run makes a gather, a release, a stage, an aftermath and a sky wash", () => {
    const l = new ImpactLook();
    const s = new SkillStages(l);
    const run = (tick: number): SkillRunView => ({ id: 0, serial: 1, x: 0, y: 0, angle: 0, aid: "cataclysm", look: "might_maelstrom", element: "blunt", colors: [0xb8742c, 0xf4dcae], rung: 5, arch: "barbarian", sky: true, isSuper: true, isSpecial: false, tick, startup: 10, active: 10, total: 30, reach: 140, area: true, shot: false, friendly: false, rush: false });
    for (let t = 0; t < 24; t++) s.sync([run(t)], 1 / 60);
    for (let t = 0; t < 30; t++) s.sync([], 1 / 60);
    expect(s.made.looks.has("might_maelstrom")).toBe(true);
    expect(s.made.kinds.has("spin")).toBe(true);
    expect(s.made.releases).toBe(1);
    expect(s.made.aftermaths).toBe(1);
    expect(s.made.skyWashes).toBeGreaterThan(0);
    expect(l.made.scars).toBe(1);
  });
});

describe("own Super stages", () => {
  it("each of the 20 hand-made stages draws in every phase without throwing", async () => {
    const { OWN_STAGES, ownStage } = await import("../../src/client/stage_looks");
    expect(Object.keys(OWN_STAGES).length).toBe(20);
    expect(ownStage("hunters_verdict_kick")).toBe(OWN_STAGES.hunters_verdict);
    for (const aid of Object.keys(OWN_STAGES)) {
      const s = new SkillStages(new ImpactLook());
      const run = (tick: number): SkillRunView => ({ id: 0, serial: 1, x: 0, y: 0, angle: 0.3, aid, look: "might_maelstrom", element: "blunt", colors: [0xb8742c, 0xf4dcae], rung: 4, arch: "barbarian", sky: false, isSuper: true, isSpecial: false, tick, startup: 10, active: 10, total: 30, reach: 140, area: true, shot: false, friendly: false, rush: false });
      for (let t = 0; t < 22; t++) s.sync([run(t)], 1 / 60);
      for (let t = 0; t < 20; t++) s.sync([], 1 / 60);
      expect(s.made.own.has(aid)).toBe(true);
    }
  });
});
