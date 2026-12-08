// `npm run site`: builds the static side-by-side game into next/site/ (relative base "./", served under .../KingdomFighters/next/).
//   data (Godot export, GODOT_BIN or `godot`; SKIP_DATA=1 reuses next/data) -> bundle.json.gz -> atlas packs -> vite build -> assemble site/ -> stamp sw.js
import { execFileSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";

import { fileURLToPath } from "node:url";
const root = fileURLToPath(new URL("..", import.meta.url));
const repo = join(root, "..");
const run = (cmd, args, cwd = root) => { console.log(`> ${cmd} ${args.join(" ")}`); execFileSync(cmd, args, { cwd, stdio: "inherit" }); };

// Must match the `data` script in package.json: the sim's data plus the art-side data the client reads (effect looks, the rig).
const DATA_ROOTS = ["res://data", "res://art/style", "res://art/human"];
if (!process.env.SKIP_DATA) run(process.env.GODOT_BIN || "godot", ["--headless", "--path", repo, "--script", "res://tools/export_data.gd", "--", join(root, "data"), ...DATA_ROOTS]);
run("node", ["tools/bundle_data.mjs"]);
run("python3", ["tools/pack_atlas.py", "--art", "../art", "--config", "../data/packs/packs.json", "--out", "build/packs"]);
run("npx", ["vite", "build"]);

const dist = join(root, "dist"), site = join(root, "site");
rmSync(site, { recursive: true, force: true });
cpSync(dist, site, { recursive: true });
rmSync(join(site, "art"), { recursive: true, force: true });            // the Phase 0 spike's pictures
rmSync(join(site, "index.html"), { force: true });                      // the spike page; the launcher is the front door
cpSync(join(site, "launcher.html"), join(site, "index.html"));
rmSync(join(site, "launcher.html"));
cpSync(join(root, "build/packs/manifest.json"), join(site, "packs/manifest.json"), { recursive: true });
cpSync(join(root, "build/packs/packs"), join(site, "packs"), { recursive: true });
mkdirSync(join(site, "bundle"), { recursive: true });
cpSync(join(root, "build/data/bundle.json.gz"), join(site, "bundle/bundle.json.gz"));
cpSync(join(root, "build/data/npc_cast.json"), join(site, "bundle/npc_cast.json"));
mkdirSync(join(site, "audio/music"), { recursive: true });
cpSync(join(repo, "audio/sfx.bank"), join(site, "audio/sfx.bank"));
for (const f of readdirSync(join(repo, "audio/music"))) if (f.endsWith(".ogg")) cpSync(join(repo, "audio/music", f), join(site, "audio/music", f));
// The places' ambience beds, the rooms' baked tails (SoundSpace) and the boss stings and family tunes: about 6.6 MB, fetched lazily by GameAudio (never on boot).
for (const dir of ["ambience", "space", "theme"]) {
  mkdirSync(join(site, "audio", dir), { recursive: true });
  for (const f of readdirSync(join(repo, "audio", dir))) if (f.endsWith(".ogg")) cpSync(join(repo, "audio", dir, f), join(site, "audio", dir, f));
}
const arch = join(repo, "art/icons/archetypes");
if (existsSync(arch)) for (const f of readdirSync(arch)) if (f.endsWith(".png")) cpSync(join(arch, f), join(site, "icons", `archetypes_${f}`));

// The menus' icons (art/icons/<folder>/<name>.png) are served at art/icons/ (setArtBase("./art/")); only the PNGs, the rest of art/ is in the packs.
const icons = (dir, out) => { for (const e of readdirSync(dir, { withFileTypes: true })) { if (e.isDirectory()) icons(join(dir, e.name), join(out, e.name)); else if (e.name.endsWith(".png")) { mkdirSync(out, { recursive: true }); cpSync(join(dir, e.name), join(out, e.name)); } } };
icons(join(repo, "art/icons"), join(site, "art/icons"));
// The buff glyphs (SVG, tinted by the Glossary and the buff rows) and the map table's picture sit outside art/icons.
mkdirSync(join(site, "art/ui/buffs"), { recursive: true });
for (const f of readdirSync(join(repo, "art/ui/buffs"))) if (f.endsWith(".svg")) cpSync(join(repo, "art/ui/buffs", f), join(site, "art/ui/buffs", f));
mkdirSync(join(site, "art/castle"), { recursive: true });
if (existsSync(join(repo, "art/castle/map_table.png"))) cpSync(join(repo, "art/castle/map_table.png"), join(site, "art/castle/map_table.png"));

let sha = "dev";
try { sha = execFileSync("git", ["rev-parse", "--short", "HEAD"], { cwd: repo }).toString().trim(); } catch {}
const version = `${sha}-${Date.now().toString(36)}`;
const sw = readFileSync(join(site, "sw.js"), "utf8").replace("__BUILD__", version);
writeFileSync(join(site, "sw.js"), sw);
writeFileSync(join(site, "version.json"), JSON.stringify({ version, built: new Date().toISOString() }));
console.log(`site/ ready, version ${version}`);
