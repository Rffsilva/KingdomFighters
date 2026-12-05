// Screenshots of every menu screen from the dev server: node tools/menu_shots.cjs <outdir> [url]
let chromium; try { ({ chromium } = require("playwright")); } catch { ({ chromium } = require("/opt/node-tools/node_modules/playwright")); }
const names = (process.argv[4] ? process.argv[4].split(",") : ["landing", "hub", "armory", "skillBook", "skillTree", "castle", "kingdoms", "party", "settings", "trainer", "weaponMaster", "blacksmith", "gambler", "bank", "info", "creator"]);
(async () => {
  const out = process.argv[2] || "/tmp/shots", url = process.argv[3] || "http://localhost:5199";
  const b = await chromium.launch();
  for (const [tag, vp] of [["desktop", { width: 1280, height: 720 }], ["phone", { width: 390, height: 780 }]]) {
    const p = await b.newPage({ viewport: vp, deviceScaleFactor: 1 });
    p.on("pageerror", (e) => console.log("PAGEERROR", e.message));
    for (const n of names) {
      await p.goto(`${url}/menus.html#${n}`); await p.reload(); await p.waitForSelector("body[data-ready]", { timeout: 20000 }).catch(() => console.log("not ready", n)); await p.waitForTimeout(500);
      if (n === "armory") await p.keyboard.press("ArrowRight"); // exercise pad nav
      await p.screenshot({ path: `${out}/${tag}_${n}.png` });
    }
  }
  await b.close();
})();
