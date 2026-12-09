// UI review 2026-12-09, batch 1: what is on screen while playing, and the chrome of every menu (docs/design/menu-ui.md "UI review").
import { menu, closeMenus } from "./shared.js";

const bg = (p, sel) => p.evaluate((s) => { const e = document.querySelector(s); if (!e) return null; const c = getComputedStyle(e); return { bg: c.backgroundColor, font: c.fontFamily, size: parseFloat(c.fontSize), shown: c.display !== "none", text: e.textContent }; }, sel);

export default [
  {
    id: "hud.review_c_world_text", area: "courtyard", title: "Text over the world: sans on a dark strip, no fight HUD in the courtyard, the place's name over the map in a run", timeout: 180,
    covers: { systems: ["hud_text", "place_name"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await p.waitForTimeout(2500); // the tracker is written every two seconds
      const calm = await p.evaluate(() => window.__kingdom.snapshot().hud?.noCombat === true);
      t.ok(calm, "the courtyard's HUD is the calm one (no Health, Mana or Skill slots)");
      const notes = await p.evaluate(() => [...document.body.children].filter((e) => e.tagName === "DIV" && /^Story \d/.test(e.textContent ?? "")).map((e) => { const c = getComputedStyle(e); return { bg: c.backgroundColor, font: c.fontFamily, text: e.textContent.slice(0, 40) }; }));
      t.ok(notes.length >= 1 && notes.every((n) => !/Cinzel/i.test(n.font) && /rgba?\(18, 15, 22/.test(n.bg)), "the quest tracker is sans text on a dark strip", JSON.stringify(notes));
      t.ok((await bg(p, "[data-place]")) === null || !(await bg(p, "[data-place]")).shown, "no place name in the courtyard");
      await t.shot(p, "courtyard");
      const q = await t.open("kingdom.html?fresh=1&class=crusader&level=12&theme=0&floor=2&seed=12");
      await t.ready(q);
      await q.waitForTimeout(600);
      const place = await bg(q, "[data-place]");
      t.ok(place?.shown && /^Crypt\s+Floor 2/.test(place.text) && /Monsters level \d+/.test(place.text), "a run names its place over the map", JSON.stringify(place));
      t.ok(await q.evaluate(() => window.__kingdom.snapshot().hud?.noCombat !== true), "a run shows the fight HUD");
      await t.shot(q, "run");
      t.summary = place?.text ?? "";
    },
  },
  {
    id: "menu.review_c_chrome", area: "menus", title: "Every menu: a Close button for the mouse, a Back hint that clicks, readable sizes, percent on the sliders, Characters in one press", timeout: 180,
    covers: { systems: ["menu_chrome"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await p.evaluate(() => window.__hal.use("armory")); await p.waitForTimeout(300);
      t.ok(await menu(p), "the Armory is open");
      const sizes = await p.evaluate(() => { const out = []; for (const e of document.querySelectorAll(".kf-menu:not([hidden]) *")) { if (!e.childNodes.length || ![...e.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim())) continue; const r = e.getBoundingClientRect(); if (!r.width) continue; const s = parseFloat(getComputedStyle(e).fontSize); if (s < 13) out.push(`${e.className}:${s}`); } return { small: out.slice(0, 8), body: parseFloat(getComputedStyle(document.querySelector(".kf-menu")).fontSize) }; });
      t.ok(sizes.body >= 17, `body text is ${sizes.body} px`);
      t.ok(sizes.small.length === 0, "no text under 13 px in the Armory", sizes.small.join(" "));
      await t.shot(p, "armory");
      await p.locator(".kf-menu:not([hidden]) .closex").click(); await p.waitForTimeout(250);
      t.ok(!(await menu(p)), "the header's Close button closes the menu with the mouse");
      await p.evaluate(() => window.__hal.use("blacksmith")); await p.waitForTimeout(300);
      await p.locator(".kf-menu:not([hidden]) .hints .hint-go").click(); await p.waitForTimeout(250);
      t.ok(!(await menu(p)), "the footer's Back hint is a button");
      await p.keyboard.press("Escape"); await p.waitForSelector(".kf-menu:not([hidden])", { timeout: 12000 }).catch(() => {});
      await p.locator(".kf-menu .body button", { hasText: /^Settings$/ }).first().click(); await p.waitForTimeout(250);
      const pct = await p.$$eval(".kf-menu .body .sliderbox .pct", (es) => es.map((e) => e.textContent));
      t.ok(pct.length >= 4 && pct.every((x) => /^\d+%$/.test(x)), "each volume slider shows its percent", pct.join(" "));
      const close = await p.evaluate(() => document.querySelector(".kf-menu .closex")?.textContent);
      t.ok(close === "‹", "a deeper page's header button goes back", close);
      await p.locator(".kf-menu .closex").click(); await p.waitForTimeout(250);
      await p.locator(".kf-menu .body button", { hasText: /^Characters$/ }).first().click();
      await p.waitForURL(/#characters/, { timeout: 15000 }).catch(() => {});
      t.ok(/#characters/.test(p.url()), "Characters opens the title's Characters page in one press", p.url());
      await p.waitForTimeout(800);
      const title = await p.evaluate(() => ({ foot: document.querySelector(".foot")?.textContent ?? "" }));
      t.ok(/Version \d/.test(title.foot), "the title page names its version", title.foot);
      await closeMenus(p).catch(() => {});
      t.summary = `body ${sizes.body} px, sliders ${pct.join(" ")}`;
    },
  },
];
