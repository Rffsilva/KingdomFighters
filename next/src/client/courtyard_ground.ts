// The courtyard's ground and the land around it, ported from CourtyardPainter.draw_ground (_draw_bailey, _draw_quarter_ground, _draw_plaza,
// _draw_kerbs, _draw_stones, _draw_path, _draw_yard_floor), CourtyardGround, CourtyardKeep.draw_ground and CourtyardOutside.draw_land / _draw_road.
// Drawn once into a Layer. Positions come from CourtyardLayout (courtyard px), colors from ArtStyle.
import { Container, Text } from "pixi.js";
import type { AssetStore } from "./assets";
import { Layer, at, blob, darken, dist, hashI, inPoly, lighten, mix, noise, offsetOutline, pal, rectPts, segDist, smooth, toRect, wobble, type P, type R } from "./courtyard_kit";

export const STONE_SIZE = 40;
const PATH_HALF = 34, PATH_COBBLE = 16, KERB_HEIGHT = 7, FRINGE = 150;
const MOAT_WIDTH = 96, MOAT_INNER = 46, MOAT_GATE_DEPTH = 95, LAND_REACH = 700, ROAD_HALF = 46, ROAD_LENGTH = 520, BRIDGE_HALF = 62, ROAD_BEND_Y = 1220;
const STREETS: [P, P, number][] = [[[0, 990], [0, 340], 64], [[0, -70], [0, -440], 64]];
const CARPET_HALF = 40, CARPET_TRIM = 5, KEEP_TREADS = 6, RISER = 5, CHEEK = 9, WALL_HEIGHT = 44;

/** The layout as plain numbers: what the painters read. */
export interface Plan {
  bounds: R; outline: P[]; cuts: R[]; quarters: { id: string; name: string; rect: R; ground: string }[];
  plazas: [number, number, number][]; earthYards: [number, number, number][]; paths: P[][];
  keep: R; keepWall: number; steps: R; hall: R; throne: R; lane: R; pen: R; fence: number; gate: R;
  yards: { id: string; rect: R }[];
}
export function planOf(layout: any): Plan {
  const rc = (r: any) => toRect(r);
  return {
    bounds: rc(layout.bounds), outline: [...layout.outline].map((p: any) => [p.x, p.y] as P),
    cuts: [...layout.outline_cuts()].map(rc),
    quarters: [...layout.quarters].map((q: any) => ({ id: String(q.get("id")), name: String(q.get("name")), rect: rc(q.get("rect")), ground: String(q.get("ground")) })),
    plazas: [...layout.plazas].map((p: any) => [p.x, p.y, p.z] as [number, number, number]),
    earthYards: [...layout.earth_yards].map((p: any) => [p.x, p.y, p.z] as [number, number, number]),
    paths: [...layout.paths].map((path: any) => [...path].map((p: any) => [p.x, p.y] as P)),
    keep: rc(layout.keep), keepWall: layout.keep_wall_thickness, steps: rc(layout.keep_steps()), hall: rc(layout.great_hall()), throne: rc(layout.throne),
    lane: rc(layout.open_world_lane()), pen: rc(layout.pen), fence: layout.fence_thickness, gate: rc(layout.open_world_gate),
    yards: ["arena", "online", "dungeon"].map((id) => ({ id, rect: rc(layout.yard_rect(id)) })),
  };
}

export const roadX = (y: number): number => { const t = Math.max(0, Math.min(1, (y - ROAD_BEND_Y) / 260)); return 360 * t * t * (3 - 2 * t) * 0.6; };

/** Whether a point lies inside the outline grown by `grow` (the castle and its moat), counting the pool before the gate. */
export function insideCastle(pl: Plan, q: P, grow: number, outlineGrown?: P[]): boolean {
  const g = pl.gate;
  if (q[0] >= g.x - 60 && q[0] < g.x + g.w + 60 && q[1] >= pl.outline[7][1] && q[1] < g.y + g.h + MOAT_GATE_DEPTH) return true;
  return inPoly(q, outlineGrown ?? (grow !== 0 ? offsetOutline(pl.outline, grow) : pl.outline));
}
export const onRoad = (pl: Plan, q: P): boolean => Math.abs(q[0] - roadX(q[1])) < ROAD_HALF + 10 && q[1] > pl.gate.y + pl.gate.h;

/** The whole ground: turf, quarters, paths, squares, streets, kerbs, the keep's floor, the land past the wall, the moat and the road. */
export function drawGround(pl: Plan, assets: AssetStore): Layer {
  const L = new Layer(assets), p = pal();
  const b = pl.bounds;
  const paved: R[] = [];
  const curves: P[][] = [];
  // Turf over the whole castle, then patches of lighter and darker grass.
  L.earth(...at(b.x, b.y), b.w, b.h * 0.8, p.grass);
  for (let k = 0; k < 70; k++) {
    const cx = b.x + noise(k * 3 + 1) * b.w, cy = b.y + noise(k * 3 + 2) * b.h, radius = 60 + noise(k * 3 + 3) * 90;
    L.poly(blob(cx, cy, radius, k), k % 2 === 0 ? lighten(p.grass, 0.06) : darken(p.grass, 0.12), 0.55);
  }
  // CourtyardGround.draw_earth: soft dark blobs inside the earth polygon.
  const earth = offsetOutline(pl.outline, -FRINGE), tone = lighten(mix(p.dirt, p.hay, 0.28), 0.12);
  for (let k = 0; k < 70; k++) {
    const q: P = [b.x + noise(k * 3 + 601) * b.w, b.y + noise(k * 3 + 602) * b.h];
    if (inPoly(q, earth)) L.poly(blob(q[0], q[1], 50 + noise(k * 3 + 603) * 80, k + 90), darken(tone, 0.25), 0.16);
  }
  for (const q of pl.quarters) quarterGround(L, q);
  for (const [x, y, r] of pl.earthYards) patch(L, x, y, r, p.dirt, p.dirt_dark, 11 + x);
  for (const path of pl.paths) drawPath(L, path, curves);
  // The keep's apron: the hall floor, the steps and the forecourt are flagstones.
  const forecourt: R = { x: -200, y: pl.keep.y + pl.keep.h, w: 400, h: 90 };
  const hallFloor: R = { x: pl.hall.x, y: pl.hall.y, w: pl.hall.w, h: pl.hall.h + pl.keepWall };
  for (const r of [hallFloor, pl.steps, forecourt]) pave(L, r, paved);
  for (const [x, y, r] of pl.plazas) plaza(L, x, y, r, paved);
  stones(L, pl.lane, [p.stone, p.stone_light, lighten(p.stone_light, 0.08)]);
  paved.push(pl.lane);
  streets(L, paved);
  for (const y of pl.yards) yardFloor(L, y.id, y.rect, paved);
  kerbs(L, pl, paved, curves);
  // Tufts on the turf (not on the stone).
  for (let k = 0; k < 120; k++) {
    const q: P = [b.x + noise(k * 5 + 7) * b.w, b.y + noise(k * 5 + 8) * b.h];
    if (onStone(pl, q) || pl.quarters.some((qq) => q[0] > qq.rect.x - 10 && q[0] < qq.rect.x + qq.rect.w + 10 && q[1] > qq.rect.y - 10 && q[1] < qq.rect.y + qq.rect.h + 10)) continue;
    const key = ["prop_weeds", "prop_moss", "prop_weeds", "prop_flowers"][k % 4];
    L.prop(key, at(q[0], q[1]), darken(key !== "prop_flowers" ? p.leaf : p.bone, 0.1 * (k % 3)), 0.8 + noise(k) * 0.5);
  }
  land(L, pl);
  // The pen: packed earth, scuffed.
  const pen: R = { x: pl.pen.x - pl.fence, y: pl.pen.y - pl.fence, w: pl.pen.w + 2 * pl.fence, h: pl.pen.h + 2 * pl.fence };
  L.earth(...at(pen.x, pen.y), pen.w, pen.h * 0.8, p.dirt);
  for (let k = 0; k < 40; k++) {
    const q: P = [pen.x + ((k * 97) % pen.w), pen.y + ((k * 61 + 13) % pen.h)], r = 4 + ((k * 7) % 9);
    L.prop(`prop_scuff_${k % 2}`, at(q[0], q[1]), p.dirt_dark, r / 9);
  }
  keepFloor(L, pl);
  hallShafts(L, pl);
  return L;
}

/** A quarter's ground patch: its rect with the corners cut, in the quarter's own ground, a darker rim and a few scuffs. */
function quarterGround(L: Layer, q: { rect: R; ground: string }): void {
  if (q.ground === "stone") return;
  const p = pal(), r = q.rect;
  let color: number;
  switch (q.ground) {
    case "earth": color = darken(mix(p.dirt, p.hay, 0.3), 0.05); break;
    case "sand": color = lighten(mix(p.grace_dark, p.dirt, 0.6), 0.1); break;
    case "packed": color = darken(p.dirt, 0.18); break;
    case "cobble": color = lighten(mix(p.stone_light, p.dirt, 0.4), 0.05); break;
    default: color = lighten(mix(p.stone_light, p.dirt, 0.55), 0.02);
  }
  const c = 40;
  const pts: P[] = ([[r.x + c, r.y], [r.x + r.w - c, r.y], [r.x + r.w, r.y + c], [r.x + r.w, r.y + r.h - c], [r.x + r.w - c, r.y + r.h], [r.x + c, r.y + r.h], [r.x, r.y + r.h - c], [r.x, r.y + c]] as P[]).map(([x, y]) => at(x, y));
  L.fillTex(pts, "earth_0", color);
  L.polyline(pts, darken(color, 0.35), 5, 0.6, true);
  L.polyline(pts, lighten(color, 0.1), 2, 0.5, true);
  const n = Math.floor((r.w * r.h) / 14000);
  for (let k = 0; k < n; k++) {
    const sx = r.x + noise(k * 5 + Math.trunc(r.x)) * r.w, sy = r.y + noise(k * 5 + 3 + Math.trunc(r.y)) * r.h;
    L.prop(`prop_scuff_${k % 2}`, at(sx, sy), darken(color, 0.3), 0.5 + noise(k) * 0.4, 0.7);
  }
}

/** An earth yard: packed earth in a wobbly circle, scuffed, darker at the middle. */
function patch(L: Layer, cx: number, cy: number, radius: number, color: number, dark: number, seed: number): void {
  const out: P[] = [];
  for (let k = 0; k < 40; k++) { const a = (Math.PI * 2 * k) / 40, w = wobble(radius, a, seed); out.push(at(cx + Math.cos(a) * w, cy + Math.sin(a) * w)); }
  L.fillTex(out, "earth_0", color);
  L.poly(blob(cx, cy, radius * 0.55, seed), dark, 0.45);
  for (let k = 0; k < 30; k++) {
    const a = Math.PI * 2 * noise(seed + k * 2), d = radius * 0.9 * noise(seed + k * 2 + 1);
    L.prop(`prop_scuff_${k % 2}`, at(cx + Math.cos(a) * d, cy + Math.sin(a) * d), dark, 0.6 + noise(k));
  }
}

/** A worn path: a band of trodden earth with cobbles laid along it, some missing, smoothed into a curve. */
function drawPath(L: Layer, points: P[], curves: P[][]): void {
  const p = pal(), curve = smooth(points);
  curves.push(curve);
  const screen = curve.map(([x, y]) => at(x, y));
  L.polyline(screen, p.dirt, PATH_HALF * 2 * 0.8 + 10, 0.9);
  L.polyline(screen, lighten(p.dirt, 0.04), PATH_HALF * 2 * 0.8, 1);
  const tones = [lighten(p.stone_light, 0.18), lighten(p.stone_light, 0.26), lighten(p.stone_light, 0.12)];
  let walked = 0, k = 0;
  for (let i = 0; i < curve.length - 1; i++) {
    const a = curve[i], b = curve[i + 1], len = dist(a, b), dir: P = [(b[0] - a[0]) / Math.max(len, 0.001), (b[1] - a[1]) / Math.max(len, 0.001)], side: P = [-dir[1], dir[0]];
    for (let t = 0; t < len; t += PATH_COBBLE) {
      const px = a[0] + dir[0] * t, py = a[1] + dir[1] * t;
      for (const lane of [-1.5, -0.5, 0.5, 1.5]) {
        k++;
        if (noise(k + Math.trunc(walked)) < 0.28) continue;
        const off = lane * PATH_COBBLE * 1.05 + (noise(k * 7) - 0.5) * 5, cx = px + side[0] * off, cy = py + side[1] * off;
        const hw = PATH_COBBLE * 0.48, hh = PATH_COBBLE * 0.4, [sx, sy] = at(cx - hw, cy - hh), [ex, ey] = at(cx + hw, cy + hh);
        L.stone(`floor_${k % 8}`, sx, sy, ex - sx, ey - sy, tones[k % 3], 0.45, 0.4);
      }
      walked += PATH_COBBLE;
    }
  }
}

/** Flagstones over a courtyard rectangle (they count as paving). */
function pave(L: Layer, r: R, paved: R[]): void {
  const p = pal(), tones = [p.stone, p.stone_light, lighten(p.stone_light, 0.08)];
  for (let y = Math.trunc(r.y); y < r.y + r.h; y += STONE_SIZE) {
    for (let x = Math.trunc(r.x); x < r.x + r.w; x += STONE_SIZE) {
      const w = Math.min(STONE_SIZE, Math.trunc(r.x + r.w) - x), h = Math.min(STONE_SIZE, Math.trunc(r.y + r.h) - y), pick = hashI(x, y) % 11;
      const [sx, sy] = at(x, y), [ex, ey] = at(x + w, y + h);
      L.stone(`floor_${pick % 8}`, sx, sy, ex - sx, ey - sy, tones[pick % 3], w / STONE_SIZE, h / STONE_SIZE);
      paved.push({ x, y, w, h });
    }
  }
}

/** A round square of flagstones with an uneven, stone by stone edge. */
function plaza(L: Layer, cx: number, cy: number, radius: number, paved: R[]): void {
  const p = pal(), stonesT = [lighten(p.stone_light, 0.1), lighten(p.stone_light, 0.16), lighten(p.stone_light, 0.06), lighten(p.stone_light, 0.13)];
  const step = STONE_SIZE, seed = Math.trunc(cx), top = Math.trunc(cy - radius * 1.2);
  const rows = Math.trunc((radius * 2.4) / step) + 1;
  for (let row = 0; row < rows; row++) {
    const y = top + row * step, shift = row % 2 === 1 ? step / 2 : 0;
    for (let x = Math.trunc(cx - radius * 1.2) - shift; x < cx + radius * 1.2; x += step) {
      const mx = x + step / 2 - cx, my = y + step / 2 - cy;
      if (Math.hypot(mx, my) < wobble(radius, Math.atan2(my, mx), seed)) {
        const [sx, sy] = at(x, y), [ex, ey] = at(x + step, y + step), pick = hashI(x, y) % 7;
        L.stone(`floor_${(pick + row) % 8}`, sx, sy, ex - sx, ey - sy, stonesT[pick % 4]);
        paved.push({ x, y, w: step, h: step });
      }
    }
  }
}

function stones(L: Layer, r: R, tones: number[]): void {
  const step = 30;
  let row = 0;
  for (let y = r.y; y < r.y + r.h; row++) {
    const y1 = Math.min(y + step, r.y + r.h);
    for (let x = r.x; x < r.x + r.w;) {
      const x1 = Math.min(x + step, r.x + r.w), [sx, sy] = at(x, y), [ex, ey] = at(x1, y1);
      L.stone(`floor_${Math.abs(row + Math.trunc(x)) % 8}`, sx, sy, ex - sx, ey - sy, tones[Math.abs(row + Math.trunc(x / step)) % tones.length], (x1 - x) / step, (y1 - y) / step);
      x = x1;
    }
    y = y1;
  }
}

/** The cobbled streets: flagstones by the stone, counted as paving. */
function streets(L: Layer, paved: R[]): void {
  const p = pal(), tones = [lighten(p.stone_light, 0.2), lighten(p.stone_light, 0.3), lighten(p.stone_light, 0.14), lighten(p.stone_light, 0.25)], step = STONE_SIZE, seen = new Set<string>();
  for (const [a, b, half] of STREETS) {
    const lo: P = [Math.min(a[0], b[0]) - half, Math.min(a[1], b[1]) - half], hi: P = [Math.max(a[0], b[0]) + half, Math.max(a[1], b[1]) + half];
    for (let y = Math.floor(lo[1] / step) * step; y < hi[1]; y += step) {
      for (let x = Math.floor(lo[0] / step) * step; x < hi[0]; x += step) {
        const key = `${x},${y}`;
        if (seen.has(key) || segDist([x + step / 2, y + step / 2], a, b) >= half) continue;
        seen.add(key);
        const [sx, sy] = at(x, y), [ex, ey] = at(x + step, y + step), pick = hashI(x, y) % 7;
        L.stone(`floor_${(pick + Math.floor(y / step)) & 7}`, sx, sy, ex - sx, ey - sy, tones[pick % 4]);
        paved.push({ x, y, w: step, h: step });
      }
    }
  }
}

function onStone(pl: Plan, q: P): boolean {
  for (const [x, y, r] of pl.plazas) { const d: P = [q[0] - x, q[1] - y]; if (Math.hypot(d[0], d[1]) < wobble(r, Math.atan2(d[1], d[0]), x) + 10) return true; }
  for (const [x, y, r] of pl.earthYards) if (dist(q, [x, y]) < r) return true;
  if (q[1] < pl.keep.y + pl.keep.h + 80) return true;
  const g = (r: R, n: number) => q[0] > r.x - n && q[0] < r.x + r.w + n && q[1] > r.y - n && q[1] < r.y + r.h + n;
  return g(pl.pen, 20);
}

/** Whether `q` is at the paving's height: on a stone, under the keep, or on a path (which runs up onto the paving without a step). */
function atPaving(pl: Plan, paved: R[], curves: P[][], q: P): boolean {
  if (q[1] < pl.keep.y + pl.keep.h || q[1] > pl.bounds.y + pl.bounds.h) return true;
  for (const r of paved) if (q[0] >= r.x && q[1] >= r.y && q[0] < r.x + r.w && q[1] < r.y + r.h) return true;
  for (const c of curves) for (let i = 0; i < c.length - 1; i++) if (segDist(q, c[i], c[i + 1]) < PATH_HALF) return true;
  return false;
}

/** The kerbs: every half stone's side with turf beyond it is a ledge: a front face on the sides toward the camera, a soft shade on the others. */
function kerbs(L: Layer, pl: Plan, paved: R[], curves: P[][]): void {
  const p = pal(), face = darken(p.stone_light, 0.3);
  // Index the paving by cell so the probe is a lookup (the old painter scans the list; there are some 700 stones).
  const cell = new Set<string>();
  for (const r of paved) for (let x = r.x; x < r.x + r.w; x += 10) for (let y = r.y; y < r.y + r.h; y += 10) cell.add(`${Math.floor(x / 10)},${Math.floor(y / 10)}`);
  const at0 = (q: P): boolean => {
    if (q[1] < pl.keep.y + pl.keep.h || q[1] > pl.bounds.y + pl.bounds.h) return true;
    if (cell.has(`${Math.floor(q[0] / 10)},${Math.floor(q[1] / 10)}`)) return true;
    return curves.length > 0 && atPaving(pl, [], curves, q);
  };
  const seen = new Set<string>();
  for (const r of paved) {
    const cx = r.x + r.w / 2, cy = r.y + r.h / 2;
    const corners: P[] = [[r.x, r.y], [r.x + r.w, r.y], [r.x + r.w, r.y + r.h], [r.x, r.y + r.h]];
    for (let side = 0; side < 4; side++) {
      const from = corners[side], to = corners[(side + 1) % 4];
      let out: P = [to[1] - from[1], -(to[0] - from[0])];
      const l = Math.hypot(out[0], out[1]) || 1; out = [out[0] / l, out[1] / l];
      if (out[0] * ((from[0] + to[0]) / 2 - cx) + out[1] * ((from[1] + to[1]) / 2 - cy) < 0) out = [-out[0], -out[1]];
      const parts = Math.max(1, Math.round(dist(from, to) / (STONE_SIZE / 2)));
      for (let k = 0; k < parts; k++) {
        const a: P = [from[0] + ((to[0] - from[0]) * k) / parts, from[1] + ((to[1] - from[1]) * k) / parts], c: P = [from[0] + ((to[0] - from[0]) * (k + 1)) / parts, from[1] + ((to[1] - from[1]) * (k + 1)) / parts];
        const mid: P = [(a[0] + c[0]) / 2 + out[0] * 5, (a[1] + c[1]) / 2 + out[1] * 5];
        if (at0(mid)) continue;
        const key = `${Math.round(a[0])},${Math.round(a[1])},${Math.round(c[0])},${Math.round(c[1])}`;
        if (seen.has(key)) continue;
        seen.add(key);
        const sa = at(a[0], a[1]), sb = at(c[0], c[1]);
        const [l0, l1] = sa[0] <= sb[0] ? [sa, sb] : [sb, sa];
        const ln = Math.hypot(out[0], out[1] * 0.8) || 1;
        L.ledge(l0, l1, [out[0] / ln, (out[1] * 0.8) / ln], KERB_HEIGHT, face);
      }
    }
  }
}

/** A yard's floor, the staging area behind a door: tiles in the yard's own ground, a kerb of masonry round the dungeon's. */
function yardFloor(L: Layer, id: string, yard: R, _paved: R[]): void {
  const p = pal(), step = 56;
  const toneOf = (pick: number): number => {
    if (id === "arena") return mix(p.grace_dark, p.dirt, 0.55 + 0.05 * (pick % 3));
    if (id === "online") return mix(p.keep_light, 0xa8b4c8, 0.35 + 0.08 * (pick % 3));
    return mix(p.stone, p.stone_light, 0.2 + 0.2 * (pick % 3));
  };
  const cols = Math.trunc(yard.w / step) + 1, rows = Math.trunc(yard.h / step) + 1;
  for (let row = 0; row < rows; row++) {
    for (let col = 0; col < cols; col++) {
      const x0 = yard.x + col * step, y0 = yard.y + row * step, x1 = Math.min(x0 + step, yard.x + yard.w), y1 = Math.min(y0 + step, yard.y + yard.h);
      if (x1 <= x0 || y1 <= y0) continue;
      const pick = hashI(col, row) % 7, [sx, sy] = at(x0, y0), [ex, ey] = at(x1, y1);
      L.stone(`floor_${(pick + col) & 7}`, sx, sy, ex - sx, ey - sy, toneOf(pick), (x1 - x0) / step, (y1 - y0) / step);
    }
  }
  if (id === "dungeon") {
    const face = darken(p.stone_light, 0.3), cs: P[] = rectPts(yard).map(([x, y]) => at(x, y)), outs: P[] = [[0, -1], [1, 0], [0, 1], [-1, 0]];
    for (let k = 0; k < 4; k++) {
      const sa = cs[k], sb = cs[(k + 1) % 4];
      L.ledge(sa[0] <= sb[0] ? sa : sb, sa[0] <= sb[0] ? sb : sa, outs[k], KERB_HEIGHT, face);
    }
  }
}

/** The hall's floor trimmed with its carpet (from the foot of the steps to the dais) and the flight of steps into the hall. */
function keepFloor(L: Layer, pl: Plan): void {
  const p = pal();
  flight(L, pl.steps, KEEP_TREADS, 0, WALL_HEIGHT * 0.6);
  const y0 = pl.keep.y + pl.keep.h + 6, y1 = pl.throne.y + pl.throne.h + 6;
  const rect: R = { x: -CARPET_HALF, y: y1, w: CARPET_HALF * 2, h: y0 - y1 }, red = darken(p.banner, 0.12);
  const gr = (r: R): P[] => rectPts(r).map(([x, y]) => at(x, y));
  L.poly(gr(rect), red);
  L.poly(gr({ x: rect.x + CARPET_TRIM + 5, y: rect.y, w: rect.w - 2 * (CARPET_TRIM + 5), h: rect.h }), lighten(red, 0.07));
  for (const x of [rect.x + 2.5, rect.x + rect.w - 2.5, rect.x + CARPET_TRIM + 5, rect.x + rect.w - CARPET_TRIM - 5]) L.line(at(x, y1), at(x, y0), p.grace_dark, Math.abs(x) > CARPET_HALF - 4 ? 2 : 1);
  for (let y = y1 + 30; y < y0 - 20; y += 56) L.poly([at(0, y - 12), at(14, y), at(0, y + 12), at(-14, y)], mix(p.grace_dark, p.grace_dark, 0), 0.8);
  L.line(at(rect.x, y0), at(rect.x + rect.w, y0), p.grace_dark, 3);
}

/** A flight of steps across `r`, rising toward the north, each a lit top over a dark riser, cheek walls at the sides. */
function flight(L: Layer, r: R, treads: number, extend: number, height: number): void {
  const p = pal(), step = (r.h + extend) / treads, riser = RISER / 0.8, gr = (q: R): P[] => rectPts(q).map(([x, y]) => at(x, y));
  const endY = r.y + r.h + extend;
  for (let k = 0; k < treads; k++) {
    const y0 = r.y + step * k, y1 = y0 + step, lift = (0.05 * (treads - k)) / treads;
    L.poly(gr({ x: r.x, y: y0, w: r.w, h: y1 - y0 - riser }), mix(p.stone_light, p.bone, 0.1 + lift));
    L.poly(gr({ x: r.x, y: y1 - riser, w: r.w, h: riser }), mix(p.stone_dark, p.ink, 0.25));
    L.line(at(r.x, y0), at(r.x + r.w, y0), p.bone, 1.5, 0.28);
    const n = Math.trunc(r.w / 50);
    for (let j = 0; j < n; j++) { const x = r.x + ((j + 0.5 + 0.3 * (noise(k * 9 + j) - 0.5)) * r.w) / n; L.line(at(x, y0 + 2), at(x, y1 - riser - 1), p.ink, 1, 0.22); }
  }
  const fl = at(r.x, endY), fr = at(r.x + r.w, endY);
  L.poly([fl, fr, [fr[0], fr[1] + 10], [fl[0], fl[1] + 10]], p.ink, 0.22);
  for (const side of [-1, 1]) {
    const x0 = side < 0 ? r.x : r.x + r.w - CHEEK, x1 = x0 + CHEEK;
    const nl = at(x0, r.y), nr = at(x1, r.y), sl = at(x0, endY), sr = at(x1, endY);
    nl[1] -= height; nr[1] -= height;
    L.pl([nl, nr, sr, sl], lighten(p.keep_light, 0.12), 1.5);
    L.poly([[(nl[0] + nr[0]) / 2, (nl[1] + nr[1]) / 2], nr, sr, [(sl[0] + sr[0]) / 2, (sl[1] + sr[1]) / 2]], p.ink, 0.18);
    L.line(nl, sl, p.bone, 1.5, 0.4);
  }
}

/** The land past the wall, the moat hugging it, ripples and the bank's stones, the road and the bridge's deck (CourtyardOutside.draw_land). */
function land(L: Layer, pl: Plan): void {
  const p = pal(), b = pl.bounds, ground = darken(p.grass, 0.08);
  const far: R = { x: b.x - LAND_REACH, y: b.y - LAND_REACH, w: b.w + 2 * LAND_REACH, h: b.h + 2 * LAND_REACH };
  const gr = (r: R): P[] => rectPts(r).map(([x, y]) => at(x, y));
  for (const r of [{ x: far.x, y: far.y, w: far.w, h: b.y - far.y }, { x: far.x, y: b.y + b.h, w: far.w, h: far.y + far.h - b.y - b.h }, { x: far.x, y: b.y, w: b.x - far.x, h: b.h }, { x: b.x + b.w, y: b.y, w: far.x + far.w - b.x - b.w, h: b.h }]) L.earth(...at(r.x, r.y), r.w, r.h * 0.8, ground);
  for (const r of pl.cuts) if (r.w > 0 && r.h > 0) L.earth(...at(r.x, r.y), r.w, r.h * 0.8, ground);
  const grown = offsetOutline(pl.outline, MOAT_INNER + MOAT_WIDTH + 30);
  for (let k = 0; k < 110; k++) {
    const q: P = [far.x + noise(k * 3 + 401) * far.w, far.y + noise(k * 3 + 402) * far.h];
    if (insideCastle(pl, q, 20)) continue;
    L.poly(blob(q[0], q[1], 70 + noise(k * 3 + 403) * 110, k + 50), k % 2 === 0 ? lighten(ground, 0.07) : darken(ground, 0.12), 0.6);
  }
  // The moat: the outline grown in two bands, water lighter at the banks.
  const inner = offsetOutline(pl.outline, MOAT_INNER), outer = offsetOutline(pl.outline, MOAT_INNER + MOAT_WIDTH), n = inner.length;
  const water = lighten(p.water, 0.16);
  for (let i = 0; i < n; i++) { const j = (i + 1) % n; L.poly([at(...inner[i]), at(...inner[j]), at(...outer[j]), at(...outer[i])], water); }
  const g = pl.gate, outY = pl.outline[7][1];
  const pool: R = { x: g.x - 60, y: outY + 10, w: g.w + 120, h: g.y + g.h - outY + MOAT_GATE_DEPTH - 10 };
  L.poly(gr(pool), water);
  const mid = offsetOutline(pl.outline, MOAT_INNER + MOAT_WIDTH * 0.5);
  L.polyline(mid.map(([x, y]) => at(x, y)), darken(p.water, 0.05), 26, 1, true);
  const bank = outer.map(([x, y]) => at(x, y));
  L.polyline(bank, p.water_light, 4, 1, true);
  L.polyline(bank, lighten(p.grass, 0.1), 2, 0.9, true);
  for (let i = 0; i < n; i++) {
    const a = mid[i], c = mid[(i + 1) % n], steps = Math.trunc(dist(a, c) / 110);
    for (let k = 0; k < steps; k++) {
      const f = (k + 0.5 + 0.35 * noise(i * 13 + k)) / Math.max(steps, 1), q: P = [a[0] + (c[0] - a[0]) * f, a[1] + (c[1] - a[1]) * f];
      ripple(L, q, 14 + 12 * noise(i * 7 + k), p.water_light);
    }
  }
  road(L, pl);
  // A bank of stones along the moat's outer edge, small and broken.
  for (let i = 0; i < n; i++) {
    const a = outer[i], c = outer[(i + 1) % n], steps = Math.trunc(dist(a, c) / 34);
    for (let k = 0; k < steps; k++) {
      if (noise(i * 29 + k) < 0.4) continue;
      const f = (k + 0.5) / Math.max(steps, 1);
      L.poly(blob(a[0] + (c[0] - a[0]) * f, a[1] + (c[1] - a[1]) * f, 5 + 3 * noise(k + i), i * 5 + k, 6), lighten(p.stone, 0.05));
    }
  }
  for (let k = 0; k < 200; k++) {
    const q: P = [far.x + noise(k * 5 + 407) * far.w, far.y + noise(k * 5 + 408) * far.h];
    if (insideCastle(pl, q, MOAT_INNER + MOAT_WIDTH + 30, grown) || onRoad(pl, q)) continue;
    const key = ["prop_weeds", "prop_moss", "prop_weeds", "prop_flowers"][k % 4];
    L.prop(key, at(q[0], q[1]), darken(key !== "prop_flowers" ? p.leaf : p.bone, 0.1 * (k % 3)), 0.8 + noise(k) * 0.5);
  }
}

function ripple(L: Layer, q: P, w: number, color: number): void {
  const c = at(q[0], q[1]), pts: P[] = [];
  for (let k = 0; k < 7; k++) { const a = Math.PI * 0.1 + (Math.PI * 0.8 * k) / 6; pts.push([c[0] + Math.cos(a) * w, c[1] + Math.sin(a) * w * 0.25]); }
  L.polyline(pts, color, 1.6, 0.7);
}

/** The road past the bridge (it leaves straight south, then bends east) and the bridge's deck with the piles under it. */
function road(L: Layer, pl: Plan): void {
  const p = pal(), g = pl.gate, y0 = g.y + g.h + MOAT_GATE_DEPTH - 2;
  const left: P[] = [], right: P[] = [];
  for (let y = y0; y <= y0 + ROAD_LENGTH; y += 30) { const x = roadX(y), half = ROAD_HALF * (1 + 0.18 * noise(Math.trunc(y))); left.push(at(x - half, y)); right.push(at(x + half, y)); }
  const edge = [...left, ...right.reverse()];
  L.poly(edge, p.dirt);
  L.polyline(edge, p.dirt_dark, 3, 1, true);
  for (const rut of [-14, 14]) { const line: P[] = []; for (let yy = y0; yy <= y0 + ROAD_LENGTH; yy += 30) line.push(at(roadX(yy) + rut, yy)); L.polyline(line, p.dirt_dark, 3, 1); }
  const deck: R = { x: -BRIDGE_HALF, y: g.y + g.h - 4, w: BRIDGE_HALF * 2, h: MOAT_GATE_DEPTH + 10 }, pts = rectPts(deck).map(([x, y]) => at(x, y));
  L.fillTex(pts, "prop_wood_top", p.wood_light);
  for (let row = deck.y + 8; row < deck.y + deck.h; row += 14) L.line(at(deck.x, row), at(deck.x + deck.w, row), p.ink, 1.5, 0.45);
  L.polyline(pts, p.ink, 2, 1, true);
  for (const side of [-1, 1]) for (const yy of [deck.y + 30, deck.y + 70]) {
    const f = at(side * (BRIDGE_HALF - 4), yy + 6);
    L.rect(f[0] - 4, f[1] - 6, 8, 16, p.wood_dark);
    L.polyline([[f[0] - 14, f[1] + 12], [f[0] + 14, f[1] + 12]], p.water_light, 1.6, 0.8);
  }
}

/** Yard names written on the floors (YARD_LABELS), small gold letters. */
export function yardLabels(pl: Plan): Container {
  const root = new Container(), p = pal();
  const names: Record<string, string> = { online: "ONLINE STAGING", arena: "SURVIVE STAGING", dungeon: "STAGING AREA" };
  for (const y of pl.yards) {
    const t = new Text({ text: names[y.id] ?? "", style: { fontFamily: "Cinzel, Georgia, serif", fontSize: 15, fill: p.grace, fontWeight: "600", letterSpacing: 2 } });
    t.anchor.set(0.5); t.alpha = 0.55;
    t.position.set(y.rect.x + y.rect.w / 2, (y.rect.y + y.rect.h / 2) * 0.8 + 5);
    root.addChild(t);
  }
  return root;
}

/** The windows' light falling across the hall's floor from its west wall, in three fading strips each (CourtyardPainter._draw_hall_shafts). */
function hallShafts(L: Layer, pl: Plan): void {
  const p = pal(), hall = pl.hall;
  for (const share of [0.2, 0.47, 0.74]) {
    const cy = hall.y + hall.h * share;
    for (let k = 0; k < 3; k++) {
      const reach = 520 * (1 - 0.22 * k), half = 26 * (1 - 0.12 * k);
      L.poly([at(hall.x, cy - half), at(hall.x, cy + half), at(hall.x + reach, cy + half + reach * 0.28), at(hall.x + reach, cy - half + reach * 0.28)], mix(p.grace_pale, 0xffffff, 0.5), 0.09 * (1 - 0.28 * k));
    }
  }
}
