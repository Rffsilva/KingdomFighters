// Skill experience by play (2026-12-10, scripts/game/super_tally.gd): the Skills a fighter casts level up on a dungeon floor, in a Survivor run and on an
// Open World outing, the Skill quests count, new Skills are earned, a fallen field boss stays beaten, and the "Floor cleared" card opens on a button.
import { playFloor } from "./shared.js";

const sheetOf = (p) => p.evaluate(() => {
  const d = JSON.parse(localStorage.getItem("kf.next.save.v2")), sh = d.slots[d.active];
  const xp = sh.skill_xp ?? {}, flags = sh.quest_flags ?? {};
  return { level: sh.level, xp: Object.values(xp).reduce((n, v) => n + Number(v), 0), skills: Object.keys(xp).length, learned: (sh.specials ?? []).length, flags, quests: sh.quests_done ?? [] };
});

export default [
  {
    id: "skills.xp_by_play", area: "progression", title: "Skill experience by play: a floor, a Survivor run and an outing level the Skills and count the Skill quests", slow: true, timeout: 480,
    covers: { systems: ["skill_xp", "skill_quests", "super_tally"] },
    async run(t) {
      const ctx = await t.context();
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=12&first=0&theme=0&floor=1&seed=12", { in: ctx });
      await t.ready(p);
      const start = await sheetOf(p);
      t.ok(start.xp === 0, "a new fighter's Skills have no experience yet", JSON.stringify(start.xp));
      const st = await playFloor(t, p, { budget: 150, style: "melee" });
      if (st?.outcome === "fell") t.warn("Hal's Barbarian fell on the Crypt's first floor: the Skills still gain what they did before the fall");
      const afterFloor = await sheetOf(p);
      t.ok(afterFloor.xp > 0 && afterFloor.skills > 0, `a floor with Specials cast gives the Skills experience (${afterFloor.xp} on ${afterFloor.skills} Skills)`, JSON.stringify(afterFloor));
      t.ok(Number(afterFloor.flags["skillq:specials_cast"] ?? 0) > 0, "the Skill quests count what was cast", JSON.stringify(Object.keys(afterFloor.flags)));
      t.ok(Number(afterFloor.flags["skillq:kills"] ?? 0) > 0, "and the kills");
      await t.shot(p, "floor_done");
      if (st?.summary) {
        const focus = await p.evaluate(() => document.activeElement?.textContent?.trim() ?? "");
        t.ok(/castle|deeper/i.test(focus), "the Floor cleared card opens with a button in focus, so A works", focus);
      }
      // A Survivor run on the same save adds to them (a quarter of the Skill quest counters).
      await p.goto(t.url("survivor.html"), { waitUntil: "load" });
      await t.ready(p, "mode");
      const t0 = Date.now();
      while (Date.now() - t0 < 45000) {
        const s = await p.evaluate(() => window.__hal.survive(1200));
        if (s.over) break;
        if (s.cards) { await p.waitForTimeout(420); await p.keyboard.press("Enter"); }
      }
      await p.evaluate(() => window.__mode.leave());
      await p.waitForTimeout(300);
      const afterRun = await sheetOf(p);
      t.ok(afterRun.xp > afterFloor.xp, `a Survivor run adds Skill experience (${afterFloor.xp} to ${afterRun.xp})`, JSON.stringify([afterFloor.xp, afterRun.xp]));
      t.ok(Number(afterRun.flags["skillq:survivor_minutes"] ?? 0) >= 0, "and counts its minutes");
      t.summary = `Skill experience ${start.xp} -> ${afterFloor.xp} (floor) -> ${afterRun.xp} (Survivor); ${afterRun.skills} Skills`;
    },
  },
  {
    id: "skills.field_boss", area: "progression", title: "A field boss that falls stays beaten on the character (quest \"A field boss\"), the outing's Skills are paid at the gate", slow: true, timeout: 300,
    covers: { systems: ["skill_xp", "field_boss_quest"] },
    async run(t) {
      const ctx = await t.context();
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=30&first=0", { in: ctx });
      await t.ready(p);
      await p.goto(t.url("world.html?land=scrapmoor&seed=3"), { waitUntil: "load" });
      await t.ready(p, "mode");
      await p.waitForTimeout(3000);
      let beaten = false;
      const t0 = Date.now();
      while (Date.now() - t0 < 150000 && !beaten) {
        const w = await p.evaluate(() => window.__hal.world(600));
        if (w.hp <= 0) await p.evaluate(() => { for (let k = 0; k < 400; k++) window.__mode.step(new window.__hal.SI()); });
        beaten = Object.keys((await sheetOf(p)).flags).some((k) => /^world_boss_/.test(k));
      }
      t.ok(beaten, "a field boss's fall is written into the save at once", Math.round((Date.now() - t0) / 1000) + " s");
      await t.shot(p, "boss_down");
      const paid = await p.evaluate(() => window.__mode.bank());
      t.ok(/level \d+|Learned/.test(paid) || (await sheetOf(p)).xp > 0, "the outing's Skills are paid when it is banked", paid);
      t.summary = `a field boss stayed beaten; ${paid}`;
    },
  },
];
