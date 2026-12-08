// The quest log's rules (docs/design/quests.md, redone 2026-12-08): the story in order, the lists all open, pay, the tracker, dues.
import { describe, expect, it } from "vitest";
import { haveData, setup } from "../game/setup";
import * as Q from "../../src/modes/quests";
import { LISTS, STORY } from "../../src/modes/quest_data";
import { isSpotParked, PARKED } from "../../src/modes/parked";
import { newSheet } from "../../src/client/local_save";
import { AccountChest } from "../../src/sim/account_chest";

describe("quest data", () => {
  const all = [...STORY.quests, ...LISTS.flatMap((l) => l.quests)];
  it("has about twenty story quests, unique ids, and none of the old chain's", () => {
    expect(STORY.quests.length).toBeGreaterThanOrEqual(18);
    expect(STORY.quests.length).toBeLessThanOrEqual(24);
    expect(new Set(all.map((q) => q.id)).size).toBe(all.length);
    for (const q of all) expect(q.id).toMatch(/^[a-z]_/);
  });
  it("sends nobody to a parked stop, and only the Kingdom and Friends lists pay Renown outside the story", () => {
    for (const q of all) expect(isSpotParked(q.spot, PARKED), q.id).toBe(false);
    for (const l of LISTS) for (const q of l.quests) expect(!!q.renown, q.id).toBe(l.id === "kingdom" || l.id === "friends");
    for (const q of all) { expect(q.gold).toBeGreaterThan(0); expect(q.target).toBeGreaterThan(0); expect(q.text.length).toBeGreaterThan(0); }
  });
  it("only the Friends list needs another player", () => {
    const social = all.filter((q) => ["party_floors", "party_work"].includes(q.key ?? ""));
    expect(social.length).toBeGreaterThan(0);
    for (const q of social) expect(Q.listOf(q).id).toBe("friends");
  });
});

(haveData ? describe : describe.skip)("quest rules", () => {
  setup();
  const fresh = () => { const sheet = newSheet("barbarian"), chest = new AccountChest(); return { sheet, chest, kingdom: chest.realm } as Q.QuestEnv; };

  it("a new fighter has the first story quest in hand and nothing done", () => {
    const e = fresh();
    expect(Q.refresh(e)).toEqual([]);
    expect(Q.current(e.sheet)?.id).toBe("s_crypt_1");
    expect(Q.trackerLines(e)[0]).toBe(`Story 1 / ${STORY.quests.length}: The first floor`);
  });

  it("the story finishes in order and pays once; work done early counts when its turn comes", () => {
    const e = fresh(), gold0 = Number(e.chest.gold);
    e.sheet.note_quest("visit_armory"); // before its turn: waits
    expect(Q.refresh(e)).toEqual([]);
    e.sheet.record_clear("crypt", 1);
    expect(Q.refresh(e).map((q) => q.id)).toEqual(["s_crypt_1", "s_armory"]);
    expect(Number(e.chest.gold)).toBe(gold0 + 150);
    expect(Q.refresh(e)).toEqual([]);
    expect(Q.current(e.sheet)?.id).toBe("s_level_2");
    expect(Q.isOpen(e.sheet, Q.find("s_trainer")!)).toBe(false);
  });

  it("list quests count from the start, in any order, and Kingdom ones owe Renown that the dues pay", () => {
    const e = fresh();
    e.sheet.note_quest("work_strokes", 100);
    const done = Q.refresh(e).map((q) => q.id);
    expect(done).toEqual(["k_work_100"]); // the story's own work step waits for its turn
    expect(Number(e.sheet.renown_owed)).toBe(1000);
    const renown0 = Number(e.chest.realm.renown);
    expect(Q.payDues(e.sheet, e.chest, 1000)).toEqual({ renown: 1000, levels: 0 });
    expect(Number(e.chest.realm.renown)).toBe(renown0 + 1000);
    expect(Number(e.sheet.renown_owed)).toBe(0);
    expect(Q.payDues(e.sheet, e.chest, 1000).renown).toBe(0);
    e.sheet.note_quest("survivors_best_seconds", 310);
    e.sheet.note_quest("party_floors");
    expect(Q.refresh(e).map((q) => q.id).sort()).toEqual(["f_floor", "v_5"]);
  });

  it("reads the Kingdom: its level, the tree, a building", () => {
    const e = fresh();
    expect(Q.value(Q.find("k_level_2")!, e)).toBe(1);
    e.kingdom.add_renown(27000, { report_cap: 200000, max_level: 30, renown_to_next: (l: number) => 27000 * l });
    expect(Q.value(Q.find("k_level_2")!, e)).toBe(2);
    expect(Q.met(Q.find("k_level_2")!, e)).toBe(true);
    expect(Q.value(Q.find("k_tree")!, e)).toBe(0);
    expect(Q.value(Q.find("k_keep_2")!, e)).toBe(Number(e.kingdom.building_level("keep")));
  });

  it("tracks a picked quest, falls back to the story, and can be switched off", () => {
    const e = fresh(), pick = Q.find("v_5")!;
    expect(Q.active(e.sheet)?.id).toBe("s_crypt_1");
    expect(Q.track(e.sheet, Q.find("s_trainer")!)).toBe(false); // later in the story
    expect(Q.track(e.sheet, pick)).toBe(true);
    expect(Q.trackerLines(e)[0]).toBe("Survive (0 / 3): Five minutes");
    expect(Q.trackerLines(e)[1]).toContain("0:00 / 5:00");
    e.sheet.note_quest("survivors_best_seconds", 300);
    Q.refresh(e);
    expect(Q.active(e.sheet)?.id).toBe("s_crypt_1");
    Q.untrack(e.sheet);
    expect(Q.active(e.sheet)).toBeNull();
    expect(Q.trackerLines(e)[0]).toBe("No quest tracked");
  });

  it("an old save's finished chain does not finish the new set, and survives a save round trip", () => {
    const e = fresh();
    e.sheet.quests_done.push("crypt_1", "level_2", "tour");
    e.sheet.quest_active = "plus_1";
    expect(Q.active(e.sheet)?.id).toBe("s_crypt_1");
    e.sheet.record_clear("crypt", 1);
    Q.refresh(e);
    const back = (e.sheet.constructor as any).from_dict(e.sheet.to_dict());
    expect(Q.isDone(back, Q.find("s_crypt_1")!)).toBe(true);
    expect(Q.current(back)?.id).toBe("s_armory");
  });
});
