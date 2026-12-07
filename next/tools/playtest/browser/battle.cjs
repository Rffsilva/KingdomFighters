const { open } = require("./lib.cjs");
(async () => {
  const q = process.argv[2] || "";
  const { browser, p, bad } = await open("battles.html" + q);
  await p.waitForFunction(() => window.__mode && window.__kf && window.__kf.ready, null, { timeout: 180000 });
  await p.waitForTimeout(2500);
  await p.screenshot({ path: "battle_start.png" });
  await p.keyboard.press("r"); await p.waitForTimeout(300);
  await p.keyboard.down("s"); await p.keyboard.down("j"); await p.waitForTimeout(4000); await p.keyboard.up("s"); await p.keyboard.up("j");
  await p.screenshot({ path: "battle_mid.png" });
  const out = await p.evaluate(() => {
    const m = window.__mode; const orig = m.step.bind(m);
    return new Promise((res) => { m.step = (i) => { const SI = i.constructor; m.step = orig; orig(i);
      const log = []; const t0 = performance.now();
      try {
      for (let t = 0; t < 60 * 1200 && !m.run.is_over(); t++) {
        const i2 = new SI(); const me = m.sim.fighters[0];
        let best = null, bd = 1e18;
        for (const f of m.sim.fighters) { if (f === me || f.stats.team === me.stats.team || f.health <= 0 || f.dormant) continue; const d = Math.hypot(f.pos.x - me.pos.x, f.pos.y - me.pos.y); if (d < bd) { bd = d; best = f; } }
        if (best && bd > 6000) { const a = Math.atan2(best.pos.y - me.pos.y, best.pos.x - me.pos.x); i2.move_dir = ((Math.round(a / (Math.PI / 4)) % 8) + 8) % 8; }
        i2.auto_flags = 0x7fffffff;
        orig(i2); if (t % 30 == 0) m.snapshot();
        if (t % 3600 === 0) log.push(`t${t} kills ${m.run.kills} hp ${me.health} wave ${m.run.wave} fighters ${m.sim.fighters.length} ms ${Math.round(performance.now()-t0)}`);
      } } catch (e) { log.push("THROW " + e.message + " " + (e.stack||"").split("\n").slice(1,5).join(" | ")); }
      orig(new SI());
      log.push(`over ${m.run.is_over()} won ${m.run.won} lost ${m.run.lost} reason ${m.run.lost_reason} kills ${m.run.kills} tick ${m.sim.tick}`); log.push(...m.log.slice(-8)); res(log); }; });
  });
  console.log(out.join("\n"));
  await p.waitForTimeout(1000);
  await p.screenshot({ path: "battle_end.png" });
  console.log("buttons:", await p.evaluate(() => [...document.querySelectorAll("button")].map((b) => b.textContent).join(" | ")));
  console.log(bad.join("\n"));
  await browser.close();
})();
