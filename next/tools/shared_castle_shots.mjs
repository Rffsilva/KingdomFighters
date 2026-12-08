// Shots of the shared castle's signs in kingdom.html (docs/design/shared-castle.md): a lived-in Kingdom is shown and the camera stands at each group.
//   node tools/shared_castle_shots.mjs <out dir> [baseUrl]    (default http://localhost:5173/, run `npm run dev` first)
import { createRequire } from "node:module";
const { chromium } = createRequire(import.meta.url)("./playwright_any.cjs");
const out = process.argv[2] ?? "/tmp/shots", base = process.argv[3] ?? "http://localhost:5173/";
const now = Math.floor(Date.now() / 1000), H = 3600;
const line = (who, what, mins, amount = 40) => ({ who, kind: "work", amount, what, at: now - mins * 60 });
export const LIVED_IN = {
  treasury: 5200, renown: 27000 * 70, claimed: {},
  goods: { food: 260, timber: 180, stone: 90 }, buildings: { keep: 3, farm: 2, lumber_camp: 2, quarry: 1 },
  army: { grunt: 24, archer: 8, champion: 3 }, siege_kits: 3, tempered: 2,
  feasts: [{ dish: "roast", servings: 6, cook: "Marta" }],
  orders: [{ kind: "castle", id: "barracks", level: 4, plot: -1, base: 7200, start: now - H, end: now + H, paid: { timber: 0, stone: 0, gold: 0 } }],
  ledger: [line("Ana", "The threshing floor", 300), line("Rui", "The woodyard", 95), line("Marta", "The stoneyard", 40), line("Rui", "The fish pond", 25), line("Ana", "The armourer's bench", 600),
    line("Marta", "The forge", 12), line("Ana", "The merchant's stall gold", 200, 320), { who: "Rui", kind: "gift", amount: 1000, what: "", at: now - 7 * H }],
  deeds: [{ who: "Ana", kind: "boss", what: "Grubnash the Fat", at: now - 30 * H, times: 2 }, { who: "Rui", kind: "boss", what: "Horned Maw", at: now - 20 * H, times: 1 },
    { who: "Marta", kind: "deep", what: "Depth 3", at: now - 9 * H, times: 1 }, { who: "Ana", kind: "god", what: "Gor'Thak", at: now - 5 * H, times: 1 },
    { who: "Rui", kind: "land", what: "scrapmoor farmland", at: now - 3 * H, times: 1 }, { who: "Marta", kind: "boss", what: "The Bone Warden", at: now - 2 * H, times: 1 }],
  map: { held: [0, 1, 3, 6, 12, 13, 14, 15] },
  work: { "7": { week: { w: Math.floor(now / 604800), name: "Rui", renown: 5200, goods: 340, built: 900, feasts: 0, gold: 0, kits: 0, steel: 0 }, shift: { yard: "work_lumber", start: now - H, ends: now + 4 * H }, session: {}, carry: {} },
    "9": { week: { w: Math.floor(now / 604800), name: "Marta", renown: 3100, goods: 90, built: 0, feasts: 2, gold: 0, kits: 0, steel: 2 }, shift: {}, session: { yard: "work_forge", start: now - 300, last: now - 20 }, carry: {} },
    "4": { week: { w: Math.floor(now / 604800), name: "Ana", renown: 8800, goods: 120, built: 0, feasts: 0, gold: 320, kits: 3, steel: 0 }, shift: {}, session: {}, carry: {} } },
};
const VIEWS = { yards: [-720, -330], yards_west: [-940, -260], square: [0, 120], gate_road: [0, 620], keep_steps: [0, -400], market: [1040, 300], muster: [-420, 330], board: [112, 380] };
if (process.argv[1].endsWith("shared_castle_shots.mjs")) {
  const errors = [];
  const b = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: Number(process.env.DSF ?? 1) });
  p.on("pageerror", (e) => errors.push(e.message));
  await p.goto(`${base}kingdom.html?fresh=1&level=12`, { waitUntil: "load" });
  await p.waitForFunction(() => window.__kingdom?.scene?.layout, null, { timeout: 60000 });
  await p.waitForTimeout(3000);
  for (const [name, at] of Object.entries(VIEWS)) {
    if (process.env.ONLY && !process.env.ONLY.split(",").includes(name)) continue;
    await p.evaluate(([realm, at, empty]) => { const m = window.__kingdom; m.showKingdom(empty ? null : realm); m.scene.hold({ x: at[0], y: at[1] }); }, [LIVED_IN, at, process.env.EMPTY === "1"]);
    await p.waitForTimeout(2600);
    await p.screenshot({ path: `${out}/${name}${process.env.EMPTY === "1" ? "_empty" : ""}.png` });
  }
  await b.close();
  if (errors.length) { console.error("PAGE ERRORS:\n" + errors.join("\n")); process.exit(1); }
  console.log("shots in", out);
}
