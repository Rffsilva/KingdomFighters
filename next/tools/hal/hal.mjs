#!/usr/bin/env node
// Project Hal: an automated player that plays the new client (next/) end to end and tries every feature, in headless Chromium.
//   node tools/hal/hal.mjs                 the whole run against a dev server Hal starts itself (from next/)
//   node tools/hal/hal.mjs --list          the features Hal knows, by area
//   node tools/hal/hal.mjs --only dungeon,courtyard.tour     some features (an id, or the start of one)
//   node tools/hal/hal.mjs --skip online   everything but those
//   node tools/hal/hal.mjs --base https://play.kingdomfighters.dev/next/     a deployed build (Online checks still use a local server)
//   --out <dir> (default hal-run)   --jobs <n> (default 3)   --quick (leaves out the slow features)   --headed (a real window)
// Writes <out>/report.md, report.html, report.json and <out>/shots/*.png; exit code 1 when a feature failed.
// How to add a feature: tools/hal/README.md and the skill .claude/skills/project-hal.
import { createRequire } from "node:module";
import { mkdirSync, readFileSync, writeFileSync, readdirSync, existsSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const nextRoot = resolve(here, "../..");
const arg = (name, fallback) => { const i = process.argv.indexOf("--" + name); return i < 0 ? fallback : process.argv[i + 1]; };
const flag = (name) => process.argv.includes("--" + name);
const list = (v) => (v ? String(v).split(",").map((s) => s.trim()).filter(Boolean) : []);

/** Playwright from next/'s own packages, else from the tools folder the cloud sessions keep. */
export function playwright() {
  for (const from of [import.meta.url, pathToFileURL(join(nextRoot, "package.json")).href, "file:///opt/node-tools/"]) {
    try { return createRequire(from)("playwright"); } catch { /* next */ }
  }
  throw new Error("Playwright is not installed: npm i -D playwright (in next/), then npx playwright install chromium");
}

async function loadFeatures() {
  const dir = join(here, "features");
  const out = [];
  for (const f of readdirSync(dir).filter((n) => n.endsWith(".mjs")).sort()) {
    const mod = await import(pathToFileURL(join(dir, f)).href);
    for (const feat of mod.default) out.push({ timeout: 240, ...feat, file: f });
  }
  const seen = new Set();
  for (const f of out) { if (seen.has(f.id)) throw new Error("two features share the id " + f.id); seen.add(f.id); }
  return out;
}

const BRAIN = readFileSync(join(here, "brain.js"), "utf8");
const IGNORE_HTTP = /\/art\/|packs\/manifest|favicon|\/icons\/|\.ogg|\.bank/;

class Trial {
  constructor(feature, env) {
    this.feature = feature; this.env = env;
    this.checks = []; this.notes = []; this.warnings = []; this.errors = []; this.shots = []; this.pages = []; this.facts = {};
  }
  /** A fresh browser (its own storage) for this feature; `storage` seeds localStorage before the first page loads. */
  async context(opts = {}) {
    const ctx = await this.env.browser.newContext({ viewport: { width: 1280, height: 720 }, ...(opts.context ?? {}) });
    ctx.setDefaultTimeout(10000); // a missing button fails fast and says which
    await ctx.addInitScript(BRAIN);
    // Hal plays everything, the parked systems too (a parked system is hidden, never deleted): `parked: "default"` plays the list as shipped.
    opts = { ...opts, storage: { ...(opts.parked === "default" ? {} : { "kf.parked": opts.parked ?? "none" }), ...(opts.storage ?? {}) } };
    if (opts.storage) await ctx.addInitScript((kv) => { if (!sessionStorage.getItem("__halSeeded")) { for (const [k, v] of Object.entries(kv)) localStorage.setItem(k, v); sessionStorage.setItem("__halSeeded", "1"); } }, opts.storage);
    this.contexts = [...(this.contexts ?? []), ctx];
    return ctx;
  }
  /** Opens a page of the game (a path under the base, e.g. "kingdom.html?at=armory"). Page errors, console errors and failed requests fail the feature. */
  async open(path, opts = {}) {
    const ctx = opts.in ?? (await this.context(opts));
    const p = await ctx.newPage();
    this.watch(p);
    await p.goto(this.url(path), { waitUntil: "load" });
    this.pages.push(p);
    return p;
  }
  url(path) { return /^https?:/.test(path) ? path : this.env.base + path; }
  watch(p) {
    p.on("pageerror", (e) => this.errors.push("PAGE ERROR " + e.message + " | " + String(e.stack ?? "").split("\n").slice(1, 4).map((s) => s.trim()).join(" | ")));
    p.on("console", (m) => { if (m.type() === "error" && !/Failed to load resource/.test(m.text())) this.errors.push("CONSOLE " + m.text().slice(0, 300)); });
    p.on("response", (r) => { if (r.status() >= 400 && !IGNORE_HTTP.test(r.url())) this.errors.push(`HTTP ${r.status()} ${r.url()}`); });
    p.on("crash", () => this.errors.push("THE TAB CRASHED"));
  }
  /** Waits until the game loop runs, the art is loaded and Hal has the sim's input class. `what`: "kingdom" | "mode" | "tutorial". */
  async ready(p, what = "kingdom", timeout = 180000) {
    const key = { kingdom: "__kingdom", mode: "__mode", tutorial: "__tutorial" }[what];
    await p.waitForFunction((k) => !!window[k] && window.__kf?.ready && (k === "__tutorial" || window.__hal?.ready()), key, { timeout });
    await p.waitForTimeout(300);
  }
  ok(cond, text, detail = "") { this.checks.push({ ok: !!cond, text, detail: cond ? "" : String(detail) }); return !!cond; }
  note(text) { this.notes.push(String(text)); }
  warn(text) { this.warnings.push(String(text)); }
  fact(key, value) { this.facts[key] = value; }
  async shot(p, name) {
    const file = `${this.feature.id}__${name}`.replace(/[^\w.-]+/g, "_") + ".png";
    try { await p.waitForTimeout(250); await p.screenshot({ path: join(this.env.out, "shots", file) }); this.shots.push({ name, file }); } catch (e) { this.note("no screenshot " + name + ": " + e.message.slice(0, 80)); }
  }
  /** A screenshot made by another tool (the Online checks), taken into the report. */
  adopt(name, path) {
    if (!existsSync(path)) return;
    const file = `${this.feature.id}__${name}`.replace(/[^\w.-]+/g, "_") + ".png";
    writeFileSync(join(this.env.out, "shots", file), readFileSync(path));
    this.shots.push({ name, file });
  }
  async close() { for (const c of this.contexts ?? []) await c.close().catch(() => {}); }
  status() {
    if (this.thrown || this.errors.length || this.checks.some((c) => !c.ok)) return "fail";
    return this.warnings.length ? "warn" : "pass";
  }
}

async function startVite(port) {
  const { createServer } = await import(pathToFileURL(createRequire(pathToFileURL(join(nextRoot, "package.json")).href).resolve("vite")).href);
  const server = await createServer({ root: nextRoot, server: { port, host: "127.0.0.1", strictPort: false }, logLevel: "error" });
  await server.listen();
  const a = server.httpServer.address();
  return { url: `http://127.0.0.1:${a.port}/`, close: () => server.close() };
}

function pick(features) {
  const only = list(arg("only")), skip = list(arg("skip"));
  const hit = (f, keys) => keys.some((k) => f.id === k || f.id.startsWith(k) || f.area === k);
  return features.filter((f) => (!only.length || hit(f, only)) && !hit(f, skip) && !(flag("quick") && f.slow));
}

const esc = (s) => String(s).replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));
function writeReport(env, results, started) {
  const count = (s) => results.filter((r) => r.status === s).length;
  const head = { when: new Date(started).toISOString(), base: env.base, seconds: Math.round((Date.now() - started) / 1000), pass: count("pass"), warn: count("warn"), fail: count("fail"), total: results.length };
  writeFileSync(join(env.out, "report.json"), JSON.stringify({ ...head, results }, null, 1));
  const mark = { pass: "PASS", warn: "WARN", fail: "FAIL" };
  const md = [`# Hal's run`, ``, `${head.when} · ${head.base} · ${head.seconds} s`, ``, `**${head.pass} passed, ${head.warn} with warnings, ${head.fail} failed** of ${head.total} features.`, ``, `| | Feature | What Hal did | Seconds |`, `|---|---|---|---|`];
  for (const r of results) md.push(`| ${mark[r.status]} | \`${r.id}\` | ${r.title}${r.summary ? ": " + r.summary : ""} | ${r.seconds} |`);
  const bad = results.filter((r) => r.status !== "pass");
  if (bad.length) md.push(``, `## What needs a look`);
  for (const r of bad) {
    md.push(``, `### ${mark[r.status]} \`${r.id}\` ${r.title}`);
    if (r.thrown) md.push(`- stopped: ${r.thrown}`);
    for (const c of r.checks.filter((c) => !c.ok)) md.push(`- failed: ${c.text}${c.detail ? " (" + c.detail + ")" : ""}`);
    for (const e of [...new Set(r.errors)].slice(0, 8)) md.push(`- ${e}`);
    for (const w of r.warnings) md.push(`- warning: ${w}`);
    if (r.shots.length) md.push(`- pictures: ${r.shots.map((s) => "shots/" + s.file).join(", ")}`);
  }
  writeFileSync(join(env.out, "report.md"), md.join("\n") + "\n");
  const colors = { pass: "#2e7d4f", warn: "#b7791f", fail: "#b3261e" };
  const html = `<!doctype html><meta charset="utf-8"><title>Hal's run</title><style>
body{font:15px/1.45 system-ui,sans-serif;margin:24px auto;max-width:1100px;padding:0 16px;background:#16131a;color:#e9dfc8}
h1{font-size:26px;margin:0 0 4px} .sum{opacity:.8;margin-bottom:18px} .tot b{font-size:20px}
section{border:1px solid #3a3342;border-radius:8px;margin:12px 0;padding:12px 14px;background:#1e1a24}
section h2{font-size:17px;margin:0 0 6px;display:flex;gap:10px;align-items:center} code{color:#c9b98f}
.tag{font-size:12px;font-weight:700;border-radius:4px;padding:2px 8px;color:#fff} ul{margin:6px 0 6px 18px;padding:0} li.bad{color:#ff9b93} li.warn{color:#f0c36b} li.note{opacity:.75}
.shots{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px} .shots a{display:block;width:230px;font-size:12px;color:#c9b98f;text-decoration:none} .shots img{width:230px;border-radius:4px;border:1px solid #3a3342;display:block}
</style><h1>Hal's run</h1><div class="sum">${esc(head.when)} · ${esc(head.base)} · ${head.seconds} s</div>
<div class="tot"><b style="color:#7fd3a0">${head.pass} passed</b> · <b style="color:#f0c36b">${head.warn} with warnings</b> · <b style="color:#ff9b93">${head.fail} failed</b> of ${head.total} features</div>
${results.map((r) => `<section><h2><span class="tag" style="background:${colors[r.status]}">${mark[r.status]}</span>${esc(r.title)} <code>${esc(r.id)}</code> <small style="opacity:.6">${r.seconds} s</small></h2>
${r.summary ? `<div>${esc(r.summary)}</div>` : ""}<ul>${r.thrown ? `<li class="bad">stopped: ${esc(r.thrown)}</li>` : ""}
${r.checks.map((c) => `<li class="${c.ok ? "" : "bad"}">${c.ok ? "✓" : "✗"} ${esc(c.text)}${c.detail ? " (" + esc(c.detail) + ")" : ""}</li>`).join("")}
${[...new Set(r.errors)].slice(0, 12).map((e) => `<li class="bad">${esc(e)}</li>`).join("")}${r.warnings.map((w) => `<li class="warn">${esc(w)}</li>`).join("")}${r.notes.map((n) => `<li class="note">${esc(n)}</li>`).join("")}</ul>
<div class="shots">${r.shots.map((s) => `<a href="shots/${s.file}"><img loading="lazy" src="shots/${s.file}">${esc(s.name)}</a>`).join("")}</div></section>`).join("\n")}`;
  writeFileSync(join(env.out, "report.html"), html);
  return head;
}

async function main() {
  const all = await loadFeatures();
  if (flag("list")) {
    let area = "";
    for (const f of all) { if (f.area !== area) { area = f.area; console.log(`\n${area}`); } console.log(`  ${f.id.padEnd(30)} ${f.title}${f.slow ? "  (slow)" : ""}`); }
    console.log(`\n${all.length} features`);
    return 0;
  }
  const features = pick(all);
  if (!features.length) { console.error("no feature matches"); return 2; }
  const out = resolve(arg("out", "hal-run"));
  mkdirSync(join(out, "shots"), { recursive: true });
  let vite = null, base = arg("base", process.env.KF_BASE ?? "");
  if (!base) { vite = await startVite(Number(arg("port", 5197))); base = vite.url; }
  if (!base.endsWith("/")) base += "/";
  const { chromium } = playwright();
  const browser = await chromium.launch({ headless: !flag("headed"), args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader", "--no-sandbox", "--disable-features=WebRtcHideLocalIpsWithMdns"] });
  const env = { base, out, browser, nextRoot, all, local: !!vite || /127\.0\.0\.1|localhost/.test(base), quick: flag("quick") };
  const started = Date.now();
  console.log(`Hal plays ${features.length} features at ${base} (report in ${out})`);
  const results = [];
  const queue = [...features];
  const busy = new Set(); // features marked `alone: "<key>"` never run two at a time (they share a port)
  const jobs = Math.max(1, Number(arg("jobs", 3)));
  const runOne = async (f) => {
    const t = new Trial(f, env), t0 = Date.now();
    let timer;
    try {
      await Promise.race([f.run(t), new Promise((_, rej) => { timer = setTimeout(() => rej(new Error(`took longer than ${f.timeout} s`)), f.timeout * 1000); })]);
    } catch (e) {
      const where = String(e?.stack ?? "").match(/features[\\/]([\w.]+:\d+)/)?.[1] ?? "";
      t.thrown = String(e?.message ?? e).split("\n")[0].slice(0, 300) + (where ? ` (at ${where})` : "");
      for (const p of t.pages) if (!p.isClosed()) { await t.shot(p, "where_it_stopped"); break; }
    }
    clearTimeout(timer);
    await t.close();
    const r = { id: f.id, area: f.area, title: f.title, status: t.status(), seconds: Math.round((Date.now() - t0) / 1000), summary: t.summary ?? "", thrown: t.thrown ?? "", checks: t.checks, errors: t.errors, warnings: t.warnings, notes: t.notes, facts: t.facts, shots: t.shots };
    results.push(r);
    console.log(`${r.status.toUpperCase().padEnd(4)} ${r.id.padEnd(30)} ${String(r.seconds).padStart(4)} s  ${r.summary || r.thrown || ""}`);
    for (const c of r.checks.filter((c) => !c.ok)) console.log(`       ✗ ${c.text}${c.detail ? " (" + c.detail + ")" : ""}`);
    for (const e of [...new Set(r.errors)].slice(0, 4)) console.log(`       ! ${e.slice(0, 220)}`);
  };
  const worker = async () => {
    for (;;) {
      const i = queue.findIndex((f) => !f.alone || !busy.has(f.alone));
      if (i < 0) { if (!queue.length) return; await new Promise((r) => setTimeout(r, 500)); continue; }
      const [f] = queue.splice(i, 1);
      if (f.alone) busy.add(f.alone);
      await runOne(f);
      if (f.alone) busy.delete(f.alone);
    }
  };
  await Promise.all(Array.from({ length: jobs }, worker));
  results.sort((a, b) => features.findIndex((f) => f.id === a.id) - features.findIndex((f) => f.id === b.id));
  const head = writeReport(env, results, started);
  await browser.close();
  if (vite) await vite.close();
  console.log(`\nHal: ${head.pass} passed, ${head.warn} with warnings, ${head.fail} failed of ${head.total} in ${head.seconds} s. Report: ${join(out, "report.html")}`);
  return head.fail ? 1 : 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main().then((c) => process.exit(c), (e) => { console.error(e); process.exit(2); });
