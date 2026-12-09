// Shoots a fighter's moves in the new client tick by tick, as a strip of frames per move (the new client's side of the Godot look book's
// anim_* shots: tools/art_shots.gd `moves`). A headless tab draws about 2 frames a second, so the page is stepped by hand (play.html?hold=1).
//   npx vite --port 5199 &   then   NODE_PATH=/opt/node-tools/node_modules node tools/anim_strip.mjs <out dir> [class=barbarian_war_hammer] [moves=normal,unique,dodge,special_1,walk,idle] [frames=8] [dir=1,1] [url=http://localhost:5199]
// Writes <out>/<class>_<move>_<k>.png and prints one line per move (its length in ticks); `python3 tools/anim_sheet.py <out dir>` joins them into one sheet.
import { createRequire } from "node:module";
import { mkdirSync } from "node:fs";
const require = createRequire(import.meta.url);
const { chromium } = require("playwright");

const [out = "/tmp/anim", ...rest] = process.argv.slice(2);
const arg = Object.fromEntries(rest.map((a) => a.split("=")));
const klass = arg.class ?? "barbarian_war_hammer";
const moves = (arg.moves ?? "normal,unique,dodge,special_1,walk,idle").split(",");
const frames = Number(arg.frames ?? 8);
const dir = (arg.dir ?? "1,1").split(",").map(Number);
const url = arg.url ?? "http://localhost:5199";
const W = 640, H = 480, CELL = 220;
mkdirSync(out, { recursive: true });

const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
const page = await browser.newPage({ viewport: { width: W, height: H } });
page.on("pageerror", (e) => console.log("PAGE ERROR", String(e).slice(0, 300)));
for (const move of moves) {
  await page.goto(`${url}/play.html?class=${klass}&foes=-999&hold=1&view=300${arg.extra ? "&" + arg.extra : ""}`);
  await page.waitForFunction(() => window.__kf?.ready && window.__step, null, { timeout: 120000 });
  const step = (n, press = [], mv = [0, 0]) => page.evaluate(([n, press, mv]) => window.__step(n, press, mv), [n, press, mv]);
  const free = () => page.evaluate(() => { const f = window.__play.sim().fighters[0]; return f.status === 0 || f.status === "FREE" ? true : String(f.status); });
  await step(12, [], dir); // turn to the facing
  await page.waitForTimeout(move === moves[0] ? 5000 : 1500); // the art loads in real time, the steps do not wait for it
  await step(30);          // settle
  const shots = [];
  const shoot = async () => shots.push(await page.screenshot({ clip: { x: W / 2 - CELL / 2, y: H / 2 - CELL / 2 - 30, width: CELL, height: CELL } }));
  let ticks = 0;
  if (move === "walk") { for (; ticks < 40; ticks++) { await step(1, [], dir); await shoot(); } }
  else if (move === "idle") { for (; ticks < 64; ticks += 8) { await step(8); await shoot(); } }
  else {
    await step(1, [move]); await shoot(); ticks = 1;
    const freeAt = await page.evaluate(() => window.__play.sim().fighters[0].status);
    for (; ticks < 150; ticks++) {
      await step(1); await shoot();
      const st = await page.evaluate(() => window.__play.sim().fighters[0].status);
      if (ticks > 2 && st === 0) break;
    }
    for (let k = 0; k < 6; k++) { await step(1); await shoot(); ticks++; } // the settle after the move
    void freeAt;
  }
  const { writeFileSync } = await import("node:fs");
  for (let k = 0; k < frames; k++) writeFileSync(`${out}/${klass}_${move}_${k}.png`, shots[Math.min(shots.length - 1, Math.round((k * (shots.length - 1)) / Math.max(1, frames - 1)))]);
  console.log(`${klass} ${move}: ${ticks} ticks, ${shots.length} shots`);
}
await browser.close();
