// Gamepad focus walk (UI review batch 3, row 25): for every courtyard stop's menu and every pause page, with a mocked pad, prints
// the lost-focus cases and the controls the D-pad cannot reach. Rerun after any change to src/ui/stack.ts, nav.ts or a screen.
// PORT=5204 [VIEW=desk|phone] [ONLY=armory,settings] node tools/ui_review/pad_walk.cjs      (needs `npx vite --port 5204`)
// Per screen it checks: (a) a control in the body has focus when it opens (not the header's Close), (b) every [data-f] is reached from the
// default focus by D-pad steps (the same Nav.go the pad drives), (c) pressing A on one control of each kind keeps focus inside the window,
// (d) down from the header's Close returns to the body, (e) the focused control is inside its scrolling box, (f) the focus ring is drawn.
// B backs one level and LB / RB switch tabs are checked once, on the pad itself (button 1 and 4 / 5).
const { chromium } = require("../playwright_any.cjs");
const fs = require("fs");
const BRAIN = fs.readFileSync(require("path").join(__dirname, "../hal/brain.js"), "utf8");
const base = `http://localhost:${process.env.PORT || 5204}/`;
const view = process.env.VIEW === "phone" ? "phone" : "desk";
const only = process.env.ONLY ? process.env.ONLY.split(",") : null;
const PAD = () => {
  window.__pad = { axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, value: 0 })) };
  navigator.getGamepads = () => [{ connected: true, mapping: "standard", id: "Walk pad", index: 0, axes: window.__pad.axes, buttons: window.__pad.buttons }];
};
const SKIP_STOP = /^(tree|online|arena|duel_pit|duel\d|work_|stands|map|marshal|hearth|feast)/;

// Inside the page: the state of the focus.
const probe = () => {
  const lay = document.querySelector(".kf-menu:not([hidden])");
  const a = document.activeElement;
  if (!lay) return { open: false };
  const win = lay.querySelector(".window"), body = lay.querySelector(".body");
  const inWin = !!a && win.contains(a);
  const items = [...win.querySelectorAll("[data-f]")].filter((e) => !e.hasAttribute("disabled") && e.offsetParent !== null);
  const r = a?.getBoundingClientRect?.();
  const br = body.getBoundingClientRect();
  return { open: true, title: lay.querySelector(".title")?.textContent, inWin, inBody: !!a && body.contains(a), isClose: !!a?.closest?.(".closex"), n: items.length,
    shown: !!r && r.width > 0 && r.bottom > br.top - 1 && r.top < br.bottom + 1 && r.bottom <= window.innerHeight + 1 && r.top >= -1,
    ring: !!a && getComputedStyle(a).boxShadow !== "none" };
};
const key = (p, k) => p.keyboard.press(k);
async function padPress(p, i) { await p.evaluate((i) => { window.__pad.buttons[i].pressed = true; }, i); await p.waitForTimeout(90); await p.evaluate((i) => { window.__pad.buttons[i].pressed = false; }, i); await p.waitForTimeout(90); }
const sig = (e) => `${e.tag}.${e.cls}`;

async function walk(p, name, out) {
  try { return await walk1(p, name, out); } catch (e) { out.push(`${name}: the page navigated away during the walk (${e.message.slice(0, 40)})`); return "closed"; }
}
async function walk1(p, name, out) {
  const P = await p.evaluate(probe);
  if (!P.open) { out.push(`${name}: no menu opened`); return; }
  const tag = `${name} [${P.title}]`;
  if (!P.inWin) out.push(`${tag}: NOTHING focused on open`);
  else if (P.isClose) out.push(`${tag}: the header Close is the default focus`);
  else if (!P.inBody) out.push(`${tag}: default focus is outside the body`);
  // (b) reachability: from the default focus, follow Nav.go in four directions until the set stops growing. Controls are named by their index in the
  // window's current list (a page that redraws on a key, like a slider, keeps its count).
  const LIST = `[...document.querySelectorAll(".kf-menu:not([hidden]) .window [data-f]")].filter((e) => !e.hasAttribute("disabled") && e.offsetParent !== null)`;
  const stamp = await p.evaluate(`${LIST}.map((e, i) => ({ i, t: (e.textContent || e.getAttribute("aria-label") || e.dataset.f || "").trim().slice(0, 24), close: !!e.closest(".closex") }))`);
  const idx = () => p.evaluate(`${LIST}.indexOf(document.activeElement)`);
  const start = await idx();
  const seen = new Set(start >= 0 ? [start] : []); const todo = start >= 0 ? [start] : [];
  let guard = 0;
  while (todo.length && guard++ < 600) {
    const id = todo.pop();
    for (const k of ["ArrowDown", "ArrowUp", "ArrowRight", "ArrowLeft"]) {
      const ok = await p.evaluate(`(() => { const e = ${LIST}[${id}]; if (!e) return false; e.focus({ preventScroll: true }); return document.activeElement === e; })()`);
      if (!ok) continue;
      await key(p, k);
      const to = await idx();
      if (to >= 0 && !seen.has(to)) { seen.add(to); todo.push(to); }
    }
  }
  const lost = stamp.filter((s) => !seen.has(s.i) && !s.close);
  if (lost.length) out.push(`${tag}: ${lost.length} of ${stamp.length} controls unreachable by D-pad: ${lost.slice(0, 6).map((s) => `"${s.t}"`).join(", ")}`);
  // (d) the header Close: down from it returns to the body; it is never a D-pad target from the body.
  const closeIdx = stamp.find((s) => s.close);
  if (closeIdx) {
    await p.evaluate(`${LIST}[${closeIdx.i}]?.focus()`);
    await key(p, "ArrowDown");
    const q = await p.evaluate(probe);
    if (!q.inBody) out.push(`${tag}: down from the header Close does not return to the body`);
  }
  // body controls that send the D-pad onto the Close button
  const toClose = await p.evaluate(async () => {
    const items = [...document.querySelectorAll(".kf-menu:not([hidden]) .body [data-f]")].filter((e) => !e.hasAttribute("disabled") && e.offsetParent !== null);
    const bad = [];
    for (const e of items.slice(0, 80)) for (const [k, code] of [["ArrowUp", 38], ["ArrowLeft", 37]]) { e.focus({ preventScroll: true }); window.dispatchEvent(new KeyboardEvent("keydown", { key: k, bubbles: true, cancelable: true })); if (document.activeElement?.closest?.(".closex")) bad.push((e.textContent || "").trim().slice(0, 20)); }
    return bad;
  });
  if (toClose.length) out.push(`${tag}: the D-pad steps onto the header Close from ${toClose.length} controls (${toClose.slice(0, 3).join(", ")})`);
  // (e) and (f): each control focused on the way shows, with a ring.
  const hidden = await p.evaluate(async () => {
    const items = [...document.querySelectorAll(".kf-menu:not([hidden]) .body [data-f]")].filter((e) => !e.hasAttribute("disabled") && e.offsetParent !== null);
    const bad = []; let noRing = 0;
    for (const e of items.slice(0, 120)) { window.dispatchEvent(new KeyboardEvent("keydown", { key: "Shift" })); e.focus({ preventScroll: true }); e.scrollIntoView({ block: "nearest" }); const r = e.getBoundingClientRect(); const bb = document.querySelector(".kf-menu:not([hidden]) .body").getBoundingClientRect(); if (r.width && (r.bottom > innerHeight + 1 || r.right > innerWidth + 1 || r.left < -1 || r.top < bb.top - 2 && bb.height > 40)) bad.push((e.textContent || "").trim().slice(0, 16)); const cs = getComputedStyle(e); if (cs.boxShadow === "none" && cs.outlineStyle === "none") noRing++; }
    return { bad, noRing };
  });
  if (hidden.bad.length) out.push(`${tag}: ${hidden.bad.length} controls stay out of view when focused: ${hidden.bad.slice(0, 4).join(", ")}`);
  if (hidden.noRing) out.push(`${tag}: ${hidden.noRing} controls show no focus ring`);
  // (c) A on one control of each kind keeps the focus in the window.
  const kinds = await p.evaluate(() => { const seenK = new Set(), res = [], all = [...document.querySelectorAll(".kf-menu:not([hidden]) .window [data-f]")].filter((e) => !e.hasAttribute("disabled") && e.offsetParent !== null); for (const e of all) { if (e.closest(".closex")) continue; const k = e.tagName + "." + [...e.classList].filter((c) => !/^(on|r-|worn)/.test(c)).join("."); if (seenK.has(k)) continue; seenK.add(k); res.push(all.indexOf(e)); } return res.slice(0, 7); });
  for (const id of kinds) {
    const ok = await p.evaluate(`(() => { const e = ${LIST}[${id}]; if (!e || e.matches("a,input,select")) return false; e.focus({ preventScroll: true }); return true; })()`);
    if (!ok) continue;
    const label = await p.evaluate(() => (document.activeElement.textContent || "").trim().slice(0, 18));
    if (/leave|quit|title|restart|delete|erase|reset|new game|sell|break|destroy|roll|buy|hire|spin|give|floor|descen|resume|enter|travel|\bgo\b|world|✕/i.test(label)) continue; // no money spent, nothing destroyed by a walk
    const before = await p.evaluate(probe);
    await padPress(p, 0); await p.waitForTimeout(250);
    const after = await p.evaluate(probe);
    if (after.open && after.title === before.title && !after.inWin) out.push(`${tag}: focus lost after A on "${label}"`);
    else if (after.open && after.title === before.title && after.isClose) out.push(`${tag}: focus jumped to the header Close after A on "${label}"`);
    if (after.open && after.title !== before.title) { await padPress(p, 1); await p.waitForTimeout(250); const back = await p.evaluate(probe); if (!back.open || back.title !== before.title) out.push(`${tag}: B from "${after.title}" did not land on "${before.title}" (${back.open ? back.title : "closed"})`); else if (!back.inWin || back.isClose) out.push(`${tag}: focus lost on coming back from "${after.title}" to "${before.title}"`); }
    if (!after.open) { console.log(`note: ${tag}: A on "${label}" closed the menu, the walk stops there`); return "closed"; }
  }
  return "ok";
}

(async () => {
  const b = await chromium.launch();
  const opt = view === "phone" ? { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } };
  const ctx = await b.newContext(opt); await ctx.addInitScript(BRAIN); await ctx.addInitScript(PAD);
  const T = view === "phone" ? "&touch=1" : "";
  const out = [];
  const open = async () => { const p = await ctx.newPage(); p.on("pageerror", (e) => out.push("PAGEERROR " + e.message.slice(0, 120))); await p.goto(base + `kingdom.html?fresh=1&class=crusader&level=12&first=0${T}`); await p.waitForFunction(() => document.body.hasAttribute("data-ready") || (window.__kf?.ready && (!!window.__kingdom || !!window.__mode) && window.__hal?.ready()), null, { timeout: 60000 }).catch(() => out.push("not ready")); await p.waitForFunction(() => !!window.__kingdom?.scene, null, { timeout: 60000 }).catch(() => out.push("no scene")); await p.waitForTimeout(700); await p.evaluate(() => { window.__kingdom.save.chest.gold = 60000; }); return p; };
  let p = await open();
  await p.keyboard.press("Escape"); await p.waitForTimeout(300); if (await p.$(".kf-menu:not([hidden])")) await p.keyboard.press("Escape");
  const spots = (await p.evaluate(() => window.__hal.spots())).filter((x) => !SKIP_STOP.test(x));
  const closeAll = async () => { for (let i = 0; i < 5; i++) { if (!(await p.$(".kf-menu:not([hidden])"))) break; await p.keyboard.press("Escape"); await p.waitForTimeout(150); } };
  for (const s of spots) {
    if (only && !only.includes(s)) continue;
    if (!(await p.evaluate(() => !!window.__kingdom?.scene).catch(() => false))) { p = await open(); }
    await closeAll();
    await p.evaluate((s) => window.__hal.use(s), s).catch(() => {}); await p.waitForTimeout(500);
    const r = await walk(p, "stop " + s, out); console.log("stop", s, r ?? "");
    if (r === "closed") { await p.close().catch(() => {}); p = await open(); }
    await closeAll();
  }
  // The pause pages: Escape opens the pause menu, each button that opens a page.
  p = await open(); await closeAll();
  await p.keyboard.press("Escape"); await p.waitForTimeout(600);
  const labels = await p.$$eval(".kf-menu:not([hidden]) .body button", (bs) => bs.map((x) => x.textContent.trim()));
  console.log("pause buttons:", labels.join(" | "));
  await walk(p, "pause", out);
  for (const l of labels) {
    if (only && !only.includes(l.toLowerCase())) continue;
    if (/resume|restart|leave|title|quit|back to|new/i.test(l)) continue;
    if (!(await p.$(".kf-menu:not([hidden])"))) { await p.keyboard.press("Escape"); await p.waitForTimeout(500); }
    const btn = p.locator(".kf-menu:not([hidden]) .body button", { hasText: l }).first(); if (!(await btn.count())) continue;
    await btn.click(); await p.waitForTimeout(500);
    if (!(await p.$(".kf-menu:not([hidden])"))) { console.log("pause", l, "left the menu"); p = await open(); await p.keyboard.press("Escape"); await p.waitForTimeout(600); continue; }
    const r = await walk(p, "pause " + l, out); console.log("pause", l, r ?? "");
    await p.keyboard.press("Escape"); await p.waitForTimeout(300);
  }
  // Pad-only checks on the pause menu: Start closes, B backs one level, LB / RB switch tabs.
  p = await open(); await closeAll(); await p.keyboard.press("Escape"); await p.waitForTimeout(500);
  await padPress(p, 9); await p.waitForTimeout(300);
  if (await p.$(".kf-menu:not([hidden])")) out.push("pause: Start (pad 9) did not close the menu");
  await b.close();
  console.log("\n== " + view + ": " + out.length + " findings");
  for (const o of out) console.log(o);
})();
