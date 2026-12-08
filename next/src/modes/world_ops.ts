// The drawing helpers of world_painter.gd (_poly, _ellipse, _box, flames, glows) over vector Ops: a Pen collects shapes at a foot (0, 0), colors come from
// the land's palette by key (never hard-coded), and `lighten` / `darken` / `mix` are Color.lightened / darkened / lerp. Animation reads `tick`.
import type { Op } from "../client/vec_ops";

export type Pt = [number, number];
export const lighten = (c: number, k: number): number => mix(c, 0xffffff, k);
export const darken = (c: number, k: number): number => mix(c, 0x000000, k);
export function mix(a: number, b: number, t: number): number {
  const ch = (s: number) => Math.round(((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t);
  return (ch(16) << 16) | (ch(8) << 8) | ch(0);
}
/** A steady number in [0, 1) for a pair of ints (WorldPainter._unit). */
export function unit(a: number, b: number): number { const v = Math.sin(a * 127 + b * 311 + 0.5) * 43758.5453; return v - Math.floor(v); }
/** ArtStyle defaults the painters use (keep_*, banner, grace, shade_side, lit_side). */
export const KEEP = { stone: 0x3a3341, light: 0x4a4252, dark: 0x2a2430, banner: 0x8c2a2e, grace: 0xe8b84a, iron: 0x5a5c66, wood: 0x6b4a2b, shadeSide: 0.28, litSide: 0.12 };

export class Pen {
  ops: Op[] = [];
  /** Everything drawn after `at(x, y)` is offset by it (screen px: a foot on the screen plane). */
  ox = 0; oy = 0;
  at(x: number, y: number): this { this.ox = x; this.oy = y; return this; }
  readonly ink: number;
  /** `c` reads the land's palette; `tick` is the sim tick (the painters' tick_now). */
  constructor(readonly c: (key: string) => number, readonly tick: number) { this.ink = c("ink"); }

  poly(pts: Pt[], fill: number, line = true, fa = 1): void {
    const p: number[] = [];
    for (const [x, y] of pts) p.push(x + this.ox, y + this.oy);
    this.ops.push({ t: "poly", p, f: fill, fa, s: line ? this.ink : undefined, sw: 2 });
  }
  ell(cx: number, cy: number, rx: number, ry: number, fill: number, line = true, fa = 1): void {
    const pts: Pt[] = [];
    for (let i = 0; i < 10; i++) { const a = (Math.PI * 2 * i) / 10; pts.push([cx + Math.cos(a) * rx, cy + Math.sin(a) * ry]); }
    this.poly(pts, fill, line, fa);
  }
  line(pts: Pt[], color: number, w: number, a = 1): void {
    const p: number[] = [];
    for (const [x, y] of pts) p.push(x + this.ox, y + this.oy);
    this.ops.push({ t: "line", p, c: color, w, a });
  }
  seg(a: Pt, b: Pt, color: number, w: number, al = 1): void { this.line([a, b], color, w, al); }
  circ(x: number, y: number, r: number, color: number, a = 1): void { this.ops.push({ t: "circ", x: x + this.ox, y: y + this.oy, r, f: color, fa: a }); }
  /** A disc on the ground (ground px, squashed by the layer): `fill` / `line` colors with alphas, 0 alpha = none. Used by floor pens. */
  gdisc(x: number, y: number, r: number, fill: number, fa: number, line?: number, la = 1, lw = 3): void {
    this.ops.push({ t: "circ", x, y, r, f: fill, fa, s: line, sw: lw, sa: la });
  }
  /** A polygon on the ground from world points. */
  gpoly(pts: [number, number][], fill: number, fa: number): void {
    const p: number[] = [];
    for (const [x, y] of pts) p.push(x, y);
    this.ops.push({ t: "poly", p, f: fill, fa });
  }
  gline(a: [number, number], b: [number, number], color: number, w: number, al = 1): void { this.ops.push({ t: "line", p: [a[0], a[1], b[0], b[1]], c: color, w, a: al }); }
  /** An arc on the ground around (x, y) (ground px). */
  garc(x: number, y: number, r: number, a0: number, a1: number, color: number, w: number, al = 1): void {
    const p: number[] = [], n = 28;
    for (let i = 0; i <= n; i++) { const a = a0 + ((a1 - a0) * i) / n; p.push(x + Math.cos(a) * r, y + Math.sin(a) * r); }
    this.ops.push({ t: "line", p, c: color, w, a: al });
  }
  ring(x: number, y: number, r: number, color: number, w: number, a = 1): void { this.arc(x, y, r, 0, Math.PI * 2, color, w, a, 28); }
  arc(x: number, y: number, r: number, a0: number, a1: number, color: number, w: number, al = 1, n = 8): void {
    const pts: Pt[] = [];
    for (let i = 0; i <= n; i++) { const a = a0 + ((a1 - a0) * i) / n; pts.push([x + Math.cos(a) * r, y + Math.sin(a) * r]); }
    this.line(pts, color, w, al);
  }
  rect(x: number, y: number, w: number, h: number, color: number, a = 1, line = false): void {
    x += this.ox; y += this.oy;
    this.ops.push({ t: "poly", p: [x, y, x + w, y, x + w, y + h, x, y + h], f: color, fa: a, s: line ? this.ink : undefined, sw: 2 });
  }
  /** A box seen from the front and above: `base` is the middle of its footprint's front edge (WorldPainter._box with Depth.shade_face). */
  box(bx: number, by: number, w: number, h: number, d: number, front: number, top: number): void {
    this.poly([[bx - w / 2, by], [bx + w / 2, by], [bx + w / 2, by - h], [bx - w / 2, by - h]], front);
    for (let k = 0; k < 5; k++) {
      const x = bx - w / 2 + w * (0.55 + 0.45 * (k / 5));
      this.rect(x, by - h, bx + w / 2 - x, h, this.ink, KEEP.shadeSide / 5);
    }
    this.rect(bx - w / 2, by - h, Math.min(4, w * 0.12), h, this.c("bone"), KEEP.litSide);
    this.poly([[bx - w / 2, by - h], [bx + w / 2, by - h], [bx + w / 2 - d / 2, by - h - d], [bx - w / 2 + d / 2, by - h - d]], top);
  }
  /** A soft glow of `radius` (WorldPainter._glow's three discs; the light itself is the prop's `light`). */
  glow(x: number, y: number, radius: number, strength: number, color: number): void {
    const flicker = 0.85 + 0.15 * Math.sin(this.tick * 0.3 + x);
    for (let i = 0; i < 3; i++) this.circ(x, y, radius * (1 - i * 0.28), color, strength * flicker * 0.4);
  }
  /** A flame at p, flickering (WorldPainter._set_flame). */
  flame(px: number, py: number, k: number, size = 1): void {
    const f = this.tick * 0.22 + k, fire = this.c("fire"), red = this.c("fire_red");
    for (let i = 0; i < 3; i++) this.circ(px, py - 8 * size, (26 - i * 8) * size, fire, 0.1);
    this.poly([[px - 7 * size, py], [px + 7 * size, py], [px + Math.sin(f) * 3 * size, py + (-20 - 4 * Math.sin(f * 1.3)) * size]], red, false);
    this.poly([[px - 4 * size, py], [px + 4 * size, py], [px + Math.sin(f + 1) * 2 * size, py + (-12 - 3 * Math.sin(f * 1.7)) * size]], fire, false);
  }
  /** A camp fire with logs and smoke (WorldPainter._fire). */
  fire(sx: number, sy: number, seed: number, size = 1): void {
    this.glow(sx, sy - 8, 90 * size, 0.18, this.c("fire"));
    this.seg([sx - 14 * size, sy], [sx + 14 * size, sy - 4 * size], this.c("wood_dark"), 5);
    this.seg([sx - 14 * size, sy - 4 * size], [sx + 14 * size, sy], this.c("wood"), 5);
    const f = this.tick * 0.2 + seed;
    for (let i = 0; i < 3; i++) {
      const h = (22 + 6 * Math.sin(f + i * 2)) * size * (1 - Math.abs(i - 1) * 0.25), x = sx + (i - 1) * 7 * size;
      this.poly([[x - 6 * size, sy - 2], [x + 6 * size, sy - 2], [x + Math.sin(f + i) * 3, sy - h]], i !== 1 ? this.c("fire_red") : this.c("fire"), false);
    }
    for (let i = 0; i < 3; i++) {
      const t = ((this.tick + seed * 5 + i * 40) % 120) / 120;
      this.circ(sx + Math.sin(t * 6 + i) * 8, sy - 26 - t * 70, 4 + t * 7, this.c("smoke"), 0.28 * (1 - t));
    }
  }
  /** A pennant flag from `tip` (WorldPainter._flag). */
  flag(tx: number, ty: number, seed: number, col: number): void {
    const f = Math.sin(this.tick * 0.12 + seed) * 5;
    this.poly([[tx, ty], [tx + 26, ty + 4 + f], [tx + 20, ty + 12], [tx + 28, ty + 18 - f], [tx, ty + 16]], col);
  }
}
