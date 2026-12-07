const { open } = require("./lib.cjs");
(async () => {
  for (const spot of ["throne", "tree", "roll", "table", "feast", "helper", "map", "timeline", "stands"]) {
    const { browser, p, bad } = await open("kingdom.html?class=wizard&level=12&at=" + spot);
    try {
      await p.waitForFunction(() => window.__kingdom && window.__kf && window.__kf.ready, null, { timeout: 180000 });
      await p.waitForTimeout(1500);
      await p.keyboard.press("p"); await p.waitForTimeout(900);
      const txt = await p.evaluate(() => document.body.innerText.replace(/\s+/g, " ").slice(0, 260));
      console.log(spot, "=>", txt, "| url", p.url().split("/").pop());
      if (spot === "throne" || spot === "tree") await p.screenshot({ path: "spot_" + spot + ".png" });
    } catch (e) { console.log(spot, "FAIL", e.message.slice(0, 200)); }
    if (bad.length) console.log(spot, "BAD", bad.join("\n"));
    await browser.close();
  }
})();
