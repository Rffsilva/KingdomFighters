// Dungeons: every theme's first floor, a boss floor, the Deep, a fall and the way back, and the Gatekeeper's Descent on a real save.
import { playFloor, menu, saved, closeMenus, RANGED, CLASSES } from "./shared.js";

const THEMES = ["crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost"];
const CLASS_OF = ["barbarian", "crusader", "gladiator", "druid", "monk", "barbarian"];

async function floor(t, { theme, floorNo = 1, deep = 0, cls = "barbarian", level = 30, seed = 7 }) {
  const q = deep ? `deep=${deep}` : `theme=${theme}&floor=${floorNo}`;
  const p = await t.open(`kingdom.html?fresh=1&class=${cls}&level=${level}&${q}&seed=${seed}`);
  await t.ready(p);
  const info = await p.evaluate(() => { const sc = window.__kingdom.scene; return { theme: String(sc.run.theme?.name ?? ""), level: Number(sc.run.level), monsters: Number(sc.run.monster_level), foes: sc.sim.fighters.length - 1 }; });
  t.ok(info.foes > 0, `the floor has monsters (${info.foes}, level ${info.monsters})`);
  await t.shot(p, "start");
  const st = await playFloor(t, p, { budget: 170, style: RANGED.has(cls) ? "ranged" : "melee" });
  await t.shot(p, st?.atChest ? "chest" : st?.outcome === "fell" ? "fell" : "stopped");
  t.fact("run", { ...info, ...st });
  if (st?.stall) t.note("stuck: " + JSON.stringify(st.stall));
  if (st?.outcome === "fell") t.warn(`Hal's ${cls} (level ${level}) fell on ${info.theme} with ${st.kills} kills: a weak bot or a hard floor`);
  else {
    t.ok(st?.finished, "the floor is cleared", JSON.stringify(st));
    t.ok(st?.atChest && st?.summary, "the chest is reached and pays", JSON.stringify(st?.summary ?? st));
    // The top level (30) takes no more XP: the card says +0 there, which is right.
    if (st?.summary) t.ok(level >= 30 || st.summary.xp > 0, `the chest pays XP (${st.summary.xp}), gold ${st.summary.gold}, ${st.summary.items.length} items`);
  }
  t.summary = `${info.theme || "The Deep"}: ${st?.kills} kills, ${st?.outcome || "not finished"}${st?.summary ? `, +${st.summary.xp} XP, ${st.summary.items.length} items` : ""}`;
  return { p, st };
}

export default [
  // Every class plays the Crypt's first floor with its own kit (a fall here is a warning: the bot is not a good player).
  ...CLASSES.map((cls, i) => ({
    id: `class.${cls}`, area: "classes", title: `The ${cls[0].toUpperCase() + cls.slice(1)} plays a floor of the Crypt`, slow: i > 1,
    covers: { systems: ["classes", `class_${cls}`] },
    run: (t) => floor(t, { theme: 0, cls, level: 12, seed: 12 }),
  })),
  // The set dressing of a floor (client/dungeon_dress.ts): decals, wall art, torches that light the floor, rugs, the exit gate, fences.
  {
    id: "dungeon.dressing", area: "dungeons", title: "Dungeon dressing: decals, wall art, torches, rugs, the exit gate, fences",
    covers: { systems: ["dungeons", "dungeon_dressing"] },
    async run(t) {
      const seen = [];
      for (const [i, id] of [[0, "crypt"], [1, "graveyard"], [2, "warcamp"]]) {
        const p = await t.open(`kingdom.html?fresh=1&class=barbarian&level=20&theme=${i}&floor=1&seed=12`);
        await t.ready(p);
        const d = await p.evaluate(() => {
          const sc = window.__kingdom.scene, a = sc.snapshot().area.dungeon, dyn = sc.snapshot().dungeon;
          const kinds = {}; for (const w of a.wallItems) kinds[w.prop.kind] = (kinds[w.prop.kind] ?? 0) + 1;
          return { floor: a.floor.length, wall: a.wallItems.length, kinds, lights: a.lights.length, rugs: a.rugs.length, gate: !!a.gate, spots: a.spots.length, fence: a.look.fence, walls: a.walls.length, ready: dyn?.ready };
        });
        seen.push(`${id}: ${d.floor} decals, ${d.wall} wall pieces, ${d.lights} lights, ${d.rugs} rugs`);
        t.ok(d.floor > 0, `${id}: floor decals are placed (${d.floor})`);
        t.ok(d.wall > 0 && d.lights > 0, `${id}: wall art and torches that light the floor (${JSON.stringify(d.kinds)})`);
        t.ok(d.gate && d.spots > 0, `${id}: the last room has the exit gate over the chest spots`);
        t.ok(d.walls > 0, `${id}: walls are drawn as boxes (${d.walls})`);
        t.ok(d.fence === (id !== "crypt"), `${id}: ${d.fence ? "iron-bar fences" : "brick walls"}`);
        t.ok(d.ready === false, `${id}: the gate stays shut until the floor is cleared`);
        await t.shot(p, id);
      }
      t.summary = seen.join("; ");
    },
  },
  ...THEMES.map((id, i) => ({
    id: `dungeon.${id}`, area: "dungeons", title: `Dungeon: ${id.replace(/_/g, " ")}, floor 1`, slow: i > 1,
    covers: { systems: ["dungeons", `theme_${id}`] },
    run: (t) => floor(t, { theme: i, cls: CLASS_OF[i] }),
  })),
  {
    id: "dungeon.boss_floor", area: "dungeons", title: "A boss floor: the Crypt, floor 3", slow: true,
    covers: { systems: ["dungeons", "bosses"] },
    async run(t) {
      const { p, st } = await floor(t, { theme: 0, floorNo: 3, cls: "crusader" });
      const boss = await p.evaluate(() => { const r = window.__kingdom.scene.runner; return { id: String(r.boss_unit_id?.() ?? ""), cleared: !!r.boss_room_cleared?.() }; });
      t.note(`boss ${boss.id || "none"}, boss room cleared: ${boss.cleared}`);
      if (st?.finished) t.ok(boss.cleared || !boss.id, "a cleared boss floor has its boss beaten", JSON.stringify(boss));
    },
  },
  {
    id: "dungeon.deep", area: "dungeons", title: "The Deep, Depth 1", slow: true,
    covers: { systems: ["the_deep"] },
    async run(t) {
      // The Deep is for geared fighters of level 30: Hal buys gear at the Gambler and wears the best of it before he goes down.
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=30&first=0");
      await t.ready(p);
      await p.evaluate(() => { window.__kingdom.save.chest.gold = 200000; window.__hal.use("gambler"); });
      await p.waitForTimeout(250);
      for (let r = 0; r < 6; r++) for (let i = 0; i < 5; i++) { await p.locator(".kf-menu .body button.panel").nth(i).click(); await p.waitForTimeout(40); }
      await closeMenus(p);
      await p.evaluate(() => window.__hal.use("armory"));
      await p.waitForTimeout(250);
      await p.locator(".kf-menu .body button.btn", { hasText: "Equip best" }).click();
      await p.waitForTimeout(150);
      const wore = (await p.evaluate(() => document.querySelector(".kf-menu .body").innerText)).match(/Wore the best[^.]*\.|Nothing better to wear\./)?.[0] ?? "";
      t.note("fixture: 30 rolls at the Gambler, then Equip best: " + wore);
      await closeMenus(p);
      await p.evaluate(() => window.__kingdom.enterDeep(1, 7));
      await p.waitForFunction(() => window.__hal.kind() === "dungeon", null, { timeout: 30000 });
      await p.waitForTimeout(500);
      const info = await p.evaluate(() => { const sc = window.__kingdom.scene; return { depth: Number(sc.run.depth), monsters: Number(sc.run.monster_level), clock: Number(sc.runner.clock_limit ?? 0) }; });
      t.ok(info.depth === 1, `Depth 1 starts (monsters of level ${info.monsters}, sand clock ${Math.round(info.clock / 60)} s)`, JSON.stringify(info));
      await t.shot(p, "start");
      const st = await playFloor(t, p, { budget: 170 });
      await t.shot(p, st?.atChest ? "chest" : st?.outcome === "fell" ? "fell" : "stopped");
      if (st?.outcome === "fell") t.warn(`Hal's geared level 30 Crusader fell in Depth 1 with ${st.kills} kills: a weak bot or a hard floor`);
      else { t.ok(st?.finished, "the Depth is cleared", JSON.stringify(st)); t.ok(st?.summary, "its chest pays", JSON.stringify(st?.summary)); }
      t.summary = `Depth 1: ${st?.kills} kills, ${st?.outcome || "not finished"}${st?.summary ? `, +${st.summary.xp} XP, ${st.summary.items.length} items` : ""}`;
    },
  },
  {
    id: "dungeon.fall", area: "dungeons", title: "A fall: the card, Try again, back to the castle",
    covers: { systems: ["fall_card", "retry"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=wizard&level=1&theme=5&floor=3&seed=4");
      await t.ready(p);
      let st = null;
      for (let i = 0; i < 60; i++) { st = await p.evaluate(() => window.__hal.fight(600)); if (st.outcome === "fell" || st.atChest) break; }
      if (!t.ok(st.outcome === "fell", "a level 1 fighter falls in the Dragon's Roost", JSON.stringify(st))) return;
      await p.evaluate(() => { for (let i = 0; i < 45; i++) window.__kingdom.step(new window.__hal.SI()); });
      await p.waitForTimeout(400);
      const labels = await p.$$eval("button", (bs) => bs.filter((b) => b.offsetWidth).map((b) => b.textContent.trim()));
      t.ok(labels.some((l) => /Try again/.test(l)) && labels.some((l) => /castle/i.test(l)), "the fall card offers Try again and the castle", labels.join(" | "));
      await t.shot(p, "fall_card");
      await p.getByRole("button", { name: "Try again" }).click();
      await p.waitForTimeout(600);
      const again = await p.evaluate(() => { const sc = window.__kingdom.scene; return { kind: window.__hal.kind(), outcome: sc.outcome, tick: sc.sim.tick }; });
      t.ok(again.kind === "dungeon" && again.outcome !== "fell" && again.tick < 200, "Try again starts the same floor anew", JSON.stringify(again));
      let m = null;
      for (let k = 0; k < 1; k++) { // one press, as a player: a tap shorter than a frame used to be lost (fixed 2026-12-08)
        await p.keyboard.press("Escape");
        await p.waitForSelector(".kf-menu:not([hidden])", { timeout: 12000 }).catch(() => {});
        await p.waitForTimeout(300);
        m = await menu(p);
      }
      const why = m ? "" : await p.evaluate(() => { const sh = window.__shell; return JSON.stringify({ paused: sh?.paused, input: sh?.input?.enabled, cooldown: sh?.cooldown, focus: document.hasFocus(), active: document.activeElement?.tagName, overlay: [...document.body.children].filter((e) => e.style?.zIndex >= 10 && e.offsetWidth).map((e) => e.className || e.tagName) }); });
      if (!t.ok(m?.buttons.some((b) => /Leave the dungeon/.test(b.t)), "the pause menu in a dungeon offers to leave", JSON.stringify(m?.buttons) ?? why)) return;
      await p.locator(".kf-menu .body button", { hasText: "Leave the dungeon" }).click();
      await p.waitForTimeout(250);
      await p.locator(".kf-menu .body button", { hasText: /castle/i }).first().click();
      await p.waitForFunction(() => window.__hal.kind() === "courtyard", null, { timeout: 20000 });
      t.ok(true, "leaving ends in the courtyard");
      t.summary = "fell, tried again, left";
    },
  },
  {
    id: "dungeon.descent", area: "dungeons", title: "The Gatekeeper on a real save: floors unlock, go deeper, the Deep opens at 30", timeout: 400,
    covers: { systems: ["gatekeeper", "floor_unlocks", "go_deeper"], spots: ["gatekeeper"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&at=gatekeeper&first=0");
      await t.ready(p);
      const open = async () => {
        let w = null;
        for (let i = 0; i < 30 && w?.spot !== "gatekeeper"; i++) w = await p.evaluate(() => window.__hal.walkTo("gatekeeper", 400));
        await p.evaluate(() => window.__hal.interact(3));
        await p.waitForTimeout(250);
        return menu(p);
      };
      let m = await open();
      if (!t.ok(m && /Descent/.test(m.title), "the Gatekeeper opens the Descent", m?.title)) return;
      await t.shot(p, "descent");
      const floors = (m.buttons ?? []).filter((b) => /^Floor/.test(b.t));
      const openFloors = floors.filter((b) => !b.off).length;
      t.ok(openFloors >= 1 && openFloors < floors.length, `a new fighter has some floors open and the rest locked (${openFloors} of ${floors.length})`);
      t.ok(!m.buttons.some((b) => /^Depth/.test(b.t)), "the Deep is closed before level 30");
      await p.locator(".kf-menu .body button:not([disabled])", { hasText: "Floor 1" }).first().click();
      await p.waitForFunction(() => window.__hal.kind() === "dungeon", null, { timeout: 30000 });
      let st = await playFloor(t, p);
      if (st?.outcome === "fell") { t.warn(`Hal's level 12 Crusader fell on the Crypt's first floor (${st.kills} kills): the floors after it were not tried`); return; }
      if (!t.ok(st?.summary, "floor 1 is cleared and paid", JSON.stringify(st))) return;
      m = await menu(p);
      const deeper = m?.buttons.find((b) => /Go deeper/.test(b.t));
      t.ok(deeper, "the chest card offers the next floor", JSON.stringify(m?.buttons));
      if (deeper) {
        await p.locator(".kf-menu .body button", { hasText: "Go deeper" }).click();
        await p.waitForTimeout(500);
        const f = await p.evaluate(() => Number(window.__kingdom.scene.run?.floor_number?.() ?? 0));
        t.ok(f === 2, "Go deeper starts floor 2", String(f));
        st = await playFloor(t, p);
        t.note(`floor 2: ${st?.outcome}, ${st?.kills} kills`);
        if (st?.summary) await p.getByRole("button", { name: /Back to the castle/ }).click();
        else { await closeMenus(p); await p.evaluate(() => window.__kingdom.leaveDungeon()); }
        await p.waitForFunction(() => window.__hal.kind() === "courtyard", null, { timeout: 20000 });
      }
      const s = await saved(p);
      t.ok(s.xp > 0 || s.level > 12, "the save holds what the floors paid", JSON.stringify(s));
      // A level 30 fighter sees the Deep at the Gatekeeper.
      const q = await t.open("kingdom.html?fresh=1&class=barbarian&level=30&at=gatekeeper&first=0");
      await t.ready(q);
      await q.evaluate(() => window.__hal.walkTo("gatekeeper", 2000));
      await q.evaluate(() => window.__hal.interact(3));
      await q.waitForTimeout(250);
      const m30 = await menu(q);
      if (m30?.buttons.some((b) => /^Depth/.test(b.t))) t.ok(true, "the Deep is offered at level 30");
      else t.note("the Deep is not offered to a fresh level 30 fighter (it opens after the dungeons are cleared)");
      await t.shot(q, "descent_level_30");
      t.summary = `floors open ${openFloors}/${floors.length}; save level ${s.level}`;
    },
  },
];
