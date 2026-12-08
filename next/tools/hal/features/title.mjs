// The title page, the creator, the five character slots, and a new family's first minutes.
import { saved, playFloor, menu } from "./shared.js";

const title = (t) => (t.env.local ? "launcher.html" : "");

export default [
  {
    id: "title.new_family", area: "title", title: "A new family: title, creator, first fight, first chest",
    covers: { pages: ["launcher.html", "kingdom.html"], systems: ["creator", "first_fight", "chest", "chest_reveal", "save"] },
    async run(t) {
      const p = await t.open(title(t));
      await t.shot(p, "title");
      await p.getByRole("button", { name: "Play" }).click();
      t.ok(await p.locator("input.name").count(), "Play opens the creator on an empty save");
      await p.locator("input.name").fill("Halsons");
      const classes = await p.locator(".cls").allTextContents();
      t.ok(classes.length >= 4, `the creator offers classes (${classes.length})`);
      await p.locator(".cls", { hasText: /barbarian/i }).click();
      await t.shot(p, "creator");
      await p.getByRole("button", { name: "Begin" }).click();
      await p.waitForURL(/kingdom\.html/, { timeout: 30000 });
      await t.ready(p);
      const kind = await p.evaluate(() => window.__hal.kind());
      t.ok(kind === "dungeon", "a new family starts in its first fight", kind);
      await t.shot(p, "first_fight");
      const st = await playFloor(t, p);
      t.ok(st?.kills > 0, `Hal kills monsters (${st?.kills})`);
      t.ok(st?.atChest, "the first floor ends at its chest", JSON.stringify(st));
      t.ok(st?.summary, "the chest pays and shows its card", JSON.stringify(st?.summary));
      await t.shot(p, "first_chest");
      const rv = await p.evaluate(() => { const b = document.querySelector(".kf-menu:not([hidden]) .rv"); return b ? { tiles: b.querySelectorAll("button.tile").length, pips: b.querySelectorAll(".pips .pip").length } : null; });
      t.ok(rv && rv.tiles > 0 && rv.pips > 0, "the chest card shows what dropped as tiles with their tier diamonds", JSON.stringify(rv));
      const m = await menu(p);
      t.ok(m?.buttons.some((b) => /castle/i.test(b.t)), "the card offers the castle", JSON.stringify(m?.buttons));
      await p.getByRole("button", { name: /Back to the castle/ }).click();
      await p.waitForFunction(() => window.__hal.kind() === "courtyard", null, { timeout: 30000 });
      await t.shot(p, "courtyard");
      const s = await saved(p);
      t.ok(s && s.xp + s.level > 1, "the save holds the XP of the first floor", JSON.stringify(s));
      // The save survives a reload, and the title now offers Continue.
      await p.goto(t.url(title(t)), { waitUntil: "load" });
      t.ok(await p.locator("a.btn", { hasText: "Continue" }).count(), "the title offers Continue with the saved fighter");
      t.summary = `level ${s?.level}, ${st?.kills} kills, chest ${JSON.stringify(st?.summary?.items ?? [])}`;
    },
  },
  {
    id: "title.slots", area: "title", title: "Five character slots: make, switch, delete",
    covers: { pages: ["launcher.html"], systems: ["character_slots"] },
    async run(t) {
      const ctx = await t.context();
      const p = await t.open("kingdom.html?fresh=1&class=wizard&level=3&first=0", { in: ctx });
      await t.ready(p);
      const characters = async () => { await p.goto(t.url(title(t)), { waitUntil: "load" }); await p.getByRole("button", { name: "Characters" }).click(); await p.waitForSelector(".slots"); };
      await characters();
      t.ok((await p.locator(".slotrow").count()) === 5, "the Characters page shows five slots");
      await p.locator('[data-f="slot-1"]').click();
      await p.locator("input.name").fill("Second");
      await p.locator(".cls", { hasText: /cleric/i }).click();
      await p.getByRole("button", { name: "Begin" }).click();
      await p.waitForURL(/kingdom\.html/);
      await t.ready(p);
      let s = await saved(p);
      t.ok(s?.slots === 2 && s.active === 1, "a second fighter goes into slot 2 and the first stays", JSON.stringify(s));
      await characters();
      await t.shot(p, "characters");
      await p.locator('[data-f="slot-0"]').click();
      s = await saved(p);
      t.ok(s?.active === 0, "picking a slot makes it the one in play", JSON.stringify(s));
      await characters();
      await p.locator('[data-f="del-1"]').click();
      t.ok(await p.locator('[data-f="confirm-1"]').count(), "Delete asks before it deletes");
      await p.locator('[data-f="confirm-1"]').click();
      s = await saved(p);
      t.ok(s?.slots === 1, "the deleted fighter is gone, the other stays", JSON.stringify(s));
      t.summary = "made 2, switched, deleted 1";
    },
  },
  {
    id: "title.doors", area: "title", title: "Every door of the title page opens its page",
    covers: { pages: ["launcher.html", "hub.html", "play.html"], systems: ["mode_registry"] },
    async run(t) {
      const ctx = await t.context();
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=8&first=0", { in: ctx });
      await t.ready(p);
      await p.goto(t.url(title(t) + "?dev=1#modes"), { waitUntil: "load" });
      await p.waitForSelector(".modes");
      const doors = await p.$$eval(".modes a.btn", (as) => as.map((a) => ({ title: a.querySelector("b").textContent, href: a.getAttribute("href") })));
      t.ok(doors.length >= 6, `the doors page lists the modes (${doors.length})`);
      await t.shot(p, "doors");
      for (const d of doors) {
        const q = await t.open(d.href, { in: ctx });
        const ok = await q.waitForFunction(() => window.__kf?.ready || window.__kingdom || window.__mode || window.__tutorial || window.__stack || window.__online || document.body.dataset.ready === "1" || document.querySelector(".kf-menu, canvas, button"), null, { timeout: 90000 }).then(() => true, () => false);
        t.ok(ok, `${d.title} (${d.href}) loads`);
        await q.waitForTimeout(600);
        await q.close();
      }
      for (const hash of ["settings", "info"]) {
        const q = await t.open("hub.html#" + hash, { in: ctx });
        await q.waitForSelector(".kf-menu:not([hidden])", { timeout: 60000 }).catch(() => {});
        const m = await q.evaluate(() => document.querySelector(".kf-menu:not([hidden]) h1.title")?.textContent ?? "");
        t.ok(m, `the title's ${hash} page opens a menu`, m);
        await t.shot(q, hash);
        await q.close();
      }
      t.summary = doors.map((d) => d.title).join(", ");
    },
  },
];
