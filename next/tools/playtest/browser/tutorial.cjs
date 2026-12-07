const { open } = require("./lib.cjs");
(async () => {
  const { browser, p, bad } = await open("tutorial.html?lesson=0");
  await p.waitForFunction(() => window.__tutorial && window.__tutorial.runner, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.screenshot({ path: "tut0.png" });
  const res = await p.evaluate(() => {
    const m = window.__tutorial, out = [];
    const SI = m.runner.sim.fighters ? null : null;
    for (let i = 0; i < m.count; i++) {
      m.select(i);
      const L = m.lesson, steps = L.steps.length;
      for (let s = 0; s < steps; s++) {
        try {
          // jump to step s
          const R = m.runner.constructor;
          m.runner = new R(L, s);
          if (!m.hasDemo()) { out.push(`${i} ${L.title} step ${s}: NO DEMO (${L.steps[s].instruction})`); continue; }
          m.playDemo();
          let ok = false;
          for (let t = 0; t < 4000 && m.demo; t++) { m.step(null); if (m.demoDoneAt >= 0) ok = true; }
          m.snapshot();
          if (!ok) out.push(`${i} ${L.title} step ${s}: DEMO DID NOT COMPLETE (${L.steps[s].instruction})`);
        } catch (e) { out.push(`${i} ${L.title} step ${s}: THROW ${e.message} ${(e.stack||"").split("\n").slice(1,4).join(" | ")}`); }
      }
    }
    out.push("lessons " + m.count);
    return out;
  });
  console.log(res.join("\n")); console.log(bad.join("\n"));
  await browser.close();
})();
