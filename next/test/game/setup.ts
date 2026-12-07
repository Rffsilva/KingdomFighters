// Shared setup for the game-logic parity tests: the data loader with the sim and game classes, and the hand-written externals.
import * as fs from 'node:fs';
import * as path from 'node:path';
import { fileURLToPath } from 'node:url';
import * as G from '../../src/gd/runtime';
import { decode } from '../golden/load';
import { installData } from '../../src/gd/data';
import { CLASSES } from '../../src/sim/_registry';
import { GAME_CLASSES } from '../../src/game/_registry';
import { installGameExternals } from '../../src/game/externals';

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const REPO = path.resolve(HERE, '../../..');
export const DATA_ROOT = path.resolve(HERE, '../../data');
export const haveData = fs.existsSync(path.join(DATA_ROOT, 'data/sim_config.tres.json'));

let done = false;
export function setup(): void {
  if (done) return;
  done = true;
  installData(DATA_ROOT, { ...CLASSES, ...GAME_CLASSES });
  installGameExternals((p) => {
    const file = path.join(REPO, p.replace(/^res:\/\//, ''));
    return fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : null;
  });
}

const RESERVED = new Set(['function', 'default', 'new', 'delete', 'let', 'class', 'of', 'export', 'import', 'yield', 'switch', 'case', 'this', 'typeof', 'void', 'with', 'enum', 'package', 'interface', 'static', 'catch', 'try', 'throw', 'finally', 'do', 'debugger', 'instanceof', 'super', 'extends', 'implements', 'private', 'public', 'protected', 'arguments', 'eval', 'await', 'async', 'undefined', 'NaN', 'Infinity', 'constructor', 'var', 'const']);
export const field = (n: string): string => (RESERVED.has(n) ? n + '_' : n);

/** A TypeScript value as the plain JSON the golden decodes to (keys sorted, V2i/R2i as {x,y}, Color as {$color}). */
export function plain(v: any): any {
  if (v === null || v === undefined) return null;
  if (typeof v !== 'object') return v;
  if (Array.isArray(v)) return v.map(plain);
  if (v instanceof G.V2i) return { x: v.x, y: v.y };
  if (v instanceof G.R2i) return { x: v.position.x, y: v.position.y, w: v.size.x, h: v.size.y };
  if (v instanceof G.Color) return { $color: '#' + v.to_html(true) };
  if (v instanceof G.GDDict) {
    const allStr = v.keys().every((k: any) => typeof k === 'string');
    if (allStr) {
      const o: Record<string, any> = {};
      for (const k of v.keys().slice().sort()) o[k] = plain(v.get(k));
      return o;
    }
    return new Map(v.keys().map((k: any) => [plain(k), plain(v.get(k))]));
  }
  if (v instanceof G.Resource) return v.resource_path !== '' ? v.resource_path : '@anon:' + v.constructor.name;
  return v;
}

/** The golden's decoded value with object keys sorted, for a deep equal that ignores key order. */
export function sorted(v: any): any {
  if (Array.isArray(v)) return v.map(sorted);
  if (v instanceof Map || v === null || typeof v !== 'object') return v;
  const o: Record<string, any> = {};
  for (const k of Object.keys(v).sort()) o[k] = sorted(v[k]);
  return o;
}

/** The golden summary (tools/golden/trace_sheet.gd summarize) must equal what the TypeScript object holds for each key it lists. */
export function summaryDiff(want: any, got: any): string {
  if (want === null) return got === null || got === undefined ? '' : 'want null';
  const bad: string[] = [];
  for (const k of Object.keys(want)) {
    // a sub-resource inside a file is "<file>::Sub_n" in Godot and an anonymous object here
    const anon = (t: string) => t.replace(/"res:[^"]*::[^"]*"/g, '"@anon"').replace(/"@anon:[A-Za-z0-9_]*"/g, '"@anon"');
    const a = anon(JSON.stringify(sorted(decodeNums(want[k]))));
    const b = anon(JSON.stringify(sorted(plainKeys(got[field(k)]))));
    if (a !== b) bad.push(`${k}: want ${a.slice(0, 160)} got ${b.slice(0, 160)}`);
  }
  return bad.join('\n');
}

function decodeNums(v: any): any {
  return decode(v);
}
function plainKeys(v: any): any {
  const p = plain(v);
  return p;
}

/** A JSON value as GDScript's JSON.parse_string gives it (objects become GDDict). */
export function toGd(v: any): any {
  if (Array.isArray(v)) return v.map(toGd);
  if (v !== null && typeof v === 'object') {
    const d = new G.GDDict();
    for (const k of Object.keys(v)) d.set(k, toGd(v[k]));
    return d;
  }
  return v;
}
