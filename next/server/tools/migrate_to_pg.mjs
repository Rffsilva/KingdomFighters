// Copies the server's JSON documents (the files of a save folder, e.g. a copy of the Fly volume) into
// the Postgres table `docs`. Safe to run again: it overwrites by name. Checks every document after.
//   DATABASE_URL=postgres://... node tools/migrate_to_pg.mjs <folder> [--dry-run]
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import pg from "pg";

const dir = process.argv[2];
const dry = process.argv.includes("--dry-run");
if (!dir || !process.env.DATABASE_URL) { console.error("usage: DATABASE_URL=... node tools/migrate_to_pg.mjs <folder> [--dry-run]"); process.exit(1); }
const files = readdirSync(dir).filter((f) => f.endsWith(".json"));
console.log(`${files.length} documents in ${dir}`);
if (dry) { for (const f of files) JSON.parse(readFileSync(join(dir, f), "utf8")); console.log("all parse; dry run, nothing written"); process.exit(0); }
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: true } });
await pool.query("create table if not exists docs (name text primary key, data jsonb not null, updated timestamptz not null default now())");
let n = 0;
for (const f of files) {
  const name = f.slice(0, -5);
  const text = readFileSync(join(dir, f), "utf8");
  JSON.parse(text);
  await pool.query("insert into docs (name, data, updated) values ($1, $2::jsonb, now()) on conflict (name) do update set data = excluded.data, updated = now()", [name, text]);
  n++;
}
const back = await pool.query("select name, data from docs");
const byName = new Map(back.rows.map((r) => [r.name, r.data]));
let bad = 0;
for (const f of files) {
  const name = f.slice(0, -5);
  if (JSON.stringify(byName.get(name)) !== JSON.stringify(JSON.parse(readFileSync(join(dir, f), "utf8")))) { bad++; console.error("MISMATCH", name); }
}
console.log(`${n} written, ${bad} mismatches`);
await pool.end();
process.exit(bad ? 1 : 0);
