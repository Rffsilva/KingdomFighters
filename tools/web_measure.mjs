// Measures a built web export in headless Chromium (docs/commands.md "web_measure", docs/tech.md "Content packs").
//   node tools/web_measure.mjs --dir build/web --label after [--out build/measure/after.json]
//        [--seconds 20] [--mbit 20] [--scenes courtyard,crypt,world] [--skip-cold]
// Needs Playwright (`require('playwright')` is preinstalled in the cloud container; never run playwright install).
// What it measures, each in a fresh browser profile:
//   cold      first load to the main menu: bytes fetched (what GitHub Pages would send: gzip for js/wasm/html,
//             the pck raw), seconds unthrottled and at --mbit (default 20 Mbit/s)
//   warm      a reload after the cold load (HTTP cache, service worker and pack cache as the page left them)
//   menu      tab memory at the main menu: JS heap, wasm memory, whole process tree RSS, texture memory
//   scenes    frame time (average, 95th percentile of requestAnimationFrame gaps over --seconds) in the courtyard,
//             a Crypt fight and an Open World walk, through tools/web_scene.tscn (a real character, the courtyard's
//             own descent and outing, the loading bar included), with bytes and seconds to get there
// Headless Chromium draws with software GL (SwiftShader): frame times compare builds with each other, they are
// not what a player sees. Prints a markdown table and writes the numbers as JSON.
import { createRequire } from "node:module";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import { execSync } from "node:child_process";
import { serve } from "./web_serve.mjs";

const require = createRequire(import.meta.url);
let chromium;
try { ({ chromium } = require("playwright")); } catch { ({ chromium } = require("/opt/node-tools/node_modules/playwright")); }

const args = Object.fromEntries(process.argv.slice(2).reduce((a, v, i, all) => {
	if (v.startsWith("--")) a.push([v.slice(2), all[i + 1] && !all[i + 1].startsWith("--") ? all[i + 1] : "1"]);
	return a;
}, []));
const DIR = args.dir || "build/web";
const LABEL = args.label || path.basename(DIR);
const SECONDS = Number(args.seconds || 20);
const MBIT = Number(args.mbit || 20);
const SCENES = (args.scenes || "courtyard,crypt,world").split(",").filter(Boolean);
const OUT = args.out || `build/measure/${LABEL}.json`;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const SCENE_URL = (ws) => `index.html?dev=1&kf_server=none&kf_scene=res://tools/web_scene.tscn&ws=${ws}`;

// Runs in every page before the game: wasm memories, frame gaps, a small thumbnail of the canvas.
const INIT = `
(() => {
	// The wasm memory: Emscripten may make it in JS or export it from the module; catch both.
	const mems = (window.__mems = []);
	const M = WebAssembly.Memory;
	WebAssembly.Memory = class extends M { constructor(d) { super(d); mems.push(this); } };
	for (const fn of ['instantiate', 'instantiateStreaming']) {
		const orig = WebAssembly[fn];
		WebAssembly[fn] = function (...a) {
			return orig.apply(this, a).then((r) => {
				const inst = r.instance || r;
				for (const v of Object.values((inst && inst.exports) || {})) if (v instanceof M && !mems.includes(v)) mems.push(v);
				return r;
			});
		};
	}
	window.__gaps = []; window.__rec = false;
	let last = 0;
	const tick = (t) => { if (window.__rec && last) window.__gaps.push(t - last); last = t; requestAnimationFrame(tick); };
	requestAnimationFrame(tick);
	if (location.search.indexOf('thumb=1') >= 0 || window.__thumb) {
		const g = HTMLCanvasElement.prototype.getContext;
		HTMLCanvasElement.prototype.getContext = function (k, a) {
			if (k === 'webgl2' || k === 'webgl') a = Object.assign({}, a, { preserveDrawingBuffer: true });
			return g.call(this, k, a);
		};
	}
})();`;
const THUMB = `
(() => {
	const c = document.querySelector('canvas');
	if (!c || !c.width) return null;
	const t = document.createElement('canvas'); t.width = 32; t.height = 18;
	const x = t.getContext('2d', { willReadFrequently: true });
	x.drawImage(c, 0, 0, 32, 18);
	const d = x.getImageData(0, 0, 32, 18).data;
	return Array.from(d);
})()`;

/** Resident memory of every Chromium process on the machine (run nothing else with a browser meanwhile), in bytes. */
function rssOfProfile() {
	try {
		const rows = execSync("ps -eo rss=,args=", { encoding: "utf8", maxBuffer: 1 << 26 }).split("\n");
		let kb = 0;
		for (const r of rows) if (/chrom|headless_shell/.test(r) && !r.includes('ps -eo')) kb += Number(r.trim().split(/\s+/)[0]) || 0;
		return kb * 1024;
	} catch { return 0; }
}

const ARGS = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist", "--autoplay-policy=no-user-gesture-required"];

/** Seconds from navigation to a main menu that stands still (the page's status overlay gone, the picture stable). */
async function toMenu(page, url, timeoutMs = 300000) {
	const t0 = Date.now();
	await page.goto(url, { waitUntil: "commit" });
	let prev = null, stable = 0, seen = false;
	while (Date.now() - t0 < timeoutMs) {
		await sleep(250);
		let th = null, hidden = false;
		try {
			hidden = await page.evaluate(() => { const s = document.getElementById("status"); return !s || getComputedStyle(s).display === "none" || s.style.visibility === "hidden"; });
			if (hidden) th = await page.evaluate(THUMB);
		} catch { continue; }
		if (!th) { prev = null; stable = 0; continue; }
		const mean = th.reduce((a, v) => a + v, 0) / th.length;
		if (mean < 6) { prev = null; stable = 0; continue; }
		if (prev) {
			const diff = th.reduce((a, v, i) => a + Math.abs(v - prev[i]), 0) / th.length;
			stable = diff < 1.5 ? stable + 1 : 0;
		}
		prev = th;
		if (stable >= 3) { seen = true; break; }
	}
	if (!seen) throw new Error("the main menu did not come up: " + url);
	return (Date.now() - t0 - 750) / 1000;
}

async function memory(page, cdp, profile) {
	const heap = (await cdp.send("Runtime.getHeapUsage")).usedSize;
	const wasm = await page.evaluate(() => (window.__mems || []).reduce((a, m) => a + m.buffer.byteLength, 0));
	const mon = await page.evaluate(() => window.__wsMon || null);
	return { jsHeapMB: heap / 1048576, wasmMB: wasm / 1048576, rssMB: rssOfProfile(profile) / 1048576, textureMB: mon ? mon.tex / 1048576 : null, videoMB: mon ? mon.vid / 1048576 : null };
}

function pct(a, p) { const s = [...a].sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(s.length * p))]; }

async function frames(page, scene) {
	await page.evaluate(() => { window.__gaps.length = 0; window.__rec = true; });
	const keys = ["d", "s", "a", "w"];
	const t0 = Date.now();
	let i = 0;
	await page.mouse.click(640, 360).catch(() => {});
	if (scene === "courtyard") { await page.keyboard.press("Enter"); await sleep(1500); } // the first-visit card ("How do you want to fight?")
	while (Date.now() - t0 < SECONDS * 1000) {
		const k = keys[i++ % 4];
		await page.keyboard.down(k);
		const until = Date.now() + 1400;
		while (Date.now() < until && Date.now() - t0 < SECONDS * 1000) {
			if (scene === "crypt") { await page.keyboard.press("j"); }
			await sleep(scene === "crypt" ? 350 : 700);
		}
		await page.keyboard.up(k);
	}
	const g = await page.evaluate(() => { window.__rec = false; return window.__gaps.slice(); });
	const n = g.filter((x) => x < 1000);
	return { frames: n.length, avgMs: n.reduce((a, v) => a + v, 0) / Math.max(1, n.length), p95Ms: pct(n, 0.95), fps: n.length / SECONDS };
}

const result = { label: LABEL, dir: DIR, seconds: SECONDS, mbit: MBIT, date: new Date().toISOString() };
const server = await serve(DIR);
const base = server.url;
{ const b = await chromium.launch(); result.chromium = b.version(); await b.close(); }

/** A browser with its own empty profile on disk (a persistent context: the HTTP cache, service workers and Cache Storage live in it, as for a player). */
async function fresh(opts = {}) {
	const profile = fs.mkdtempSync(path.join(os.tmpdir(), "kf-profile-"));
	const ctx = await chromium.launchPersistentContext(profile, { args: ARGS, viewport: { width: 1280, height: 720 }, serviceWorkers: opts.sw === false ? "block" : "allow" });
	await ctx.addInitScript("window.__thumb = " + (opts.thumb ? "true" : "false") + ";" + INIT);
	const page = await ctx.newPage();
	page.on("pageerror", (e) => console.error("pageerror", String(e).slice(0, 200)));
	const close = ctx.close.bind(ctx);
	ctx.close = async () => { await close(); fs.rmSync(profile, { recursive: true, force: true }); };
	return { ctx, page, profile, cdp: await ctx.newCDPSession(page) };
}

// Cold and warm.
if (!args["skip-cold"]) {
	for (const mbit of [0, MBIT]) {
		server.setMbit(mbit);
		server.resetStats();
		const { ctx, page } = await fresh({ thumb: true });
		const secs = await toMenu(page, base + "index.html");
		const bytes = server.stats.bytes, reqs = server.stats.requests;
		result[mbit ? "coldThrottled" : "cold"] = { seconds: secs, bytesMB: bytes / 1048576, requests: reqs };
		console.log(`cold ${mbit || "unthrottled"}: ${secs.toFixed(1)} s, ${(bytes / 1048576).toFixed(1)} MB, ${reqs} requests`);
		if (mbit === 0) {
			await sleep(15000); // idle packs and the service worker settle before the reload
			result.cold.settledMB = server.stats.bytes / 1048576; // with what the idle prefetch and the worker's install fetched too
			console.log(`  after 15 s idle: ${result.cold.settledMB.toFixed(1)} MB fetched in all`);
			server.resetStats();
			const w = await toMenu(page, base + "index.html");
			result.warm = { seconds: w, bytesMB: server.stats.bytes / 1048576, requests: server.stats.requests };
			console.log(`warm reload: ${w.toFixed(1)} s, ${(server.stats.bytes / 1048576).toFixed(2)} MB, ${server.stats.requests} requests`);
		}
		await ctx.close();
	}
	server.setMbit(0);
}

// Memory at the menu (the web_scene "menu" mode reports the renderer's texture memory too).
{
	const { ctx, page, cdp, profile } = await fresh({ thumb: true });
	await toMenu(page, base + SCENE_URL("menu"));
	await sleep(4000);
	result.menu = await memory(page, cdp, profile);
	console.log("menu memory", JSON.stringify(result.menu));
	await ctx.close();
}

// Frame times.
result.scenes = {};
for (const scene of SCENES) {
	const { ctx, page, cdp, profile } = await fresh();
	server.resetStats();
	const t0 = Date.now();
	await page.goto(base + SCENE_URL(scene), { waitUntil: "commit" });
	try { await page.waitForFunction(() => window.__wsScene, null, { timeout: 240000, polling: 250 }); }
	catch { console.error("scene did not stand: " + scene); await page.screenshot({ path: `build/measure/${LABEL}_${scene}_fail.png` }).catch(() => {}); await ctx.close(); continue; }
	const toScene = (Date.now() - t0) / 1000;
	const bytes = server.stats.bytes / 1048576;
	await sleep(3000);
	const f = await frames(page, scene);
	const m = await memory(page, cdp, profile);
	fs.mkdirSync("build/measure", { recursive: true });
	await page.screenshot({ path: `build/measure/${LABEL}_${scene}.png` });
	result.scenes[scene] = { toSceneSeconds: toScene, bytesMB: bytes, ...f, mem: m };
	console.log(`${scene}: to scene ${toScene.toFixed(1)} s, ${bytes.toFixed(1)} MB, avg ${f.avgMs.toFixed(1)} ms, p95 ${f.p95Ms.toFixed(1)} ms, ${f.frames} frames; heap ${m.jsHeapMB.toFixed(0)} wasm ${m.wasmMB.toFixed(0)} rss ${m.rssMB.toFixed(0)} MB`);
	await ctx.close();
}

fs.mkdirSync(path.dirname(OUT), { recursive: true });
fs.writeFileSync(OUT, JSON.stringify(result, null, 2));
console.log("wrote " + OUT);
await server.stop();
process.exit(0);
