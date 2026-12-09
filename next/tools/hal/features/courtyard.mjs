// The castle courtyard: Hal walks to every stop and uses it. SPOTS is the list of what each stop must do; a stop the courtyard has and
// this table does not fails the tour ("Hal does not know this stop"), so a new stop cannot ship without Hal trying it.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { interact, menu, closeMenus, saved } from "./shared.js";

/** kind: menu (a window with this title), door (leaves for this page), work (a trade's yard), toast (a line on screen), none (a place to stand). */
export const SPOTS = {
  gatekeeper: { kind: "menu", title: /Descent/ },
  armory: { kind: "menu", title: /Armory/i },
  book: { kind: "menu", title: /Skill/i },
  blacksmith: { kind: "menu", title: /Blacksmith/i },
  gambler: { kind: "menu", title: /Gambler/i },
  kingdom_bank: { kind: "menu", title: /Bank/i },
  trainer: { kind: "menu", title: /Trainer/i },
  weapon_master: { kind: "menu", title: /Weapon Master/i },
  wardrobe: { kind: "menu", title: /./ },
  helper: { kind: "menu", title: /Helper/ },
  throne: { kind: "menu", title: /./ },
  table: { kind: "menu", title: /./ },
  roll: { kind: "menu", title: /./ },
  map: { kind: "menu", title: /map table/i },
  tree: { kind: "menu_or_toast", title: /./, toast: /Great Tree/ },
  feast: { kind: "toast", toast: /long table|You ate|Nothing to eat/ },
  timeline: { kind: "menu", title: /Timeline/ },
  hearth: { kind: "work" },
  work_farm: { kind: "work" }, work_lumber: { kind: "work" }, work_quarry: { kind: "work" }, work_build: { kind: "work" },
  work_pond: { kind: "work" }, work_bench: { kind: "work" }, work_stall: { kind: "work" }, work_forge: { kind: "work" },
  online: { kind: "door", href: /online\.html/ },
  arena: { kind: "door", href: /survivor\.html/ },
  duel_pit: { kind: "door", href: /training\.html\?mode=duel/ },
  stands: { kind: "door", href: /training\.html\?mode=duel/ },
  duel0: { kind: "door", href: /training\.html\?mode=duel/ },
  duel1: { kind: "door", href: /training\.html\?mode=duel/ },
  open_world: { kind: "menu", title: /World|Land|Open/i }, // the world desk (the land picker); menu.world_desk walks through it to world.html
  marshal: { kind: "door", href: /battles\.html/ },
};

const START = "kingdom.html?fresh=1&class=crusader&level=12&first=0";

export default [
  {
    id: "courtyard.tour", area: "courtyard", title: "Walk to every stop of the castle and use it", timeout: 420,
    covers: { systems: ["courtyard", "npc_menus", "guidance", "feast", "map_table"], spots: Object.keys(SPOTS).filter((k) => !["door", "work"].includes(SPOTS[k].kind)) },
    async run(t) {
      const p = await t.open(START);
      await t.ready(p);
      const spots = await p.evaluate(() => window.__hal.spots());
      const strangers = spots.filter((s) => !(s in SPOTS));
      t.ok(!strangers.length, "Hal knows every stop of the courtyard", `new stops: ${strangers.join(", ")}: add them to SPOTS in tools/hal/features/courtyard.mjs`);
      const gone = Object.keys(SPOTS).filter((s) => !spots.includes(s));
      if (gone.length) t.warn(`stops Hal expects that the courtyard does not have: ${gone.join(", ")}`);
      await t.shot(p, "gate");
      let reached = 0, used = 0;
      for (const id of spots) {
        const want = SPOTS[id];
        if (!want) continue;
        let w = null;
        for (let i = 0; i < 40 && w?.spot !== id; i++) w = await p.evaluate((s) => window.__hal.walkTo(s, 400), id);
        if (!t.ok(w?.spot === id, `walks to ${id}`, JSON.stringify(w))) continue;
        reached++;
        if (want.kind === "door" || want.kind === "work" || want.kind === "none") continue; // their own features below
        const toasts0 = await p.evaluate(() => window.__hal.toasts.length);
        await p.evaluate(() => window.__hal.interact(3));
        await p.waitForTimeout(200);
        const m = await menu(p);
        const toast = (await p.evaluate((n) => window.__hal.toasts.slice(n), toasts0)).join(" | ");
        if (want.kind === "menu") { if (t.ok(m && want.title.test(m.title), `${id} opens its window`, m ? `title "${m.title}"` : `nothing opened; toast "${toast}"`)) used++; }
        else if (want.kind === "toast") { if (t.ok(want.toast.test(toast), `${id} answers with a line`, toast || (m ? `opened "${m.title}"` : "nothing"))) used++; }
        else if (want.kind === "menu_or_toast") { if (t.ok((m && want.title.test(m.title)) || want.toast.test(toast), `${id} opens or says why not`, toast)) used++; }
        if (m) { t.note(`${id}: "${m.title}" ${m.buttons.length} controls`); await t.shot(p, id); await closeMenus(p); await p.evaluate(() => { window.__kingdom.onResume?.(); }); }
        else if (toast) t.note(`${id}: ${toast}`);
      }
      // The quest note stays up through the tour (the story's quests are paid in order: courtyard.quests plays them).
      await p.evaluate(() => { for (let i = 0; i < 260; i++) window.__kingdom.step(new window.__hal.SI()); });
      const quests = (await p.evaluate(() => window.__hal.toasts)).filter((l) => /^Quest done/.test(l));
      const note = await p.evaluate(() => window.__kingdom.tracker());
      t.ok(/^(Story \d+ \/ \d+|\w[\w ]* \(\d+ \/ \d+\)): /.test(note[0]), "the quest note names a quest", note.join(" | "));
      for (const q of quests.slice(0, 6)) t.note(q);
      t.summary = `${reached} of ${spots.length} stops reached on foot, ${used} used, ${quests.length} quests done`;
    },
  },
  {
    id: "courtyard.look", area: "courtyard", title: "The courtyard is painted like the old game: wall towers, moat, keep, stop art, a grown castle piece", timeout: 240,
    covers: { systems: ["courtyard_art"] },
    async run(t) {
      const p = await t.open(START);
      await t.ready(p);
      await p.waitForTimeout(800);
      const f = await p.evaluate(() => ({ facts: globalThis.__courtyardFacts ?? null, props: window.__kingdom.scene.snapshot().props.map((q) => String(q.texture)) }));
      t.ok(!!f.facts, "the scenery was built");
      if (!f.facts) return;
      t.ok(f.facts.towers >= 6, "the wall has its towers", `towers ${f.facts.towers}`);
      t.ok(f.facts.moat, "the moat rings the wall");
      t.ok(f.facts.keep, "the keep stands in the north");
      t.ok(f.facts.stopArt.length >= 12, "stops carry their own art", f.facts.stopArt.join(", "));
      t.ok(f.props.some((x) => x.startsWith("castle/piece_")), "the great table shows a castle piece");
      t.ok(typeof f.facts.props === "number" && f.facts.props > 40, "the yard's standing pieces are built, with the Great Tree's tapestry layer", `props ${f.facts.props}`);
      await t.shot(p, "look");
      t.summary = `${f.facts.towers} towers, ${f.facts.stopArt.length} stops with art, ${f.props.filter((x) => x.startsWith("castle/piece_")).length} table pieces`;
    },
  },
  {
    id: "courtyard.doors", area: "courtyard", title: "The courtyard's doors lead to the other modes", timeout: 420,
    covers: { spots: Object.keys(SPOTS).filter((k) => SPOTS[k].kind === "door"), systems: ["doors"] },
    async run(t) {
      const ctx = await t.context();
      let n = 0;
      for (const [id, want] of Object.entries(SPOTS)) {
        if (want.kind !== "door") continue;
        const p = await t.open(`kingdom.html?fresh=1&class=ranger&level=10&at=${id}`, { in: ctx });
        await t.ready(p);
        const at = await p.evaluate(() => window.__kingdom.scene.spot()?.id ?? null);
        if (at !== id) { let w = null; for (let i = 0; i < 20 && w?.spot !== id; i++) w = await p.evaluate((s) => window.__hal.walkTo(s, 400), id); }
        let ok = false;
        for (let k = 0; k < 3 && !ok; k++) { await interact(p); ok = await p.waitForURL(want.href, { timeout: 6000 }).then(() => true, () => false); }
        if (t.ok(ok, `${id} leads to ${want.href.source.replace(/\\/g, "")}`, p.url())) n++;
        if (ok) await p.waitForFunction(() => window.__kf?.ready || document.body.dataset.ready === "1" || document.querySelector(".kf-menu, canvas"), null, { timeout: 90000 }).catch(() => t.ok(false, `the page behind ${id} loads`));
        await p.close();
      }
      t.summary = `${n} doors`;
    },
  },
  {
    id: "courtyard.trades", area: "courtyard", title: "Work every trade's yard by hand, cook a feast and eat it", timeout: 420,
    covers: { spots: Object.keys(SPOTS).filter((k) => SPOTS[k].kind === "work"), systems: ["trades", "feast"] },
    async run(t) {
      const p = await t.open(START);
      await t.ready(p);
      const yards = (await p.evaluate(() => window.__hal.spots())).filter((s) => SPOTS[s]?.kind === "work");
      const paid = [];
      for (const id of yards) {
        let w = null;
        for (let i = 0; i < 40 && w?.spot !== id; i++) w = await p.evaluate((s) => window.__hal.walkTo(s, 400), id);
        if (!t.ok(w?.spot === id, `walks to ${id}`, JSON.stringify(w))) continue;
        // Start working, press in the clean window of each stroke for five strokes, then step away (that pays).
        const r = await p.evaluate(() => {
          const H = window.__hal, m = window.__kingdom;
          H.interact(2);
          const w = m.work;
          if (!w?.active) return { started: false, hint: m.scene.hint };
          const plate = w.hint().split("\n")[0];
          let guard = 0;
          while (w.active && w.strokes < 5 && guard++ < 2000) {
            m.lastInput.pressed.interact = w.inWindow() && !w.clean;
            m.step(new H.SI());
          }
          const strokes = w.strokes, clean = w.cleanStrokes;
          const s = new H.SI(); s.move_dir = 2; m.step(s); // a step away stops the work and pays
          for (let i = 0; i < 5; i++) m.step(new H.SI());
          return { started: true, plate, strokes, clean, active: w.active, pay: w.floats.map((f) => f.text).join(" / ") };
        });
        t.ok(r.started, `${id}: Interact starts the work`, r.hint);
        if (!r.started) continue;
        t.ok(r.strokes >= 5 && r.clean >= 4, `${id}: five strokes, pressed clean`, JSON.stringify(r));
        t.ok(!r.active, `${id}: stepping away stops the work`);
        if (r.pay) paid.push(`${id}: ${r.pay}`); else t.warn(`${id} (${r.plate}) paid nothing for five strokes`);
        if (id === "hearth" || id === "work_farm") await t.shot(p, id);
      }
      for (const line of paid) t.note(line);
      // The long table: whatever the hearth cooked is eaten there (or the table says it is bare).
      let w = null;
      for (let i = 0; i < 40 && w?.spot !== "feast"; i++) w = await p.evaluate(() => window.__hal.walkTo("feast", 400));
      if (w?.spot === "feast") {
        await p.evaluate(() => { window.__hal.toasts.length = 0; window.__hal.interact(3); });
        const line = (await p.evaluate(() => window.__hal.toasts)).join(" | ");
        t.ok(/You ate|bare|Nothing to eat/.test(line), "the long table answers", line);
        t.note("long table: " + line);
      }
      const s = await saved(p);
      t.summary = `${paid.length} of ${yards.length} yards paid; gold ${s?.gold}`;
    },
  },
  {
    id: "courtyard.quests", area: "courtyard", title: "The quest log: the story in order, the lists, the tracker",
    covers: { systems: ["quests"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=1&first=0");
      await t.ready(p);
      const tracker = () => p.evaluate(() => window.__kingdom.tracker());
      let lines = await tracker();
      t.ok(/^Story 1 \/ \d+: The first floor/.test(lines[0]), "a new fighter tracks the story's first quest", lines.join(" | "));
      // A stop visited before its turn waits; the first floor cleared pays both in order.
      await p.evaluate(() => { const k = window.__kingdom; k.save.sheet.note_quest("visit_armory"); for (let i = 0; i < 130; i++) k.step(new window.__hal.SI()); });
      let done = (await p.evaluate(() => window.__hal.toasts)).filter((l) => /^Quest done/.test(l));
      t.ok(done.length === 0, "nothing is paid before the first floor", done.join(" | "));
      const gold0 = (await saved(p))?.gold ?? 0;
      await p.evaluate(() => { const k = window.__kingdom; k.save.sheet.record_clear("crypt", 1); k.save.sheet.note_quest("work_strokes", 100); for (let i = 0; i < 130; i++) k.step(new window.__hal.SI()); });
      done = (await p.evaluate(() => window.__hal.toasts)).filter((l) => /^Quest done/.test(l));
      t.ok(done.some((l) => /The first floor/.test(l)) && done.some((l) => /What you carry/.test(l)), "the story pays in order", done.join(" | "));
      t.ok(done.some((l) => /A day's work.*Renown/.test(l)), "a list quest counts from the start and names its Renown", done.join(" | "));
      t.ok(((await saved(p))?.gold ?? 0) > gold0, "the quests paid gold");
      lines = await tracker();
      t.ok(/^Story 3 \//.test(lines[0]), "the tracker moves on", lines.join(" | "));
      // The log: one tab per list, a list quest can be tracked.
      await p.keyboard.press("Escape");
      await p.waitForSelector(".kf-menu:not([hidden])", { timeout: 12000 }).catch(() => {});
      await p.locator(".kf-menu .body button", { hasText: /^Quests$/ }).first().click();
      await p.waitForTimeout(250);
      const tabs = await p.evaluate(() => [...document.querySelectorAll('.kf-menu .body [data-k^="tab"]')].map((b) => b.textContent));
      t.ok(tabs.length === 8 && /^Story 2\//.test(tabs[0]) && tabs.some((x) => /^Friends 0\//.test(x)), "the log has the story and seven lists", tabs.join(" | "));
      await t.shot(p, "story");
      await p.locator('.kf-menu .body [data-k^="tab"]', { hasText: /^Kingdom/ }).click();
      await p.waitForTimeout(150);
      await p.locator(".kf-menu .body button", { hasText: /^Track$/ }).first().click();
      await p.waitForTimeout(150);
      await t.shot(p, "kingdom_list");
      lines = await tracker();
      t.ok(/^Kingdom \(1 \/ \d+\)/.test(lines[0]), "a list quest can be tracked", lines.join(" | "));
      await closeMenus(p);
      t.summary = `${done.length} quests paid, ${tabs.length} tabs`;
    },
  },
  {
    id: "courtyard.pause", area: "courtyard", title: "The pause menu: settings, quests, a new character",
    covers: { systems: ["pause_menu", "settings", "quests"] },
    async run(t) {
      const p = await t.open(START);
      await t.ready(p);
      let m = null;
      for (let k = 0; k < 1; k++) { // one press, as a player: a tap shorter than a frame used to be lost (fixed 2026-12-08)
        await p.keyboard.press("Escape");
        await p.waitForSelector(".kf-menu:not([hidden])", { timeout: 12000 }).catch(() => {});
        await p.waitForTimeout(300);
        m = await menu(p);
      }
      t.ok(m, "Escape opens the pause menu");
      await t.shot(p, "pause");
      const labels = (m?.buttons ?? []).map((b) => b.t);
      t.note("pause menu: " + labels.join(" | "));
      for (const label of labels) {
        if (/resume|restart|leave|title|quit|back to|characters/i.test(label)) continue; // Characters goes straight to the title's page (menu.review_c_chrome)
        const b = p.locator(".kf-menu .body button", { hasText: label }).first();
        if (!(await b.count())) continue;
        await b.click(); await p.waitForTimeout(250);
        const inner = await menu(p);
        t.ok(inner && inner.title !== m.title, `"${label}" opens a page`, inner?.title);
        if (/settings|quests/i.test(label)) await t.shot(p, label.toLowerCase().replace(/\W+/g, "_"));
        // Every switch and slider of a page is touched once.
        if (/settings/i.test(label)) {
          const n = await p.evaluate(() => { let n = 0; for (const e of document.querySelectorAll(".kf-menu .body input[type=checkbox], .kf-menu .body button[role=switch], .kf-menu .body .toggle")) { e.click(); e.click(); n++; } for (const e of document.querySelectorAll(".kf-menu .body input[type=range]")) { e.value = String(Number(e.max || 100) / 2); e.dispatchEvent(new Event("input", { bubbles: true })); e.dispatchEvent(new Event("change", { bubbles: true })); n++; } return n; });
          t.note(`settings: ${n} switches and sliders touched`);
        }
        await p.keyboard.press("Escape"); await p.waitForTimeout(200);
        const backTo = await menu(p);
        if (!backTo) { await p.keyboard.press("Escape"); await p.waitForTimeout(250); }
      }
      await closeMenus(p);
      t.summary = labels.join(", ");
    },
  },
  {
    id: "courtyard.parked", area: "courtyard", title: "A parked system closes its door (preview switch)", slow: true, timeout: 480,
    covers: { systems: ["parked"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=ranger&level=10&at=open_world&parked=open_world");
      await t.ready(p);
      await p.waitForTimeout(300);
      const r = await p.evaluate(() => { const sc = window.__kingdom.scene; window.__hal.interact(2); return { spot: sc.spot()?.id ?? null, hint: sc.hint, url: location.pathname }; });
      t.ok(r.spot === null && /closed/i.test(r.hint), "a parked Open World shows a closed sign and does not open", JSON.stringify(r));
      await t.shot(p, "closed_road");
      await p.goto(t.url((t.env.local ? "launcher.html" : "") + "?parked=open_world#modes"), { waitUntil: "load" });
      const doors = await p.$$eval(".modes a.btn b", (bs) => bs.map((b) => b.textContent));
      t.ok(doors.length && !doors.includes("Open World"), "the title page hides the parked door", doors.join(", "));
      await p.goto(t.url((t.env.local ? "launcher.html" : "") + "?parked=default"), { waitUntil: "load" });
      // The game as shipped: every stop and door of the systems on the PARKED list is gone, and nothing else is.
      const src = readFileSync(join(t.env.nextRoot, "src/modes/parked.ts"), "utf8");
      const list = [...(src.match(/export const PARKED[^=]*= \[([^\]]*)\]/)?.[1] ?? "").matchAll(/"(\w+)"/g)].map((m) => m[1]);
      const gone = list.flatMap((id) => [...(src.match(new RegExp(id + ": \\{[^\\n]*spots: \\[([^\\]]*)\\]"))?.[1] ?? "").matchAll(/"(\w+)"/g)].map((m) => m[1]));
      const ctx = await t.context({ parked: "default" });
      const still = [];
      for (const id of gone) {
        const q = await t.open(`kingdom.html?fresh=1&class=ranger&level=10&first=0&at=${id}`, { in: ctx });
        await t.ready(q);
        const at = await q.evaluate(() => { window.__hal.interact(2); return { spot: window.__kingdom.scene.spot?.()?.id ?? null, path: location.pathname, menu: !!window.__hal.menu() }; });
        if (at.spot || at.menu || !/kingdom/.test(at.path)) still.push(id);
        if (id === gone[0]) await t.shot(q, "as_shipped");
        await q.close();
      }
      t.ok(!still.length, `as shipped, the parked stops do nothing (${list.join(", ") || "nothing parked"}; ${gone.length} stops)`, still.join(", "));
      t.summary = `Open World parked and back; as shipped: ${list.join(", ") || "nothing"} parked`;
    },
  },
];
