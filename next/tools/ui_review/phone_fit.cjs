// Phone menus measure (UI review batch 3, row 24): opens every courtyard stop's menu and every pause page and measures the window in the DOM
// (tools/ui_review/fit_probe.js): fits the viewport, what scrolls, the card visible with a tile focused, controls under 40 px, text under 13 px, cut-off.
// PORT=5204 [VIEW=phone|portrait|desk] [ONLY=armory,settings] node tools/ui_review/phone_fit.cjs
const { chromium } = require("../playwright_any.cjs");
const fs = require("fs"), path = require("path");
const BRAIN = fs.readFileSync(path.join(__dirname, "../hal/brain.js"), "utf8");
const PROBE = fs.readFileSync(path.join(__dirname, "fit_probe.js"), "utf8").replace(/^\/\/.*\n/gm, "");
const base = `http://localhost:${process.env.PORT || 5204}/`;
const view = process.env.VIEW || "phone";
const only = process.env.ONLY ? process.env.ONLY.split(",") : null;
const SKIP_STOP = /^(tree|online|arena|duel_pit|duel\d|work_|stands|map|marshal|hearth|feast)/;
const SIZES = { phone: { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true }, portrait: { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true }, desk: { viewport: { width: 1280, height: 720 } } };
const issues = [];
const report = (name, m) => {
  if (!m) { console.log(name, "no menu"); issues.push(`${name}: no menu opened`); return; }
  const bad = [];
  if (!m.fitsViewport) bad.push(`window ${m.win.join(",")} outside ${m.view.join("x")}`);
  if (m.docScroll) bad.push("page scrolls");
  if (m.hCut.length) bad.push("cut off: " + m.hCut.join(" "));
  if (m.small.length && m.touch) bad.push(`${m.small.length} controls under 40 px: ` + m.small.slice(0, 4).join(" "));
  if (m.text13.length) bad.push("text under 13 px: " + m.text13.join(" "));
  if (m.card && !m.card.some((c) => c.ok)) bad.push("card not visible: " + JSON.stringify(m.card[0]));
  if (m.bodyH < 120) bad.push(`body only ${m.bodyH} px high`);
  console.log(`${name} [${m.title}] hdr ${m.headerH} body ${m.bodyH} scroll: ${m.scrollers.join(" ; ") || "none"}${bad.length ? "  !! " + bad.join(" | ") : ""}`);
  if (bad.length) issues.push(`${name} [${m.title}]: ${bad.join(" | ")}`);
};
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext(SIZES[view]); await ctx.addInitScript(BRAIN);
  const T = view !== "desk" ? "&touch=1" : "";
  const open = async () => { const p = await ctx.newPage(); p.on("pageerror", (e) => issues.push("PAGEERROR " + e.message.slice(0, 120))); await p.goto(base + `kingdom.html?fresh=1&class=crusader&level=12&first=0${T}`); await p.waitForFunction(() => !!window.__kingdom?.scene && window.__hal?.ready(), null, { timeout: 60000 }).catch(() => issues.push("no scene")); await p.waitForTimeout(700); await p.evaluate(() => { window.__kingdom.save.chest.gold = 60000; }); return p; };
  const closeAll = async (p) => { for (let i = 0; i < 5; i++) { if (!(await p.$(".kf-menu:not([hidden])"))) break; await p.keyboard.press("Escape"); await p.waitForTimeout(150); } };
  // A tile focused (touch: tap it), then measure again: the card must show beside or above the list.
  const measure = async (p) => {
    const m = await p.evaluate(`(${PROBE})()`);
    if (!m) return m;
    const tile = await p.$(".kf-menu:not([hidden]) .body .tile[data-f], .kf-menu:not([hidden]) .body .gl-item[data-f], .kf-menu:not([hidden]) .body .qrow[data-f]");
    if (tile) { await tile.focus().catch(() => {}); await p.waitForTimeout(150); const m2 = await p.evaluate(`(${PROBE})()`); if (m2) { m2.card = m2.card; return m2; } }
    return m;
  };
  if (view === "portrait") {
    // Upright, a play page shows the "turn your phone" card over its menus: the menus are measured on the dev gallery (menus.html#name) and the title page.
    for (const n of ["armory", "skillBook", "skillTree", "castle", "trainer", "weaponMaster", "blacksmith", "bank", "info", "creator"]) {
      if (only && !only.includes(n)) continue;
      const q = await ctx.newPage(); await q.goto(base + `menus.html?class=crusader#${n}`); await q.waitForFunction(() => document.body.hasAttribute("data-ready"), null, { timeout: 30000 }).catch(() => {}); await q.waitForTimeout(700);
      report("gallery " + n, await measure(q)); await q.close();
    }
    for (const n of ["main", "characters", "modes"]) { const q = await ctx.newPage(); await q.goto(base + `launcher.html#${n}`); await q.waitForTimeout(900); const m = await q.evaluate(() => ({ sw: document.documentElement.scrollWidth, w: innerWidth })); console.log("title", n, m.sw > m.w + 1 ? "!! scrolls sideways " + m.sw : "fits"); if (m.sw > m.w + 1) issues.push(`title ${n}: page is wider than the screen (${m.sw} > ${m.w})`); await q.close(); }
    await b.close(); console.log(`\n== ${view}: ${issues.length} findings`); for (const o of issues) console.log(o); return;
  }
  let p = await open(); await closeAll(p);
  const spots = (await p.evaluate(() => window.__hal.spots())).filter((x) => !SKIP_STOP.test(x));
  for (const s of spots) {
    if (only && !only.includes(s)) continue;
    if (!(await p.evaluate(() => !!window.__kingdom?.scene).catch(() => false))) p = await open();
    await closeAll(p); await p.evaluate((s) => window.__hal.use(s), s).catch(() => {}); await p.waitForTimeout(500);
    report("stop " + s, await measure(p)); await closeAll(p);
  }
  p = await open(); await closeAll(p); await p.keyboard.press("Escape"); await p.waitForTimeout(600);
  const labels = await p.$$eval(".kf-menu:not([hidden]) .body button", (bs) => bs.map((x) => x.textContent.trim()));
  report("pause", await measure(p));
  for (const l of labels) {
    if (only && !only.includes(l.toLowerCase())) continue;
    if (/resume|restart|leave|title|quit|back to|new/i.test(l)) continue;
    if (!(await p.$(".kf-menu:not([hidden])"))) { await p.keyboard.press("Escape"); await p.waitForTimeout(500); }
    const btn = p.locator(".kf-menu:not([hidden]) .body button", { hasText: l }).first(); if (!(await btn.count())) continue;
    await btn.click(); await p.waitForTimeout(500);
    if (!(await p.$(".kf-menu:not([hidden])"))) { console.log("pause", l, "left the menu"); p = await open(); await p.keyboard.press("Escape"); await p.waitForTimeout(600); continue; }
    report("pause " + l, await measure(p));
    await p.keyboard.press("Escape"); await p.waitForTimeout(300);
  }
  await b.close();
  console.log(`\n== ${view}: ${issues.length} findings`);
  for (const o of issues) console.log(o);
})();
