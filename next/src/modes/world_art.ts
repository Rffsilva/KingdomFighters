// The ground and the standing things of an Open World map, drawn with vectors (WorldPainter: roads, waysides, camp rings, hill light, the wild's set pieces, the
// arenas' sets, landmarks, the boss flame, the brazier, the arena portal, the castle gate). Everything is worked out from the map and the palette, never the sim:
// the pieces are kept, and a frame asks only for those near the player.
import * as G from "../gd/runtime";
import { DungeonRng } from "../sim/dungeon_rng";
import type { Op, PropView } from "../client/contract";
import { Y_SCALE } from "../client/style";
import { Pen, KEEP, darken, lighten, mix, unit as U } from "./world_ops";
import { ALL_SET_KINDS, ARENA_SETS, WILD_SETS, drawSet } from "./world_sets";
import { VECTOR_DECOR, drawDecor } from "./world_decor";

const CELL = 64, PATH_WIDTH = 22, OUTPOST_SQUARE = 150;
const HILL_WAVES: [[number, number], number, number][] = [[[0.31, 0.12], 2.2, 0.0], [[-0.14, 0.27], 1.9, 1.3], [[0.52, -0.33], 0.7, 2.1]];
const HILL_LIGHT = 0.09, HILL_SHADE = 0.3, HILL_DIR = [-0.7, -0.7];
const SET_GRID = 330, SET_JITTER = 100, MIDDEN_CLEAR = 260;
const WILD_GRID = 360, WILD_JITTER = 140, WILD_GAPS = 0.3, WILD_CLEAR = 170, WILD_ROAD_CLEAR = 90;
const WAYSIDE_ROADS = 2, WAYSIDE_OFFSET = 125, WAYSIDE_ROAD_CLEAR = 95, WAYSIDE_YARD_CLEAR = 170, WAYSIDE_PLACE_CLEAR = 220;
const CAMP_RING_PIECES = 46, CAMP_RING_FROM = 0.55, CAMP_RING_TO = 1.2, CAMP_DAB = [16, 34], CAMP_DAB_DARK = 0.22;
/** Near the player: how far (ground px) a standing piece is kept in the frame. */
const NEAR_X = 820, NEAR_Y = 640;

type Seg = [number, number, number, number];
export interface Piece { x: number; y: number; kind: string; k: number }

export const flameKey = (boss: string): string => (({ snaggle: "flame_red", fenwick: "flame_orange", gutrot: "flame_green", mazka: "flame_blue", cinderwick: "flame_red", brimstone: "flame_orange", magistrate: "flame_green", axel: "flame_blue", brakka: "flame_orange", urzha: "flame_blue", gorrek: "flame_green", hakka: "flame_red" }) as Record<string, string>)[boss] ?? "fire";

/** The trodden roads of a branching land as segments [x0, y0, x1, y1] in px: the trunk from the castle gate to the hub, each branch from the hub, each spur from its parent cell. */
export function roadSegments(map: any): Seg[] {
  const out: Seg[] = [];
  if (map.arena || map.open_cells.length === 0) return out;
  const mid = (c: any): [number, number] => [-map.half_px + c.x * map.cell_px + map.cell_px / 2, -map.half_px + c.y * map.cell_px + map.cell_px / 2];
  let prev: [number, number] = [map.gate.x, map.gate.y];
  const grown = new Set<string>();
  const key = (c: any) => `${c.x},${c.y}`;
  for (const cell of map.trunk) { const m = mid(cell); out.push([prev[0], prev[1], m[0], m[1]]); prev = m; grown.add(key(cell)); }
  out.push([prev[0], prev[1], map.hub.x, map.hub.y]);
  for (const branch of map.branches) {
    prev = [map.hub.x, map.hub.y];
    for (const cell of branch) { const m = mid(cell); out.push([prev[0], prev[1], m[0], m[1]]); prev = m; grown.add(key(cell)); }
  }
  for (const spur of map.spurs) {
    let parent: [number, number] = [0, 0];
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (grown.has(`${spur[0].x + dx},${spur[0].y + dy}`)) { parent = mid({ x: spur[0].x + dx, y: spur[0].y + dy }); break; }
    prev = parent;
    for (const cell of spur) { const m = mid(cell); out.push([prev[0], prev[1], m[0], m[1]]); prev = m; }
  }
  return out;
}

function segDist(px: number, py: number, s: Seg): number {
  const dx = s[2] - s[0], dy = s[3] - s[1], l2 = dx * dx + dy * dy;
  const t = l2 === 0 ? 0 : Math.max(0, Math.min(1, ((px - s[0]) * dx + (py - s[1]) * dy) / l2));
  return Math.hypot(px - (s[0] + dx * t), py - (s[1] + dy * t));
}
export const roadDistance = (roads: Seg[], x: number, y: number): number => roads.reduce((b, s) => Math.min(b, segDist(x, y, s)), Infinity);

/** The smooth height of the rolling hills at cell corner (x, y) and how a slope faces the light (-1 shade .. 1 lit): Depth.rolling, WorldPainter.hill_light. */
export function hillLight(x: number, y: number): number {
  let gx = 0, gy = 0;
  for (const [[kx, ky], amp, phase] of HILL_WAVES) { const d = Math.cos(kx * x + ky * y + phase) * amp; gx += d * kx; gy += d * ky; }
  return -Math.max(-1, Math.min(1, gx * HILL_DIR[0] + gy * HILL_DIR[1]));
}

export class WorldArt {
  readonly roads: Seg[];
  readonly shrines: { x: number; y: number; kind: string; k: number }[] = [];
  readonly wild: Piece[] = [];
  readonly sets: Piece[] = [];
  /** Camp set dressing drawn with vectors (kinds of VECTOR_DECOR). */
  readonly decor: Piece[] = [];
  private roadKept = new Map<number, { segs: { s0: [number, number]; s1: [number, number]; w0: number; w1: number }[]; box: [number, number, number, number] }>();
  private pen: Pen;

  constructor(readonly map: any, private region: any) {
    this.roads = roadSegments(map);
    this.pen = new Pen((k) => this.col(k), 0);
    this.makeShrines();
    this.makeWild();
    this.makeSets();
    for (const d of map.decor) { const kind = String(d.get("kind")); if (VECTOR_DECOR.has(kind)) this.decor.push({ x: d.get("pos").x, y: d.get("pos").y, kind, k: Number(d.get("seed") ?? 0) }); }
  }

  /** A palette color as 0xRRGGBB. */
  col(key: string): number {
    const c = this.region.color(key);
    return (Math.round(c.r * 255) << 16) | (Math.round(c.g * 255) << 8) | Math.round(c.b * 255);
  }

  // --- roads, the outpost's square, camp rings: ground ops by chunk ---

  private pathColor(): number { return mix(this.col("moss"), lighten(this.col("hide"), 0.1), 0.55); }

  /** One road: a ragged strip along cell middles, a darker rut down it (WorldPainter._path_kept). Segments kept in ground-plane screen coordinates. */
  private roadOf(i: number) {
    const hit = this.roadKept.get(i);
    if (hit) return hit;
    const [x0, y0, x1, y1] = this.roads[i];
    const steps = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) / 70 | 0;
    const mid: [number, number][] = [];
    for (let k = 0; k <= steps; k++) {
      const t = k / Math.max(steps, 1), w = Math.sin(Math.PI * t);
      mid.push([x0 + (x1 - x0) * t + Math.sin(k * 0.5 + x0 * 0.01) * 40 * w, y0 + (y1 - y0) * t + Math.cos(k * 0.4 + y0 * 0.01) * 24 * w]);
    }
    const seed = Math.abs(Math.trunc(x1) * 31 + Math.trunc(y1) * 17);
    const segs = [];
    let box: [number, number, number, number] = [Infinity, Infinity, -Infinity, -Infinity];
    for (let k = 1; k < mid.length; k++) {
      const s0: [number, number] = [mid[k - 1][0], mid[k - 1][1] * Y_SCALE], s1: [number, number] = [mid[k][0], mid[k][1] * Y_SCALE];
      box = [Math.min(box[0], s0[0], s1[0]), Math.min(box[1], s0[1], s1[1]), Math.max(box[2], s0[0], s1[0]), Math.max(box[3], s0[1], s1[1])];
      segs.push({ s0, s1, w0: PATH_WIDTH * (0.75 + 0.5 * ((seed + k * 977) % 53) / 53), w1: PATH_WIDTH * (0.75 + 0.5 * ((seed + (k + 1) * 977) % 53) / 53) });
    }
    const r = { segs, box };
    this.roadKept.set(i, r);
    return r;
  }

  /** The ground art for the ground rectangle [x0, x1) x [y0, y1) in px: roads, the outpost's square, camp rings. */
  groundOps(x0: number, y0: number, x1: number, y1: number): Op[] {
    const out: Op[] = [];
    if (this.map.arena) return out;
    const col = this.pathColor(), rut = darken(col, 0.25), m = 120;
    const sy0 = y0 * Y_SCALE, sy1 = y1 * Y_SCALE;
    const g = this.map.gate;
    if (g.x > x0 - OUTPOST_SQUARE && g.x < x1 + OUTPOST_SQUARE && g.y > y0 - OUTPOST_SQUARE && g.y < y1 + OUTPOST_SQUARE) {
      const rim: number[] = [];
      for (let k = 0; k < 20; k++) { const a = (Math.PI * 2 * k) / 20, r = OUTPOST_SQUARE * (0.94 + 0.08 * Math.sin(k * 2.3)); rim.push(g.x + Math.cos(a) * r, g.y + Math.sin(a) * r); }
      out.push({ t: "poly", p: rim, f: col, s: darken(col, 0.3), sw: 3, sa: 0.6 });
    }
    for (let i = 0; i < this.roads.length; i++) {
      const { segs, box } = this.roadOf(i);
      if (box[0] > x1 + m || box[2] < x0 - m || box[1] > sy1 + m || box[3] < sy0 - m) continue;
      for (const s of segs) {
        if (Math.max(s.s0[0], s.s1[0]) < x0 - m || Math.min(s.s0[0], s.s1[0]) > x1 + m || Math.max(s.s0[1], s.s1[1]) < sy0 - m || Math.min(s.s0[1], s.s1[1]) > sy1 + m) continue;
        const dx = s.s1[0] - s.s0[0], dy = s.s1[1] - s.s0[1], l = Math.hypot(dx, dy) || 1, nx = -dy / l, ny = dx / l;
        const q = [s.s0[0] + nx * s.w0, s.s0[1] + ny * s.w0, s.s1[0] + nx * s.w1, s.s1[1] + ny * s.w1, s.s1[0] - nx * s.w1, s.s1[1] - ny * s.w1, s.s0[0] - nx * s.w0, s.s0[1] - ny * s.w0];
        // The ground layer squashes y by Y_SCALE: the screen-plane numbers go back by it.
        out.push({ t: "poly", p: q.map((v, j) => (j % 2 ? v / Y_SCALE : v)), f: col });
        out.push({ t: "circ", x: s.s1[0], y: s.s1[1] / Y_SCALE, r: s.w1, f: col });
        out.push({ t: "line", p: [s.s0[0], s.s0[1] / Y_SCALE, s.s1[0], s.s1[1] / Y_SCALE], c: rut, w: PATH_WIDTH * 0.35, a: 0.5 });
      }
    }
    // The spring's pond: a soft dark shore, the water with a lighter middle, ripples (WorldPainter._draw_landmark "spring"; ellipses on the ground).
    const sp = this.map.spring;
    if (sp && (sp.x !== 0 || sp.y !== 0) && sp.x > x0 - 160 && sp.x < x1 + 160 && sp.y > y0 - 120 && sp.y < y1 + 120) {
      const ell = (cx: number, cy: number, rx: number, ry: number, f: number, fa = 1): Op => { const p: number[] = []; for (let i = 0; i < 24; i++) { const a = (Math.PI * 2 * i) / 24; p.push(cx + Math.cos(a) * rx, cy + (Math.sin(a) * ry) / Y_SCALE); } return { t: "poly", p, f, fa }; };
      const water = this.col("water");
      out.push(ell(sp.x, sp.y, 134, 68, darken(this.col("mud"), 0.35), 0.8), ell(sp.x, sp.y, 118, 58, water), ell(sp.x - 10, sp.y - 4, 80, 36, lighten(water, 0.14)));
    }
    // Every camp's edge worn into the grass: dark trampled dabs, bones and rubble among them.
    this.map.camps.forEach((camp: any, k: number) => {
      const c = camp.get("center"), radius = camp.get("radius");
      if (c.x + radius * 1.3 < x0 || c.x - radius * 1.3 > x1 || c.y + radius * 1.3 < y0 || c.y - radius * 1.3 > y1) return;
      for (let i = 0; i < CAMP_RING_PIECES; i++) {
        const ang = U(k * 101 + i, 3) * Math.PI * 2, dist = (CAMP_RING_FROM + (CAMP_RING_TO - CAMP_RING_FROM) * U(i, k * 7 + 1)) * radius;
        const fx = c.x + Math.cos(ang) * dist, fy = c.y + Math.sin(ang) * dist;
        if (fx < x0 || fx >= x1 || fy < y0 || fy >= y1) continue;
        const size = CAMP_DAB[0] + (CAMP_DAB[1] - CAMP_DAB[0]) * U(i + 5, k);
        if (i % 3 === 0) {
          const bone = i % 2 === 0, tint = lighten(this.col(bone ? "bone" : "rocks"), 0.12);
          if (bone) out.push({ t: "line", p: [fx - 7, fy - 2, fx + 7, fy + 3], c: tint, w: 3 }, { t: "circ", x: fx - 8, y: fy - 2, r: 3, f: tint }, { t: "circ", x: fx + 8, y: fy + 3, r: 3, f: tint });
          else out.push({ t: "poly", p: [fx - 8, fy + 3, fx - 5, fy - 4, fx + 3, fy - 6, fx + 9, fy + 2], f: tint, s: darken(tint, 0.5), sw: 1.5 });
        } else out.push({ t: "circ", x: fx, y: fy, r: size, f: this.col("ink"), fa: CAMP_DAB_DARK });
      }
    });
    return out;
  }

  // --- wayside shrines ---

  private obstacleHit(x: number, y: number, grow: number): boolean {
    for (const o of this.map.obstacles) { const r = o.get("rect"); if (x >= r.position.x - grow && x < r.position.x + r.size.x + grow && y >= r.position.y - grow && y < r.position.y + r.size.y + grow) return true; }
    return false;
  }

  private places(): [number, number][] {
    const m = this.map, out: [number, number][] = [[m.gate.x, m.gate.y], [m.mast.x, m.mast.y], [m.spring.x, m.spring.y], [m.crypt_gate.x, m.crypt_gate.y], [m.region_gate.x, m.region_gate.y], [m.hoard_gate.x, m.hoard_gate.y]];
    for (const c of m.camps) { const a = c.get("center"), b = c.get("chest"); out.push([a.x, a.y], [b.x, b.y]); }
    return out;
  }

  private makeShrines(): void {
    const m = this.map;
    if (m.arena) return;
    let kind = "";
    const decor = this.region.decor;
    for (const purpose of decor.keys()) { for (const piece of decor.get(purpose)) if (String(piece[0]).startsWith("shrine_")) { kind = String(piece[0]); break; } if (kind) break; }
    if (!kind) return;
    this.shrines.push({ x: m.outpost.x - 200, y: m.outpost.y + 110, kind, k: 21 });
    const rng = new DungeonRng(m.seed_value * 6151 + 97);
    let want = WAYSIDE_ROADS, tries = 0;
    const places = this.places();
    while (want > 0 && tries < 60 && this.roads.length) {
      tries++;
      const seg = this.roads[rng.range_int(0, this.roads.length - 1)];
      const lx = seg[2] - seg[0], ly = seg[3] - seg[1], len = Math.hypot(lx, ly);
      if (len < 700) continue;
      const t = rng.range_int(300, 700) / 1000, side = rng.chance(50) ? 1 : -1;
      const x = Math.trunc(seg[0] + lx * t + (-ly / len) * side * WAYSIDE_OFFSET), y = Math.trunc(seg[1] + ly * t + (lx / len) * side * WAYSIDE_OFFSET);
      if (this.waysideOk(x, y, places)) { this.shrines.push({ x, y, kind, k: 22 + this.shrines.length }); want--; }
    }
  }

  private waysideOk(x: number, y: number, places: [number, number][]): boolean {
    const m = this.map, h = m.half_px - 300;
    if (x < -h || x > h || y < -h || y > h) return false;
    const gk = String(m.ground_at(new G.V2i(x, y)));
    if (gk === "water" || gk === "mud") return false;
    if (this.obstacleHit(x, y, 120)) return false;
    for (const camp of m.camps) { const c = camp.get("center"); if (Math.hypot(c.x - x, c.y - y) < camp.get("radius") + WAYSIDE_YARD_CLEAR) return false; }
    for (const [qx, qy] of places) if (Math.abs(qx - x) < WAYSIDE_PLACE_CLEAR && Math.abs(qy - y) < WAYSIDE_PLACE_CLEAR) return false;
    for (const d of this.shrines) if (Math.hypot(d.x - x, d.y - y) < 600) return false;
    if (roadDistance(this.roads, x, y) < WAYSIDE_ROAD_CLEAR) return false;
    return Math.hypot(x - m.outpost.x, y - m.outpost.y) > m.outpost_radius + 60;
  }

  // --- the wild's set pieces and the arenas' sets ---

  private makeWild(): void {
    const m = this.map, kinds = WILD_SETS[String(this.region.id)];
    if (!kinds || m.arena) return;
    const marks: [number, number][] = [[m.mast.x, m.mast.y], [m.spring.x, m.spring.y], [m.crypt_gate.x, m.crypt_gate.y], [m.region_gate.x, m.region_gate.y], [m.hoard_gate.x, m.hoard_gate.y], [m.gate.x, m.gate.y]];
    for (const b of m.braziers) marks.push([b.x, b.y]);
    for (const f of m.flames) marks.push([f.x, f.y]);
    const n = Math.trunc((m.half_px * 0.97) / WILD_GRID);
    for (let gy = -n; gy <= n; gy++) for (let gx = -n; gx <= n; gx++) {
      const k = gx * 37 + gy * 53 + 5000;
      if (U(k, 21) < WILD_GAPS) continue;
      const x = gx * WILD_GRID + (U(k, 22) * 2 - 1) * WILD_JITTER, y = gy * WILD_GRID + (U(k, 23) * 2 - 1) * WILD_JITTER;
      if (!this.wildFree(x, y, marks)) continue;
      this.wild.push({ x: Math.trunc(x), y: Math.trunc(y), kind: kinds[Math.trunc(U(k, 24) * kinds.length) % kinds.length], k });
    }
  }

  private wildFree(x: number, y: number, marks: [number, number][]): boolean {
    const m = this.map;
    if (String(m.ground_at(new G.V2i(Math.trunc(x), Math.trunc(y)))) === "water") return false;
    if (Math.hypot(x - m.outpost.x, y - m.outpost.y) < m.outpost_radius + WILD_CLEAR) return false;
    for (const camp of m.camps) { const c = camp.get("center"); if (Math.hypot(x - c.x, y - c.y) < camp.get("radius") + WILD_CLEAR) return false; }
    for (const [mx, my] of marks) if (Math.hypot(x - mx, y - my) < WILD_CLEAR + 60) return false;
    if (this.obstacleHit(x, y, WILD_CLEAR * 0.5)) return false;
    return roadDistance(this.roads, x, y) >= WILD_ROAD_CLEAR;
  }

  private makeSets(): void {
    const m = this.map, kinds = ARENA_SETS[String(this.region.id)];
    if (!kinds) return;
    for (const camp of m.camps) {
      if (!camp.$has("boss")) continue;
      const c = camp.get("center"), n = Math.trunc((m.half_px * 0.94) / SET_GRID);
      for (let gy = -n; gy <= n; gy++) for (let gx = -n; gx <= n; gx++) {
        const k = gx * 31 + gy * 57 + 1000;
        const x = c.x + gx * SET_GRID + (U(k, 11) * 2 - 1) * SET_JITTER, y = c.y + gy * SET_GRID + (U(k, 12) * 2 - 1) * SET_JITTER;
        if (Math.hypot(x - c.x, y - c.y) < MIDDEN_CLEAR + 160) continue;
        this.sets.push({ x: Math.trunc(x), y: Math.trunc(y), kind: kinds[Math.trunc(U(k, 13) * 3) % 3], k });
      }
    }
  }

  /** The set pieces and wayside shrines near `(px, py)` as props, their vectors drawn for this tick (kept three ticks: a flame flickers at 20 fps). */
  private kept = new Map<number, { tick: number; prop: PropView }>();
  standing(px: number, py: number, tick: number): PropView[] {
    const out: PropView[] = [];
    const near = (x: number, y: number) => Math.abs(x - px) < NEAR_X && Math.abs(y - py) < NEAR_Y;
    const make = (id: number, x: number, y: number, kind: string, k: number) => {
      const hit = this.kept.get(id);
      if (hit && tick - hit.tick < 3) { out.push(hit.prop); return; }
      const pen = new Pen((key) => this.col(key), tick);
      const meta = drawSet(pen, kind, k);
      const prop: PropView = { id, x: x * 100, y: y * 100, texture: "", ops: pen.ops, shadow: true, shadowR: meta.shadowR, shadowH: meta.shadowH, light: meta.light ? { radius: meta.light.radius, color: meta.light.color, intensity: 0.7 } : undefined };
      this.kept.set(id, { tick, prop });
      out.push(prop);
    };
    const makeDecor = (id: number, w: Piece) => {
      const hit = this.kept.get(id);
      if (hit && tick - hit.tick < 3) { out.push(hit.prop); return; }
      const pen = new Pen((key) => this.col(key), tick);
      const meta = drawDecor(pen, w.kind, w.k);
      const prop: PropView = { id, x: w.x * 100, y: w.y * 100, texture: "", ops: pen.ops, shadow: meta.shadowR > 0, shadowR: meta.shadowR, shadowH: meta.shadowH, light: meta.light ? { radius: meta.light.radius, color: meta.light.color, intensity: 0.8 } : undefined };
      this.kept.set(id, { tick, prop });
      out.push(prop);
    };
    this.wild.forEach((w, i) => { if (near(w.x, w.y)) make(30000 + i, w.x, w.y, w.kind, w.k); });
    this.sets.forEach((w, i) => { if (near(w.x, w.y)) make(50000 + i, w.x, w.y, w.kind, w.k); });
    this.decor.forEach((w, i) => { if (near(w.x, w.y)) makeDecor(70000 + i, w); });
    if (this.kept.size > 400) for (const [id, v] of this.kept) if (tick - v.tick > 60) this.kept.delete(id);
    return out;
  }
}

export { KEEP, ALL_SET_KINDS };
