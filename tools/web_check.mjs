// Real-play and offline checks of a built web export in headless Chromium (docs/commands.md, "web_check").
//   node tools/web_check.mjs --mode play    [--dir build/web] [--out build/measure]
//   node tools/web_check.mjs --mode offline [--dir build/web] [--out build/measure]
// play     the split build, a real character through tools/web_scene.tscn (the courtyard's own descent and outing):
//          enters the Crypt and Scrapmoor, the loading bar must show and the packs be fetched, the scene must stand
//          with its music, a server that refuses a pack once is ridden out by the fetch's own tries, a server that
//          keeps refusing shows "No connection" and Retry gets in. Screenshots go to --out for a look.
// offline  the service worker: load once, stop the server, reload: the menu appears and an already fetched dungeon
//          opens; a pack that was never fetched shows the plain message; the rotate-to-landscape card still works.
// Exits 1 when a check fails. Headless Chromium draws with software GL.
import { createRequire } from "node:module";
import fs from "node:fs";
import { serve } from "./web_serve.mjs";

const require = createRequire(import.meta.url);
let chromium, devices;
try { ({ chromium, devices } = require("playwright")); } catch { ({ chromium, devices } = require("/opt/node-tools/node_modules/playwright")); }
const args = Object.fromEntries(process.argv.slice(2).reduce((a, v, i, all) => {
	if (v.startsWith("--")) a.push([v.slice(2), all[i + 1] && !all[i + 1].startsWith("--") ? all[i + 1] : "1"]);
	return a;
}, []));
const DIR = args.dir || "build/web";
const OUT = args.out || "build/measure";
const MODE = args.mode || "play";
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const scene = (ws) => `index.html?dev=1&kf_server=none&kf_scene=res://tools/web_scene.tscn&ws=${ws}`;
fs.mkdirSync(OUT, { recursive: true });

let failed = 0;
const check = (ok, what) => { console.log((ok ? "PASS " : "FAIL ") + what); if (!ok) failed++; };
const ARGS = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist", "--autoplay-policy=no-user-gesture-required"];

const server = await serve(DIR);
const browser = await chromium.launch({ args: ARGS });
const tag = DIR.replace(/[^a-z0-9]+/gi, "_");
const lines = (page) => page.evaluate(() => window.__ws || []).catch(() => []);
const stands = (page, ms = 240000) => page.waitForFunction(() => window.__wsScene, null, { timeout: ms, polling: 250 }).then(() => true, () => false);
async function open(url, ctxOpts = {}) {
	const ctx = await browser.newContext({ viewport: { width: 1280, height: 720 }, ...ctxOpts });
	const page = await ctx.newPage();
	page.on("pageerror", (e) => console.log("pageerror", String(e).slice(0, 160)));
	await page.goto(server.url + url, { waitUntil: "commit" });
	return { ctx, page };
}

if (MODE === "play") {
	const split = fs.existsSync(DIR + "/packs");
	console.log(`play check of ${DIR} (${split ? "split" : "not split"})`);
	for (const ws of ["crypt", "world"]) {
		server.resetStats();
		const { ctx, page } = await open(scene(ws));
		// The loading bar: a screenshot while the packs come (the bar appears 250 ms after the descent).
		let bar = false;
		for (let i = 0; i < 400 && !(await page.evaluate(() => window.__wsScene).catch(() => null)); i++) {
			await sleep(100);
			if (i % 20 === 19) await page.keyboard.press("Shift").catch(() => {}); // a player's first touch: a browser keeps sound locked until then
			const l = await lines(page);
			if (!bar && l.some((x) => /descend|go out/.test(x)) && Object.keys(server.stats.files).some((f) => f.includes("/packs/"))) {
				await sleep(600);
				if (!(await page.evaluate(() => window.__wsScene).catch(() => null))) { await page.screenshot({ path: `${OUT}/${tag}_${ws}_bar.png` }); bar = true; }
			}
		}
		const ok = await stands(page, 120000);
		check(ok, `${ws}: the scene stands`);
		const packs = Object.keys(server.stats.files).filter((f) => f.includes("/packs/") && f.endsWith(".pck"));
		if (split) {
			check(packs.length > 0, `${ws}: fetched ${packs.length} packs (${packs.map((p) => p.split("/").pop()).join(", ")})`);
			check(bar, `${ws}: the loading bar showed (${OUT}/${tag}_${ws}_bar.png)`);
		}
		await sleep(2500);
		await page.screenshot({ path: `${OUT}/${tag}_${ws}.png` });
		await page.keyboard.press("Shift").catch(() => {});
		// The scene's probe waits for the track's stream (its pack lands, sound unlocked) and then reports.
		for (let i = 0; i < 80 && !(await lines(page)).some((x) => /music=/.test(x)); i++) await sleep(500);
		const l = await lines(page);
		console.log("   " + l.join("\n   "));
		check(l.some((x) => /music=[a-z_]+ playing=\S+ stream=true/.test(x)), `${ws}: the area track is set and its stream loaded (playing may read false: headless Chromium has no audio output)`);
		await ctx.close();
	}
	if (split) {
		// Retry. The fetch tries three times by itself: one refusal never shows.
		let r = server.refuse(/\/packs\/.*\.pck$/, 1);
		let { ctx, page } = await open(scene("crypt"));
		check(await stands(page, 120000) && r.seen === 1, `a pack refused once: the fetch's own tries carry on (seen ${r.seen})`);
		await ctx.close();
		// Refused every time: "No connection" and Retry.
		r = server.refuse(/\/packs\/.*\.pck$/, 1000);
		({ ctx, page } = await open(scene("crypt")));
		for (let i = 0; i < 300 && r.seen < 6; i++) await sleep(200);
		await sleep(2500);
		await page.screenshot({ path: `${OUT}/${tag}_retry_error.png` });
		check(r.seen >= 3 && !(await page.evaluate(() => window.__wsScene)), `refused ${r.seen} times: the bar waits (${OUT}/${tag}_retry_error.png)`);
		r.n = 0;
		await page.keyboard.press("Enter"); // the Retry button holds the focus
		check(await stands(page, 120000), "Retry (Enter) fetches again and the scene stands");
		await page.screenshot({ path: `${OUT}/${tag}_retry_done.png` });
		await ctx.close();
	}
} else if (MODE === "offline") {
	check(fs.existsSync(DIR + "/sw.js") && fs.existsSync(DIR + "/manifest.webmanifest"), "sw.js and manifest.webmanifest are in the build");
	const man = JSON.parse(fs.readFileSync(DIR + "/manifest.webmanifest", "utf8"));
	check(man.icons.every((i) => fs.existsSync(`${DIR}/${i.src}`)) && man.start_url && man.scope, "the manifest's icons, start_url and scope");
	const { ctx, page } = await open(scene("crypt"));
	check(await stands(page, 240000), "online: the Crypt stands (its packs are fetched and stored)");
	// The worker registers a few seconds after the game started; wait until it is the controller and the core is stored.
	const ready = await page.waitForFunction(async () => {
		const names = (await caches.keys()).filter((n) => n.startsWith("kf-core-"));
		if (!names.length || !navigator.serviceWorker.controller) return false;
		return (await (await caches.open(names[0])).keys()).length;
	}, null, { timeout: 180000, polling: 1000 }).then((h) => h.jsonValue(), () => 0);
	check(ready > 5, `the service worker controls the page and stored ${ready} core files`);
	const caches_ = await page.evaluate(async () => await caches.keys());
	check(caches_.includes("kf-packs-v1") && caches_.some((n) => n.startsWith("kf-core-")), `two caches: ${caches_.join(", ")}`);
	await page.close();
	await server.stop();
	console.log("-- the server is stopped (offline) --");
	// Reload with no server: the menu and the stored dungeon.
	const page2 = await ctx.newPage();
	page2.on("pageerror", (e) => console.log("pageerror", String(e).slice(0, 160)));
	await page2.goto(server.url + "index.html", { waitUntil: "commit" }).catch((e) => console.log("goto", String(e).slice(0, 100)));
	let menu = false;
	for (let i = 0; i < 240 && !menu; i++) {
		await sleep(500);
		menu = await page2.evaluate(() => { const s = document.getElementById("status"); return !!document.querySelector("canvas") && (!s || getComputedStyle(s).display === "none"); }).catch(() => false);
	}
	await sleep(3000);
	await page2.screenshot({ path: `${OUT}/${tag}_offline_menu.png` });
	check(menu, `offline: the page loads and the engine starts (${OUT}/${tag}_offline_menu.png)`);
	await page2.close();
	const p3 = await ctx.newPage();
	await p3.goto(server.url + scene("crypt"), { waitUntil: "commit" }).catch(() => {});
	check(await stands(p3, 120000), "offline: an already fetched dungeon (the Crypt) opens");
	await p3.screenshot({ path: `${OUT}/${tag}_offline_crypt.png` });
	await p3.close();
	// A pack that was never fetched.
	const p4 = await ctx.newPage();
	await p4.goto(server.url + scene("world"), { waitUntil: "commit" }).catch(() => {});
	await sleep(25000);
	await p4.screenshot({ path: `${OUT}/${tag}_offline_missing.png` });
	check(!(await p4.evaluate(() => window.__wsScene).catch(() => null)), `offline: a pack not stored keeps the loading bar with its message (${OUT}/${tag}_offline_missing.png)`);
	await ctx.close();
	// The rotate-to-landscape script still works (a phone held upright).
	await server.start();
	const phone = await browser.newContext({ ...devices["Pixel 5"], viewport: { width: 390, height: 844 } });
	const pp = await phone.newPage();
	await pp.goto(server.url + "index.html", { waitUntil: "commit" });
	await sleep(4000);
	check(await pp.evaluate(() => document.documentElement.classList.contains("kf-rot")), "a phone held upright: the page turns itself sideways (kf-rot)");
	check(await pp.evaluate(() => !!document.querySelector('link[rel=manifest]')), "the manifest is linked");
	await phone.close();
}
await browser.close();
await server.stop().catch(() => {});
console.log(failed ? `${failed} check(s) failed` : "all checks passed");
process.exit(failed ? 1 : 0);
