// The Timeline Manager's page data: lands in level order, a boss that fell can be turned back, the great clock turns back a land.
import { describe, expect, it } from "vitest";
import { haveData, setup } from "../game/setup";
import { WorldRun } from "../../src/game/world_run";
import { timelineData } from "../../src/modes/timeline_page";
import { newSheet } from "../../src/client/local_save";

(haveData ? describe : describe.skip)("timeline page", () => {
  setup();
  it("lists the lands and turns back a yard and a land", () => {
    const sheet = newSheet("wizard");
    let saves = 0;
    const d = timelineData(sheet, () => { saves++; });
    const lands = d.lands;
    expect(lands.length).toBeGreaterThanOrEqual(6);
    for (let i = 1; i < lands.length; i++) expect(lands[i].levels[0]).toBeGreaterThanOrEqual(lands[i - 1].levels[0]);
    const land = lands[0];
    expect(land.yards.length).toBe(4);
    expect(land.yards.every((y) => !y.beaten && y.name.length > 0)).toBe(true);
    expect(land.canRewind).toBe(false);
    expect(d.rewind(land.id, land.yards[0].id)).toBe(false);
    expect(saves).toBe(0);
    for (const y of land.yards) sheet.quest_flags.$set(WorldRun.boss_flag(y.id), 1);
    expect(d.lands[0].yards.every((y) => y.beaten)).toBe(true);
    expect(d.rewind(land.id, land.yards[0].id)).toBe(true);
    expect(d.lands[0].yards.map((y) => y.beaten)).toEqual([false, true, true, true]);
    expect(saves).toBe(1);
    expect(d.rewindLand(land.id)).toBe(3);
    expect(d.lands[0].canRewind).toBe(false);
    expect(d.rewindLand(land.id)).toBe(0);
    expect(saves).toBe(2);
    expect(d.rewind("nowhere", "nobody")).toBe(false);
  });
});
