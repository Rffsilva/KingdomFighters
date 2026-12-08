// The drawing kit of the impact and Skill looks: the helpers arena_view.gd draws with (inked polygons, facets, faceted floor rings, rocks,
// spikes, flames, bolts, runes, cracks), on a Pixi Graphics in effect space (screen px, ground y already squashed by Y_SCALE where noted).
// View only. Every helper draws one frame; callers cap their counts (`cnt`).
import type { Graphics } from "pixi.js";
import { STYLE, Y_SCALE } from "./style";

export const TAU = Math.PI * 2;
export type P2 = [number, number];

/** A steady pseudo-random number in [0, 1) for a pair of ints (arena_view.gd `_hash`). */
export function hash(a: number, b: number): number {
  const v = Math.sin(a * 127 + b * 311 + 0.5) * 43758.5453;
  return v - Math.floor(v);
}

export const lerp = (a: number, b: number, t: number): number => a + (b - a) * t;
export const clamp = (v: number, lo: number, hi: number): number => Math.max(lo, Math.min(hi, v));

export function mix(a: number, b: number, t: number): number {
  const ch = (c: number, s: number) => (c >> s) & 255;
  const m = (s: number) => Math.round(ch(a, s) + (ch(b, s) - ch(a, s)) * t);
  return (m(16) << 16) | (m(8) << 8) | m(0);
}
export const lighten = (c: number, t: number): number => mix(c, 0xffffff, t);
export const darken = (c: number, t: number): number => mix(c, 0x000000, t);

/** An inked polygon: the fill, then a dark outline (the outline as opaque as the fill). */
export function inked(g: Graphics, pts: number[], fill: number, alpha: number, width: number): void {
  if (alpha <= 0.01 || pts.length < 6) return;
  g.poly(pts).fill({ color: fill, alpha }).stroke({ color: STYLE.ink, width, alpha: 0.85 * alpha, join: "round" });
}

/** A faceted disc: a few lit and shaded wedges (the shade follows the one light). */
export function facet(g: Graphics, x: number, y: number, r: number, color: number, alpha: number): void {
  if (r <= 0 || alpha <= 0.01) return;
  const sides = clamp(Math.floor(r * 0.5), 5, 9);
  g.circle(x, y, r).fill({ color: darken(color, 0.12), alpha });
  // the lit half toward the upper left
  const pts: number[] = [x, y];
  for (let k = 0; k <= sides; k++) { const a = Math.PI * 0.75 + (Math.PI * k) / sides; pts.push(x + Math.cos(a) * r, y + Math.sin(a) * r); }
  g.poly(pts).fill({ color: lighten(color, 0.22), alpha: alpha * 0.85 });
}

/** A ring on the floor around (x, y), faceted (ground squash). */
export function arcRing(g: Graphics, x: number, y: number, r: number, color: number, alpha: number, width: number, from = 0, to = TAU): void {
  if (r <= 0.5 || alpha <= 0.01) return;
  const sides = clamp(Math.ceil(((to - from) / TAU) * (10 + r / 7)), 3, 34);
  const pts: number[] = [];
  for (let k = 0; k <= sides; k++) { const a = from + ((to - from) * k) / sides; pts.push(x + Math.cos(a) * r, y + Math.sin(a) * r * Y_SCALE); }
  g.poly(pts, false).stroke({ color, width, alpha, join: "round", cap: "round" });
}

/** An arc in screen space (not squashed). */
export function arcScreen(g: Graphics, x: number, y: number, r: number, from: number, to: number, color: number, alpha: number, width: number): void {
  if (r <= 0.5 || alpha <= 0.01) return;
  const sides = clamp(Math.ceil((Math.abs(to - from) / TAU) * (10 + r / 6)), 3, 30);
  const pts: number[] = [];
  for (let k = 0; k <= sides; k++) { const a = from + ((to - from) * k) / sides; pts.push(x + Math.cos(a) * r, y + Math.sin(a) * r); }
  g.poly(pts, false).stroke({ color, width, alpha, join: "round", cap: "round" });
}

/** A faint zone wash on the floor: clear in the middle, a little stronger at the rim (art bible rule 7). */
export function floorWash(g: Graphics, x: number, y: number, r: number, color: number, alpha: number): void {
  if (r <= 1 || alpha <= 0.01) return;
  g.ellipse(x, y, r, r * Y_SCALE).fill({ color, alpha: alpha * 0.6 });
  g.ellipse(x, y, r * 0.55, r * 0.55 * Y_SCALE).fill({ color, alpha: alpha * 0.4 });
}

/** A rock: an irregular inked lump turned by `spin`, lit top left, shaded bottom right. */
export function rock(g: Graphics, x: number, y: number, r: number, spin: number, c: readonly [number, number], alpha: number, seed: number): void {
  if (alpha <= 0.01 || r < 0.8) return;
  const pts: number[] = [];
  for (let k = 0; k < 8; k++) { const a = spin + (TAU * k) / 8; const d = r * (0.75 + 0.3 * hash(seed, k)); pts.push(x + Math.cos(a) * d, y + Math.sin(a) * d); }
  const body = mix(STYLE.stoneLight, c[0], 0.35);
  inked(g, pts, body, alpha, 1.6);
  g.poly([x, y, pts[0], pts[1], pts[2], pts[3], pts[4], pts[5]]).fill({ color: lighten(body, 0.3), alpha: alpha * 0.8 });
  g.poly([x, y, pts[8], pts[9], pts[10], pts[11], pts[12], pts[13]]).fill({ color: darken(body, 0.4), alpha: alpha * 0.8 });
}

/** A thorn, spike or crystal: an inked triangle `h` tall with a lit tip line. */
export function spike(g: Graphics, x: number, y: number, w: number, h: number, lean: number, fill: number, tip: number, alpha = 1): void {
  if (h < 1) return;
  inked(g, [x - w, y, x + lean, y - h, x + w, y], fill, alpha, 1.4);
  g.moveTo(lerp(x, x + lean, 0.55), lerp(y, y - h, 0.55)).lineTo(x + lean, y - h).stroke({ color: tip, width: 1.5, alpha });
}

/** A flame tongue: a rounded base tapering to a swaying tip, three layers dark to pale (time `t` in seconds). */
export function flame(g: Graphics, x: number, y: number, size: number, c: readonly [number, number], alpha: number, seed: number, t: number): void {
  size = Math.min(size, 30);
  if (size < 1 || alpha <= 0.01) return;
  const tt = t * 60 + seed * 7;
  const height = size * (1.15 + 0.2 * Math.sin(tt * 0.45 + seed * 1.7) + 0.1 * Math.sin(tt * 1.3 + seed));
  const sway = Math.sin(tt * 0.3 + seed) * size * 0.22;
  const layers: [number, number, number][] = [[1, c[0], 0.55], [0.68, mix(c[0], c[1], 0.55), 0.8], [0.38, lighten(c[1], 0.35), 0.95]];
  for (const [k, col, a] of layers) {
    const w = size * 0.52 * k, h = height * (0.55 + 0.45 * k);
    const pts: number[] = [];
    const steps = 4;
    for (let n = 0; n <= steps; n++) { const u = n / steps; pts.push(x - w * Math.sqrt(1 - u) * (1 + 0.3 * Math.sin(Math.PI * u)) + sway * u * u, y - h * u); }
    for (let n = steps - 1; n >= 0; n--) { const u = n / steps; pts.push(x + w * Math.sqrt(1 - u) * (1 + 0.3 * Math.sin(Math.PI * u)) + sway * u * u, y - h * u); }
    g.poly(pts).fill({ color: col, alpha: a * alpha });
  }
}

/** A jagged bolt from a to b; `seed` varies the zigzag. */
export function bolt(g: Graphics, ax: number, ay: number, bx: number, by: number, color: number, width: number, alpha: number, seed: number): void {
  const dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy) || 1;
  const nx = -dy / len, ny = dx / len;
  const pts: number[] = [ax, ay];
  for (let k = 1; k < 7; k++) { const j = Math.sin(seed * 13 + k * 7) * 12; pts.push(ax + (dx * k) / 7 + nx * j, ay + (dy * k) / 7 + ny * j); }
  pts.push(bx, by);
  g.poly(pts, false).stroke({ color, width, alpha, join: "round" });
}

/** Four inked points: a hit spark. */
export function star4(g: Graphics, x: number, y: number, r: number, waist: number, turn: number, fill: number, alpha: number, ink: number): void {
  if (r < 1 || alpha <= 0.01) return;
  const pts: number[] = [];
  for (let k = 0; k < 8; k++) { const a = turn + (TAU * k) / 8; const d = r * (k % 4 === 0 ? 1 : k % 2 === 0 ? 0.62 : waist); pts.push(x + Math.cos(a) * d, y + Math.sin(a) * 0.9 * d); }
  g.poly(pts).fill({ color: fill, alpha });
  if (ink > 0) g.poly(pts).stroke({ color: STYLE.ink, width: ink, alpha: 0.85 * alpha });
}

/** A chip: one inked triangle. */
export function chip(g: Graphics, x: number, y: number, r: number, spin: number, color: number, alpha: number): void {
  if (r < 0.8 || alpha <= 0.01) return;
  const p = (a: number, k: number) => [x + Math.cos(a) * r * k, y + Math.sin(a) * r * k];
  const pts = [...p(spin, 1), ...p(spin + 2.3, 0.8), ...p(spin + 4.1, 0.7)];
  g.poly(pts).fill({ color, alpha }).stroke({ color: STYLE.ink, width: 1, alpha: 0.7 * alpha });
}

/** The old game's multi-point star (a hammer's hit). */
export function star(g: Graphics, x: number, y: number, r: number, points: number, c: readonly [number, number], alpha: number, seed: number): void {
  const pts: number[] = [];
  for (let k = 0; k < points * 2; k++) { const a = (TAU * k) / (points * 2) + seed * 0.05; const d = k % 2 === 0 ? r : r * 0.45; pts.push(x + Math.cos(a) * d, y + Math.sin(a) * d); }
  g.poly(pts).fill({ color: c[1], alpha }).stroke({ color: STYLE.ink, width: 2, alpha: 0.8 * alpha });
  facet(g, x, y, r * 0.25, STYLE.flash, alpha);
}

/** A rune ring on the floor: wash, inked ring, ticks, a turning star. */
export function rune(g: Graphics, x: number, y: number, r: number, c: readonly [number, number], alpha: number, tick: number): void {
  if (r < 2 || alpha <= 0.01) return;
  floorWash(g, x, y, r, c[0], alpha * 0.3);
  arcRing(g, x, y, r, STYLE.ink, 0.6 * alpha, 5);
  arcRing(g, x, y, r, c[0], alpha, 3);
  arcRing(g, x, y, r * 0.78, c[1], 0.8 * alpha, 1.5);
  const turn = tick * 0.03;
  for (let k = 0; k < 16; k++) {
    const a = turn + (TAU * k) / 16, d0 = r * 0.8, d1 = r * (k % 2 === 0 ? 0.92 : 0.86);
    g.moveTo(Math.cos(a) * d0 + x, Math.sin(a) * d0 * Y_SCALE + y).lineTo(Math.cos(a) * d1 + x, Math.sin(a) * d1 * Y_SCALE + y).stroke({ color: c[1], width: 2, alpha });
  }
  const star: number[] = [];
  for (let k = 0; k < 6; k++) { const a = -turn * 2 + (TAU * ((k * 2) % 5)) / 5; star.push(x + Math.cos(a) * r * 0.72, y + Math.sin(a) * r * 0.72 * Y_SCALE); }
  g.poly(star, false).stroke({ color: c[1], width: 2, alpha: 0.9 * alpha });
}

/** A crack in the floor along `mid` (ground points): ink wedge, a lit lip, a faint glow line and a few branches. */
export function floorCrack(g: Graphics, mid: number[], widths: number[], seed: number, c: readonly [number, number], alpha: number): void {
  const n = mid.length / 2;
  if (n < 2 || alpha <= 0.01) return;
  const left: number[] = [], right: number[] = [], lip: number[] = [];
  for (let i = 0; i < n; i++) {
    const a = Math.max(i - 1, 0), b = Math.min(i + 1, n - 1);
    let dx = mid[b * 2] - mid[a * 2], dy = mid[b * 2 + 1] - mid[a * 2 + 1];
    const l = Math.hypot(dx, dy) || 1; dx /= l; dy /= l;
    const w = widths[i] * (0.7 + 0.6 * hash(seed + i, 63));
    left.push(mid[i * 2] - dy * w, mid[i * 2 + 1] + dx * w * Y_SCALE);
    right.unshift(mid[i * 2] + dy * w, mid[i * 2 + 1] - dx * w * Y_SCALE);
    lip.push(mid[i * 2] - dy * w, mid[i * 2 + 1] + dx * w * Y_SCALE - 1.5);
  }
  g.poly([...left, ...right]).fill({ color: STYLE.ink, alpha: 0.9 * alpha });
  g.poly(lip, false).stroke({ color: STYLE.stoneLight, width: 1.5, alpha: 0.45 * alpha });
  g.poly(mid, false).stroke({ color: darken(c[0], 0.2), width: 1, alpha: 0.45 * alpha });
  for (let i = 1; i < n - 2; i++) {
    if ((seed + i) % 3 !== 0) continue;
    let dx = mid[(i + 1) * 2] - mid[i * 2], dy = mid[(i + 1) * 2 + 1] - mid[i * 2 + 1];
    const l = Math.hypot(dx, dy) || 1; dx /= l; dy /= l;
    const sg = (seed + i) % 2 === 0 ? 1 : -1, br = 14 * (0.6 + 0.6 * hash(seed + i, 65));
    const b1x = mid[i * 2] + (dx * 0.5 - dy * sg) * br, b1y = mid[i * 2 + 1] + (dy * 0.5 + dx * sg) * br * Y_SCALE;
    g.poly([mid[i * 2], mid[i * 2 + 1], b1x, b1y, b1x + (dx * 0.3 - dy * sg * 0.8) * br * 0.6, b1y + (dy * 0.3 + dx * sg * 0.8) * br * 0.6 * Y_SCALE], false).stroke({ color: STYLE.ink, width: 2, alpha: 0.8 * alpha });
  }
}

/** A jagged crack out of a point, `n` of them round it (a scar or a quake). */
export function crackStar(g: Graphics, x: number, y: number, r: number, seed: number, c: readonly [number, number], alpha: number, count: number): void {
  for (let k = 0; k < count; k++) {
    const ang = (TAU * (k + 0.7 * hash(k + seed, 121))) / count, long = r * (0.6 + 0.6 * hash(k + seed, 123));
    const mid: number[] = [], widths: number[] = [];
    for (let n = 0; n <= 4; n++) {
      const u = n / 4, wob = (hash(k * 7 + n + seed, 125) - 0.5) * 0.5;
      mid.push(x + Math.cos(ang + wob * u) * long * u, y + Math.sin(ang + wob * u) * long * u * Y_SCALE);
      widths.push(2.6 * (1 - u) + 0.4);
    }
    floorCrack(g, mid, widths, seed + k * 5, c, alpha);
  }
}

/** A tapered streak (a wedge pointing along `d`) from a to b: wide at the head. */
export function wedge(g: Graphics, ax: number, ay: number, bx: number, by: number, w: number, fill: number, alpha: number, ink = 1.5): void {
  const dx = bx - ax, dy = by - ay, l = Math.hypot(dx, dy) || 1;
  const nx = (-dy / l) * w * 0.5, ny = (dx / l) * w * 0.5;
  inked(g, [ax, ay, ax + dx * 0.3 + nx, ay + dy * 0.3 + ny, bx, by, ax + dx * 0.3 - nx, ay + dy * 0.3 - ny], fill, alpha, ink);
}

/** A ground point offset (ox, oy) from (x, y): the offset is in ground px, squashed. */
export const ground = (x: number, y: number, ox: number, oy: number): P2 => [x + ox, y + oy * Y_SCALE];
