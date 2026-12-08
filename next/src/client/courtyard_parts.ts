// The castle's building parts and the pieces everything shares, ported from CourtyardBuildings (roofs, windows, doors, arches, teeth),
// CourtyardPainter (_draw_tower, _merlons, _draw_banner, _draw_pennant, _draw_torch, gate frames, door signs and icons, trees, pines, lamps)
// and CourtyardOutside (wall, bridge rails). Each draws onto a Layer in the world root's screen space (x, y * Y_SCALE).
import { Graphics } from "pixi.js";
import { Layer, at, darken, lighten, mix, noise, pal, type P, type R } from "./courtyard_kit";

export const TOWER_W = 90, MERLON_W = 30, MERLON_H = 20, ROOF_H = 78, DOOR_HEIGHT = 84, DOOR_HALF = 60, GATE_ARCH_HALF = 82, GATE_ARCH_HEIGHT = 106;
export type RoofKind = "tile" | "slate" | "thatch";
const sub = (a: P, b: P): P => [a[0] - b[0], a[1] - b[1]];
const add = (a: P, b: P): P => [a[0] + b[0], a[1] + b[1]];
const lerp = (a: P, b: P, t: number): P => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
const rectP = (x: number, y: number, w: number, h: number): P[] => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];

/** A flame drawn again every frame so it flickers (a torch, a brazier, a hearth); the rest of the scene is static. */
export interface Flame { g: Graphics; p: P; seed: number; color: number; size: number }
export class Parts {
  flames: Flame[] = [];
  smokes: { g: Graphics; base: P; seed: number; scale: number }[] = [];
  clock: { g: Graphics; c: P; r: number }[] = [];
  /** The spot the player stands at (a stop's id), so its building and sign light up. */
  highlight = "";

  // --- walls, teeth, towers ---
  stoneRect(L: Layer, r: R, color: number, variant: number): void { L.faceStone(r, color, variant); }

  /** Merlons (the teeth of a battlement) along a stretch of wall top. */
  merlons(L: Layer, x0: number, x1: number, top: number): void {
    const p = pal();
    let k = 0;
    for (let x = x0; x + MERLON_W * 0.6 < x1; x += MERLON_W * 1.2, k++) {
      const w = Math.min(MERLON_W * 0.6, x1 - x);
      L.faceStone({ x, y: top - MERLON_H * 0.9, w, h: MERLON_H * 0.9 }, p.keep_stone, k);
    }
  }

  /** A round tower on `foot` (screen): faceted shafts lit from the left, a slit and a lit window, corbels, a conical roof with a pennant. */
  towers = 0;
  tower(L: Layer, foot: P, width: number, height: number, variant: number, roof = pal().roof_tile): void {
    this.towers++;
    const p = pal(), body: R = { x: foot[0] - width / 2, y: foot[1] - height, w: width, h: height };
    L.faceStone(body, lighten(p.keep_dark, 0.05), variant);
    L.rect(body.x, body.y, width * 0.3, height, p.keep_light, 0.28);
    L.rect(body.x + body.w - width * 0.3, body.y, width * 0.3, height, p.ink, 0.28);
    L.frame(body.x, body.y, body.w, body.h, p.ink, 2);
    for (let k = 0; k < 3; k++) L.rect(body.x, body.y + height * (0.3 + 0.25 * k), width, 4, p.keep_light, 0.35);
    L.pl(rectP(foot[0] - 4, body.y + height * 0.5, 8, 34), p.void_color, 1);
    L.pl(rectP(foot[0] - 7, body.y + height * 0.2, 14, 22), darken(p.grace_dark, 0.2), 1);
    L.rect(foot[0] - 3, body.y + height * 0.2 + 4, 6, 14, p.grace);
    const eave = body.y, ov = 10;
    L.rect(body.x - ov, eave - 8, width + ov * 2, 10, p.keep_stone);
    L.frame(body.x - ov, eave - 8, width + ov * 2, 10, p.ink, 1.5);
    const peak: P = [foot[0], eave - 8 - ROOF_H], left: P = [body.x - ov, eave - 8], right: P = [body.x + body.w + ov, eave - 8];
    L.pl([left, peak, [foot[0], eave - 8]], lighten(roof, 0.15), 2);
    L.pl([[foot[0], eave - 8], peak, right], darken(roof, 0.15), 2);
    L.line(peak, [peak[0], peak[1] - 34], p.iron, 2.5);
    L.pl([[peak[0], peak[1] - 34], [peak[0] + 26, peak[1] - 28], [peak[0], peak[1] - 20]], p.grace, 1);
  }

  banner(L: Layer, top: P): void {
    const p = pal(), w = 26, h = 58;
    L.fillTex([[top[0] - w / 2, top[1]], [top[0] + w / 2, top[1]], [top[0] + w / 2, top[1] + h], [top[0], top[1] + h - 10], [top[0] - w / 2, top[1] + h]], "prop_cloth", p.banner, 2);
    const c: P = [top[0], top[1] + h * 0.42];
    L.pl([[c[0], c[1] - 9], [c[0] + 7, c[1]], [c[0], c[1] + 9], [c[0] - 7, c[1]]], p.grace, 1);
    L.line([top[0] - w / 2 - 4, top[1]], [top[0] + w / 2 + 4, top[1]], p.iron, 3);
  }
  pennant(L: Layer, top: P, color: number): void {
    const p = pal();
    L.line(top, [top[0], top[1] + 60], p.iron, 3);
    L.pl([[top[0], top[1] + 2], [top[0] + 26, top[1] + 12], [top[0], top[1] + 24]], color, 1);
  }

  /** A wall torch: the iron sconce, a glow and a flame that flickers (drawn each frame by `tick`). */
  torch(L: Layer, p0: P, seed: number, flame = 0): void {
    const p = pal();
    L.prop("prop_torch", p0, 0xffffff, 1, 1, 1, false);
    const fg = new Graphics();
    L.add(fg);
    this.flames.push({ g: fg, p: p0, seed, color: flame || p.grace, size: 1 });
    this.drawFlame(this.flames[this.flames.length - 1], 0);
  }
  drawFlame(f: Flame, t: number): void {
    const p = pal(), fl = Math.sin(t * 18 + f.seed) * 2 * f.size, g = f.g, [x, y] = f.p, k = f.size;
    g.clear();
    g.circle(x, y - 8 * k, 18 * k).fill({ color: f.color, alpha: 0.12 });
    const pts: P[] = [[x - 6 * k, y], [x - 3 * k, y - (10 + fl) * k], [x, y - (20 + fl) * k], [x + 4 * k, y - 9 * k], [x + 6 * k, y]];
    g.poly(pts.flat()).fill(f.color).stroke({ color: p.ink, width: 1 });
    g.poly([x - 3 * k, y, x, y - (10 + fl) * k, x + 3 * k, y].map((v) => v)).fill(p.grace_pale);
  }
  tick(seconds: number): void {
    for (const f of this.flames) this.drawFlame(f, seconds);
    for (const s of this.smokes) {
      const g = s.g, p = pal();
      g.clear();
      for (let k = 0; k < 3 * s.scale; k++) {
        const n = (seconds * 0.36 + k * 0.33 / s.scale + s.seed) % 1;
        g.circle(s.base[0] + Math.sin(n * 6 + k) * 6 + n * 14, s.base[1] - n * 54 * s.scale, (6 + n * 8) * Math.min(1.4, s.scale)).fill({ color: 0x9a9298, alpha: 0.32 * (1 - n) });
      }
    }
    for (const c of this.clock) this.clockFace(c.g, c.c, c.r, seconds * 1.2);
  }
  smoke(L: Layer, base: P, scale = 1, seed = 0): void {
    const g = new Graphics();
    L.add(g);
    this.smokes.push({ g, base, seed, scale });
  }
  clockFace(g: Graphics, c: P, r: number, minutes: number): void {
    const p = pal();
    g.clear();
    g.circle(c[0], c[1], r).fill(p.bone).stroke({ color: p.ink, width: 2 });
    for (let k = 0; k < 12; k++) { const a = (Math.PI * 2 * k) / 12; g.moveTo(c[0] + Math.cos(a) * r * 0.82, c[1] + Math.sin(a) * r * 0.82).lineTo(c[0] + Math.cos(a) * r * 0.95, c[1] + Math.sin(a) * r * 0.95).stroke({ color: p.ink, width: 1.5 }); }
    const hand = (a: number, len: number, w: number) => g.moveTo(c[0], c[1]).lineTo(c[0] + Math.sin(a) * r * len, c[1] - Math.cos(a) * r * len).stroke({ color: p.ink, width: w, cap: "round" });
    hand((minutes / 60) * Math.PI * 2, 0.85, 2); hand((minutes / 720) * Math.PI * 2, 0.55, 3);
  }

  // --- roofs, windows, doors ---
  roofColor(kind: RoofKind): number { const p = pal(); return kind === "slate" ? p.roof_slate : kind === "thatch" ? p.roof_thatch : p.roof_tile; }

  /** A hipped roof over `ground` (courtyard px) whose walls are `wallH` tall: the south slope with its courses, the two hips, the eave's shadow. */
  roof(L: Layer, ground: R, wallH: number, rise: number, kind: RoofKind, overhang = 10): void {
    const p = pal(), col = this.roofColor(kind);
    const f0 = add(at(ground.x, ground.y + ground.h), [-overhang, -wallH + overhang * 0.7]), f1 = add(at(ground.x + ground.w, ground.y + ground.h), [overhang, -wallH + overhang * 0.7]);
    const b0 = add(at(ground.x, ground.y), [-overhang, -wallH - overhang * 0.2]), b1 = add(at(ground.x + ground.w, ground.y), [overhang, -wallH - overhang * 0.2]);
    const mid = (f0[1] + b0[1]) / 2 - rise, inset = Math.min((f0[1] - b0[1]) * 0.5, (f1[0] - f0[0]) * 0.3);
    const r0: P = [f0[0] + inset, mid], r1: P = [f1[0] - inset, mid];
    L.poly([[f0[0] + overhang, f0[1]], [f1[0] - overhang, f1[1]], [f1[0] - overhang, f1[1] + 14], [f0[0] + overhang, f0[1] + 14]], p.ink, 0.35);
    L.pl([f0, b0, r0], lighten(col, 0.1), 1.5);
    L.pl([f1, r1, b1], darken(col, 0.22), 1.5);
    L.pl([f0, f1, r1, r0], col, 1.5);
    L.poly([f0, lerp(f0, f1, 0.22), lerp(r0, r1, 0.22), r0], p.bone, 0.07);
    const courses = Math.max(3, Math.trunc(rise / 9)), line = darken(col, 0.45);
    for (let k = 1; k < courses; k++) {
      const t = k / courses, a = lerp(f0, r0, t), c = lerp(f1, r1, t);
      L.line(a, c, line, 1.4, 0.55);
      if (kind === "thatch") continue;
      const t2 = (k - 1) / courses, a2 = lerp(f0, r0, t2), c2 = lerp(f1, r1, t2), n = Math.trunc(Math.abs(c[0] - a[0]) / (kind === "tile" ? 14 : 18));
      for (let j = 0; j < n; j++) { const s = (j + (k % 2 === 0 ? 0.5 : 0)) / Math.max(n, 1); L.line(lerp(a, c, s), lerp(a2, c2, s), line, 1, 0.2); }
    }
    if (kind === "thatch") {
      const n = Math.trunc((f1[0] - f0[0]) / 12);
      for (let j = 0; j < n; j++) { const s = (j + 0.5) / n, top = lerp(r0, r1, s), foot = lerp(f0, f1, s); L.line(lerp(top, foot, 0.15), [foot[0], foot[1] + 3 + 4 * noise(j * 7)], darken(col, 0.28), 1.2, 0.5); }
      for (let j = 0; j < n; j++) { const s = (j + 0.5) / n, e = lerp(f0, f1, s); L.rect(e[0] - 5, e[1], 10, 4 + 4 * noise(j * 11), darken(col, 0.12)); }
    }
    L.line(r0, r1, lighten(col, 0.28), 3);
    L.line(r0, r1, p.ink, 1);
  }

  /** A lit window with an arched top, `c` the middle of its foot (screen). */
  window(L: Layer, c: P, w: number, h: number, lit = true, arched = true): void {
    const p = pal(), pts: P[] = [[c[0] - w / 2, c[1]], [c[0] - w / 2, c[1] - h + (arched ? w / 2 : 0)]];
    if (arched) for (let k = 1; k < 6; k++) { const a = Math.PI + (Math.PI * k) / 6; pts.push([c[0] + (Math.cos(a) * w) / 2, c[1] - h + w / 2 + (Math.sin(a) * w) / 2]); }
    else { pts.push([c[0] - w / 2, c[1] - h]); pts.push([c[0] + w / 2, c[1] - h]); }
    pts.push([c[0] + w / 2, c[1] - h + (arched ? w / 2 : 0)]); pts.push([c[0] + w / 2, c[1]]);
    const frame = pts.map(([x, y]): P => [c[0] + (x - c[0]) * 1.28, c[1] + (y - c[1]) * 1.08]);
    L.pl(frame, p.keep_light, 1.5);
    L.pl(pts, lit ? darken(p.grace, 0.1) : p.void_color, 1);
    if (lit) L.rect(c[0] - w * 0.3, c[1] - h * 0.55, w * 0.6, h * 0.55 - 2, p.grace_pale, 0.45);
    L.line(c, [c[0], c[1] - h + 2], p.ink, 1.5);
    L.line([c[0] - w / 2, c[1] - h * 0.45], [c[0] + w / 2, c[1] - h * 0.45], p.ink, 1.5);
  }
  /** A door in a wall: `foot` the middle of its sill, a plank door, iron straps and a stone lintel. */
  door(L: Layer, foot: P, w: number, h: number, open = false): void {
    const p = pal(), r: R = { x: foot[0] - w / 2, y: foot[1] - h, w, h };
    L.pl(rectP(r.x - 5, r.y - 5, w + 10, h + 5), p.keep_light, 1.5);
    if (open) { L.pl(rectP(r.x, r.y, w, h), p.void_color, 1); L.rect(r.x + 4, r.y + h * 0.45, w - 8, h * 0.55, p.grace_dark, 0.35); return; }
    L.fillTex(rectP(r.x, r.y, w, h), "prop_wood_face", p.wood, 1);
    L.line([foot[0], r.y], foot, p.ink, 1.5);
    for (const y of [0.25, 0.7]) L.line([r.x, r.y + h * y], [r.x + w, r.y + h * y], p.iron, 3);
    L.circle(foot[0] - 5, foot[1] - h * 0.45, 1.8, p.grace); L.circle(foot[0] + 5, foot[1] - h * 0.45, 1.8, p.grace);
  }
  archPoly(foot: P, half: number, spring: number, n = 12): P[] {
    const pts: P[] = [[foot[0] - half, foot[1]]];
    for (let k = 0; k <= n; k++) { const a = Math.PI + (Math.PI * k) / n; pts.push([foot[0] + Math.cos(a) * half, foot[1] - spring + Math.sin(a) * half]); }
    pts.push([foot[0] + half, foot[1]]);
    return pts;
  }
  /** The gate's frame: the cut-stone arch model stretched to the door (two pillars and an arch, the opening empty). */
  gateFrame(L: Layer, foot: P, half: number, spring: number, t: number, color: number): void {
    L.prop("prop_gate_arch", foot, color, (half + t) / GATE_ARCH_HALF, 1, (spring + half + t) / GATE_ARCH_HEIGHT);
  }
  openLeaves(L: Layer, foot: P, half: number, spring: number, color: number): void {
    for (const side of [-1, 1]) {
      const h: P = [foot[0] + side * half, foot[1]];
      L.fillTex([h, [h[0] + side * 14, h[1] + 4], [h[0] + side * 14, h[1] - spring + 4], [h[0], h[1] - spring]], "prop_wood_face", color, 2);
    }
  }
  portcullis(L: Layer, r: R): void {
    const p = pal();
    if (L.tex("prop_portcullis").width <= 1) return;
    L.stone("prop_portcullis", r.x, r.y, r.w, r.h, p.iron);
  }

  // --- signs ---
  /** The sign: a wide board with a trim, an icon on the left and the name in big letters. */
  doorSign(L: Layer, c: P, look: { label: string; board: number; trim: number; icon: string }, lit: boolean, size: P = [176, 38], font = 24): void {
    const p = pal(), bx = c[0] - size[0] / 2, by = c[1] - size[1] / 2;
    L.fillTex(rectP(bx, by, size[0], size[1]), "prop_wood_top", look.board, 2);
    const trim = lit ? p.grace : look.trim;
    L.frame(bx + 3, by + 3, size[0] - 6, size[1] - 6, trim, 2);
    for (const [cx, cy] of [[bx, by], [bx + size[0], by], [bx + size[0], by + size[1]], [bx, by + size[1]]]) {
      const dx = c[0] - cx, dy = c[1] - cy, l = Math.hypot(dx, dy) || 1;
      L.circle(cx + (dx / l) * 5, cy + (dy / l) * 5, 2, trim);
    }
    this.doorIcon(L, [bx + 22, c[1]], look.icon, trim);
    L.text(look.label, [c[0] + 14, c[1] + font / 3], font, lit ? p.grace_pale : p.bone);
  }
  doorIcon(L: Layer, c: P, kind: string, color: number): void {
    const p = pal();
    switch (kind) {
      case "swords": for (const s of [-1, 1]) { L.line([c[0] - 9 * s, c[1] + 11], [c[0] + 10 * s, c[1] - 11], color, 3); L.line([c[0] - 6 * s - 4, c[1] + 5], [c[0] - 6 * s + 4, c[1] + 5], color, 2); } break;
      case "fists": for (const s of [-1, 1]) { const f: P = [c[0] + s * 8, c[1]]; L.circle(f[0], f[1], 7, color); L.rect(f[0] + (s < 0 ? -5 : -2), f[1] - 9, 7, 4, p.ink); } break;
      case "skull":
        L.circle(c[0], c[1] - 3, 10, color); L.rect(c[0] - 6, c[1] + 4, 12, 8, color);
        for (const s of [-1, 1]) L.circle(c[0] + s * 4, c[1] - 3, 2.6, p.ink);
        L.line([c[0] - 2, c[1] + 7], [c[0] - 2, c[1] + 12], p.ink, 1); L.line([c[0] + 2, c[1] + 7], [c[0] + 2, c[1] + 12], p.ink, 1); break;
      case "road":
        L.poly([[c[0] - 13, c[1] + 9], [c[0] - 5, c[1] - 8], [c[0] + 3, c[1] + 9]], color); L.poly([[c[0] - 2, c[1] + 9], [c[0] + 7, c[1] - 11], [c[0] + 14, c[1] + 9]], color);
        L.polyline([[c[0] - 2, c[1] + 12], [c[0] + 2, c[1] + 6], [c[0] - 1, c[1] + 1], [c[0] + 3, c[1] - 3]], p.ink, 2); break;
      case "globe":
        L.g.circle(c[0], c[1], 11).stroke({ color, width: 2.5 }); L.line([c[0] - 11, c[1]], [c[0] + 11, c[1]], color, 2);
        L.g.ellipse(c[0], c[1], 5, 11).stroke({ color, width: 2 }); break;
      default: break;
    }
  }
  /** A tall flat sign on a post (the pen's TRAINING). */
  postSign(L: Layer, foot: P, text: string): void {
    const p = pal();
    L.beam(foot, [foot[0], foot[1] - 58], p.wood_dark, 5, "prop_wood_face");
    L.fillTex(rectP(foot[0] - 38, foot[1] - 58, 76, 22), "prop_wood_top", p.wood_light, 2);
    L.text(text, [foot[0], foot[1] - 42], 13, p.ink);
  }

  // --- trees, lamps, wells ---
  facets(cx: number, cy: number, radius: number, seed: number, n = 7): P[] {
    const out: P[] = [];
    for (let k = 0; k < n; k++) { const a = (Math.PI * 2 * k) / n + 0.3, r = radius * (0.82 + 0.3 * noise(seed * 17 + k)); out.push([cx + Math.cos(a) * r, cy + Math.sin(a) * 0.82 * r]); }
    return out;
  }
  /** A broadleaf tree: a shadow, a forked trunk and a crown of faceted leaf clumps, lit from the left. */
  tree(L: Layer, p0: P, seed: number): void {
    const p = pal(), H = 128;
    L.cast(p0, 30, H);
    const lean = (noise(seed) - 0.5) * 12, fork: P = [p0[0] + lean, p0[1] - H * 0.45];
    L.poly([[p0[0] - 9, p0[1]], [p0[0] + 9, p0[1]], [fork[0] + 6, fork[1]], [fork[0] - 6, fork[1]]], p.wood_dark, 1, 2);
    L.beam(fork, [fork[0] - 22, fork[1] - 26], p.wood_dark, 6, "prop_wood_face");
    L.beam(fork, [fork[0] + 20, fork[1] - 30], p.wood_dark, 6, "prop_wood_face");
    const crown: P = [p0[0] + lean, p0[1] - H * 0.72];
    [[-30, 8, 30], [28, 6, 30], [0, -22, 36], [-6, 14, 30], [16, -6, 28]].forEach(([dx, dy, r], k) => {
      const c: P = [crown[0] + dx, crown[1] + dy], pts = this.facets(c[0], c[1], r, seed + k, 7);
      L.pl(pts, k < 2 ? p.leaf_dark : p.leaf, 1.5);
      L.poly([c, pts[4], pts[5], pts[6]], lighten(p.leaf, 0.12));
    });
  }
  shrub(L: Layer, p0: P, seed: number): void {
    const p = pal();
    L.cast(p0, 18, 16);
    for (let k = 0; k < 3; k++) { const c: P = [p0[0] + (k - 1) * 11, p0[1] - 8 - (k % 2) * 6], pts = this.facets(c[0], c[1], 13, seed + k, 7); L.pl(pts, k !== 1 ? p.leaf_dark : p.leaf, 1.5); L.poly([c, pts[4], pts[5], pts[6]], lighten(p.leaf, 0.1)); }
  }
  /** A pine: a shadow, a short trunk and three tiers of needles. */
  pine(L: Layer, p0: P, seed: number): void {
    const p = pal(), H = 150;
    L.cast(p0, 24, H);
    L.pl(rectP(p0[0] - 5, p0[1] - 24, 10, 24), p.wood_dark, 2);
    for (let tier = 0; tier < 3; tier++) {
      const base = p0[1] - 20 - tier * H * 0.24, half = 34 - tier * 8, tip: P = [p0[0] + (noise(seed + tier) - 0.5) * 4, base - H * 0.42];
      L.pl([[p0[0] - half, base], tip, [p0[0] + half, base]], p.needle, 1.5);
      L.poly([[p0[0] - half + 3, base - 1], tip, [p0[0] - 2, base - 1]], lighten(p.needle, 0.14));
    }
  }
  /** The well: a ring of stones, dark water, two posts and a little roof. */
  well(L: Layer, r: R): void {
    const p = pal(), c = at(r.x + r.w / 2, r.y + r.h / 2), rx = r.w / 2, ry = (r.h / 2) * 0.8, up = 26, roofH = 78;
    L.cast(c, rx, 40);
    L.prop("prop_well_ring", c, lighten(p.keep_stone, 0.1), rx / 55, 1, ry / 27.5);
    const water: P[] = [];
    for (let k = 0; k < 16; k++) { const a = (Math.PI * 2 * k) / 16; water.push([c[0] + Math.cos(a) * rx * 0.72, c[1] - up + Math.sin(a) * ry * 0.72]); }
    L.pl(water, p.water, 1);
    for (const side of [-1, 1]) { const foot: P = [c[0] + side * rx * 0.86, c[1] - up]; L.beam(foot, [foot[0], foot[1] - (roofH - up)], p.wood, 5, "prop_wood_face"); }
    const peak: P = [c[0], c[1] - roofH - 22], eave = c[1] - roofH;
    L.fillTex([[c[0] - rx - 10, eave + 6], peak, [c[0] + rx + 10, eave + 6]], "prop_wood_top", p.wood_dark, 2);
    L.beam([c[0] - rx * 0.86, eave + 16], [c[0] + rx * 0.86, eave + 16], p.wood_light, 4);
    // The rope and the bucket under the roof.
    L.line([c[0], eave + 16], [c[0], c[1] - up - 8], p.wood_light, 1.5);
    L.pl(rectP(c[0] - 5, c[1] - up - 8, 10, 8), p.wood, 1.5);
  }
  /** A wooden rail (a fence piece) from one post to the next. */
  fence(L: Layer, from: P, to: P): void {
    const p = pal(), a = at(from[0], from[1]), b = at(to[0], to[1]);
    for (const h of [16, 32]) L.beam([a[0], a[1] - h], [b[0], b[1] - h], p.wood, 5);
    const far = from[1] <= to[1] ? from : to, near = far === from ? to : from;
    for (const q of [far, near]) L.block({ x: q[0] - 5, y: q[1] - 5, w: 10, h: 10 }, 40, p.wood_light, p.wood_dark, 0, true);
  }
  /** A brazier on a post: an iron basket, a glow and a flame (the watch fires of the gates and the hall). */
  brazier(L: Layer, foot: P): void {
    const p = pal();
    L.cast(foot, 14, 40);
    L.pl(rectP(foot[0] - 2, foot[1] - 30, 4, 30), p.iron, 1);
    L.pl([[foot[0] - 10, foot[1] - 34], [foot[0] + 10, foot[1] - 34], [foot[0] + 6, foot[1] - 24], [foot[0] - 6, foot[1] - 24]], p.iron, 1.5);
    const fg = new Graphics();
    L.add(fg);
    this.flames.push({ g: fg, p: [foot[0], foot[1] - 34], seed: foot[0], color: p.grace, size: 1.2 });
    this.drawFlame(this.flames[this.flames.length - 1], 0);
  }
}
export { mix };
