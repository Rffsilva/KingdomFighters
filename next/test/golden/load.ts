// Reads the golden traces the Godot tools in tools/golden/ record (next/test/golden/<name>.json.gz).
// Record again with `tools/golden/record.sh [name ...]`. The tags are the ones tools/golden/codec.gd writes:
//   {"$v2": [x, y]}  Vector2i        {"$r2": [x, y, w, h]}  Rect2i        {"bytes": hex} | {"bytes_len", "fnv1a"}  PackedByteArray
//   {"dict": [[k, v], ...]}  a Dictionary with non-string keys           {"f": "1.5"}  a float
// `decode` walks a value and rebuilds the tags with the caller's own types (the transpiler's V2i / R2i), so a test compares
// what the TypeScript port produced with what Godot produced.
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const here = dirname(fileURLToPath(import.meta.url));

export function loadGolden<T = any>(name: string): T {
  return JSON.parse(gunzipSync(readFileSync(join(here, `${name}.json.gz`))).toString('utf8')) as T;
}

export interface Hooks {
  v2?: (x: number, y: number) => unknown;
  r2?: (x: number, y: number, w: number, h: number) => unknown;
}

const plain: Required<Hooks> = {
  v2: (x, y) => ({ x, y }),
  r2: (x, y, w, h) => ({ x, y, w, h }),
};

export function decode(v: any, hooks: Hooks = {}): any {
  const h = { ...plain, ...hooks };
  const walk = (n: any): any => {
    if (Array.isArray(n)) return n.map(walk);
    if (n === null || typeof n !== 'object') return n;
    if ('$v2' in n) return h.v2(n.$v2[0], n.$v2[1]);
    if ('$r2' in n) return h.r2(n.$r2[0], n.$r2[1], n.$r2[2], n.$r2[3]);
    if ('f' in n && Object.keys(n).length === 1) return Number(n.f);
    if ('dict' in n && Object.keys(n).length === 1) return new Map(n.dict.map(([k, val]: [any, any]) => [walk(k), walk(val)]));
    const out: Record<string, any> = {};
    for (const k of Object.keys(n)) out[k] = walk(n[k]);
    return out;
  };
  return walk(v);
}

/** FNV-1a 32 bit over bytes, the same as GoldenCodec.fnv1a. */
export function fnv1a(bytes: ArrayLike<number>): number {
  let hash = 0x811c9dc5;
  for (let i = 0; i < bytes.length; i++) {
    hash = Math.imul(hash ^ bytes[i], 0x01000193) >>> 0;
  }
  return hash >>> 0;
}
