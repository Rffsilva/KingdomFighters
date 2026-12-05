// The floor of a dungeon theme (Survivor's acts, Battles' field): which tile picture and tint, from art/style/dungeon_looks.tres (floor_style and
// the middle floor_color), laid by cell around the camera like the Open World's ground. View-side only.
import type { GroundView } from "../client/contract";
import { hashCell } from "./world_paint";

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
