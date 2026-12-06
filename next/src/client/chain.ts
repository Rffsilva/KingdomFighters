// A dangling weapon's chain or lash (port of character_painter.gd _update_chains and _draw_chain): a verlet chain kept per fighter and
// stepped once per 1/60 s (render only), falling under gravity and pulled toward the straight weapon by how hard it is swung.
import { Graphics, type Texture } from "pixi.js";

type V2 = [number, number];

export interface ChainSpec {
  color?: string | { $color: string };
  color_dark?: string | { $color: string };
  tip_color?: string | { $color: string };
  width?: number; tip_width?: number; links?: number; link?: number; rest_scale?: number; damping?: number; gravity?: number;
  pull_rest?: number; pull_startup?: number; pull_active?: number; taper?: number; whip?: boolean; head_turn?: number;
  variants?: Record<string, Partial<ChainSpec>>;
}

const col = (v: any, d: number): number => {
  const s = typeof v === "string" ? v : v?.$color;
  return s ? parseInt(s.slice(1, 7), 16) : d;
};
const lerp = (a: number, b: number, t: number) => a + (b - a) * t;

export interface ChainInput {
  spec: ChainSpec;
  weaponId: string;
  pull: "rest" | "startup" | "active";
  stretch: number;
  carry: number;
  /** The hand, the weapon's direction (unit) and the handle length, in the figure's px space. */
  grip: V2; dir: V2; handle: number; fore: number;
  floorY: number; floorFriction: number;
  outline: number; tint: number;
  steps: number;
  head?: Texture; headScale: number;
}

export class ChainState {
  nodes: V2[] = [];
  prev: V2[] = [];

  step(i: ChainInput): V2[] {
    const spec: ChainSpec = { ...i.spec, ...(i.spec.variants?.[i.weaponId] ?? {}) };
    const links = spec.links ?? 6;
    let link = spec.link ?? 5;
    link *= lerp(1, spec.rest_scale ?? 1, i.carry);
    link *= i.stretch;
    const start: V2 = [i.grip[0] + i.dir[0] * i.handle, i.grip[1] + i.dir[1] * i.handle];
    const targets: V2[] = [];
    for (let k = 0; k <= links; k++) targets.push([start[0] + i.dir[0] * link * k * i.fore, start[1] + i.dir[1] * link * k * i.fore]);
    if (this.nodes.length !== links + 1) { this.nodes = targets.map((t) => [t[0], t[1]]); this.prev = targets.map((t) => [t[0], t[1]]); }
    const pull = (spec as any)[`pull_${i.pull}`] ?? 0.05;
    const whip = !!spec.whip, taper = spec.taper ?? 0.6, grav = spec.gravity ?? 0.6, damp = spec.damping ?? 0.9;
    const floorY = i.pull === "active" ? Infinity : i.floorY;
    for (let s = 0; s < i.steps; s++) {
      for (let k = 1; k <= links; k++) {
        const p = this.nodes[k], pr = this.prev[k];
        let nx = p[0] + (p[0] - pr[0]) * damp, ny = p[1] + (p[1] - pr[1]) * damp + grav;
        const w = whip ? pull * (1 - (taper * k) / links) : pull;
        nx = lerp(nx, targets[k][0], w); ny = lerp(ny, targets[k][1], w);
        if (ny >= floorY) { ny = floorY; nx = lerp(p[0], nx, 1 - i.floorFriction); }
        this.prev[k] = [p[0], p[1]];
        this.nodes[k] = [nx, ny];
      }
      this.nodes[0] = start; this.prev[0] = start;
      for (let pass = 0; pass < 4; pass++) for (let k = 1; k <= links; k++) {
        const a = this.nodes[k - 1], b = this.nodes[k];
        const dx = b[0] - a[0], dy = b[1] - a[1], len = Math.hypot(dx, dy);
        if (len > link) this.nodes[k] = [a[0] + (dx / len) * link, Math.min(a[1] + (dy / len) * link, floorY)];
      }
    }
    this.nodes[0] = start;
    return this.nodes;
  }
}

export function drawChain(g: Graphics, pts: V2[], spec: ChainSpec, tint: number, outline: number): void {
  g.clear();
  const mul = (a: number) => {
    const r = (((a >> 16) & 255) * ((tint >> 16) & 255)) / 255, gg = (((a >> 8) & 255) * ((tint >> 8) & 255)) / 255, b = ((a & 255) * (tint & 255)) / 255;
    return (r << 16) | (gg << 8) | b;
  };
  const light = mul(col(spec.color, 0x808080)), dark = mul(col(spec.color_dark, 0x696969));
  const width = spec.width ?? 2, tipW = spec.tip_width ?? width;
  const n = pts.length - 1;
  const quad = (a: V2, b: V2, c: V2, d: V2, color: number) => g.poly([a[0], a[1], b[0], b[1], c[0], c[1], d[0], d[1]]).fill(color);
  if (spec.whip) {
    for (let k = 0; k < n; k++) g.moveTo(pts[k][0], pts[k][1]).lineTo(pts[k + 1][0], pts[k + 1][1]).stroke({ width: lerp(width, tipW, k / n) + 1.6, color: outline });
    for (let k = 0; k < n; k++) {
      const a = pts[k], b = pts[k + 1];
      const dx = b[0] - a[0], dy = b[1] - a[1], len = Math.hypot(dx, dy);
      if (len < 0.1) continue;
      const sx = -dy / len, sy = dx / len;
      const wa = lerp(width, tipW, k / n) * 0.5, wb = lerp(width, tipW, (k + 1) / n) * 0.5;
      quad([a[0] + sx * wa, a[1] + sy * wa], [b[0] + sx * wb, b[1] + sy * wb], b, a, k % 2 === 0 ? light : dark);
      quad(a, b, [b[0] - sx * wb, b[1] - sy * wb], [a[0] - sx * wa, a[1] - sy * wa], k % 2 === 0 ? dark : light);
    }
  } else {
    for (let k = 0; k < n; k++) g.moveTo(pts[k][0], pts[k][1]).lineTo(pts[k + 1][0], pts[k + 1][1]).stroke({ width: width + 1.4, color: outline });
    for (let k = 0; k < n; k++) {
      const a = pts[k], b = pts[k + 1];
      const dx = b[0] - a[0], dy = b[1] - a[1], len = Math.hypot(dx, dy);
      if (len < 0.1) continue;
      const m: V2 = [a[0] + dx / 2, a[1] + dy / 2];
      const k2 = width * (k % 2 === 0 ? 0.5 : 0.25) / len;
      const sx = -dy * k2, sy = dx * k2;
      quad(a, [m[0] + sx, m[1] + sy], b, [m[0] - sx, m[1] - sy], k % 2 === 0 ? light : dark);
    }
  }
}
