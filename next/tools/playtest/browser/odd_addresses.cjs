const { chromium } = require('playwright');
const base = process.env.KF_BASE || 'http://localhost:5199/';
const urls = [
  'kingdom.html?theme=99&floor=1', 'kingdom.html?theme=0&floor=9', 'kingdom.html?theme=-1&floor=0', 'kingdom.html?theme=abc&floor=x&seed=zz',
  'kingdom.html?class=zzz&level=5', 'kingdom.html?class=wizard&level=0', 'kingdom.html?class=wizard&level=999', 'kingdom.html?at=nowhere',
  'kingdom.html?deep=99', 'kingdom.html?deep=0', 'kingdom.html?depth=3', 'kingdom.html?depth=99',
  'survivor.html?class=zzz', 'survivor.html?class=monk&level=-3', 'survivor.html?seed=abc',
  'world.html?land=nope', 'world.html?class=zzz&level=40', 'world.html?land=scrapmoor&seed=x', 'world.html?arena=nope',
  'training.html?class=zzz', 'training.html?weapon=nope', 'tutorial.html?lesson=99', 'tutorial.html?lesson=abc',
  'launcher.html#nowhere', 'online.html?join=badcode', 'online.html?kf_server=ws://localhost:1', 'hub.html', 'menus.html#nope',
];
(async () => {
  const b = await chromium.launch();
  for (const u of urls) {
    const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } });
    const p = await ctx.newPage();
    const errs = [];
    p.on('pageerror', (e) => errs.push('PAGEERR ' + String(e.message).slice(0, 200)));
    p.on('console', (m) => { if (m.type() === 'error' && !/art\/|404|Failed to load resource/.test(m.text())) errs.push('CONSOLE ' + m.text().slice(0, 200)); });
    try { await p.goto(base + u, { timeout: 30000 }); } catch (e) { errs.push('GOTO ' + e.message.slice(0, 80)); }
    await p.waitForTimeout(6000);
    const st = await p.evaluate(() => ({ mode: !!window.__mode, kind: window.__hal?.kind?.(), txt: document.body.innerText.slice(0, 140).replace(/\n/g, ' | '), canv: document.querySelectorAll('canvas').length })).catch((e) => ({ err: String(e).slice(0, 100) }));
    console.log(u, JSON.stringify(st), errs.slice(0, 3).join(' ;; '));
    await ctx.close();
  }
  await b.close();
})();
