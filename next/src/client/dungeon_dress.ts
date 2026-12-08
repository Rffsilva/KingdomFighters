// The set dressing of a dungeon floor as plain data: where the floor decals, wall art, torches, rugs, steps, the exit gate and the
// spikes go. A port of scripts/game/dungeon_dressing.gd (placement is a pure function of the dungeon's seed and the tile, so every
// player sees the same dungeon) and the placement parts of dungeon_painter.gd (_build_levels, light sources, gate). View-side only:
// nothing here touches the sim; the Pixi side is dungeon_paint.ts. Positions are in the view plane (x px, y px * Y_SCALE).
import { Y_SCALE } from "./style";
import props from "./dungeon_props.json";
import looks from "./dungeon_looks.json";

const SHADE = 0.75; // TerrainArt.SHADE: the grey textures are shaded to about this much of their color
export const lerpC = (a: number, b: number, t: number) => {
  const f = (s: number) => Math.round(((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t);
  return (f(16) << 16) | (f(8) << 8) | f(0);
};
export const lighten = (c: number, k: number) => lerpC(c, 0xffffff, k);
export const darken = (c: number, k: number) => lerpC(c, 0x000000, k);
/** TerrainArt.tint: the modulate that turns a grey texture into `c`. */
export const tintOf = (c: number) => {
  const f = (s: number) => Math.min(255, Math.round(((c >> s) & 255) / SHADE));
  return (f(16) << 16) | (f(8) << 8) | f(0);
};

export interface DressProp {
  kind: string; placement: "floor" | "wall" | "room"; every: number; rooms: string[];
  color: number; colorA: number; color2: number; color2A: number; light: number; lightA: number; radius: number;
}
const PROPS = props as unknown as Record<string, DressProp[]>;
type LookJson = { void_color?: number; floor_colors?: number[]; wall_face?: number; wall_top?: number; wall_line?: number; wall_style?: string; ambient?: number };
const LOOKS = looks as unknown as Record<string, LookJson>;

/** The room kinds the Godot DungeonDressing knows (`rooms` may also name "corridor"). */
export const FLOOR_KINDS = ["grave", "bones", "bone_pile", "rubble", "puddle", "blood", "crack", "moss", "coffin", "candles", "flowers", "weeds", "mushrooms", "mist"];
export const WALL_KINDS = ["torch", "banner", "carving", "crack", "chains", "vines", "lantern", "cobweb"];
const KEEP_CLEAR = ["spikes", "spring"];
/** In the open middle of a room one floor piece in this many is kept; along the walls one in NEAR_WALL_KEEP. */
const OPEN_FLOOR_KEEP = 12;
const NEAR_WALL_KEEP = 2;
const RUG_MIN = [3, 2];
/** How tall a wall stands on screen (DungeonPainter.WALL_HEIGHT). */
export const WALL_HEIGHT = 64;
// Ground depth (DungeonPainter): rooms at least STEP_MIN_ROOM tiles across sink or raise the middle of their floor.
const STEP_INSET = 2, STEP_INSET_2 = 2, STEP_MIN_ROOM = 7, STEP_MIN_ROOM_2 = 11;
const STEP_PICKS = [-1, 1, -1, 1, 0];
const STEP_BY_KIND: Record<string, number> = { start: 1, chest: 1, mini_boss: -1, rest: -1, trap: 2 };

export interface DressLight { x: number; y: number; radius: number; color: number; h: number; prop: DressProp }
export interface DressWallItem { wall: number; x: number; y: number; prop: DressProp; h: number; px: number; py: number }
export interface DressFloorPiece { x: number; y: number; prop: DressProp; h: number; size: number }
export interface DressRug { x: number; y: number; w: number; h: number; prop: DressProp; seed: number }
export interface DungeonDress {
  theme: string;
  tile: number;
  /** Colors from the look data. */
  look: { void: number; face: number; top: number; line: number; floors: number[]; ambient: number; fence: boolean };
  walls: { x: number; y: number; w: number; h: number; index: number }[];
  wallItems: DressWallItem[];
  lights: DressLight[];
  rugs: DressRug[];
  floor: DressFloorPiece[];
  /** Floor level of each tile (0 flat, <0 sunk, >0 raised), row by row; the cells are the map's tiles. */
  levels: Int8Array;
  cols: number; rows: number; ox: number; oy: number;
  /** The start room's stair circle center. */
  stairs: { x: number; y: number };
  /** The exit gate spans the chests' spots (view plane, px). */
  gate: { low: [number, number]; high: [number, number] } | null;
  spots: { x: number; y: number; slot: number }[];
  spikes: { x: number; y: number }[];
}

/** Hash of two numbers, a salt and the seed (dungeon_dressing.gd `_h`): only the low 31 bits survive, so 32-bit math is exact. */
export function dressHash(seed: number, a: number, b: number, salt: number): number {
  let x = (Math.imul(a, 73856093) ^ Math.imul(b, 19349663) ^ Math.imul(salt, 83492791) ^ Math.imul(seed, 2654435761 | 0)) & 0x7fffffff;
  x = Math.imul(x ^ (x >> 15), 2246822519 | 0) & 0x7fffffff;
  return x ^ (x >> 13);
}

export function propsOf(theme: string): DressProp[] { return PROPS[theme] ?? []; }

/** The theme's dressing, or null when it has none. `map` is a DungeonMap. */
export function buildDress(map: any, theme: string, tick0 = 0): DungeonDress | null {
  const plist = propsOf(theme);
  const lk = LOOKS[theme] ?? {};
  const cols: number = map.size.x, rows: number = map.size.y, T: number = map.tile_size;
  const o = map.origin_px();
  const ox: number = o.x, oy: number = o.y;
  const seed: number = Number(map.seed_value);
  const H = (a: number, b: number, salt: number) => dressHash(seed, a, b, salt);
  const isFloor = (x: number, y: number) => x >= 0 && y >= 0 && x < cols && y < rows && map.floor_tiles[y * cols + x] === 1;
  const roomKinds: string[] = [];
  const roomOf = new Int32Array(cols * rows).fill(-1);
  const rects: { x0: number; y0: number; x1: number; y1: number; kind: string; id: number }[] = [];
  map.rooms.forEach((r: any, idx: number) => {
    const rect = r.get("rect"), kind = String(r.get("kind"));
    roomKinds[idx] = kind;
    const id = Number(r.get("id") ?? idx);
    rects.push({ x0: rect.position.x, y0: rect.position.y, x1: rect.position.x + rect.size.x, y1: rect.position.y + rect.size.y, kind, id });
    for (let y = rect.position.y; y < rect.position.y + rect.size.y; y++) for (let x = rect.position.x; x < rect.position.x + rect.size.x; x++) roomOf[y * cols + x] = idx;
  });
  const skip = new Set<number>();
  const roomKind = (x: number, y: number) => {
    if (x < 0 || y < 0 || x >= cols || y >= rows) return "corridor";
    const r = roomOf[y * cols + x];
    return r < 0 ? "corridor" : roomKinds[r];
  };
  for (const f of map.features) if (f.has("tile")) { const t = f.get("tile"); skip.add(t.y * cols + t.x); }
  for (const t of map.start_tiles) skip.add(t.y * cols + t.x);

  // ---- levels (DungeonPainter._build_levels)
  const levels = new Int8Array(cols * rows);
  const raise = (x0: number, y0: number, x1: number, y1: number, by: number) => {
    if (x1 - x0 < 2 || y1 - y0 < 2) return;
    for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) if (isFloor(x, y)) levels[y * cols + x] += by;
  };
  for (const r of rects) {
    const w = r.x1 - r.x0, h = r.y1 - r.y0;
    if (Math.min(w, h) < STEP_MIN_ROOM) continue;
    let way = STEP_BY_KIND[r.kind] ?? 0;
    if (way === 2) continue;
    if (way === 0) {
      const v = BigInt(r.x0) * 73856093n ^ BigInt(r.y0) * 19349663n ^ BigInt(seed) * 83492791n;
      way = STEP_PICKS[Number((v < 0n ? -v : v) % BigInt(STEP_PICKS.length))];
    }
    if (way === 0) continue;
    raise(r.x0 + STEP_INSET, r.y0 + STEP_INSET, r.x1 - STEP_INSET, r.y1 - STEP_INSET, way);
    if (Math.min(w, h) >= STEP_MIN_ROOM_2) raise(r.x0 + STEP_INSET + STEP_INSET_2, r.y0 + STEP_INSET + STEP_INSET_2, r.x1 - STEP_INSET - STEP_INSET_2, r.y1 - STEP_INSET - STEP_INSET_2, way);
  }
  const levelAt = (x: number, y: number) => (x < 0 || y < 0 || x >= cols || y >= rows ? 0 : levels[y * cols + x]);

  const px = (x: number) => ox + x * T;
  const py = (y: number) => oy + y * T;
  const allowed = (p: DressProp, kind: string) => (p.rooms.length === 0 ? kind !== "start" && kind !== "corridor" : p.rooms.includes(kind));

  const wallsPx: { x: number; y: number; w: number; h: number; index: number }[] = [];
  const wallRects: any[] = map.wall_rects();
  wallRects.forEach((w, index) => wallsPx.push({ x: w.position.x, y: w.position.y * Y_SCALE, w: w.size.x, h: w.size.y * Y_SCALE, index }));

  const wallItems: DressWallItem[] = [];
  const lights: DressLight[] = [];
  const floorProps: { p: DressProp; idx: number }[] = [];
  plist.forEach((p, idx) => { if (p.placement === "floor") floorProps.push({ p, idx }); });
  // ---- wall art (_place_walls)
  wallRects.forEach((w, wi) => {
    const endY = w.position.y + w.size.y;
    const ty = Math.trunc((endY - oy) / T);
    let lastLit = -10;
    for (let tx = Math.trunc((w.position.x - ox) / T); tx < Math.trunc((w.position.x + w.size.x - ox) / T); tx++) {
      if (!isFloor(tx, ty)) continue;
      const kind = roomKind(tx, ty);
      for (let i = 0; i < plist.length; i++) {
        const p = plist[i];
        if (p.placement !== "wall" || !allowed(p, kind) || H(tx, ty, i + 50) % p.every !== 0) continue;
        const lit = p.lightA > 0;
        if (lit && tx - lastLit < 3) continue;
        const item = { wall: wi, px: ox + tx * T + T / 2, py: endY, x: ox + tx * T + T / 2, y: endY * Y_SCALE, prop: p, h: H(tx, ty, i + 80) };
        wallItems.push(item);
        if (lit) {
          lastLit = tx;
          lights.push({ x: item.px, y: (item.py + 44) * Y_SCALE, radius: p.radius, color: p.light, h: item.h, prop: p });
        }
        break;
      }
    }
  });
  // ---- rugs (_place_rugs, fit_to_levels)
  const rugs: DressRug[] = [];
  rects.forEach((r) => {
    for (const f of map.features) if (Number(f.get("room")) === r.id && KEEP_CLEAR.includes(String(f.get("kind")))) return;
    for (let i = 0; i < plist.length; i++) {
      const p = plist[i];
      if (p.placement !== "room" || !allowed(p, r.kind) || H(r.id, 7, i + 200) % p.every !== 0) continue;
      let x0 = r.x0 + 1, y0 = r.y0 + 1, x1 = r.x1 - 1, y1 = r.y1 - 1;
      if (x1 - x0 < 3 || y1 - y0 < 2) continue;
      if (y1 - y0 > 3) { const n = Math.trunc((y1 - y0 - 3) / 2); y0 += n; y1 = y0 + 3; }
      // The part of the rug at its middle tile's level.
      const mx = x0 + Math.trunc((x1 - x0) / 2), my = y0 + Math.trunc((y1 - y0) / 2), lvl = levelAt(mx, my);
      const flat = (a: number, b: number, c: number, d: number) => { for (let y = b; y < d; y++) for (let x = a; x < c; x++) if (levelAt(x, y) !== lvl) return false; return true; };
      while (x1 > x0 && y1 > y0) {
        if (!flat(x0, y0, x0 + 1, y1)) x0++;
        else if (!flat(x1 - 1, y0, x1, y1)) x1--;
        else if (!flat(x0, y0, x1, y0 + 1)) y0++;
        else if (!flat(x0, y1 - 1, x1, y1)) y1--;
        else break;
      }
      if (x1 - x0 < RUG_MIN[0] || y1 - y0 < RUG_MIN[1]) break;
      rugs.push({ x: px(x0), y: py(y0) * Y_SCALE, w: (x1 - x0) * T, h: (y1 - y0) * T * Y_SCALE, prop: p, seed: H(r.id, 9, i + 200) });
      break;
    }
  });
  // A floor decal never lies on a tile beside a step.
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
    if (!isFloor(x, y)) continue;
    const here = levelAt(x, y);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (isFloor(x + dx, y + dy) && levelAt(x + dx, y + dy) !== here) { skip.add(y * cols + x); break; }
  }
  // ---- floor decals (_decal_of)
  const nearWall = (x: number, y: number) => { for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if (!isFloor(x + dx, y + dy)) return true; return false; };
  const floor: DressFloorPiece[] = [];
  if (floorProps.length) {
    for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
      if (!isFloor(x, y) || skip.has(y * cols + x)) continue;
      const keep = nearWall(x, y) ? NEAR_WALL_KEEP : OPEN_FLOOR_KEEP;
      if (H(x, y, 977) % keep !== 0) continue;
      const kind = roomKind(x, y);
      for (const { p, idx } of floorProps) {
        if (!allowed(p, kind) || H(x, y, idx) % p.every !== 0) continue;
        const h = H(x, y, idx + 300);
        const size = T, halfY = size * Y_SCALE * 0.5;
        // draw_floor_tile: the tile's center, shifted by the hash.
        const cx = px(x) + size * 0.5 + (((h % 100) / 100) - 0.5) * size * 0.4;
        const cy = py(y) * Y_SCALE + halfY + ((Math.trunc(h / 100) % 100) / 100 - 0.5) * halfY * 0.8;
        floor.push({ x: cx, y: cy, prop: p, h, size });
        break;
      }
    }
  }
  // ---- the exit gate, the chests' spots, the stair circle, the spikes
  const spots: { x: number; y: number; slot: number }[] = [];
  const spikes: { x: number; y: number }[] = [];
  for (const f of map.features) {
    const kind = String(f.get("kind"));
    if (kind === "chest") { const p = map.tile_to_px(f.get("tile")); spots.push({ x: p.x, y: p.y, slot: Number(f.get("slot") ?? 0) }); }
    else if (kind === "spikes") { const t = f.get("tile"); spikes.push({ x: px(t.x), y: py(t.y) * Y_SCALE }); }
  }
  let gate: DungeonDress["gate"] = null;
  if (spots.length) {
    const lx = Math.min(...spots.map((s) => s.x)), ly = Math.min(...spots.map((s) => s.y));
    const hx = Math.max(...spots.map((s) => s.x)), hy = Math.max(...spots.map((s) => s.y));
    gate = { low: [lx, ly], high: [hx, hy] };
  }
  const st = map.tile_to_px(map.start_tiles[0]);
  void tick0;
  const faceColor = lk.wall_face ?? 0x2a2430, topColor = lk.wall_top ?? 0x3a3341;
  return {
    theme, tile: T,
    look: { void: lk.void_color ?? 0x120f16, face: faceColor, top: topColor, line: lk.wall_line ?? 0x1a1418, floors: lk.floor_colors ?? [], ambient: lk.ambient ?? 0x808098, fence: lk.wall_style === "fence" },
    walls: wallsPx, wallItems, lights, rugs, floor, levels, cols, rows, ox, oy,
    stairs: { x: st.x, y: st.y * Y_SCALE }, gate, spots: spots.map((s) => ({ ...s, y: s.y })), spikes,
  };
}

/** How far the gate has risen `ticks` after it was seen open: 0 shut to 1 open, easing out (DungeonPainter.gate_rise). */
export const OPEN_TICKS = 90;
export function gateRise(ticks: number): number {
  const t = Math.min(1, Math.max(0, ticks / OPEN_TICKS));
  return 1 - (1 - t) * (1 - t);
}

/** A slow uneven flicker in -1 .. 1 (SceneLight.flicker). */
export function sceneFlicker(tick: number, h: number): number { return Math.sin(tick * 0.21 + h) * 0.6 + Math.sin(tick * 0.57 + h * 1.7) * 0.4; }
/** The torch's flame flicker (dungeon_dressing.gd `_flicker`). */
export function flameFlicker(tick: number, h: number): number {
  const phase = (h % 628) / 100;
  return 0.5 * Math.sin(tick * 0.31 + phase) + 0.5 * Math.sin(tick * 0.17 + phase * 2);
}

// Torches knocked by Skills (dungeon_dressing.gd gust): a rung-3 blow or bigger near a wall torch makes its flame duck and gutter.
export const GUST_RUNG = 3, GUST_REACH_PX = 200, GUST_REACH_STEP = 60, GUST_TICKS = 40;
export interface Gust { x: number; y: number; tick: number; reach: number }
export function addGust(gusts: Gust[], x: number, y: number, rung: number, tick: number): void {
  if (rung < GUST_RUNG) return;
  for (let i = gusts.length - 1; i >= 0; i--) if (tick - gusts[i].tick >= GUST_TICKS) gusts.splice(i, 1);
  gusts.push({ x, y, tick, reach: GUST_REACH_PX + GUST_REACH_STEP * (rung - GUST_RUNG) });
}
/** How hard the gusts knock a flame at (x, y) now: dip 0..1 and lean -1..1 (away from the blow). x, y in map px. */
export function gustAt(gusts: Gust[], x: number, y: number, tick: number): { dip: number; lean: number } {
  let dip = 0, lean = 0;
  for (const g of gusts) {
    const age = tick - g.tick;
    if (age < 0 || age >= GUST_TICKS) continue;
    const d = Math.hypot(x - g.x, y - g.y);
    if (d > g.reach) continue;
    const k = (1 - d / g.reach) * (1 - age / GUST_TICKS);
    if (k > dip) { dip = k; lean = Math.sign(x - g.x) * k; }
  }
  return { dip, lean };
}
