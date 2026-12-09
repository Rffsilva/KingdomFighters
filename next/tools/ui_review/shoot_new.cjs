// Screenshots of the new client for an old-versus-new UI review (skill ui-shots): the title, every courtyard stop's menu, the pause pages, a Crypt fight.
// PORT=5199 OUT=/tmp/new node tools/ui_review/shoot_new.cjs [names: courtyard,stop_<spot>,pause,fight,title,new] [desk|phone]; needs `npx vite --port 5199`.
const { chromium } = require("../playwright_any.cjs");
const fs = require("fs");
const BRAIN = fs.readFileSync("" + require("path").join(__dirname, "../hal/brain.js") + "", "utf8");
const base = `http://localhost:${process.env.PORT || 5199}/`;
const OUT = process.env.OUT || "/tmp/new";
const only = process.argv[2] ? process.argv[2].split(",") : null;
(async () => {
  const b = await chromium.launch();
  const sizes = [["desk", { viewport: { width: 1280, height: 720 } }], ["phone", { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 }]];
  for (const [tag, opt] of sizes) {
    if (process.argv[3] && process.argv[3] !== tag) continue;
    const ctx = await b.newContext(opt); await ctx.addInitScript(BRAIN);
    const out = `${OUT}/${tag}/`; fs.mkdirSync(out, { recursive: true });
    const T = tag === "phone" ? "&touch=1" : "";
    const open = async (u) => { const p = await ctx.newPage(); p.on("pageerror", (e) => console.log("PAGEERROR", u, e.message)); await p.goto(base + u); await p.waitForFunction(() => document.body.hasAttribute("data-ready") || (window.__kf?.ready && (!!window.__kingdom || !!window.__mode) && window.__hal?.ready()), null, { timeout: 60000 }).catch(() => console.log("notready", u)); await p.waitForTimeout(800); return p; };
    const shot = (p, n) => p.screenshot({ path: out + n + ".png" });
    const want = (n) => !only || only.includes(n);
    try {
    if (want("title")) { const p = await open("launcher.html"); await shot(p, "title"); await p.close(); }
    if (want("courtyard") || (only && only.some((x) => x.startsWith("stop_")))) {
      const p = await open(`kingdom.html?fresh=1&class=crusader&level=12&first=0${T}`);
      await p.evaluate(() => { window.__kingdom.save.chest.gold = 60000; });
      await shot(p, "courtyard");
      const spots = await p.evaluate(() => window.__hal.spots());
      console.log(tag, "spots", spots.join(","));
      for (const s of spots.filter((x) => !only || only.includes("courtyard") || only.includes("stop_" + x)).filter((x) => !/^(online|arena|duel_pit|duel\d|work_|stands|map|marshal)/.test(x))) {
        if (!(await p.evaluate(() => !!window.__kingdom?.scene).catch(() => false))) { console.log("left page before", s); break; }
        try {
          await p.evaluate((s) => window.__hal.use(s), s); await p.waitForTimeout(500);
          await shot(p, "stop_" + s);
          for (let i = 0; i < 4; i++) { await p.keyboard.press("Escape"); await p.waitForTimeout(150); if (!(await p.$(".kf-menu:not([hidden])"))) break; }
          if (await p.$(".kf-menu:not([hidden])")) { await p.keyboard.press("Escape"); await p.waitForTimeout(200); }
        } catch (e) { console.log("ERR", s, e.message.slice(0, 200)); }
      }
      await p.close();
    }
    if (want("pause")) {
      const p = await open(`kingdom.html?fresh=1&class=crusader&level=12&first=0${T}`);
      await p.keyboard.press("Escape"); await p.waitForTimeout(600); await shot(p, "pause");
      const labels = await p.$$eval(".kf-menu:not([hidden]) .body button", (bs) => bs.map((x) => x.textContent.trim()));
      console.log("pause:", labels.join(" | "));
      for (const l of labels) {
        if (/resume|restart|leave|title|quit|back to|new/i.test(l)) continue;
        const btn = p.locator(".kf-menu:not([hidden]) .body button", { hasText: l }).first(); if (!(await btn.count())) continue;
        await btn.click(); await p.waitForTimeout(500); await shot(p, "pause_" + l.toLowerCase().replace(/\W+/g, "_"));
        await p.keyboard.press("Escape"); await p.waitForTimeout(300);
        if (!(await p.$(".kf-menu:not([hidden])"))) { await p.keyboard.press("Escape"); await p.waitForTimeout(400); }
      }
      await p.close();
    }
    if (want("fight")) {
      const p = await open(`kingdom.html?fresh=1&class=crusader&level=12&theme=0&floor=1&seed=12${T}`);
      await shot(p, "fight_start");
      await p.evaluate(() => window.__hal.fight(600, "normal")).catch((e) => console.log("fight", e.message.slice(0, 100)));
      await p.waitForTimeout(800); await shot(p, "fight_mid");
      await p.close();
    }
    if (want("new")) {
      const p = await open(`kingdom.html?fresh=1${T}`); await shot(p, "first_fight"); await p.close();
      const q = await open(`menus.html#creator`); await shot(q, "creator"); await q.close();
    }
    for (const pg of ["survivor", "world", "training", "tutorial", "online", "hub"]) if (want(pg)) { const p = await open(pg + ".html" + (T ? "?" + T.slice(1) : "")); await shot(p, "page_" + pg); await p.close(); }
    } catch (e) { console.log("FATAL", tag, e.message.slice(0, 300)); }
    await ctx.close();
  }
  await b.close();
})();
