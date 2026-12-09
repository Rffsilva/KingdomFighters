// UI review 2026-12-09, batch 3, helper E: the phone's menus (measured in the DOM) and the gamepad's focus (a mocked pad, the D-pad's own steps).
// The full rerunnable walks are tools/ui_review/phone_fit.cjs and pad_walk.cjs; these two features check a core set of screens.
import { readFileSync } from "node:fs";
import { menu } from "./shared.js";

const PROBE = readFileSync(new URL("../../ui_review/fit_probe.js", import.meta.url), "utf8").replace(/^\/\/.*\n/gm, "");
const M = ".kf-menu:not([hidden])";
const PHONE = { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true };
const STOPS = ["armory", "blacksmith", "book", "table", "weapon_master", "gambler", "timeline", "wardrobe", "throne", "trainer"];
const TWO_PANE = new Set(["armory", "blacksmith", "book", "table", "timeline"]);

const closeAll = async (p) => { for (let i = 0; i < 5 && (await p.$(M)); i++) { await p.keyboard.press("Escape"); await p.waitForTimeout(150); } };

export default [
  {
    id: "menu.review_e_phone", area: "menus", title: "Phone menus (844x390 touch): each window inside the screen, nothing cut off, 40 px controls, 13 px text, the card beside the list, each pane scrolling by itself", timeout: 240,
    covers: { systems: ["phone_menus"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0&touch=1", { context: PHONE });
      await t.ready(p);
      await p.evaluate(() => { window.__kingdom.save.chest.gold = 60000; });
      const bad = [];
      for (const s of STOPS) {
        await closeAll(p);
        await p.evaluate((s) => window.__hal.use(s), s); await p.waitForTimeout(450);
        let m = await p.evaluate(`(${PROBE})()`);
        if (!m) { bad.push(`${s}: no menu`); continue; }
        const tile = await p.$(`${M} .body .tile[data-f]`);
        if (tile) { await tile.focus(); await p.waitForTimeout(120); m = await p.evaluate(`(${PROBE})()`); }
        const why = [];
        if (!m.fitsViewport) why.push("window outside the screen " + m.win.join(","));
        if (m.docScroll) why.push("the page scrolls");
        if (m.hCut.length) why.push("cut off " + m.hCut.join(" "));
        if (m.small.length) why.push("under 40 px " + m.small.slice(0, 3).join(" "));
        if (m.text13.length) why.push("text under 13 px " + m.text13.join(" "));
        if (m.card && !m.card.some((c) => c.ok)) why.push("card out of sight");
        if (TWO_PANE.has(s) && m.scrollers.some((x) => x.startsWith("div.body"))) why.push("the whole page scrolls (" + m.scrollers[0] + "), the panes should");
        if (m.headerH > 60) why.push("header " + m.headerH + " px");
        if (why.length) bad.push(`${s}: ${why.join("; ")}`);
        if (s === "book") await t.shot(p, "book");
      }
      t.ok(bad.length === 0, `${STOPS.length} stops measured, all within the rules`, bad.join(" || "));
      // The pause pages: Quests (list and card), Info (Glossary), Settings.
      await closeAll(p); await p.keyboard.press("Escape"); await p.waitForTimeout(500);
      for (const l of ["Quests", "Info", "Settings"]) {
        await p.locator(`${M} .body button`, { hasText: new RegExp("^" + l) }).first().click(); await p.waitForTimeout(450);
        const m = await p.evaluate(`(${PROBE})()`);
        t.ok(m && m.fitsViewport && !m.docScroll && !m.hCut.length && !m.small.length && !m.text13.length && m.headerH <= 60, `${l}: inside the screen, 40 px controls, 13 px text, one header line`, JSON.stringify(m && { win: m.win, h: m.headerH, small: m.small, cut: m.hCut, t: m.text13 }));
        if (l === "Quests") t.ok(!m.scrollers.some((x) => x.startsWith("div.body")), "Quests: the list and the card scroll, not the page", m.scrollers.join(" "));
        await p.keyboard.press("Escape"); await p.waitForTimeout(250);
      }
      // Tabs scroll sideways instead of wrapping.
      await closeAll(p); await p.evaluate(() => window.__hal.use("throne")); await p.waitForTimeout(400);
      const tabs = await p.evaluate(() => { const e = document.querySelector(".kf-menu:not([hidden]) .tabs"); const r = [...e.querySelectorAll(".tab")].map((x) => Math.round(x.getBoundingClientRect().top)); return { sideways: getComputedStyle(e).overflowX, oneLine: new Set(r).size === 1 }; });
      t.ok(tabs.oneLine && /auto|scroll/.test(tabs.sideways), "the tabs sit on one line and scroll sideways", JSON.stringify(tabs));
      // Upright: the same windows stay inside the screen.
      const q = await t.open("menus.html?class=crusader#armory", { context: { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } });
      await q.waitForSelector("body[data-ready]", { timeout: 60000 }); await q.waitForTimeout(600);
      const up = await q.evaluate(`(${PROBE})()`);
      t.ok(up && up.fitsViewport && !up.hCut.length, "upright (390x844) the Armory's window fits and its Close is on screen", JSON.stringify(up && { win: up.win, cut: up.hCut }));
      t.summary = `${STOPS.length} stops + 3 pause pages`;
    },
  },
  {
    id: "menu.review_e_pad", area: "menus", title: "Gamepad: something focused on open (never the header Close), the D-pad reaches every control, focus kept after A, B backs one level, Start closes", timeout: 240,
    covers: { systems: ["pad_focus"] },
    async run(t) {
      const ctx = await t.context();
      await ctx.addInitScript(() => {
        window.__pad = { axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, value: 0 })) };
        navigator.getGamepads = () => [{ connected: true, mapping: "standard", id: "Hal pad", index: 0, axes: window.__pad.axes, buttons: window.__pad.buttons }];
      });
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0", { in: ctx });
      await t.ready(p);
      await p.evaluate(() => { window.__kingdom.save.chest.gold = 60000; });
      const press = async (i) => { await p.evaluate((i) => { window.__pad.buttons[i].pressed = true; }, i); await p.waitForTimeout(90); await p.evaluate((i) => { window.__pad.buttons[i].pressed = false; }, i); await p.waitForTimeout(110); };
      const LIST = `[...document.querySelectorAll("${M} .window [data-f]")].filter((e) => !e.hasAttribute("disabled") && e.offsetParent !== null)`;
      const idx = () => p.evaluate(`${LIST}.indexOf(document.activeElement)`);
      const state = () => p.evaluate(() => { const a = document.activeElement, lay = document.querySelector(".kf-menu:not([hidden])"); return { open: !!lay, title: lay?.querySelector(".title")?.textContent, inBody: !!a && !!lay?.querySelector(".body")?.contains(a), onClose: !!a?.closest?.(".closex"), ring: !!a && getComputedStyle(a).boxShadow !== "none" }; });
      const reach = async () => {
        const n = await p.evaluate(`${LIST}.length`); const seen = new Set(); const start = await idx(); const todo = start >= 0 ? [start] : []; if (start >= 0) seen.add(start);
        let guard = 0;
        while (todo.length && guard++ < 300) { const id = todo.pop(); for (const k of ["ArrowDown", "ArrowUp", "ArrowRight", "ArrowLeft"]) { if (!(await p.evaluate(`(() => { const e = ${LIST}[${id}]; if (!e) return false; e.focus({ preventScroll: true }); return document.activeElement === e; })()`))) continue; await p.keyboard.press(k); const to = await idx(); if (to >= 0 && !seen.has(to)) { seen.add(to); todo.push(to); } } }
        const closeI = await p.evaluate(`${LIST}.findIndex((e) => e.closest(".closex"))`);
        return { n, reached: seen.size, missing: n - seen.size - (closeI >= 0 && !seen.has(closeI) ? 1 : 0) };
      };
      const bad = [];
      for (const s of ["armory", "blacksmith", "book", "trainer", "table"]) {
        await closeAll(p); await p.evaluate((s) => window.__hal.use(s), s); await p.waitForTimeout(450);
        await press(13); // a pad press switches the device; the focus must survive it
        const st = await state();
        if (!st.open || !st.inBody || st.onClose) { bad.push(`${s}: default focus ${st.open ? (st.onClose ? "is the header Close" : "is outside the body") : "none (no menu)"}`); continue; }
        if (!st.ring) bad.push(`${s}: no focus ring`);
        const r = await reach(); if (r.missing > 0) bad.push(`${s}: ${r.missing} of ${r.n} controls out of the D-pad's reach`);
        // Down from the header Close lands in the body; the D-pad never steps onto the Close.
        await p.evaluate(`document.querySelector("${M} .closex").focus()`); await p.keyboard.press("ArrowDown");
        if (!(await state()).inBody) bad.push(`${s}: down from the header Close does not return to the body`);
        const onto = await p.evaluate(`(() => { const items = ${LIST}.filter((e) => !e.closest("header")).slice(0, 40); let n = 0; for (const e of items) { e.focus({ preventScroll: true }); for (const k of ["ArrowUp", "ArrowLeft"]) { window.dispatchEvent(new KeyboardEvent("keydown", { key: k, bubbles: true, cancelable: true })); if (document.activeElement?.closest(".closex")) n++; } } return n; })()`);
        if (onto) bad.push(`${s}: the D-pad steps onto the header Close ${onto} times`);
      }
      t.ok(bad.length === 0, "5 stops: default focus in the body, ring on, every control reached, the Close out of the D-pad's way", bad.join(" || "));
      // A keeps the focus on the page: Armory slot, a tab of the Skill book.
      await closeAll(p); await p.evaluate(() => window.__hal.use("book")); await p.waitForTimeout(450);
      await p.evaluate(`document.querySelectorAll("${M} .tabs .tab")[1]?.focus()`); await press(0); await p.waitForTimeout(300);
      const afterTab = await state(); t.ok(afterTab.open && afterTab.inBody && !afterTab.onClose, "A on a tab redraws the page and the focus stays in it", JSON.stringify(afterTab));
      await p.evaluate(`document.querySelector("${M} .tile[data-f]")?.focus()`); await press(0); await p.waitForTimeout(300);
      const afterTile = await state(); t.ok(afterTile.open && !afterTile.onClose && (afterTile.inBody || afterTile.title !== "Skill book"), "A on a tile keeps the focus (or opens a page that has it)", JSON.stringify(afterTile));
      // LB / RB switch the tab.
      await closeAll(p); await p.evaluate(() => window.__hal.use("book")); await p.waitForTimeout(450);
      const tabOn = () => p.evaluate(() => document.querySelector(".kf-menu:not([hidden]) .tabs .tab.on")?.textContent);
      const t0 = await tabOn(); await press(5); await p.waitForTimeout(250); const t1 = await tabOn(); await press(4); await p.waitForTimeout(250); const t2 = await tabOn();
      t.ok(t1 !== t0 && t2 === t0, "RB goes to the next tab, LB back", `${t0} > ${t1} > ${t2}`);
      // B goes back one level (pause > Settings > B > pause), Start closes everything.
      await closeAll(p); await p.keyboard.press("Escape"); await p.waitForSelector(M, { timeout: 12000 });
      const root = (await state()).title;
      await p.locator(`${M} .body button`, { hasText: /^Settings$/ }).first().click(); await p.waitForTimeout(350);
      const deep = await state(); t.ok(deep.title === "Settings" && deep.inBody, "Settings opens with a control focused", JSON.stringify(deep));
      await press(1); await p.waitForTimeout(300);
      const back = await state(); t.ok(back.open && back.title === root && back.inBody && !back.onClose, "B goes back one level and the focus lands on a control", JSON.stringify(back));
      await press(9); await p.waitForTimeout(300);
      t.ok(!(await menu(p)), "Start closes the menu");
      t.summary = "5 stops + tabs, A, B, Start";
    },
  },
];
