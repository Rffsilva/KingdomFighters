// The drawing kit of the courtyard painter in the web client: what CourtyardPainter's helpers (_poly, _block, _beam, TerrainArt, Depth) do in
// Godot, on PixiJS Graphics. Everything is drawn once into retained containers (nothing is redrawn per frame), in screen space of the world
// root (x, y * Y_SCALE). Colors come from ArtStyle (art/style/kingdom.tres). View-side only: nothing here touches the sim.
import { Container, Graphics, Rectangle, Sprite, Text, Texture, TilingSprite } from "pixi.js";
import { tileTexture } from "./assets";
import { kingdomStyle } from "./view_data";
import type { AssetStore } from "./assets";
import { ART_SCALE, Y_SCALE } from "./style";

export type P = [number, number];
export interface R { x: number; y: number; w: number; h: number }

/** ArtStyle colors the courtyard uses, as 0xRRGGBB. */
export interface Pal {
  ink: number; void_color: number; stone: number; stone_light: number; stone_dark: number; grace: number; grace_dark: number; grace_pale: number; bone: number;
  keep_light: number; keep_stone: number; keep_dark: number; wood_light: number; wood: number; wood_dark: number; iron: number; dirt: number; dirt_dark: number;
  moss: number; water: number; water_light: number; grass: number; leaf: number; leaf_dark: number; needle: number; hay: number; banner: number;
  roof_tile: number; roof_slate: number; roof_thatch: number; health: number; mana: number; fletching: number;
}
let palCache: Pal | null = null;
const FALLBACK = { ink: 0x1a1418, stone: 0x29232e, stone_light: 0x302935, grass: 0x36402a, dirt: 0x4b3c2d, water: 0x1d3247 };
export function pal(): Pal {
  if (palCache) return palCache;
  const s = kingdomStyle() ?? {};
  const out: any = {};
  for (const k of ["ink", "void_color", "stone", "stone_light", "stone_dark", "grace", "grace_dark", "grace_pale", "bone", "keep_light", "keep_stone", "keep_dark", "wood_light", "wood", "wood_dark", "iron", "dirt", "dirt_dark", "moss", "water", "water_light", "grass", "leaf", "leaf_dark", "needle", "hay", "banner", "roof_tile", "roof_slate", "roof_thatch", "health", "mana", "fletching"]) {
    const hex = s[k]?.["$color"] as string | undefined;
    out[k] = hex ? parseInt(hex.slice(1, 7), 16) : (FALLBACK as any)[k] ?? 0x808080;
  }
  return (palCache = out as Pal);
}
export const SHADE_SIDE = 0.28, LIT_SIDE = 0.12, SHADOW_DIR: P = [0.7, 0.2], SHADOW_ALPHA = 0.6;

const ch = (c: number): [number, number, number] => [(c >> 16) & 255, (c >> 8) & 255, c & 255];
const pack = (r: number, g: number, b: number): number => (Math.max(0, Math.min(255, Math.round(r))) << 16) | (Math.max(0, Math.min(255, Math.round(g))) << 8) | Math.max(0, Math.min(255, Math.round(b)));
/** Godot's Color.lightened / darkened / lerp on 0xRRGGBB. */
export const lighten = (c: number, a: number): number => { const [r, g, b] = ch(c); return pack(r + (255 - r) * a, g + (255 - g) * a, b + (255 - b) * a); };
export const darken = (c: number, a: number): number => { const [r, g, b] = ch(c); return pack(r * (1 - a), g * (1 - a), b * (1 - a)); };
export const mix = (a: number, b: number, t: number): number => { const [r, g, bl] = ch(a), [r2, g2, b2] = ch(b); return pack(r + (r2 - r) * t, g + (g2 - g) * t, bl + (b2 - bl) * t); };
/** TerrainArt.tint: a color the texture is multiplied by (the texture is drawn at 0.75 brightness). */
export const tintOf = (c: number): number => { const [r, g, b] = ch(c); return pack(Math.min(255, r / 0.75), Math.min(255, g / 0.75), Math.min(255, b / 0.75)); };

/** The painter's noise: the same every time. */
export const noise = (k: number): number => { const v = Math.sin(k * 12.9898 + 78.233) * 43758.5453; return v - Math.floor(v); };
export const wobble = (radius: number, a: number, seed: number): number => radius * (1 + 0.07 * Math.sin(3 * a + seed) + 0.05 * Math.sin(7 * a + seed * 2));
export const at = (x: number, y: number): P => [x, y * Y_SCALE];
export const rectPts = (r: R): P[] => [[r.x, r.y], [r.x + r.w, r.y], [r.x + r.w, r.y + r.h], [r.x, r.y + r.h]];
export const toRect = (r: any): R => ({ x: r.position.x, y: r.position.y, w: r.size.x, h: r.size.y });
export const hashI = (x: number, y: number): number => Math.abs((Math.imul(x | 0, 73856093) ^ Math.imul(y | 0, 19349663)) | 0);

/** Prop textures' anchors (TerrainArt.PROP_ANCHORS), px of the 1x picture. */
export const PROP_ANCHOR: Record<string, P> = { prop_scuff_0: [10, 11], prop_scuff_1: [12, 11], prop_moss: [18, 12], prop_weeds: [12, 16], prop_flowers: [13, 18], prop_well_ring: [57, 58], prop_torch: [8, 12], prop_weapon_rack: [32, 70], prop_armor_stand: [19, 70], prop_gate_arch: [84, 108], prop_vault_door: [26, 26], prop_candle: [6, 16], prop_mushrooms: [14, 22], prop_boulder_0: [16, 20], prop_boulder_1: [16, 20], prop_lantern: [9, 20], prop_crossed_swords: [16, 16], prop_vines_0: [0, 3], prop_vines_1: [0, 3], prop_boulder_x: [0, 0] };

/** A layer of the scene: Graphics and Sprites in painting order (a sprite starts a fresh Graphics after it, so order holds). */
export class Layer {
  root = new Container();
  g = new Graphics();
  constructor(private assets: AssetStore) { this.root.addChild(this.g); }
  tex(name: string): Texture { return this.assets.tex(`terrain/${name}`); }
  add(s: Container): void { this.root.addChild(s); this.g = new Graphics(); this.root.addChild(this.g); }

  // --- flat shapes ---
  poly(pts: P[], fill: number, alpha = 1, outline = 0, ink = pal().ink, oAlpha = 1): void {
    if (pts.length < 3) return;
    this.g.poly(pts.flat()).fill({ color: fill, alpha });
    if (outline > 0) this.g.poly(pts.flat()).stroke({ color: ink, width: outline, alpha: oAlpha });
  }
  /** A flat polygon with a 2 px ink outline (CourtyardPainter._poly). */
  pl(pts: P[], fill: number, outline = 2): void { this.poly(pts, fill, 1, outline); }
  rect(x: number, y: number, w: number, h: number, fill: number, alpha = 1): void { this.g.rect(x, y, w, h).fill({ color: fill, alpha }); }
  /** rect outline only */
  frame(x: number, y: number, w: number, h: number, color: number, width = 2, alpha = 1): void { this.g.rect(x, y, w, h).stroke({ color, width, alpha }); }
  line(a: P, b: P, color: number, width = 2, alpha = 1): void { this.g.moveTo(a[0], a[1]).lineTo(b[0], b[1]).stroke({ color, width, alpha, cap: "round" }); }
  polyline(pts: P[], color: number, width = 2, alpha = 1, closed = false): void {
    if (pts.length < 2) return;
    this.g.poly(pts.flat(), closed).stroke({ color, width, alpha, join: "round", cap: "round" });
  }
  ellipse(cx: number, cy: number, rx: number, ry: number, fill: number, alpha = 1): void { this.g.ellipse(cx, cy, rx, ry).fill({ color: fill, alpha }); }
  circle(cx: number, cy: number, r: number, fill: number, alpha = 1): void { this.g.circle(cx, cy, r).fill({ color: fill, alpha }); }
  /** A vertical gradient quad: from `a` (alpha 0 to the color) like Depth._quad shading, done in bands. */
  fade(p0: P, p1: P, p2: P, p3: P, color: number, from: number, to: number, bands = 4): void {
    for (let k = 0; k < bands; k++) {
      const t0 = k / bands, t1 = (k + 1) / bands, lerp = (a: P, b: P, t: number): P => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
      const a0 = lerp(p0, p3, t0), b0 = lerp(p1, p2, t0), a1 = lerp(p0, p3, t1), b1 = lerp(p1, p2, t1);
      this.poly([a0, b0, b1, a1], color, from + (to - from) * (k + 0.5) / bands);
    }
  }

  // --- textured shapes ---
  /** A tile texture over a screen rect: the whole picture (or its left/top `part`), tinted. */
  stone(name: string, x: number, y: number, w: number, h: number, color: number, partX = 1, partY = 1): void {
    const t = this.tex(name);
    if (t === Texture.EMPTY) { this.rect(x, y, w, h, color); return; }
    const sub = partX < 0.999 || partY < 0.999 ? cut(t, partX, partY) : t;
    const s = new Sprite(sub);
    s.position.set(x, y); s.width = w; s.height = h; s.tint = tintOf(color);
    this.add(s);
  }
  /** A rectangle of the earth texture tiled in 64x51 cells (TerrainArt.draw_earth). */
  earth(x: number, y: number, w: number, h: number, color: number, cell: P = [64, 51]): void {
    const t = this.tex("earth_0");
    if (t === Texture.EMPTY) { this.rect(x, y, w, h, color); return; }
    const ts = new TilingSprite({ texture: tileTexture(t), width: w, height: h });
    ts.tileScale.set(cell[0] / t.width, cell[1] / t.height);
    ts.position.set(x, y); ts.tint = tintOf(color);
    this.add(ts);
  }
  /** A polygon filled with a texture (stretched over its bounding box) in `color`, then outlined: TerrainArt.fill. */
  fillTex(pts: P[], name: string, color: number, outline = 0): void {
    const t = this.tex(name);
    if (t === Texture.EMPTY) { this.poly(pts, color, 1, outline); return; }
    this.g.poly(pts.flat()).fill({ texture: tileTexture(t), color: tintOf(color), textureSpace: "local" });
    if (outline > 0) this.g.poly(pts.flat()).stroke({ color: pal().ink, width: outline });
  }
  /** A prop picture with its anchor at `p`, `scale` times its size (`sy` stretches it), tinted unless `tinted` is false (its own colors). */
  prop(name: string, p: P, color: number, scale = 1, alpha = 1, sy = scale, tinted = true): void {
    const t = this.tex(name);
    if (t === Texture.EMPTY) return;
    const an = PROP_ANCHOR[name] ?? [t.width / 6, t.height / 6];
    const s = new Sprite(t);
    s.scale.set(scale / 3, sy / 3);
    s.position.set(p[0] - an[0] * scale, p[1] - an[1] * sy); s.tint = tinted ? tintOf(color) : 0xffffff; s.alpha = alpha;
    this.add(s);
  }
  /** Letters (the title font) centered on `p`; `p` is the text's baseline middle. */
  text(str: string, p: P, size: number, color: number, alpha = 1): void {
    const t = new Text({ text: str, style: { fontFamily: "Cinzel, Georgia, serif", fontSize: size, fill: color, fontWeight: "600", letterSpacing: 1 } });
    t.anchor.set(0.5, 0.75); t.position.set(p[0], p[1]); t.alpha = alpha;
    this.add(t);
  }
  /** A castle art sprite (art/castle/<name>) with its foot at `foot`, `scale` times its size. */
  castle(name: string, foot: P, anchor: P, scale = 1): void {
    const t = this.assets.tex(`castle/${name}`);
    if (t === Texture.EMPTY) return;
    const s = new Sprite(t); s.scale.set(scale / 3, scale / 3); s.position.set(foot[0] - anchor[0] * scale, foot[1] - anchor[1] * scale); this.add(s);
  }
  /** The account's chest (TerrainArt.draw_chest): the low-poly chest, 64 px wide, centered on `c`. */
  chest(c: P, open = false): void {
    const t = this.tex(open ? "chest_open" : "chest_closed");
    if (t === Texture.EMPTY) return;
    const s = new Sprite(t); s.width = 64; s.height = 64; s.position.set(c[0] - 32, c[1] - 44); this.add(s);
  }
  /** A wooden beam between two screen points, `thick` wide (CourtyardPainter._beam). */
  beam(a: P, b: P, color: number, thick = 5, key = "prop_wood_top"): void {
    const dx = b[0] - a[0], dy = b[1] - a[1], len = Math.hypot(dx, dy) || 1, nx = (-dy / len) * thick / 2, ny = (dx / len) * thick / 2;
    this.fillTex([[a[0] + nx, a[1] + ny], [b[0] + nx, b[1] + ny], [b[0] - nx, b[1] - ny], [a[0] - nx, a[1] - ny]], key, color, 1.5);
  }

  // --- walls and blocks ---
  /** Cut stone over a screen rect: courses from the wall_face texture, outlined (TerrainArt.draw_face + the rect outline). */
  faceStone(r: R, color: number, variant: number, scale = 1, outline = 2): void {
    const t = this.tex(`wall_face_${Math.abs(variant) % 2}`);
    if (t === Texture.EMPTY || r.w < 1 || r.h < 1) { this.rect(r.x, r.y, r.w, r.h, color); }
    else {
      // The course texture tiled from the bottom left, 64x22 per tile times `scale`.
      const ts = new TilingSprite({ texture: tileTexture(t), width: r.w, height: r.h });
      ts.tileScale.set(64 * scale / t.width, 22 * scale / t.height);
      ts.tilePosition.set(0, r.h - Math.ceil(r.h / (22 * scale)) * 22 * scale);
      ts.position.set(r.x, r.y); ts.tint = tintOf(color);
      this.add(ts);
    }
    if (outline > 0) this.frame(r.x, r.y, r.w, r.h, pal().ink, outline);
  }
  /** Wooden planks over a screen rect. */
  woodFace(r: R, color: number, scale = 1): void {
    const t = this.tex("prop_wood_face");
    if (t === Texture.EMPTY) { this.rect(r.x, r.y, r.w, r.h, color); return; }
    const ts = new TilingSprite({ texture: tileTexture(t), width: r.w, height: r.h });
    ts.tileScale.set(64 * scale / t.width, 32 * scale / t.height);
    ts.position.set(r.x, r.y); ts.tint = tintOf(color);
    this.add(ts);
  }
  woodTop(r: R, color: number): void {
    const t = this.tex("prop_wood_top");
    if (t === Texture.EMPTY) { this.rect(r.x, r.y, r.w, r.h, color); return; }
    const ts = new TilingSprite({ texture: tileTexture(t), width: r.w, height: r.h });
    ts.tileScale.set(64 / t.width, 32 / t.height);
    ts.position.set(r.x, r.y); ts.tint = tintOf(color);
    this.add(ts);
  }
  capStone(r: R, color: number, seed: number): void {
    const t = this.tex(`cap_${Math.abs(seed) % 2}`);
    if (t === Texture.EMPTY || r.w < 1 || r.h < 1) { this.rect(r.x, r.y, r.w, r.h, color); return; }
    const ts = new TilingSprite({ texture: tileTexture(t), width: r.w, height: r.h });
    ts.tileScale.set(64 / t.width, 51 / t.height);
    ts.position.set(r.x, r.y); ts.tint = tintOf(color);
    this.add(ts);
  }
  /** The front face of a box seen from the camera, lit on the left and shaded to the right, darker at the foot (Depth.shade_face). */
  shadeFace(r: R): void {
    if (r.w <= 2 || r.h <= 2) return;
    const p = pal(), bands = 5;
    for (let k = 0; k < bands; k++) { const x = r.x + r.w * (0.55 + 0.45 * k / bands); this.rect(x, r.y, r.x + r.w - x, r.h, p.ink, SHADE_SIDE / bands); }
    this.rect(r.x, r.y, Math.min(4, r.w * 0.12), r.h, p.bone, LIT_SIDE);
    const ao = Math.min(r.h * 0.5, 26);
    for (let k = 0; k < 4; k++) { const h = ao * (k + 1) / 4; this.rect(r.x, r.y + r.h - h, r.w, h, p.ink, 0.32 / 4 * 0.8); }
  }
  /** A box standing on `ground` (courtyard px), `height` screen px tall: contact shadow, its face and its top (CourtyardPainter._block). */
  block(ground: R, height: number, top: number, front: number, stone = 0, wood = false, shadow = true): void {
    const p = pal(), a = at(ground.x, ground.y), c = at(ground.x + ground.w, ground.y + ground.h);
    const w = c[0] - a[0], depth = c[1] - a[1];
    if (shadow) {
      const reach = Math.min(height, 90);
      for (let k = 0; k < 3; k++) {
        const rr = reach * (1 + 0.18 * k), dx = SHADOW_DIR[0] * rr, dy = SHADOW_DIR[1] * rr;
        this.poly(hull([[a[0], a[1]], [c[0], a[1]], [c[0], c[1]], [a[0], c[1]], [a[0] + dx, a[1] + dy], [c[0] + dx, a[1] + dy], [c[0] + dx, c[1] + dy], [a[0] + dx, c[1] + dy]]), p.ink, 0.34 / 3);
      }
      for (let k = 0; k < 4; k++) this.rect(a[0], c[1], w, 7 * (k + 1) / 4, p.ink, 0.32 / 4);
    }
    const face: R = { x: a[0], y: c[1] - height, w, h: height }, cap: R = { x: a[0], y: a[1] - height, w, h: depth };
    if (stone > 0) { this.faceStone(face, front, Math.floor(ground.x / 64), stone, 0); this.shadeFace(face); this.capStone(cap, top, Math.floor(ground.y / 64)); this.frame(face.x, face.y, face.w, face.h, p.ink, 2); this.frame(cap.x, cap.y, cap.w, cap.h, p.ink, 2); return; }
    if (wood) { this.woodFace(face, front, w < 40 ? 0.5 : 1); this.shadeFace(face); this.woodTop(cap, top); this.frame(face.x, face.y, face.w, face.h, p.ink, 2); this.frame(cap.x, cap.y, cap.w, cap.h, p.ink, 2); return; }
    this.pl([[a[0], c[1]], [c[0], c[1]], [c[0], c[1] - height], [a[0], c[1] - height]], front, 2);
    this.shadeFace(face);
    this.pl([[a[0], a[1] - height], [c[0], a[1] - height], [c[0], c[1] - height], [a[0], c[1] - height]], top, 2);
  }
  /** A soft cast shadow on the ground around `feet` (Depth.cast), along the one light. */
  cast(feet: P, halfWidth: number, height: number, strength = 1): void {
    const p = pal();
    for (let k = 0; k < 4; k++) {
      const f = 1 + 0.14 * k, reach = height * 0.5 * f;
      this.ellipse(feet[0] + SHADOW_DIR[0] * reach * 0.6, feet[1] + SHADOW_DIR[1] * reach * 0.3, halfWidth * f * 0.9 + reach * 0.3, halfWidth * 0.3 * f + 2, p.ink, 0.5 * SHADOW_ALPHA * strength / 4 * (k === 0 ? 1.4 : 1));
    }
  }
  /** A change of ground height along a screen segment (Depth.ledge): riser seen on the camera's side, a lit lip and a soft shadow. */
  ledge(a: P, b: P, low: P, height: number, face: number, strength = 1): void {
    const p = pal();
    if (height <= 0 || (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 < 1) return;
    const seen = low[1] > 0.2 && Math.abs(b[0] - a[0]) > 1;
    const fa: P = seen ? [a[0], a[1] + height] : a, fb: P = seen ? [b[0], b[1] + height] : b;
    const ln = Math.hypot(SHADOW_DIR[0], SHADOW_DIR[1]), over = (low[0] * SHADOW_DIR[0] + low[1] * SHADOW_DIR[1]) / ln;
    if (over > 0.1) { const rx = SHADOW_DIR[0] * height * 2.2 * over, ry = SHADOW_DIR[1] * height * 2.2 * over; this.fade(fa, fb, [fb[0] + rx, fb[1] + ry], [fa[0] + rx, fa[1] + ry], p.ink, SHADOW_ALPHA * 0.8 * strength, 0, 3); }
    if (seen) {
      this.fade(fa, fb, [fb[0], fb[1] + height * 0.8], [fa[0], fa[1] + height * 0.8], p.ink, 0.32 * strength, 0, 3);
      this.fade(a, b, fb, fa, lighten(face, 0.06), 1, 1, 1);
      this.fade(a, b, fb, fa, p.ink, 0, 0.5, 3);
      this.line(fa, fb, p.ink, 1.5, 0.55 * strength);
      this.line(a, b, p.bone, 1.5, 0.42 * strength);
      return;
    }
    const fx = low[0] * height * 1.1, fy = low[1] * height * 1.1;
    this.fade(a, b, [b[0] + fx, b[1] + fy], [a[0] + fx, a[1] + fy], p.ink, 0.42 * strength, 0, 3);
    this.line(a, b, p.bone, 1.5, 0.42 * (0.3 + 0.7 * Math.max(-over, 0)) * strength);
  }
}

const cutCache = new Map<string, Texture>();
function cut(t: Texture, px: number, py: number): Texture {
  const key = `${t.uid}:${px.toFixed(2)}:${py.toFixed(2)}`;
  let c = cutCache.get(key);
  if (!c) { c = new Texture({ source: t.source, frame: new Rectangle(t.frame.x, t.frame.y, Math.max(1, t.frame.width * px), Math.max(1, t.frame.height * py)) }); cutCache.set(key, c); }
  return c;
}

/** Convex hull of screen points (Geometry2D.convex_hull). */
export function hull(pts: P[]): P[] {
  const s = [...pts].sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const cross = (o: P, a: P, b: P) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
  const lo: P[] = [], up: P[] = [];
  for (const p of s) { while (lo.length >= 2 && cross(lo[lo.length - 2], lo[lo.length - 1], p) <= 0) lo.pop(); lo.push(p); }
  for (const p of [...s].reverse()) { while (up.length >= 2 && cross(up[up.length - 2], up[up.length - 1], p) <= 0) up.pop(); up.push(p); }
  lo.pop(); up.pop();
  return lo.concat(up);
}

/** A wobbly closed outline round `center` (courtyard px), on screen (CourtyardPainter._blob). */
export function blob(cx: number, cy: number, radius: number, seed: number, points = 14): P[] {
  const out: P[] = [];
  for (let k = 0; k < points; k++) { const a = (Math.PI * 2 * k) / points, r = radius * (0.78 + 0.3 * noise(seed * 31 + k)); out.push(at(cx + Math.cos(a) * r, cy + Math.sin(a) * r)); }
  return out;
}
/** A line of points smoothed into a curve through them (Catmull-Rom). */
export function smooth(pts: P[], steps = 10): P[] {
  const out: P[] = [];
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[Math.max(i - 1, 0)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(i + 2, pts.length - 1)];
    for (let s = 0; s < steps; s++) {
      const t = s / steps, t2 = t * t, t3 = t2 * t;
      out.push([0, 1].map((d) => 0.5 * (2 * p1[d] + (-p0[d] + p2[d]) * t + (2 * p0[d] - 5 * p1[d] + 4 * p2[d] - p3[d]) * t2 + (-p0[d] + 3 * p1[d] - 3 * p2[d] + p3[d]) * t3)) as P);
    }
  }
  out.push(pts[pts.length - 1]);
  return out;
}
/** The outline moved outward by `d` (mitered), for a clockwise outline in y-down coordinates (CourtyardOutside.offset). */
export function offsetOutline(o: P[], d: number): P[] {
  const n = o.length, out: P[] = [];
  for (let i = 0; i < n; i++) {
    const prev = o[(i + n - 1) % n], v = o[i], next = o[(i + 1) % n];
    const norm = (a: P, b: P): P => { const l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[1] - a[1]) / l, -(b[0] - a[0]) / l]; };
    const n1 = norm(prev, v), n2 = norm(v, next), k = d / (1 + n1[0] * n2[0] + n1[1] * n2[1]);
    out.push([v[0] + (n1[0] + n2[0]) * k, v[1] + (n1[1] + n2[1]) * k]);
  }
  return out;
}
export function inPoly(p: P, poly: P[]): boolean {
  let c = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) if ((poly[i][1] > p[1]) !== (poly[j][1] > p[1]) && p[0] < ((poly[j][0] - poly[i][0]) * (p[1] - poly[i][1])) / (poly[j][1] - poly[i][1]) + poly[i][0]) c = !c;
  return c;
}
export const dist = (a: P, b: P): number => Math.hypot(a[0] - b[0], a[1] - b[1]);
export function segDist(p: P, a: P, b: P): number {
  const dx = b[0] - a[0], dy = b[1] - a[1], l2 = dx * dx + dy * dy;
  const t = l2 === 0 ? 0 : Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l2));
  return Math.hypot(p[0] - (a[0] + dx * t), p[1] - (a[1] + dy * t));
}
export { ART_SCALE };
