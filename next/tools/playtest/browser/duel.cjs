const { open } = require("./lib.cjs");
(async () => {
  const mode = process.argv[2] || "duel";
  const { browser, p, bad } = await open("training.html?mode=" + mode + (process.argv[3] ? "&class=" + process.argv[3] : ""));
  await p.waitForFunction(() => window.__mode && window.__kf && window.__kf.ready, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.screenshot({ path: mode + "_start.png" });
  // real keys first: walk right and attack for 3 s
  const t0 = await p.evaluate(() => [window.__mode.sim.tick, window.__mode.sim.fighters[0].pos.x]);
  await p.keyboard.down("d"); await p.keyboard.down("j"); await p.waitForTimeout(3000); await p.keyboard.up("d"); await p.keyboard.up("j");
  const t1 = await p.evaluate(() => [window.__mode.sim.tick, window.__mode.sim.fighters[0].pos.x, window.__mode.sim.fighters[1].health]);
  console.log("keys:", t0, t1);
  await p.screenshot({ path: mode + "_mid.png" });
  const out = await p.evaluate(() => {
    const m = window.__mode; const orig = m.step.bind(m); let SI = null;
    return new Promise((res) => { m.step = (i) => { SI = i.constructor; m.step = orig; orig(i);
      const log = [];
      for (let t = 0; t < 60 * 600 && m.outcome === ""; t++) {
        const i2 = new SI(); const me = m.sim.fighters[0], foe = m.sim.fighters[1];
        const dx = foe.pos.x - me.pos.x, dy = foe.pos.y - me.pos.y;
        i2.move_x = Math.abs(dx) > 3000 ? Math.sign(dx) : 0; i2.move_y = Math.abs(dy) > 2000 ? Math.sign(dy) : 0;
        i2.auto_flags = 0x7fffffff; i2.normal = (t % 6) < 3; 
        orig(i2); if (t % 20 == 0) m.snapshot();
        if (t % 1800 === 0) log.push(`t${t} round ${m.round} wins ${m.wins} hp ${me.health}/${foe.health}`);
      }
      log.push(`outcome ${m.outcome} wins ${m.wins} round ${m.round} fields ${Object.keys(new SI()).join(",")}`); res(log); }; });
  });
  console.log(out.join("\n"));
  await p.waitForTimeout(800);
  await p.screenshot({ path: mode + "_end.png" });
  // pause menu
  await p.keyboard.press("Escape"); await p.waitForTimeout(400); await p.screenshot({ path: mode + "_pause.png" });
  console.log("pause buttons:", await p.evaluate(() => [...document.querySelectorAll("button.btn")].map((b) => b.textContent).join(" | ")));
  console.log(bad.join("\n"));
  await browser.close();
})();
