// The long road and the edges: one save played from a new family as far as the time allows, a phone, the developer pages, and the check
// that Hal's list still covers every page and door of the game.
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { playFloor, menu, closeMenus, saved } from "./shared.js";

const title = (t) => (t.env.local ? "launcher.html" : "");
const body = ".kf-menu:not([hidden]) .body";

export default [
  {
    id: "journey.new_player", area: "journey", title: "One save, end to end: a new family climbs the dungeons, spending points and wearing loot on the way", slow: true, timeout: 600,
    covers: { systems: ["progression", "leveling", "loot", "trainer", "armory", "gatekeeper", "floor_unlocks"] },
    async run(t) {
      const minutes = Number(process.env.HAL_JOURNEY_MINUTES ?? 5);
      const p = await t.open(title(t));
      await p.getByRole("button", { name: "Play" }).click();
      await p.locator("input.name").fill("Halsons");
      await p.locator(".cls", { hasText: /barbarian/i }).click();
      await p.getByRole("button", { name: "Begin" }).click();
      await p.waitForURL(/kingdom\.html/, { timeout: 30000 });
      await t.ready(p);
      const log = [];
      const toCastle = async (st) => {
        if (st?.summary) await p.getByRole("button", { name: /Back to the castle/ }).click();
        else { await closeMenus(p); await p.evaluate(() => window.__kingdom.leaveDungeon()); }
        await p.waitForFunction(() => window.__hal.kind() === "courtyard", null, { timeout: 20000 });
      };
      const record = async (what, st) => { const s = await saved(p); log.push({ what, outcome: st?.summary ? "cleared" : st?.outcome || "stopped", kills: st?.kills ?? 0, level: s.level, gold: s.gold, minute: +(await p.evaluate(() => window.__hal.ticks / 3600)).toFixed(1) }); };
      let st = await playFloor(t, p);
      await record("first fight", st);
      await toCastle(st);
      // Between runs: every free stat point into the class's main stat, and the best gear on.
      const prepare = async () => {
        await p.evaluate(() => window.__hal.use("trainer")); await p.waitForTimeout(200);
        if (await menu(p)) {
          const values = await p.$$eval(`${body} .setrow > b`, (bs) => bs.map((b) => Number(b.textContent)));
          const main = values.indexOf(Math.max(...values));
          for (let k = 0; k < 90; k++) { const b = p.locator(`${body} .setrow button.btn`).nth(k % 4 === 3 ? values.length - 1 : main); if (!(await b.isEnabled().catch(() => false))) break; if (!(await b.click({ timeout: 2000 }).then(() => true, () => false))) break; }
          await closeMenus(p);
        }
        // Gold is for the Gambler: a roll for each kind of gear while the purse lasts.
        await p.evaluate(() => window.__hal.use("gambler")); await p.waitForTimeout(200);
        if (await menu(p)) {
          for (let k = 0; k < 10; k++) { const b = p.locator(`${body} button.panel`).nth(k % 5); if (!(await b.isEnabled().catch(() => false))) break; const g = (await saved(p)).gold; await b.click(); await p.waitForTimeout(60); if ((await saved(p)).gold === g) break; }
          await closeMenus(p);
        }
        await p.evaluate(() => window.__hal.use("armory")); await p.waitForTimeout(200);
        if (await menu(p)) { await p.locator(`${body} button.btn`, { hasText: "Equip best" }).click(); await p.waitForTimeout(100); await closeMenus(p); }
      };
      // A floor Hal fell on waits until the fighter is two levels higher.
      const t0 = Date.now(), falls = {};
      let levelNow = 1;
      const barred = (name) => falls[name] !== undefined && levelNow < falls[name] + 2;
      let top = "";
      while (Date.now() - t0 < minutes * 60000) {
        await prepare();
        levelNow = (await saved(p)).level;
        await p.evaluate(() => window.__hal.use("gatekeeper")); await p.waitForTimeout(250);
        const m = await menu(p);
        if (!t.ok(m && /Descent/.test(m.title), "the Gatekeeper opens between runs", m?.title)) break;
        // The deepest open floor Hal has not fallen on twice.
        const rows = await p.$$eval(`${body} .row`, (rs) => rs.map((r, i) => ({ i, name: r.querySelector("b")?.textContent.trim() ?? "", floors: [...r.querySelectorAll("button")].map((b, k) => ({ k, label: b.textContent, off: b.disabled })) })));
        let pickRow = null, pickBtn = null;
        for (const r of rows) for (const f of r.floors) if (!f.off && !barred(`${r.name} ${f.label}`)) { pickRow = r; pickBtn = f; }
        if (!pickBtn) { t.note("every open floor beat Hal: the journey stops here"); break; }
        const name = `${pickRow.name} ${pickBtn.label}`;
        await p.locator(`${body} .row`).nth(pickRow.i).locator("button").nth(pickBtn.k).click();
        await p.waitForFunction(() => window.__hal.kind() === "dungeon", null, { timeout: 30000 });
        st = await playFloor(t, p, { budget: 120 });
        if (st?.summary) top = name; else falls[name] = (await saved(p)).level;
        await record(name, st);
        log.at(-1).open = rows.flatMap((r) => r.floors.filter((f) => !f.off).map((f) => `${r.name} ${f.label}`)).join(", ");
        if (st?.stall) { log.at(-1).stall = st.stall; t.warn(`Hal got stuck on ${name} (seed ${st.stall.seed}): ${JSON.stringify(st.stall)}`); }
        await toCastle(st);
      }
      await t.shot(p, "castle_at_the_end");
      const s = await saved(p);
      for (const l of log) t.note(`minute ${l.minute}: ${l.what}: ${l.outcome}, ${l.kills} kills, level ${l.level}, ${l.gold} gold${l.open ? `  (open: ${l.open})` : ""}`);
      const cleared = log.filter((l) => l.outcome === "cleared").length;
      t.ok(cleared >= 2, `floors are cleared on one save (${cleared} of ${log.length} runs)`);
      t.ok(s.level > 1, `the fighter levels up (level ${s.level})`);
      t.ok(new Set(log.filter((l) => l.outcome === "cleared").map((l) => l.what)).size >= 2, "a clear opens the next floor", log.map((l) => l.what).join(", "));
      t.fact("journey", log);
      t.summary = `${log.length} runs, ${cleared} cleared, level ${s.level}, deepest ${top || "first fight"}, ${s.gold} gold in ${log.at(-1)?.minute} game minutes`;
    },
  },
  {
    id: "phone.touch", area: "phone", title: "A phone: the first fight with the thumb stick and buttons, a menu with its Back button",
    covers: { systems: ["touch_controls", "phone_layout"] },
    async run(t) {
      const ctx = await t.context({ context: { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 } });
      const p = await t.open("kingdom.html?fresh=1&touch=1", { in: ctx });
      await t.ready(p);
      await t.shot(p, "first_fight");
      const ui = await p.evaluate(() => { const root = [...document.body.children].find((e) => e.style.zIndex === "5" && e.style.pointerEvents === "none"); if (!root) return null; return [...root.children].map((e) => { const r = e.getBoundingClientRect(); return { x: r.x + r.width / 2, y: r.y + r.height / 2, w: r.width, h: r.height, text: e.textContent }; }); });
      if (!t.ok(ui && ui.length >= 6, `the thumb stick and the buttons are on screen (${ui?.length ?? 0} controls)`)) return;
      const inView = ui.filter((c) => c.w > 0 && (c.x < 0 || c.x > 844 || c.y < 0 || c.y > 390));
      t.ok(!inView.length, "every touch control is inside the screen", JSON.stringify(inView));
      const x0 = await p.evaluate(() => window.__kingdom.scene.sim.fighters[0].pos.x);
      await p.mouse.move(120, 300); await p.mouse.down(); await p.mouse.move(190, 300, { steps: 4 }); await p.waitForTimeout(900);
      const x1 = await p.evaluate(() => window.__kingdom.scene.sim.fighters[0].pos.x);
      await p.mouse.up();
      t.ok(x1 > x0, "dragging the left thumb moves the fighter", `${x0} -> ${x1}`);
      const big = ui.filter((c) => c.x > 422).sort((a, b) => b.w * b.h - a.w * a.h)[0];
      await p.mouse.move(big.x, big.y); await p.mouse.down(); await p.waitForTimeout(250);
      const acting = await p.evaluate(() => { const f = window.__kingdom.scene.sim.fighters[0]; return String(f.action?.resource_path ?? f.action?.id ?? f.action ?? ""); });
      await p.mouse.up();
      t.ok(acting && acting !== "null", "the big button attacks", acting);
      const st = await playFloor(t, p);
      t.ok(st?.summary, "the floor is played to its chest on the phone layout", JSON.stringify(st));
      await t.shot(p, "chest_card");
      const back = await p.$$eval(".kf-menu:not([hidden]) button", (bs) => bs.map((b) => b.textContent.trim()).filter(Boolean));
      t.ok(back.length > 0, "the chest card has buttons a thumb can press", back.join(" | "));
      t.summary = `${ui.length} touch controls; menu buttons: ${back.join(", ")}`;
    },
  },
  {
    id: "dev.pages", area: "pages", title: "The developer pages load without an error",
    covers: { pages: ["client.html", "menus.html", "play.html", "hub.html"] },
    async run(t) {
      const ctx = await t.context();
      for (const page of ["client.html?n=4", "menus.html", "play.html?foes=3", "hub.html"]) {
        const p = await t.open(page, { in: ctx });
        const ok = await p.waitForFunction(() => window.__ready || window.__kf?.ready || window.__kf?.frames || window.__stack || document.querySelector(".kf-menu:not([hidden])"), null, { timeout: 90000 }).then(() => true, () => false);
        t.ok(ok, `${page.split("?")[0]} loads`);
        await p.waitForTimeout(800);
        if (/menus|play/.test(page)) await t.shot(p, page.split(".")[0]);
        await p.close();
      }
      t.summary = "4 pages";
    },
  },
  {
    id: "hal.coverage", area: "pages", title: "Hal's list covers every page, every door of the title and every parked system",
    covers: { systems: ["coverage"] },
    async run(t) {
      const root = t.env.nextRoot, all = t.env.all;
      const pages = readdirSync(root).filter((f) => f.endsWith(".html"));
      const covered = new Set(all.flatMap((f) => f.covers?.pages ?? []));
      // Pages Hal leaves out on purpose, each with its reason.
      const LEFT_OUT = { "index.html": "the migration spike's stress page: it needs the packed /art atlas, which a dev server does not serve" };
      const missing = pages.filter((p) => !covered.has(p) && !LEFT_OUT[p]);
      for (const [p, why] of Object.entries(LEFT_OUT)) if (pages.includes(p)) t.note(`${p} is left out: ${why}`);
      t.ok(!missing.length, `every page of next/ has a feature (${pages.length} pages)`, `no feature covers ${missing.join(", ")}: add one in tools/hal/features/`);
      const registry = readFileSync(join(root, "src/modes/registry.ts"), "utf8");
      const hrefs = [...registry.matchAll(/href: "([\w.]+\.html)/g)].map((m) => m[1]);
      const lost = [...new Set(hrefs)].filter((h) => !covered.has(h));
      t.ok(!lost.length, `every mode of the registry leads to a covered page (${new Set(hrefs).size})`, lost.join(", "));
      const parked = readFileSync(join(root, "src/modes/parked.ts"), "utf8");
      const spots = [...parked.matchAll(/spots: \[([^\]]*)\]/g)].flatMap((m) => m[1].split(",").map((s) => s.trim().replace(/"/g, ""))).filter(Boolean);
      const known = new Set(all.flatMap((f) => f.covers?.spots ?? []));
      const strange = spots.filter((s) => !known.has(s));
      t.ok(!strange.length, "every stop a parked system names is a stop Hal uses", strange.join(", "));
      const kingdom = readFileSync(join(root, "src/modes/kingdom_mode.ts"), "utf8");
      const menus = [...(kingdom.match(/const SCREENS[^;]*;/s)?.[0] ?? "").matchAll(/(\w+): \(s\)/g)].map((m) => m[1]);
      const unmenu = menus.filter((s) => !known.has(s));
      t.ok(menus.length > 5 && !unmenu.length, `every courtyard menu has a feature that uses it (${menus.length})`, unmenu.join(", "));
      t.summary = `${all.length} features, ${pages.length} pages, ${known.size} stops`;
    },
  },
];
