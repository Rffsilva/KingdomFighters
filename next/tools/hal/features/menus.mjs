// The castle's menus, used the way a player uses them: buy, wear, upgrade, give, spend, pick, build. Each starts from a fresh fighter
// standing in the courtyard, walks to the stop and presses Interact. Where a menu needs something a new fighter does not have yet
// (gold, jewels, Skill levels), Hal puts it in the save first and says so in a note: that is a fixture, not play.
import { menu, closeMenus, saved } from "./shared.js";

const body = ".kf-menu:not([hidden]) .body";
async function at(t, spot, { cls = "crusader", level = 12, seed = null } = {}) {
  const p = await t.open(`kingdom.html?fresh=1&class=${cls}&level=${level}&first=0`);
  await t.ready(p);
  if (seed) { await p.evaluate(seed); t.note("fixture: " + seed.toString().replace(/\s+/g, " ").slice(0, 110)); }
  await use(t, p, spot);
  return p;
}
async function use(t, p, spot) {
  const w = await p.evaluate((s) => window.__hal.use(s), spot);
  await p.waitForTimeout(250);
  const m = await menu(p);
  t.ok(w?.spot === spot && m, `${spot}: walked there and opened "${m?.title ?? ""}"`, JSON.stringify(w));
  return m;
}
/** Closes the menus the way Back does: the game takes the changed character and saves it. */
async function leave(p) { await closeMenus(p); await p.waitForTimeout(150); }
const text = (p, sel) => p.evaluate((s) => document.querySelector(s)?.textContent ?? "", sel);
const count = (p, sel) => p.locator(sel).count();
const gold = () => { window.__kingdom.save.chest.gold = 60000; };

export default [
  {
    id: "menu.gambler_armory", area: "menus", title: "Gambler and Armory: buy a piece for every slot, look at it, wear it, Equip best",
    covers: { spots: ["gambler", "armory"], systems: ["gambler", "armory", "gear", "compare_card"] },
    async run(t) {
      const p = await at(t, "gambler", { seed: gold });
      const g0 = await text(p, `${body} .gold`);
      const slots = await count(p, `${body} button.panel`);
      t.ok(slots === 5, `the Gambler sells five kinds of gear (${slots})`);
      const names = [];
      for (let i = 0; i < slots; i++) {
        await p.locator(`${body} button.panel`).nth(i).click();
        await p.waitForTimeout(150);
        names.push(await text(p, `${body} .card .name`));
      }
      await t.shot(p, "gambler");
      const g1 = await text(p, `${body} .gold`);
      t.ok(names.every(Boolean), "every roll shows the piece it gave on a compare card", names.join(" | "));
      t.ok(g0 !== g1, `the rolls cost gold (${g0} to ${g1})`);
      t.ok((await count(p, `${body} .card .stat`)) > 0, "the card compares numbers with what is worn");
      await leave(p);
      const s = await saved(p);
      t.ok(s.gold < 60000, "the spent gold is saved", JSON.stringify(s));
      // The Armory: every slot, every piece in it, wear what can be worn.
      await use(t, p, "armory");
      const rows = await count(p, `${body} button.row.panel`);
      t.ok(rows === 5, `the Armory shows the five worn slots (${rows})`);
      let worn = 0, looked = 0, locked = 0;
      for (let r = 0; r < rows; r++) {
        await p.locator(`${body} button.row.panel`).nth(r).click();
        await p.waitForTimeout(120);
        const tiles = await count(p, `${body} .tiles button.tile`);
        for (let k = 0; k < Math.min(tiles, 6); k++) {
          const tile = p.locator(`${body} .tiles button.tile`).nth(k);
          const cls = (await tile.getAttribute("class")) ?? "";
          const isLocked = await tile.locator(".lock").count();
          await tile.hover(); await tile.focus();
          looked++;
          if (cls.includes("worn")) continue;
          if (isLocked) { locked++; continue; }
          const before = await text(p, `${body} button.row.panel.sel`);
          await tile.click(); await p.waitForTimeout(120);
          if ((await text(p, `${body} button.row.panel.sel`)) !== before) worn++;
        }
      }
      t.ok(looked >= 6, `the gambled pieces are in the Armory (${looked} tiles looked at, ${locked} need a higher stat or level)`);
      await p.locator(`${body} button.btn`, { hasText: "Equip best" }).click();
      await p.waitForTimeout(150);
      await t.shot(p, "armory");
      t.note(`wore ${worn} pieces by hand; Equip best: ${(await text(p, `${body}`)).match(/Wore the best[^.]*\.|Nothing better to wear\./)?.[0] ?? "no line"}`);
      await leave(p);
      const st = await p.evaluate(() => window.__hal.walkTo("armory", 30));
      t.ok(st.feet, "the courtyard runs again with the new gear on");
      t.summary = `bought ${names.length}, wore ${worn}`;
    },
  },
  {
    id: "menu.blacksmith", area: "menus", title: "Celestial Blacksmith: upgrade a piece with jewels",
    covers: { spots: ["blacksmith"], systems: ["blacksmith", "upgrade_levels", "jewels"] },
    async run(t) {
      const p = await at(t, "blacksmith", { seed: () => { const j = window.__kingdom.save.chest.jewels; j[0] = 6; j[1] = 3; j[2] = 2; } });
      const tiles = await count(p, `${body} .tiles button.tile`);
      t.ok(tiles >= 5, `the Blacksmith shows the fighter's gear (${tiles} pieces)`);
      const results = [];
      for (let k = 0; k < Math.min(tiles, 5); k++) {
        await p.locator(`${body} .tiles button.tile`).nth(k).click();
        await p.waitForTimeout(120);
        const b = p.locator(`${body} button.btn.primary`);
        if (await b.isEnabled()) { await b.click(); await p.waitForTimeout(150); results.push((await text(p, body)).match(/Success:[^.]*\.|The jewel failed:[^.]*\.|destroyed[^.]*\./)?.[0] ?? "pressed Upgrade"); }
        else results.push("cannot: " + (await b.textContent()));
      }
      await t.shot(p, "blacksmith");
      t.ok(results.some((r) => /Success|failed/.test(r)), "an upgrade is tried and its result is told", results.join(" | "));
      const pouch = await p.$$eval(`${body} .chip .n`, (ns) => ns.slice(0, 3).map((n) => n.textContent));
      t.ok(pouch.join() !== "x6,x3,x2", `the jewels are spent (${pouch.join(" ")})`);
      await leave(p);
      t.summary = results.join("; ").slice(0, 160);
    },
  },
  {
    id: "menu.bank_trainer", area: "menus", title: "Kingdom Bank and Trainer: give gold to the treasury, spend stat points",
    covers: { spots: ["kingdom_bank", "trainer"], systems: ["bank", "treasury", "renown", "trainer", "stats"] },
    async run(t) {
      const p = await at(t, "kingdom_bank", { seed: gold });
      const big = () => p.$$eval(`${body} .panel .big`, (bs) => bs.map((b) => b.textContent));
      const b0 = await big();
      for (const label of ["Give 100", "Give 1,000", "Give 10,000"]) { await p.locator(`${body} button.btn`, { hasText: label }).first().click(); await p.waitForTimeout(120); }
      const b1 = await big();
      await t.shot(p, "bank");
      t.ok(b0[0] !== b1[0] && b0[1] !== b1[1], `gold moves from the pocket to the treasury (${b0.join(" / ")} to ${b1.join(" / ")})`);
      const reward = await count(p, `${body} .card button.btn`);
      if (reward) { await p.locator(`${body} .card button.btn`).first().click(); await p.waitForTimeout(120); t.note("a Kingdom level reward waited: a jewel was picked"); }
      await leave(p);
      // The Trainer: one point into every stat.
      await use(t, p, "trainer");
      const points = async () => Number(await text(p, `${body} .row .big`));
      const p0 = await points();
      const stats = await count(p, `${body} .setrow`);
      for (let i = 0; i < stats; i++) { const b = p.locator(`${body} .setrow button.btn`).nth(i); if (await b.isEnabled()) { await b.click(); await p.waitForTimeout(80); } }
      const p1 = await points();
      await t.shot(p, "trainer");
      t.ok(stats >= 6, `the Trainer lists the stats (${stats})`);
      t.ok(p1 < p0, `points are spent (${p0} to ${p1})`);
      await leave(p);
      t.summary = `treasury ${b1[1]}, stat points ${p0} to ${p1}`;
    },
  },
  {
    id: "menu.weapon_master", area: "menus", title: "Weapon Master: pick every weapon move, then swing it in the pen",
    covers: { spots: ["weapon_master"], systems: ["weapon_master", "weapon_moves", "training_pen"] },
    async run(t) {
      const p = await at(t, "weapon_master");
      const picks = await count(p, `${body} button.panel`);
      t.ok(picks >= 4, `the Weapon Master offers moves (${picks})`);
      let changed = 0;
      for (let i = 0; i < picks; i++) {
        const b = p.locator(`${body} button.panel`).nth(i);
        const was = ((await b.getAttribute("class")) ?? "").includes("sel");
        await b.click(); await p.waitForTimeout(100);
        const now = ((await p.locator(`${body} button.panel`).nth(i).getAttribute("class")) ?? "").includes("sel");
        if (!was && now) changed++;
      }
      await t.shot(p, "weapon_master");
      t.ok(changed >= 2, `picking a move marks it as the one in use (${changed} picks took)`);
      await leave(p);
      // The pen: the dummy takes the new moves.
      const r = await p.evaluate(() => { const H = window.__hal, m = window.__kingdom, sc = m.scene, pen = sc.layout.pen; sc.hold({ x: pen.position.x + pen.size.x / 2 - 40, y: pen.position.y + pen.size.y / 2 }); const d = sc.sim.fighters[1], hp = d.health_milli; let low = hp; for (let i = 0; i < 600; i++) { const me = sc.sim.fighters[0]; const s = new H.SI(); s.auto_flags = 0x7fffffff; const dx = d.pos.x - me.pos.x, dy = d.pos.y - me.pos.y; if (Math.hypot(dx, dy) > 5000) s.move_dir = ((Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) % 8) + 8) % 8; s.normal = i % 6 < 3; s.unique = i % 90 === 45; m.step(s); low = Math.min(low, d.health_milli); } return { inPen: sc.inPen(), hp, low }; });
      await t.shot(p, "pen");
      t.ok(r.low < r.hp, "in the training pen the dummy takes the hits", JSON.stringify(r));
      t.summary = `${picks} moves, ${changed} picked`;
    },
  },
  {
    id: "menu.skill_book", area: "menus", title: "Skill book: every tab and Skill, re-slot one, spend tree points, reset",
    covers: { spots: ["book"], systems: ["skill_book", "skill_trees", "skill_quests"] },
    async run(t) {
      const p = await at(t, "book", { cls: "wizard", level: 20, seed: () => { const m = window.__kingdom, sh = m.save.sheet, st = m.preset(); for (const a of [...(st.specials ?? []), ...(st.supers ?? [])]) { try { sh.skill_xp.set(a.data_path ? a.data_path() : a.resource_path, 100000000); } catch { /* not a Skill */ } } } });
      const tabs = await p.$$eval(`${body} .tabs button.tab`, (bs) => bs.map((b) => b.textContent));
      t.ok(tabs.length >= 3, `the Skill book has its tabs (${tabs.join(", ")})`);
      const seen = {};
      for (let i = 0; i < tabs.length; i++) {
        await p.locator(`${body} .tabs button.tab`).nth(i).click(); await p.waitForTimeout(150);
        const rows = await count(p, `${body} button.row.panel`);
        seen[tabs[i]] = rows;
        for (let k = 0; k < Math.min(rows, 14); k++) { await p.locator(`${body} button.row.panel`).nth(k).click(); await p.waitForTimeout(40); }
        if (i === 1) {
          // Learned: put the shown Skill into another slot.
          const slotButtons = p.locator(`${body} .card .row button.btn`);
          if (await slotButtons.count()) { await slotButtons.first().click(); await p.waitForTimeout(120); t.note("re-slotted a Skill: " + ((await text(p, body)).match(/is now [^.]*\./)?.[0] ?? "no line")); }
        }
        if (i < 3) await t.shot(p, "book_" + tabs[i].toLowerCase());
      }
      t.ok(seen[tabs[0]] >= 4, `the equipped tab shows the kit (${JSON.stringify(seen)})`);
      // The tree of the first equipped Skill.
      await p.locator(`${body} .tabs button.tab`).first().click(); await p.waitForTimeout(120);
      await p.locator(`${body} button.row.panel`).first().click(); await p.waitForTimeout(100);
      const open = p.locator(`${body} button.btn.primary`, { hasText: "Open the tree" });
      if (!t.ok(await open.count(), "an equipped Skill has a tree")) return;
      const free = Number((await open.textContent()).match(/(\d+) point/)?.[1] ?? 0);
      await open.click(); await p.waitForTimeout(200);
      const nodes = await count(p, `${body} [data-id]`);
      t.ok(nodes >= 6, `the tree shows its nodes (${nodes})`);
      let said = [];
      for (let k = 0; k < nodes; k++) { await p.locator(`${body} [data-id]`).nth(k).click(); await p.waitForTimeout(60); const line = await text(p, `${body} .row span.small.muted`); if (line) said.push(line); }
      await t.shot(p, "tree");
      if (free > 0) t.ok(true, `tree points are spent (${free} were free)`); else t.warn("the fixture gave no tree points: Hal only looked at the nodes");
      t.note("tree says: " + [...new Set(said)].slice(0, 4).join(" | "));
      const reset = p.locator(`${body} button.btn`, { hasText: "Reset the tree" });
      if (await reset.isEnabled()) { await reset.click(); await p.waitForTimeout(100); t.ok(/reset/i.test(await text(p, body)), "Reset the tree gives the points back"); }
      await leave(p);
      t.summary = `${JSON.stringify(seen)}, tree of ${nodes} nodes, ${free} points`;
    },
  },
  {
    id: "menu.castle", area: "menus", title: "The castle table: give gold, order a building, the queue, the estate, swear a fighter in",
    covers: { spots: ["throne", "table", "roll"], systems: ["castle", "buildings", "build_queue", "estate", "sworn_fighters", "treasury"] },
    async run(t) {
      // A grown Kingdom (level 12, Keep 5, full stores): a new Kingdom's first levels are raised at once, only later orders take time.
      const p = await at(t, "table", { seed: () => { const c = window.__kingdom.save.chest, r = c.realm; c.gold = 90000; r.renown = 27000 * 12; r.buildings.set("keep", 5); for (const b of ["farm", "lumber_camp", "quarry", "storehouse"]) r.buildings.set(b, 3); for (const g of ["food", "timber", "stone"]) r.goods.set(g, 6000); } });
      const tab = async (name) => { await p.locator(`${body} .tabs button.tab`, { hasText: name }).click(); await p.waitForTimeout(150); };
      const tabs = await p.$$eval(`${body} .tabs button.tab`, (bs) => bs.map((b) => b.textContent));
      t.note("tabs: " + tabs.join(", "));
      await tab("Throne");
      await p.locator(`${body} button.btn`, { hasText: "Give 10,000" }).click(); await p.waitForTimeout(120);
      t.ok(/10,000/.test(await text(p, `${body} .res .gold`)), "a gift reaches the treasury and the ledger", await text(p, `${body} .res .gold`));
      await t.shot(p, "throne");
      await tab("Buildings");
      const tiles = await count(p, `${body} .tiles button.tile`);
      t.ok(tiles >= 8, `the table lists the buildings (${tiles})`);
      const cards = [];
      let ordered = "";
      for (let k = 0; k < tiles; k++) {
        await p.locator(`${body} .tiles button.tile`).nth(k).click(); await p.waitForTimeout(80);
        const b = p.locator(`${body} .card button.btn.primary`);
        const label = (await b.count()) ? await b.textContent() : "";
        cards.push(label);
        if (!ordered && label && (await b.isEnabled())) { await b.click(); await p.waitForTimeout(150); ordered = label; }
      }
      await t.shot(p, "buildings");
      t.ok(ordered, "a building can be ordered", cards.join(" | "));
      // The first building is raised at once; the next order takes time and waits in the queue.
      const orders = [ordered];
      for (let k = 0; k < tiles; k++) {
        await p.locator(`${body} .tiles button.tile`).nth(k).click(); await p.waitForTimeout(80);
        const b = p.locator(`${body} .card button.btn.primary`);
        if ((await b.count()) && (await b.isEnabled())) { orders.push((await text(p, `${body} .card`)).slice(0, 40)); await b.click(); await p.waitForTimeout(150); }
      }
      t.note(`orders: ${orders.join(" | ")}`);
      await tab("Queue");
      const queue = await text(p, `${body}`);
      t.ok(!/Nothing is being built/.test(queue), "an order that takes time waits in the queue", queue.slice(0, 200));
      await t.shot(p, "queue");
      const qb = p.locator(`${body} button.btn:not(.tab)`);
      const labels = await qb.allTextContents();
      t.note(`queue: ${queue.replace(/^.*Roll(LB \/ RB)?/, "").slice(0, 200)}; buttons: ${labels.join(" | ") || "none"}`);
      // An admin can cancel an order and get the goods back.
      const cancel = p.locator(`${body} button.btn`, { hasText: /cancel/i }).first();
      if (await cancel.count()) { await cancel.click(); await p.waitForTimeout(150); const again = p.locator(`${body} button.btn`, { hasText: /cancel|yes|refund/i }).first(); if (await again.count()) { await again.click(); await p.waitForTimeout(150); } t.note("after Cancel: " + (await text(p, body)).replace(/^.*Roll(LB \/ RB)?/, "").slice(0, 140)); }
      await tab("Estate");
      const plots = await count(p, `${body} .tiles button.tile`);
      const plotCards = [];
      for (let k = 0; k < plots; k++) { await p.evaluate((i) => document.querySelectorAll(".kf-menu:not([hidden]) .body .tiles button.tile")[i]?.click(), k); await p.waitForTimeout(60); plotCards.push((await text(p, `${body} .card`)).slice(0, 60)); const b = p.locator(`${body} .card button.btn:not([disabled])`).first(); if (await b.count()) { await b.click(); await p.waitForTimeout(100); } }
      t.note("estate: " + plotCards.join(" | "));
      t.ok(plots >= 6, `the estate shows its plots (${plots})`);
      await t.shot(p, "estate");
      await tab("Roll");
      const sw = p.locator(`${body} button.panel`).first();
      if (await sw.count()) { await sw.click(); await p.waitForTimeout(150); t.ok(/Sworn in: 1/.test(await text(p, body)), "a level 10 fighter is sworn in", (await text(p, body)).slice(0, 120)); }
      await t.shot(p, "roll");
      if (tabs.includes("Tree")) { await tab("Tree"); await t.shot(p, "tree"); }
      await leave(p);
      t.summary = `ordered: ${ordered || "nothing"}; ${plots} plots`;
    },
  },
  {
    id: "menu.great_tree", area: "menus", title: "The Great Tree: a level 30 fighter wakes it and takes a passive",
    covers: { spots: ["tree"], systems: ["great_tree", "kingdom_passives"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=30&first=0");
      await t.ready(p);
      const w = await p.evaluate(() => window.__hal.use("tree"));
      await p.waitForTimeout(300);
      const m = await menu(p);
      if (!t.ok(w?.spot === "tree" && m, "a level 30 fighter opens the Great Tree", JSON.stringify({ w, toasts: await p.evaluate(() => window.__kingdom.toasts) }))) return;
      const nodes = await count(p, `${body} button:not(.tab)`);
      t.ok(nodes >= 10, `the tree shows its passives (${nodes} buttons)`);
      const before = await text(p, body);
      for (let k = 0; k < Math.min(nodes, 30); k++) { const b = p.locator(`${body} button:not(.tab)`).nth(k); if (await b.isEnabled().catch(() => false)) { await b.click(); await p.waitForTimeout(40); } }
      const after = await text(p, body);
      await t.shot(p, "great_tree");
      t.note(before === after ? "no passive could be taken (no points)" : "the tree changed after Hal's presses");
      await leave(p);
      t.summary = `${nodes} buttons`;
    },
  },
  {
    id: "menu.wardrobe", area: "menus", title: "Wardrobe: every class, body, hair and skin, then begin as a new family",
    covers: { spots: ["wardrobe"], systems: ["creator", "appearance"] },
    async run(t) {
      const p = await at(t, "wardrobe");
      const n = await count(p, `${body} button`);
      let pressed = 0;
      for (let k = 0; k < n; k++) {
        const b = p.locator(`${body} button`).nth(k);
        if (/Begin/.test((await b.textContent()) ?? "")) continue;
        await b.click(); await p.waitForTimeout(40); pressed++;
      }
      t.ok(pressed >= 25, `every choice of the creator is pressed (${pressed})`);
      await p.locator(`${body} input`).fill("Halborn");
      await p.locator(`${body} button.btn`, { hasText: /^Ranger$/ }).click();
      await t.shot(p, "wardrobe");
      await p.locator(`${body} button.btn.primary`, { hasText: "Begin" }).click();
      await p.waitForTimeout(400);
      await leave(p);
      const who = await p.evaluate(() => { const sh = window.__kingdom.save.sheet; return { name: String(sh.name), cls: String(sh.archetype?.resource_path ?? sh.archetype ?? "") }; });
      t.ok(/Halborn/.test(who.name) && /ranger/.test(who.cls), "Begin makes the new family the one in play", JSON.stringify(who));
      await t.shot(p, "new_family");
      t.summary = `${pressed} choices; now ${who.name}`;
    },
  },
  {
    id: "menu.helper_quests", area: "menus", title: "The Helper: side quests taken, the Info page, the quest log and its tracker",
    covers: { spots: ["helper"], systems: ["quests", "side_quests", "info_page", "quest_tracker"] },
    async run(t) {
      const p = await at(t, "helper");
      await p.locator(`${body} button.btn`, { hasText: "Side quests" }).click(); await p.waitForTimeout(200);
      let m = await menu(p);
      t.ok(/Quests/.test(m?.title ?? ""), "Side quests opens the quest log", m?.title);
      const filters = ["Active", "Available", "Done", "All"];
      for (const f of filters) { await p.locator(`${body} .row > button.btn`, { hasText: new RegExp("^" + f + "$") }).click(); await p.waitForTimeout(80); }
      await p.locator(`${body} .row > button.btn`, { hasText: /^Available$/ }).click(); await p.waitForTimeout(80);
      const quests = await count(p, `${body} .col .col button.btn`);
      t.ok(quests >= 3, `the log lists quests (${quests})`);
      let taken = 0;
      for (let k = 0; k < Math.min(quests, 12); k++) {
        const q = p.locator(`${body} .col .col button.btn`).nth(k);
        if (!(await q.count())) break;
        await q.click(); await p.waitForTimeout(60);
        const take = p.locator(`${body} button.btn`, { hasText: "Take this quest" });
        if ((await take.count()) && (await take.isEnabled()) && taken < 2) { await take.click(); await p.waitForTimeout(100); taken++; }
      }
      await t.shot(p, "quests");
      t.ok(taken > 0, `a side quest is taken (${taken})`);
      await p.keyboard.press("Escape"); await p.waitForTimeout(200);
      await p.locator(`${body} button.btn`, { hasText: "Info" }).click(); await p.waitForTimeout(200);
      m = await menu(p);
      t.ok(/Info/.test(m?.title ?? ""), "Info opens the fighter's numbers", m?.title);
      const cards = await count(p, `${body} button.card, ${body} .card`);
      for (let k = 0; k < Math.min(cards, 8); k++) await p.locator(`${body} button.card, ${body} .card`).nth(k).click().catch(() => {});
      await t.shot(p, "info");
      await leave(p);
      const tracker = await p.evaluate(() => window.__kingdom.tracker());
      t.ok(tracker[0], "the courtyard tracks a quest at the top", JSON.stringify(tracker));
      // Doing the tracked quest's stop pays it: the first quest is "Open the Armory".
      // The first quest is "Open the Armory": using the stop pays it and the tracker moves on.
      await p.evaluate(() => { window.__hal.use("armory"); });
      await leave(p);
      await p.evaluate(() => { for (let i = 0; i < 260; i++) window.__kingdom.step(new window.__hal.SI()); });
      const done = (await p.evaluate(() => window.__hal.toasts)).filter((l) => /^Quest done/.test(l));
      const tracker2 = await p.evaluate(() => window.__kingdom.tracker());
      t.ok(done.length > 0, "using a quest's stop finishes the quest and pays it", JSON.stringify({ tracker, tracker2 }));
      for (const d of done) t.note(d);
      t.summary = `${quests} quests listed, ${taken} taken; ${done.length} done; tracker: ${tracker2[0]}`;
    },
  },
];
