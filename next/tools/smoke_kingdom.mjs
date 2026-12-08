// Smoke check for kingdom.html in headless Chromium: walks the courtyard, opens a spot, enters a dungeon and walks it; fails on any page error.
//   node tools/smoke_kingdom.mjs [baseUrl]    (default http://localhost:5173/, run `npm run dev` first)
import { createRequire } from "node:module";
const { chromium } = createRequire(import.meta.url)("playwright");
const base = process.argv[2] ?? "http://localhost:5173/";
const errors = [];
const b = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
p.on("pageerror", (e) => errors.push(e.message));
p.on("console", (m) => { if (m.type() === "error" && !/404|favicon/.test(m.text())) errors.push(m.text()); });
const hold = async (k, ms) => { await p.keyboard.down(k); await p.waitForTimeout(ms); await p.keyboard.up(k); };
const state = () => p.evaluate(() => { const m = window.__kingdom; return { courtyard: !!m.scene?.layout, feet: m.scene?.feet?.() ?? null }; });
await p.goto(`${base}kingdom.html?fresh=1&level=5&at=armory`, { waitUntil: "load" }); // not the Gatekeeper: that address opens the floor picker at once
await p.waitForTimeout(6000);
const a = await state();
await hold("KeyA", 1500); await hold("KeyW", 1000);
const c = await state();
if (!a.courtyard || !c.courtyard || (a.feet.x === c.feet.x && a.feet.y === c.feet.y)) errors.push("the character did not walk the courtyard");
await hold("KeyP", 100); await p.waitForTimeout(1500); // a menu or the Descent opens at a spot
await p.keyboard.press("Escape"); await p.waitForTimeout(500);
await p.goto(`${base}kingdom.html?theme=0&floor=1&seed=7&fresh=1&level=5`, { waitUntil: "load" });
await p.waitForTimeout(6000);
await hold("KeyD", 2000); await hold("KeyS", 1500);
const d = await p.evaluate(() => { const m = window.__kingdom; return !!m.scene?.runner; });
if (!d) errors.push("the dungeon did not start");
await b.close();
if (errors.length) { console.error("SMOKE FAILED:\n" + errors.join("\n")); process.exit(1); }
console.log("smoke ok: courtyard walked, dungeon entered, no page errors");
