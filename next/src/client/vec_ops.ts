// Vector shapes the view can ask the renderer to draw (the Open World's painters draw with code in the Godot game): a polygon with an optional
// outline, a polyline, a disc. Colors are 0xRRGGBB with an alpha beside them. Floor ops are in ground px (the renderer squashes y by Y_SCALE),
// prop ops are screen px offsets from the prop's foot, air ops are screen-plane px. View only: plain data, never the sim.
import type { Graphics } from "pixi.js";

export type Op =
  | { t: "poly"; p: number[]; f?: number; fa?: number; s?: number; sw?: number; sa?: number }
  | { t: "line"; p: number[]; c: number; w: number; a?: number }
  | { t: "circ"; x: number; y: number; r: number; f: number; fa?: number; s?: number; sw?: number; sa?: number };

/** Draws `ops` into `g` (cleared by the caller). */
export function drawOps(g: Graphics, ops: readonly Op[]): void {
  for (const o of ops) {
    if (o.t === "poly") {
      if (o.p.length < 6) continue;
      g.poly(o.p);
      if (o.f !== undefined) g.fill({ color: o.f, alpha: o.fa ?? 1 });
      if (o.s !== undefined) { g.poly(o.p, true); g.stroke({ color: o.s, width: o.sw ?? 2, alpha: o.sa ?? 1, join: "round" }); }
    } else if (o.t === "line") {
      if (o.p.length < 4) continue;
      g.moveTo(o.p[0], o.p[1]);
      for (let i = 2; i < o.p.length; i += 2) g.lineTo(o.p[i], o.p[i + 1]);
      g.stroke({ color: o.c, width: o.w, alpha: o.a ?? 1, cap: "round", join: "round" });
    } else {
      g.circle(o.x, o.y, o.r).fill({ color: o.f, alpha: o.fa ?? 1 });
      if (o.s !== undefined) g.circle(o.x, o.y, o.r).stroke({ color: o.s, width: o.sw ?? 2, alpha: o.sa ?? 1 });
    }
  }
}
