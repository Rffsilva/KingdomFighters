// Packs the sim's data for the browser: every JSON that tools/export_data.gd wrote under next/data (one per .tres) plus the repo's plain
// data/*.json that the game classes read as text, into one gzip file the client fetches once: { res: { "<path under res://>": json }, text: { "res://data/x.json": "..." } }.
//   npm run data && node tools/bundle_data.mjs   ->   build/data/bundle.json.gz
import { gzipSync } from "node:zlib";
import { mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { join, relative } from "node:path";

import { fileURLToPath } from "node:url";
const root = fileURLToPath(new URL("..", import.meta.url));
const res = {};
let n = 0;
(function walk(dir) {
  for (const name of readdirSync(dir)) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) walk(p);
    else if (name.endsWith(".json")) { res[relative(join(root, "data"), p).slice(0, -5)] = JSON.parse(readFileSync(p, "utf8")); n++; }
  }
})(join(root, "data"));
const text = {};
const dataDir = join(root, "..", "data");
(function walkText(dir, rel) {
  for (const name of readdirSync(dir)) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) walkText(p, `${rel}${name}/`);
    else if (name.endsWith(".json")) text[`res://data/${rel}${name}`] = readFileSync(p, "utf8");
  }
})(dataDir, "");
mkdirSync(join(root, "build/data"), { recursive: true });
const out = gzipSync(Buffer.from(JSON.stringify({ res, text })), { level: 9 });
writeFileSync(join(root, "build/data/bundle.json.gz"), out);
writeFileSync(join(root, "build/data/npc_cast.json"), readFileSync(join(dataDir, "kingdom/npc_cast.json")));
console.log(`${n} resources, ${Object.keys(text).length} text files, ${(out.length / 1e6).toFixed(1)} MB gzipped`);
