// The floor of a dungeon theme (Survivor's acts, Battles' field): which tile picture and tint, from art/style/dungeon_looks.tres (floor_style and
// the middle floor_color), laid by cell around the camera like the Open World's ground. View-side only.
import type { GroundView } from "../client/contract";
import { hashCell } from "./world_paint";
import { Graphics } from "pixi.js";
import { drawSteps } from "../client/steps";
import { darken } from "../client/dungeon_dress";
import { Y_SCALE } from "../client/style";

interface Look { tiles: string; count: number; color: [number, number, number]; ambient: number; void: number }
const LOOKS: Record<string, Look> = {
  crypt: { tiles: "floor_slab", count: 4, color: [0.3, 0.28, 0.34], ambient: 0.7, void: 0x0a080d },
  graveyard: { tiles: "floor_cobble", count: 4, color: [0.2314, 0.2667, 0.2039], ambient: 0.7, void: 0x080a07 },
  warcamp: { tiles: "floor_plank", count: 4, color: [0.3882, 0.302, 0.2039], ambient: 0.75, void: 0x0c0907 },
  troll_caverns: { tiles: "floor_cave", count: 4, color: [0.251, 0.2784, 0.3098], ambient: 0.68, void: 0x07090b },
  ember_forge: { tiles: "floor_plate", count: 4, color: [0.2039, 0.1647, 0.1725], ambient: 0.62, void: 0x0b0707 },
  dragons_roost: { tiles: "floor_scale", count: 4, color: [0.3216, 0.3059, 0.2431], ambient: 0.75, void: 0x0a0908 },
};
const k = (v: number) => Math.round(Math.min(1, v / 0.72) * 255);

export function themeLook(theme: string): Look { return LOOKS[theme] ?? LOOKS.crypt; }

/** A cell floor of `theme` out to `half` px; cells past it are the void. `shelf` may brighten or darken a cell (-1..1, the low and high ground). */
export function themeGround(theme: string, half: number, shelf: (cx: number, cy: number) => number = () => 0): GroundView {
  const l = themeLook(theme);
  const lim = Math.ceil(half / 64);
  return {
    cell: 64,
    at: (cx, cy) => {
      if (cx < -lim || cx >= lim || cy < -lim || cy >= lim) return { tex: `terrain/${l.tiles}_0`, tint: l.void };
      const h = hashCell(cx, cy), s = shelf(cx, cy);
      const m = 1 + s * 0.09 + (((h >>> 8) % 100) / 100 - 0.5) * 0.18;
      const ch = (v: number) => Math.min(255, Math.round(k(v) * m));
      return { tex: `terrain/${l.tiles}_${(h >>> 16) % l.count}`, tint: (ch(l.color[0]) << 16) | (ch(l.color[1]) << 8) | ch(l.color[2]) };
    },
  };
}

export function themeTextures(theme: string): string[] { const l = themeLook(theme); return Array.from({ length: l.count }, (_, i) => `terrain/${l.tiles}_${i}`); }

// Survivor's ground depth (survivors.gd): the field is paved in shelves of 128 px tiles (waves of height cut at two levels), a stone step along each edge.
const TILE = 128, SHELF_HEIGHT = 12, SHELF_FACE_DARK = 0.25;
const SHELF_WAVES: [[number, number], number, number][] = [[[0.55, 0.21], 2.0, 0.4], [[-0.23, 0.47], 1.7, 1.9], [[0.9, -0.6], 0.6, 2.6]];
const SHELF_LEVELS = [-1.2, 1.3];

/** The shelf a field tile lies on: -1 the low ground, 0, or 1 the high (survivors.gd `shelf_at`, Depth.rolling cut at SHELF_LEVELS). */
export function shelfAt(tx: number, ty: number): number {
  let h = 0;
  for (const [k, amp, phase] of SHELF_WAVES) h += Math.sin(k[0] * (tx + 0.5) + k[1] * (ty + 0.5) + phase) * amp;
  let level = -1;
  for (const cut of SHELF_LEVELS) if (h > cut) level++;
  return level;
}

/** A theme's field with the shelves: tinted lighter and darker by the shelf, a stone step along each edge (survivors.gd `_draw_floor`). */
export function themeField(theme: string, half: number): GroundView {
  const per = TILE / 64; // cells of the 64 px ground per field tile
  const tileOf = (c: number) => Math.floor(c / per);
  const ground = themeGround(theme, half, (cx, cy) => shelfAt(tileOf(cx), tileOf(cy)));
  const l = themeLook(theme);
  const face = darken((Math.round(l.color[0] * 255) << 16) | (Math.round(l.color[1] * 255) << 8) | Math.round(l.color[2] * 255), SHELF_FACE_DARK);
  const lim = Math.ceil(half / TILE);
  ground.decorate = (box, cx0, cy0, n) => {
    const g = new Graphics();
    const t0x = tileOf(cx0), t0y = tileOf(cy0), t1x = tileOf(cx0 + n - 1) + 1, t1y = tileOf(cy0 + n - 1) + 1;
    drawSteps(g, t0x, t0y, t1x, t1y, TILE, (x, y) => (x < -lim || x >= lim || y < -lim || y >= lim ? null : shelfAt(x, y)),
      (x, y) => [x * TILE, y * TILE * Y_SCALE], SHELF_HEIGHT, () => face);
    box.addChild(g);
  };
  return ground;
}
