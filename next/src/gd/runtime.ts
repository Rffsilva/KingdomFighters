// The GDScript runtime for the transpiled sim (next/tools/gd2ts): the value types (Vector2i, Rect2i), Dictionary, the
// Array / String methods under their GDScript names (as `$name`, so they never clash with JavaScript's own), exact
// 64-bit integer helpers, and the resource registry. Everything here is plain TypeScript, no engine.
//
// Rules the generated code relies on:
//  - ints are JS numbers (exact below 2^53); the few places that can pass it (the RNG) go through iadd/isub/imul and
//    the bit helpers, which fall back to BigInt and give back a number when it fits;
//  - "/" on two ints truncates toward zero (Math.trunc in the generated code, `div` when the types are not known);
//  - Vector2i is immutable: `v.x = 3` is rewritten by the generator as `v = new V2i(3, v.y)`;
//  - StringName and String are both JS strings.

/* eslint-disable @typescript-eslint/no-explicit-any */

// ---------------------------------------------------------------------------------------------------------------------
// ints

export type I = number | bigint;
const TWO32 = 4294967296;
const MAXS = BigInt(Number.MAX_SAFE_INTEGER);
const MINS = -MAXS;

const big = (a: I): bigint => (typeof a === 'bigint' ? a : BigInt(a));
const norm = (b: bigint): I => {
  b = BigInt.asIntN(64, b);
  return b >= MINS && b <= MAXS ? Number(b) : b;
};

export function iadd(a: I, b: I): I {
  if (typeof a === 'number' && typeof b === 'number') {
    const r = a + b;
    if (Number.isSafeInteger(r)) return r;
  }
  return norm(big(a) + big(b));
}
export function isub(a: I, b: I): I {
  if (typeof a === 'number' && typeof b === 'number') {
    const r = a - b;
    if (Number.isSafeInteger(r)) return r;
  }
  return norm(big(a) - big(b));
}
export function imul(a: I, b: I): I {
  if (typeof a === 'number' && typeof b === 'number') {
    const r = a * b;
    if (Number.isSafeInteger(r)) return r;
  }
  return norm(big(a) * big(b));
}

function bitop(a: I, b: I, f32: (x: number, y: number) => number, fbig: (x: bigint, y: bigint) => bigint): I {
  if (typeof a === 'number' && typeof b === 'number') {
    if ((a | 0) === a && (b | 0) === b) return f32(a, b);
    if (Number.isSafeInteger(a) && Number.isSafeInteger(b)) {
      const ah = Math.floor(a / TWO32);
      const bh = Math.floor(b / TWO32);
      const al = a - ah * TWO32;
      const bl = b - bh * TWO32;
      return f32(ah, bh) * TWO32 + (f32(al, bl) >>> 0);
    }
  }
  return norm(fbig(big(a), big(b)));
}
export const band = (a: I, b: I): I => bitop(a, b, (x, y) => x & y, (x, y) => x & y);
export const bor = (a: I, b: I): I => bitop(a, b, (x, y) => x | y, (x, y) => x | y);
export const bxor = (a: I, b: I): I => bitop(a, b, (x, y) => x ^ y, (x, y) => x ^ y);
export const bnot = (a: I): I => (typeof a === 'number' ? -a - 1 : norm(~a));
export function imod(a: I, b: I): I {
  if (typeof a === 'number' && typeof b === 'number') return a % b;
  return norm(big(a) % big(b));
}
export function shl(a: I, n: number): I {
  if (typeof a === 'number' && n < 53) {
    const r = a * Math.pow(2, n);
    if (Number.isSafeInteger(r)) return r;
  }
  return norm(big(a) << BigInt(n));
}
export function shr(a: I, n: number): I {
  if (typeof a === 'number') return Math.floor(a / Math.pow(2, n));
  return norm(a >> BigInt(n));
}
export const clamp = (v: number, lo: number, hi: number): number => (v < lo ? lo : v > hi ? hi : v);
export const roundi = (v: number): number => (v < 0 ? -Math.round(-v) : Math.round(v));
export const posmod = (a: number, b: number): number => ((a % b) + b) % b;
export const wrapi = (v: number, lo: number, hi: number): number => lo + posmod(v - lo, hi - lo);
export const snappedi = (v: number, step: number): number => (step === 0 ? v : Math.round(v / step) * step);
export const pow = (a: number, b: number): number => Math.pow(a, b);
export const fmod = (a: number, b: number): number => a % b;
export const lerp = (a: number, b: number, t: number): number => a + (b - a) * t;
export const lerpf = lerp;
export const sin = Math.sin;
export const cos = Math.cos;
export const atan2 = Math.atan2;
export const sqrt = Math.sqrt;
export const deg_to_rad = (d: number): number => (d * Math.PI) / 180;
export const rad_to_deg = (r: number): number => (r * 180) / Math.PI;
export const is_equal_approx = (a: number, b: number): boolean => Math.abs(a - b) < 1e-5 * Math.max(1, Math.abs(a));
export const is_zero_approx = (a: number): boolean => Math.abs(a) < 1e-5;
export const typeof_ = (_v: any): number => 0;
export { typeof_ as typeof };

export function int(v: any): number {
  if (typeof v === 'number') return Math.trunc(v);
  if (typeof v === 'boolean') return v ? 1 : 0;
  if (typeof v === 'string') {
    const n = parseInt(v, 10);
    return Number.isNaN(n) ? 0 : n;
  }
  if (typeof v === 'bigint') return Number(v);
  return 0;
}

export function randi(): number {
  return Math.floor(Math.random() * 2147483647);
}
export function randf(): number {
  return Math.random();
}
export function randi_range(a: number, b: number): number {
  return a + Math.floor(Math.random() * (b - a + 1));
}

// ---------------------------------------------------------------------------------------------------------------------
// Vector2i, Rect2i, Vector2

const itrunc = Math.trunc;

export class V2i {
  static readonly ZERO = new V2i(0, 0);
  static readonly ONE = new V2i(1, 1);
  static readonly LEFT = new V2i(-1, 0);
  static readonly RIGHT = new V2i(1, 0);
  static readonly UP = new V2i(0, -1);
  static readonly DOWN = new V2i(0, 1);
  readonly x: number;
  readonly y: number;
  /** `Vector2i(x, y)`, and GDScript's copy form `Vector2i(v)` (a Vector2i or Vector2; floats truncate): the generated code uses it, e.g. DungeonRunner.at_chest. */
  constructor(x: number | { x: number; y: number } = 0, y: number = 0) {
    if (typeof x === "object") { this.x = itrunc(x.x); this.y = itrunc(x.y); } else { this.x = x; this.y = y; }
  }
  add(o: V2i): V2i { return new V2i(this.x + o.x, this.y + o.y); }
  sub(o: V2i): V2i { return new V2i(this.x - o.x, this.y - o.y); }
  mul(o: V2i | number): V2i {
    return typeof o === 'number' ? new V2i(this.x * o, this.y * o) : new V2i(this.x * o.x, this.y * o.y);
  }
  div(o: V2i | number): V2i {
    return typeof o === 'number'
      ? new V2i(itrunc(this.x / o), itrunc(this.y / o))
      : new V2i(itrunc(this.x / o.x), itrunc(this.y / o.y));
  }
  add_r(n: number): V2i { return new V2i(n + this.x, n + this.y); }
  sub_r(n: number): V2i { return new V2i(n - this.x, n - this.y); }
  mul_r(n: number): V2i { return new V2i(n * this.x, n * this.y); }
  div_r(n: number): V2i { return new V2i(itrunc(n / this.x), itrunc(n / this.y)); }
  neg(): V2i { return new V2i(-this.x, -this.y); }
  eq(o: any): boolean { return o instanceof V2i && o.x === this.x && o.y === this.y; }
  $length_squared(): number { return this.x * this.x + this.y * this.y; }
  $length(): number { return Math.sqrt(this.x * this.x + this.y * this.y); }
  $distance_squared_to(o: V2i): number { const dx = o.x - this.x, dy = o.y - this.y; return dx * dx + dy * dy; }
  $distance_to(o: V2i): number { return Math.sqrt(this.$distance_squared_to(o)); }
  $dot(o: V2i): number { return this.x * o.x + this.y * o.y; }
  $abs(): V2i { return new V2i(Math.abs(this.x), Math.abs(this.y)); }
  $sign(): V2i { return new V2i(Math.sign(this.x), Math.sign(this.y)); }
  $clamp(lo: V2i, hi: V2i): V2i { return new V2i(clamp(this.x, lo.x, hi.x), clamp(this.y, lo.y, hi.y)); }
  $maxi(n: number): V2i { return new V2i(Math.max(this.x, n), Math.max(this.y, n)); }
  $mini(n: number): V2i { return new V2i(Math.min(this.x, n), Math.min(this.y, n)); }
  $aspect(): number { return this.x / this.y; }
  toString(): string { return `(${this.x}, ${this.y})`; }
}
export class V2f {
  readonly x: number;
  readonly y: number;
  /** Vector2(x, y), or Vector2(a Vector2i). */
  constructor(x: any = 0, y: number = 0) {
    if (x !== null && typeof x === 'object') {
      this.x = x.x;
      this.y = x.y;
    } else {
      this.x = x;
      this.y = y;
    }
  }
  $length(): number { return Math.sqrt(this.x * this.x + this.y * this.y); }
}

/** Vector3i: an immutable integer triple (the courtyard's plazas and yards). */
export class V3i {
  constructor(public x = 0, public y = 0, public z = 0) {}
  equals(o: V3i): boolean { return this.x === o.x && this.y === o.y && this.z === o.z; }
}

export class R2i {
  constructor(readonly position: V2i = V2i.ZERO, readonly size: V2i = V2i.ZERO) {}
  get x(): number { return this.position.x; }
  get y(): number { return this.position.y; }
  get end(): V2i { return this.position.add(this.size); }
  eq(o: any): boolean { return o instanceof R2i && o.position.eq(this.position) && o.size.eq(this.size); }
  $has_point(p: V2i): boolean {
    return p.x >= this.position.x && p.y >= this.position.y && p.x < this.position.x + this.size.x && p.y < this.position.y + this.size.y;
  }
  $grow(n: number): R2i { return new R2i(new V2i(this.position.x - n, this.position.y - n), new V2i(this.size.x + 2 * n, this.size.y + 2 * n)); }
  $grow_individual(l: number, t: number, r: number, b: number): R2i {
    return new R2i(new V2i(this.position.x - l, this.position.y - t), new V2i(this.size.x + l + r, this.size.y + t + b));
  }
  $get_center(): V2i { return this.position.add(this.size.div(2)); }
  $intersects(o: R2i): boolean {
    return this.position.x < o.position.x + o.size.x && this.position.x + this.size.x > o.position.x &&
      this.position.y < o.position.y + o.size.y && this.position.y + this.size.y > o.position.y;
  }
  $encloses(o: R2i): boolean {
    return o.position.x >= this.position.x && o.position.y >= this.position.y &&
      o.position.x + o.size.x <= this.position.x + this.size.x && o.position.y + o.size.y <= this.position.y + this.size.y;
  }
  $expand(p: V2i): R2i {
    const x0 = Math.min(this.position.x, p.x), y0 = Math.min(this.position.y, p.y);
    const x1 = Math.max(this.position.x + this.size.x, p.x), y1 = Math.max(this.position.y + this.size.y, p.y);
    return new R2i(new V2i(x0, y0), new V2i(x1 - x0, y1 - y0));
  }
  $merge(o: R2i): R2i {
    const x0 = Math.min(this.position.x, o.position.x), y0 = Math.min(this.position.y, o.position.y);
    const x1 = Math.max(this.position.x + this.size.x, o.position.x + o.size.x);
    const y1 = Math.max(this.position.y + this.size.y, o.position.y + o.size.y);
    return new R2i(new V2i(x0, y0), new V2i(x1 - x0, y1 - y0));
  }
  $intersection(o: R2i): R2i {
    const x0 = Math.max(this.position.x, o.position.x), y0 = Math.max(this.position.y, o.position.y);
    const x1 = Math.min(this.position.x + this.size.x, o.position.x + o.size.x);
    const y1 = Math.min(this.position.y + this.size.y, o.position.y + o.size.y);
    if (x1 <= x0 || y1 <= y0) return new R2i();
    return new R2i(new V2i(x0, y0), new V2i(x1 - x0, y1 - y0));
  }
  $abs(): R2i { return this; }
}
export function rect2i(...a: any[]): R2i {
  if (a.length === 0) return new R2i();
  if (a.length === 2) return new R2i(a[0], a[1]);
  return new R2i(new V2i(a[0], a[1]), new V2i(a[2], a[3]));
}

export class Color {
  constructor(public r = 0, public g = 0, public b = 0, public a = 1) {}
  to_html(with_alpha = true): string {
    const h = (v: number) => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, '0');
    return h(this.r) + h(this.g) + h(this.b) + (with_alpha ? h(this.a) : '');
  }
  static html_is_valid(text: string): boolean {
    return /^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(text);
  }
  static html(text: string): Color {
    let t = text.replace(/^#/, '');
    if (t.length === 3 || t.length === 4) t = t.split('').map((c) => c + c).join('');
    if (!/^([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(t)) return new Color(0, 0, 0, 1);
    const n = (i: number) => parseInt(t.slice(i, i + 2), 16) / 255;
    return new Color(n(0), n(2), n(4), t.length === 8 ? n(6) : 1);
  }
}

// ---------------------------------------------------------------------------------------------------------------------
// objects and resources

let nextId = 1;
const ids = new WeakMap<object, number>();

export class GDObject {
  $get_instance_id(): number {
    let id = ids.get(this);
    if (id === undefined) {
      id = nextId++;
      ids.set(this, id);
    }
    return id;
  }
  $get(name: string): any {
    const v = (this as any)[name];
    return v === undefined ? null : v;
  }
  $set(name: string, v: any): void {
    (this as any)[name] = v;
  }
  /** Shallow copy, like Resource.duplicate(): same class, same field values (arrays and dictionaries are shared). */
  $duplicate(_deep?: boolean): any {
    const c = Object.create(Object.getPrototypeOf(this));
    for (const k of Object.keys(this)) c[k] = (this as any)[k];
    return c;
  }
}
export class Resource extends GDObject {
  resource_path = '';
  $duplicate(_deep?: boolean): any {
    const c = super.$duplicate();
    c.resource_path = '';
    return c;
  }
}
export const RefCounted = GDObject;
export const Object_ = GDObject;
export { Object_ as Object };
export const Callable = Function;

export function get_instance_id(o: any): number {
  return o.$get_instance_id();
}

// Resource registry: the data loader (data.ts) installs the resolver; `res(path)` builds a resource once and keeps it.
let resolver: ((path: string) => any) | null = null;
const resCache = new Map<string, any>();
export function setResolver(f: ((path: string) => any) | null): void {
  resolver = f;
  resCache.clear();
}
// Resources the data export does not cover (art-side files such as the sprite rig), set by hand: they survive setResolver.
const fixedRes = new Map<string, any>();
export function setFixedResource(path: string, r: any): void {
  fixedRes.set(path, r);
}
export function res(path: string): any {
  if (fixedRes.has(path)) return fixedRes.get(path);
  if (resCache.has(path)) return resCache.get(path);
  if (!resolver) throw new Error('no resource resolver installed (' + path + ')');
  const r = resolver(path);
  resCache.set(path, r);
  return r;
}
export const load = res;
export const ResourceLoader = {
  load: (p: string): any => res(p),
  exists: (p: string): boolean => {
    try {
      return res(p) != null;
    } catch {
      return false;
    }
  },
};
let classTable: Record<string, any> = {};
export function setClasses(c: Record<string, any>): void {
  classTable = c;
}
/** GDScript `x is T`: builtin types by shape (an integer-valued number is an int), script classes by name. */
export function is_type(v: any, name: string): boolean {
  switch (name) {
    case 'Dictionary': return v instanceof GDDict;
    case 'Array': return Array.isArray(v);
    case 'String': case 'StringName': return typeof v === 'string';
    case 'int': return typeof v === 'number' && Number.isInteger(v);
    case 'float': return typeof v === 'number';
    case 'bool': return typeof v === 'boolean';
    case 'Vector2i': return v instanceof V2i;
    case 'Rect2i': return v instanceof R2i;
    case 'Vector2': return v instanceof V2f;
    case 'Color': return v instanceof Color;
    case 'Resource': return v instanceof Resource;
    case 'RefCounted': case 'Object': return v !== null && typeof v === 'object';
  }
  const C = classTable[name];
  return C !== undefined && v instanceof C;
}
/** String.num(x, decimals): fixed decimals, or the shortest form (up to 14 significant digits) when decimals is -1. */
export function String_num(x: number, decimals = -1): string {
  if (decimals >= 0) return x.toFixed(decimals);
  return String(Number(x.toPrecision(14)));
}
const externals: Record<string, any> = {};
export function setExternal(name: string, impl: any): void {
  externals[name] = impl;
}
export function ext(name: string): any {
  if (!(name in externals)) throw new Error('external class not provided: ' + name);
  return externals[name];
}
export const Time = {
  get_ticks_msec: () => Date.now(), get_ticks_usec: () => Math.round(performance.now() * 1000), get_unix_time_from_system: () => Date.now() / 1000,
  /** Godot's Time.get_datetime_string_from_unix_time: "2026-12-10T20:15:00" (UTC), a space in place of the T when `use_space`. */
  get_datetime_string_from_unix_time: (t: number, use_space = false) => {
    const d = new Date(Math.max(0, Number(t) || 0) * 1000);
    const s = Number.isFinite(d.getTime()) ? d.toISOString().slice(0, 19) : '1970-01-01T00:00:00';
    return use_space ? s.replace('T', ' ') : s;
  },
};
export const OS = { get_unix_time: () => Date.now() / 1000 };
/** GDScript's var_to_str and str_to_var for the plain values a baked Skill's changes hold (numbers, strings, bools, lists, dictionaries): one fixed text
 *  per value (the owner session names an upgraded Skill by it), read back by the other machine. */
export function var_to_str(v: any): string { return globalThis.JSON.stringify(toPlain(v)); }
export function str_to_var(s: any): any { try { return fromPlain(globalThis.JSON.parse(String(s))); } catch { return null; } }
export const Engine = {};
export class JSON {
  data: any = null;
  parse(text: string): number {
    try {
      this.data = fromPlain(globalThis.JSON.parse(text));
      return 0;
    } catch {
      return 1;
    }
  }
  $parse(text: string): number { return this.parse(text); }
  $get_data(): any { return this.data; }
  $get_error_message(): string { return 'parse error'; }
  /** Godot's JSON.stringify: keys sorted (sort_keys is on by default), optional indent. */
  static stringify(v: any, indent = '', sortKeys = true): string {
    const walk = (n: any): any => {
      if (Array.isArray(n)) return n.map(walk);
      if (n !== null && typeof n === 'object') {
        const o: Record<string, any> = {};
        const ks = Object.keys(n);
        if (sortKeys) ks.sort();
        for (const k of ks) o[k] = walk(n[k]);
        return o;
      }
      return n;
    };
    return globalThis.JSON.stringify(walk(toPlain(v)), null, indent === '' ? undefined : indent);
  }
  static parse_string(text: string): any { return fromPlain(globalThis.JSON.parse(text)); }
}

// ---------------------------------------------------------------------------------------------------------------------
// Dictionary

const vkey = (k: any): any => (k instanceof V2i ? `\u0001${k.x},${k.y}` : k);

export class GDDict {
  m = new Map<any, any>();
  orig: Map<any, any> | null = null;
  constructor(entries?: Iterable<[any, any]>) {
    if (entries) for (const [k, v] of entries) this.set(k, v);
  }
  get(k: any): any {
    const v = this.m.get(vkey(k));
    return v === undefined ? null : v;
  }
  set(k: any, v: any): void {
    if (k instanceof V2i) {
      const n = vkey(k);
      (this.orig ??= new Map()).set(n, k);
      this.m.set(n, v);
    } else this.m.set(k, v);
  }
  has(k: any): boolean { return this.m.has(vkey(k)); }
  erase(k: any): boolean {
    const n = vkey(k);
    this.orig?.delete(n);
    return this.m.delete(n);
  }
  get size_(): number { return this.m.size; }
  keys(): any[] {
    const out: any[] = [];
    for (const k of this.m.keys()) out.push(this.orig && this.orig.has(k) ? this.orig.get(k) : k);
    return out;
  }
  values(): any[] { return [...this.m.values()]; }
  entries(): [any, any][] {
    const out: [any, any][] = [];
    for (const [k, v] of this.m) out.push([this.orig && this.orig.has(k) ? this.orig.get(k) : k, v]);
    return out;
  }
  // GDScript names
  $get(k: any, d: any = null): any {
    const v = this.m.get(vkey(k));
    return v === undefined ? d : v;
  }
  $set(k: any, v: any): void { this.set(k, v); }
  $has(k: any): boolean { return this.has(k); }
  $has_all(ks: any[]): boolean { return ks.every((k) => this.has(k)); }
  $erase(k: any): boolean { return this.erase(k); }
  $size(): number { return this.m.size; }
  $is_empty(): boolean { return this.m.size === 0; }
  $keys(): any[] { return this.keys(); }
  $values(): any[] { return this.values(); }
  $clear(): void { this.m.clear(); this.orig = null; }
  $duplicate(deep = false): GDDict {
    const d = new GDDict();
    for (const [k, v] of this.entries()) d.set(k, deep ? dup(v, true) : v);
    return d;
  }
  $merge(o: GDDict, overwrite = false): void {
    for (const [k, v] of o.entries()) if (overwrite || !this.has(k)) this.set(k, v);
  }
  $get_or_add(k: any, d: any = null): any {
    if (!this.has(k)) this.set(k, d);
    return this.get(k);
  }
  $find_key(v: any): any {
    for (const [k, x] of this.entries()) if (eq(x, v)) return k;
    return null;
  }
  $hash(): number { return 0; }
  $assign(o: GDDict): void { this.$clear(); this.$merge(o, true); }
}
export const dict_cast = (d: any): any => d;
export const dict = (entries: [any, any][]): GDDict => new GDDict(entries);
export const Dictionary = GDDict;

function dup(v: any, deep: boolean): any {
  if (Array.isArray(v)) return deep ? v.map((x) => dup(x, true)) : v.slice();
  if (v instanceof GDDict) return v.$duplicate(deep);
  return v;
}

// ---------------------------------------------------------------------------------------------------------------------
// generic operators on values of a type the generator could not know

export function truthy(v: any): boolean {
  if (v === null || v === undefined) return false;
  switch (typeof v) {
    case 'boolean': return v;
    case 'number': return v !== 0;
    case 'bigint': return v !== 0n;
    case 'string': return v !== '';
    case 'function': return true;
  }
  if (Array.isArray(v)) return v.length > 0;
  if (v instanceof GDDict) return v.m.size > 0;
  if (v instanceof V2i) return v.x !== 0 || v.y !== 0;
  return true;
}

export function eq(a: any, b: any): boolean {
  if (a === b) return true;
  if (a == null || b == null) return a == null && b == null;
  if (a instanceof V2i || a instanceof R2i) return a.eq(b);
  if (Array.isArray(a)) {
    if (!Array.isArray(b) || a.length !== b.length) return false;
    for (let i = 0; i < a.length; i++) if (!eq(a[i], b[i])) return false;
    return true;
  }
  if (a instanceof GDDict) {
    if (!(b instanceof GDDict) || a.m.size !== b.m.size) return false;
    for (const [k, v] of a.entries()) if (!b.has(k) || !eq(v, b.get(k))) return false;
    return true;
  }
  if (typeof a === 'bigint' || typeof b === 'bigint') return BigInt(a) === BigInt(b);
  return false;
}

export function cmp(op: string, a: any, b: any): boolean {
  if (a instanceof V2i && b instanceof V2i) {
    const c = a.x !== b.x ? a.x - b.x : a.y - b.y;
    return op === '<' ? c < 0 : op === '>' ? c > 0 : op === '<=' ? c <= 0 : c >= 0;
  }
  return op === '<' ? a < b : op === '>' ? a > b : op === '<=' ? a <= b : a >= b;
}

export function add(a: any, b: any): any {
  if (typeof a === 'number' && typeof b === 'number') return a + b;
  if (typeof a === 'string') return a + b;
  if (a instanceof V2i) return typeof b === 'number' ? a.add_r(b) : a.add(b);
  if (Array.isArray(a)) return a.concat(b);
  if (typeof a === 'bigint' || typeof b === 'bigint') return iadd(a, b);
  throw new Error('add: bad operands ' + a + ' ' + b);
}
export function sub(a: any, b: any): any {
  if (typeof a === 'number' && typeof b === 'number') return a - b;
  if (a instanceof V2i && b instanceof V2i) return a.sub(b);
  if (typeof a === 'bigint' || typeof b === 'bigint') return isub(a, b);
  throw new Error('sub: bad operands ' + a + ' ' + b);
}
export function mul(a: any, b: any): any {
  if (typeof a === 'number' && typeof b === 'number') return a * b;
  if (a instanceof V2i) return a.mul(b);
  if (b instanceof V2i) return b.mul_r(a);
  if (typeof a === 'bigint' || typeof b === 'bigint') return imul(a, b);
  throw new Error('mul: bad operands ' + a + ' ' + b);
}
export function div(a: any, b: any): any {
  if (typeof a === 'number' && typeof b === 'number') return Number.isInteger(a) && Number.isInteger(b) ? Math.trunc(a / b) : a / b;
  if (a instanceof V2i) return a.div(b);
  throw new Error('div: bad operands ' + a + ' ' + b);
}
export function mod(a: any, b: any): any {
  if (typeof a === 'string') return fmt(a, b);
  return a % b;
}

export function idx(o: any, k: any): any {
  if (o instanceof GDDict) return o.get(k);
  if (Array.isArray(o)) return o[k < 0 ? o.length + k : k];
  if (typeof o === 'string') return o[k];
  if (o instanceof V2i) return k === 0 ? o.x : o.y;
  if (o == null) throw new Error('index on null');
  return o[k];
}
export function at(a: any[], i: number): any {
  return a[i < 0 ? a.length + i : i];
}
export function setidx(o: any, k: any, v: any): void {
  if (o instanceof GDDict) o.set(k, v);
  else if (Array.isArray(o)) o[k < 0 ? o.length + k : k] = v;
  else o[k] = v;
}
export function mem(o: any, k: string): any {
  if (o instanceof GDDict) return o.get(k);
  if (o == null) throw new Error('member ' + k + ' of null');
  const v = o[k];
  return v === undefined ? null : v;
}
export function setmem(o: any, k: string, v: any): void {
  if (o instanceof GDDict) o.set(k, v);
  else o[k] = v;
}
export function inop(a: any, b: any): boolean {
  if (Array.isArray(b)) {
    if (typeof a === 'number' || typeof a === 'string') return b.includes(a);
    for (const x of b) if (eq(x, a)) return true;
    return false;
  }
  if (b instanceof GDDict) return b.has(a);
  if (typeof b === 'string') return b.includes(a);
  if (b instanceof GDObject) return typeof a === 'string' && a in b;
  return false;
}
export function iter(x: any): any[] {
  if (Array.isArray(x)) return x;
  if (x instanceof GDDict) return x.keys();
  if (typeof x === 'number') return range(x);
  if (typeof x === 'string') return x.split('');
  if (x == null) return [];
  throw new Error('not iterable');
}
export function range(a: number, b?: number, c?: number): number[] {
  let lo = 0, hi = a, st = 1;
  if (b !== undefined) { lo = a; hi = b; }
  if (c !== undefined) st = c;
  const out: number[] = [];
  if (st > 0) for (let i = lo; i < hi; i += st) out.push(i);
  else for (let i = lo; i > hi; i += st) out.push(i);
  return out;
}
export function packed(...a: any[]): any[] {
  if (a.length === 1 && Array.isArray(a[0])) return a[0].slice();
  return a;
}
export function match_array(v: any, n: number): boolean {
  return Array.isArray(v) && v.length === n;
}
export function is_same(a: any, b: any): boolean {
  return a === b;
}
export function call(f: any, ...a: any[]): any {
  return f(...a);
}
export function has_method(o: any, name: string): boolean {
  return o != null && typeof o[name] === 'function';
}
export function get_class(o: any): string {
  return o?.constructor?.name ?? 'Object';
}
export function valid(f: any): boolean {
  return f != null;
}
export function print(...a: any[]): void {
  // eslint-disable-next-line no-console
  console.log(...a);
}
export function len(x: any): number {
  if (x instanceof GDDict) return x.m.size;
  return x.length;
}
export function hash(v: any): number {
  if (typeof v === 'string') return strHash(v);
  if (typeof v === 'number') return v | 0;
  return 0;
}
/** Godot's String.hash(): djb2 over the code points, as an unsigned 32-bit number. */
export function strHash(s: string): number {
  let h = 5381;
  for (const ch of s) h = (Math.imul(h, 33) + (ch.codePointAt(0) as number)) >>> 0;
  return h;
}

// ---------------------------------------------------------------------------------------------------------------------
// text

export function str(v: any): string {
  if (v === null || v === undefined) return '<null>';
  if (typeof v === 'string') return v;
  if (typeof v === 'number') return Number.isInteger(v) ? String(v) : String(v);
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (v instanceof V2i) return v.toString();
  if (Array.isArray(v)) return '[' + v.map(strq).join(', ') + ']';
  if (v instanceof GDDict) return '{ ' + v.entries().map(([k, x]) => strq(k) + ': ' + strq(x)).join(', ') + ' }';
  return String(v);
}
const strq = (v: any): string => (typeof v === 'string' ? '"' + v + '"' : str(v));

/** GDScript's `"..." % args`. */
export function fmt(f: string, args: any): string {
  const list = Array.isArray(args) ? args : [args];
  let i = 0;
  return f.replace(/%([-+ 0]*)(\d+)?(?:\.(\d+))?([dsfxXcob%])/g, (_m, flags: string, width: string, prec: string, conv: string) => {
    if (conv === '%') return '%';
    const v = list[i++];
    let s: string;
    switch (conv) {
      case 'd': s = String(int(v)); break;
      case 's': s = str(v); break;
      case 'f': s = Number(v).toFixed(prec === undefined ? 6 : parseInt(prec, 10)); break;
      case 'x': s = int(v).toString(16); break;
      case 'X': s = int(v).toString(16).toUpperCase(); break;
      case 'o': s = int(v).toString(8); break;
      case 'b': s = int(v).toString(2); break;
      case 'c': s = String.fromCodePoint(int(v)); break;
      default: s = String(v);
    }
    const w = width ? parseInt(width, 10) : 0;
    if (s.length < w) {
      if (flags.includes('-')) s = s + ' '.repeat(w - s.length);
      else if (flags.includes('0') && conv !== 's') s = '0'.repeat(w - s.length) + s;
      else s = ' '.repeat(w - s.length) + s;
    }
    return s;
  });
}

// ---------------------------------------------------------------------------------------------------------------------
// plain-data conversion (for the golden traces and the data files)

/** A value as plain JSON: Vector2i {"$v2i":[x,y]}, Rect2i {"$r2i":[...]}, Dictionary an object (order kept). */
export function toPlain(v: any): any {
  if (v === null || v === undefined) return null;
  if (typeof v === 'bigint') return Number(v);
  if (typeof v !== 'object') return v;
  if (v instanceof V2i) return { $v2i: [v.x, v.y] };
  if (v instanceof R2i) return { $r2i: [v.position.x, v.position.y, v.size.x, v.size.y] };
  if (Array.isArray(v)) return v.map(toPlain);
  if (v instanceof GDDict) {
    const o: any = {};
    for (const [k, x] of v.entries()) o[typeof k === 'string' ? k : str(k)] = toPlain(x);
    return o;
  }
  if (v instanceof GDObject) {
    const o: any = {};
    for (const k of Object.keys(v)) o[k] = toPlain((v as any)[k]);
    return o;
  }
  return v;
}
export function fromPlain(v: any): any {
  if (v === null || typeof v !== 'object') return v;
  if (Array.isArray(v)) return v.map(fromPlain);
  if ('$v2i' in v) return new V2i(v.$v2i[0], v.$v2i[1]);
  if ('$r2i' in v) return new R2i(new V2i(v.$r2i[0], v.$r2i[1]), new V2i(v.$r2i[2], v.$r2i[3]));
  const d = new GDDict();
  for (const k of Object.keys(v)) d.set(k, fromPlain(v[k]));
  return d;
}

// ---------------------------------------------------------------------------------------------------------------------
// Array methods under their GDScript names ($-prefixed so JavaScript's own never clash)

function def(proto: any, name: string, fn: (...a: any[]) => any): void {
  Object.defineProperty(proto, name, { value: fn, writable: true, configurable: true, enumerable: false });
}
const AP: any = Array.prototype;
def(AP, '$size', function (this: any[]) { return this.length; });
def(AP, '$is_empty', function (this: any[]) { return this.length === 0; });
// PackedByteArray.get_string_from_utf8 (byte arrays are number[] here)
def(AP, '$get_string_from_utf8', function (this: number[]) { return new TextDecoder().decode(Uint8Array.from(this)); });
def(AP, '$has', function (this: any[], v: any) { return inop(v, this); });
def(AP, '$find', function (this: any[], v: any, from = 0) {
  for (let i = from; i < this.length; i++) if (this[i] === v || eq(this[i], v)) return i;
  return -1;
});
def(AP, '$rfind', function (this: any[], v: any) {
  for (let i = this.length - 1; i >= 0; i--) if (this[i] === v || eq(this[i], v)) return i;
  return -1;
});
def(AP, '$count', function (this: any[], v: any) { let n = 0; for (const x of this) if (eq(x, v)) n++; return n; });
def(AP, '$front', function (this: any[]) { return this.length ? this[0] : null; });
def(AP, '$back', function (this: any[]) { return this.length ? this[this.length - 1] : null; });
def(AP, '$pop_back', function (this: any[]) { return this.length ? this.pop() : null; });
def(AP, '$pop_front', function (this: any[]) { return this.length ? this.shift() : null; });
def(AP, '$pop_at', function (this: any[], i: number) { return this.splice(i < 0 ? this.length + i : i, 1)[0] ?? null; });
def(AP, '$append', function (this: any[], v: any) { this.push(v); });
def(AP, '$push_back', function (this: any[], v: any) { this.push(v); });
def(AP, '$push_front', function (this: any[], v: any) { this.unshift(v); });
def(AP, '$append_array', function (this: any[], o: any[]) { for (const x of o) this.push(x); });
def(AP, '$assign', function (this: any[], o: any[]) { this.length = 0; for (const x of o) this.push(x); });
def(AP, '$insert', function (this: any[], i: number, v: any) { this.splice(i, 0, v); return 0; });
def(AP, '$erase', function (this: any[], v: any) {
  const i = (this as any).$find(v);
  if (i >= 0) this.splice(i, 1);
});
def(AP, '$remove_at', function (this: any[], i: number) { this.splice(i < 0 ? this.length + i : i, 1); });
def(AP, '$clear', function (this: any[]) { this.length = 0; });
def(AP, '$resize', function (this: any[], n: number) {
  const old = this.length;
  this.length = n;
  for (let i = old; i < n; i++) this[i] = 0;
  return 0;
});
def(AP, '$fill', function (this: any[], v: any) { this.fill(v); });
def(AP, '$duplicate', function (this: any[], deep = false) { return deep ? this.map((x) => dup(x, true)) : this.slice(); });
def(AP, '$slice', function (this: any[], b: number, e?: number) { return this.slice(b, e === undefined || e >= 2147483647 ? undefined : e); });
def(AP, '$filter', function (this: any[], f: any) { return this.filter((x) => f(x)); });
def(AP, '$map', function (this: any[], f: any) { return this.map((x) => f(x)); });
def(AP, '$any', function (this: any[], f: any) { return this.some((x) => truthy(f(x))); });
def(AP, '$all', function (this: any[], f: any) { return this.every((x) => truthy(f(x))); });
def(AP, '$reduce', function (this: any[], f: any, init?: any) { return init === undefined ? this.reduce((a, x) => f(a, x)) : this.reduce((a, x) => f(a, x), init); });
def(AP, '$reverse', function (this: any[]) { this.reverse(); });
def(AP, '$sort', function (this: any[]) { this.sort((a, b) => (a < b ? -1 : a > b ? 1 : 0)); });
def(AP, '$sort_custom', function (this: any[], f: any) { this.sort((a, b) => (truthy(f(a, b)) ? -1 : truthy(f(b, a)) ? 1 : 0)); });
def(AP, '$max', function (this: any[]) { return this.length ? this.reduce((a, b) => (b > a ? b : a)) : null; });
def(AP, '$min', function (this: any[]) { return this.length ? this.reduce((a, b) => (b < a ? b : a)) : null; });
def(AP, '$hash', function (this: any[]) { return 0; });
def(AP, '$is_typed', function (this: any[]) { return true; });
def(AP, '$has_all', function (this: any[], o: any[]) { return o.every((x) => inop(x, this)); });
def(AP, '$get', function (this: any[], i: number) { return this[i] ?? null; });
def(AP, '$join', function (this: any[], sep: string) { return this.join(sep); });

// String methods
const SP: any = String.prototype;
def(SP, '$length', function (this: string) { return this.length; });
def(SP, '$is_empty', function (this: string) { return this.length === 0; });
def(SP, '$to_utf8_buffer', function (this: string) { return Array.from(new TextEncoder().encode(this)); });
def(SP, '$begins_with', function (this: string, s: string) { return this.startsWith(s); });
def(SP, '$ends_with', function (this: string, s: string) { return this.endsWith(s); });
def(SP, '$split', function (this: string, d = '', allowEmpty = true, maxsplit = 0) {
  let parts = d === '' ? this.split('') : this.split(d);
  // Godot's maxsplit: at most that many splits, the rest of the text stays whole in the last piece.
  if (maxsplit > 0 && parts.length > maxsplit + 1) parts = [...parts.slice(0, maxsplit), parts.slice(maxsplit).join(d)];
  return allowEmpty ? parts : parts.filter((p) => p !== '');
});
def(SP, '$substr', function (this: string, from: number, n = -1) { return n < 0 ? this.substring(from) : this.substring(from, from + n); });
def(SP, '$to_int', function (this: string) { return int(this); });
def(SP, '$to_float', function (this: string) { const n = parseFloat(this); return Number.isNaN(n) ? 0 : n; });
def(SP, '$to_lower', function (this: string) { return this.toLowerCase(); });
def(SP, '$to_upper', function (this: string) { return this.toUpperCase(); });
def(SP, '$find', function (this: string, s: string, from = 0) { return this.indexOf(s, from); });
def(SP, '$count', function (this: string, s: string) { return s === '' ? 0 : this.split(s).length - 1; });
def(SP, '$contains', function (this: string, s: string) { return this.includes(s); });
def(SP, '$join', function (this: string, parts: any[]) { return parts.map(str).join(this); });
def(SP, '$replace', function (this: string, a: string, b: string) { return this.split(a).join(b); });
def(SP, '$strip_edges', function (this: string) { return this.trim(); });
def(SP, '$left', function (this: string, n: number) { return this.substring(0, n < 0 ? this.length + n : n); });
def(SP, '$right', function (this: string, n: number) { return this.substring(n < 0 ? -n : this.length - n); });
def(SP, '$is_valid_int', function (this: string) { return /^[+-]?\d+$/.test(this); });
def(SP, '$repeat', function (this: string, n: number) { return this.repeat(n); });
def(SP, '$trim_prefix', function (this: string, p: string) { return this.startsWith(p) ? this.substring(p.length) : this.toString(); });
def(SP, '$trim_suffix', function (this: string, p: string) { return this.endsWith(p) ? this.substring(0, this.length - p.length) : this.toString(); });
def(SP, '$capitalize', function (this: string) { return this.replace(/_/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase()); });
def(SP, '$pad_zeros', function (this: string, n: number) { return this.padStart(n, '0'); });
def(SP, '$hash', function (this: string) { return strHash(this.toString()); });
def(SP, '$get_instance_id', function (this: string) { return 0; });

// Functions as Callables
const FP: any = Function.prototype;
def(FP, '$call', function (this: any, ...a: any[]) { return this(...a); });
def(FP, '$callv', function (this: any, a: any[]) { return this(...a); });
def(FP, '$is_valid', function () { return true; });
def(FP, '$bind', function (this: any, ...a: any[]) { return (...b: any[]) => this(...b, ...a); });

// ---- Bytes: StreamPeerBuffer, var_to_bytes, compress (the netcode's wire) ----
// The TS netcode talks to TS peers only, so var_to_bytes is a tagged JSON (not Godot's binary) and compress is a copy.
function varEnc(v: any): any {
  if (v instanceof GDDict) return { $d: [...v.entries()].map(([k, x]: any) => [varEnc(k), varEnc(x)]) };
  if (v instanceof V2i) return { $v2i: [v.x, v.y] };
  if (typeof v === 'bigint') return { $bi: v.toString() }; // 64-bit seeds (above 2^53) in card notes
  if (Array.isArray(v)) return v.map(varEnc);
  if (v != null && typeof v === 'object') throw new Error('var_to_bytes: cannot pack ' + (v.constructor?.name ?? 'object'));
  return v;
}
function varDec(v: any): any {
  if (Array.isArray(v)) return v.map(varDec);
  if (v != null && typeof v === 'object') {
    if (v.$d) { const d = new GDDict(); for (const [k, x] of v.$d) d.set(varDec(k), varDec(x)); return d; }
    if (v.$v2i) return new V2i(v.$v2i[0], v.$v2i[1]);
    if (v.$bi !== undefined) return BigInt(v.$bi);
  }
  return v;
}
export function var_to_bytes(v: any): number[] {
  return Array.from(new TextEncoder().encode(globalThis.JSON.stringify(varEnc(v))));
}
export function bytes_to_var(b: number[]): any {
  return varDec(globalThis.JSON.parse(new TextDecoder().decode(Uint8Array.from(b))));
}
def(AP, '$compress', function (this: number[]) { return this.slice(); });
def(AP, '$decompress', function (this: number[]) { return this.slice(); });
export class StreamPeerBuffer {
  data_array: number[] = [];
  pos = 0;
  big_endian = false;
  private put(n: number, bytes: number): void {
    let v = BigInt.asUintN(bytes * 8, BigInt(Math.trunc(n)));
    const out: number[] = [];
    for (let i = 0; i < bytes; i++) { out.push(Number(v & 0xffn)); v >>= 8n; }
    if (this.big_endian) out.reverse();
    for (const x of out) this.data_array.push(x);
  }
  private get(bytes: number, signed: boolean): number {
    const raw = this.data_array.slice(this.pos, this.pos + bytes);
    if (raw.length < bytes) { this.pos = this.data_array.length; return 0; }
    this.pos += bytes;
    if (this.big_endian) raw.reverse();
    let v = 0n;
    for (let i = bytes - 1; i >= 0; i--) v = (v << 8n) | BigInt(raw[i]);
    return Number(signed ? BigInt.asIntN(bytes * 8, v) : v);
  }
  $put_u8(n: number) { this.put(n, 1); } $put_8(n: number) { this.put(n, 1); }
  $put_u16(n: number) { this.put(n, 2); } $put_16(n: number) { this.put(n, 2); }
  $put_u32(n: number) { this.put(n, 4); } $put_32(n: number) { this.put(n, 4); }
  $get_u8() { return this.get(1, false); } $get_8() { return this.get(1, true); }
  $get_u16() { return this.get(2, false); } $get_16() { return this.get(2, true); }
  $get_u32() { return this.get(4, false); } $get_32() { return this.get(4, true); }
  $put_data(a: number[]) { for (const x of a) this.data_array.push(x & 255); }
  $get_data(n: number): any[] { const r = this.data_array.slice(this.pos, this.pos + n); this.pos += r.length; return [0, r]; }
  $put_utf8_string(s: string) { const b = new TextEncoder().encode(s); this.put(b.length, 4); for (const x of b) this.data_array.push(x); }
  $get_utf8_string(n = -1): string {
    const len = n < 0 ? this.get(4, false) : n;
    const r = this.data_array.slice(this.pos, this.pos + len); this.pos += r.length;
    return new TextDecoder().decode(Uint8Array.from(r));
  }
  $get_available_bytes() { return this.data_array.length - this.pos; }
  $get_size() { return this.data_array.length; }
  $get_position() { return this.pos; }
  $seek(p: number) { this.pos = p; }
  $clear() { this.data_array = []; this.pos = 0; }
}

// ---- Signals ----
export class Signal {
  private subs: Array<(...a: any[]) => any> = [];
  $connect(cb: (...a: any[]) => any): number { if (!this.subs.includes(cb)) this.subs.push(cb); return 0; }
  $disconnect(cb: (...a: any[]) => any): void { this.subs = this.subs.filter((s) => s !== cb); }
  $is_connected(cb: (...a: any[]) => any): boolean { return this.subs.includes(cb); }
  $emit(...a: any[]): void { for (const s of [...this.subs]) s(...a); }
}
