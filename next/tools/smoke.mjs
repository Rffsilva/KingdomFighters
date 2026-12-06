// `npm run smoke`: the whole-site smoke test. Builds the site (SKIP_BUILD=1 reuses next/site, SKIP_DATA=1 reuses next/data), serves it under
// /KingdomFighters/next/ like GitHub Pages, opens every page the launcher links in headless Chromium (desktop, then a phone in landscape
// with touch), and fails on a page error, a console error or a failed request for a file that should exist. A pad check opens each page's pause
// menu with a mocked gamepad (Start must open it and keep it open, the d-pad must move focus). Screenshots: next/build/smoke/<page>-<device>.png.
//   KNOWN_404=regex  requests matching it are reported but do not fail (default: none)
import { execFileSync } from "node:child_process";
import { createServer } from "node:http";
import { createReadStream, existsSync, mkdirSync, readFileSync, rmSync, statSync } from "node:fs";
import { extname, join, normalize } from "node:path";
import { createRequire } from "node:module";

const root = new URL("..", import.meta.url).pathname;
const site = join(root, "site");
const out = join(root, "build/smoke");
const PREFIX = "/KingdomFighters/next/";
const known = process.env.KNOWN_404 ? new RegExp(process.env.KNOWN_404) : null;

if (!process.env.SKIP_BUILD) execFileSync("node", ["tools/build_site.mjs"], { cwd: root, stdio: "inherit", env: process.env });
if (!existsSync(join(site, "index.html"))) { console.error("no site/ (run npm run site)"); process.exit(2); }

// The pages: every ready mode in the launcher's registry, plus the launcher and the menus page.
const reg = readFileSync(join(root, "src/modes/registry.ts"), "utf8");
const pages = new Set(["index.html"]);
for (const m of reg.matchAll(/href:\s*"([^"]+)",\s*ready:\s*true/g)) pages.add(m[1]);
for (const extra of ["tutorial.html?lesson=1"]) pages.add(extra);

const MIME = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".json": "application/json", ".png": "image/png", ".webp": "image/webp", ".ogg": "audio/ogg", ".gz": "application/gzip", ".webmanifest": "application/manifest+json", ".ttf": "font/ttf", ".bank": "application/octet-stream" };
const server = createServer((req, res) => {
  const u = decodeURIComponent((req.url ?? "").split("?")[0]);
  if (!u.startsWith(PREFIX)) { res.statusCode = 404; res.end(); return; }
  let f = normalize(join(site, u.slice(PREFIX.length) || "index.html"));
  if (!f.startsWith(site) || !existsSync(f) || statSync(f).isDirectory()) { res.statusCode = 404; res.end("not found"); return; }
  res.setHeader("Content-Type", MIME[extname(f)] ?? "application/octet-stream");
  createReadStream(f).pipe(res);
});
await new Promise((r) => server.listen(0, r));
const base = `http://localhost:${server.address().port}${PREFIX}`;

const require = createRequire(import.meta.url);
let pw;
try { pw = require("playwright"); } catch { pw = createRequire("/usr/lib/node_modules/")("playwright"); }
const { chromium, devices } = pw;
rmSync(out, { recursive: true, force: true }); mkdirSync(out, { recursive: true });

const failures = [], notes = [];
const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
const slug = (p) => p.replace(/[^a-z0-9]+/gi, "_").replace(/_html/, "");

async function visit(device, ctxOpts, page, wait) {
  const ctx = await browser.newContext(ctxOpts);
  await ctx.addInitScript(() => {
    window.__pad = { axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, value: 0 })) };
    navigator.getGamepads = () => [{ connected: true, id: "pad", index: 0, axes: window.__pad.axes, buttons: window.__pad.buttons, mapping: "standard" }];
  });
  const p = await ctx.newPage();
  const bad = [];
  p.on("pageerror", (e) => bad.push(`page error: ${e.message}`));
  p.on("console", (m) => { if (m.type() === "error" && !/Failed to load resource/.test(m.text())) bad.push(`console error: ${m.text().slice(0, 200)}`); });
  p.on("response", (r) => { if (r.status() >= 400) { const u = r.url().replace(base, ""); (known?.test(u) ? notes : bad).push(`${r.status()} ${u}`); } });
  p.on("requestfailed", (r) => bad.push(`request failed ${r.url().replace(base, "")}`));
  const tag = `${slug(page)}-${device}`;
  try {
    await p.goto(base + page, { waitUntil: "load" });
    await p.waitForTimeout(wait);
    await p.screenshot({ path: join(out, `${tag}.png`) });
    // The visible status line shows a boot failure as text.
    const text = await p.evaluate(() => (document.getElementById("status")?.innerText ?? "") + (document.body.innerText.startsWith("TypeError") || document.body.innerText.startsWith("Error") ? document.body.innerText.slice(0, 200) : ""));
    if (/error|failed|\n\s+at |cannot|undefined/i.test(text)) bad.push(`boot text: ${text.trim().slice(0, 200)}`);
    // Pad: Start opens the pause menu and it stays open; the d-pad moves focus. (Pages with no Shell menu button skip it.)
    if (await p.$('button[aria-label="Menu"]')) {
      const press = async (i) => { await p.evaluate((i) => { window.__pad.buttons[i].pressed = true; }, i); await p.waitForTimeout(120); await p.evaluate((i) => { window.__pad.buttons[i].pressed = false; }, i); await p.waitForTimeout(350); };
      const shown = () => p.evaluate(() => { const e = document.querySelector(".kf-menu [data-f]"); return !!e && e.offsetParent !== null; });
      await press(9);
      if (!(await shown())) bad.push("pad: Start did not open the pause menu (or it closed at once)");
      else {
        const f1 = await p.evaluate(() => document.activeElement?.innerText);
        await press(13);
        const f2 = await p.evaluate(() => document.activeElement?.innerText);
        if (f1 === f2 && (await p.evaluate(() => document.querySelectorAll(".kf-menu [data-f]").length)) > 1) bad.push("pad: the d-pad did not move focus in the pause menu");
        await p.screenshot({ path: join(out, `${tag}-pad-menu.png`) });
      }
    }
  } catch (e) { bad.push(`visit failed: ${String(e).slice(0, 200)}`); }
  await ctx.close();
  const uniq = [...new Set(bad)];
  console.log(`${uniq.length ? "FAIL" : "ok  "} ${device.padEnd(7)} ${page}${uniq.length ? "\n      " + uniq.slice(0, 8).join("\n      ") : ""}`);
  if (uniq.length) failures.push(`${device} ${page}: ${uniq.slice(0, 8).join("; ")}`);
}

for (const page of pages) {
  const wait = page === "index.html" ? 1500 : 8000;
  await visit("desktop", { viewport: { width: 1100, height: 700 } }, page, wait);
  await visit("phone", { ...devices["iPhone 13 landscape"] }, page, wait);
}
await browser.close(); server.close();
if (notes.length) console.log(`known (not failing): ${[...new Set(notes)].length} requests, e.g. ${notes[0]}`);
console.log(failures.length ? `\n${failures.length} page(s) failed. Screenshots in ${out}` : `\nall ${pages.size * 2} page visits passed. Screenshots in ${out}`);
process.exit(failures.length ? 1 : 0);
