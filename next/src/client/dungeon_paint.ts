// Draws a DungeonDress (client/dungeon_dress.ts) with Pixi: the floor's shade bands, wall shadows, steps, rugs and decals (one static
// container in the floor layer), the walls as depth-sorted boxes with a lit cap, a face of courses, plinth, ink outline, torches and
// wall art (see-through when a fighter stands behind), iron-bar fences, the giant exit gate with its rising portcullis, the players'
// spots, the stair circle, the spikes and the lights. A port of DungeonPainter._draw_wall / _draw_plinth / _draw_bars / _draw_gate /
// _draw_spikes / _draw_stairs, Depth.steps and DungeonDressing's draw functions. View-side only.
import { Container, Graphics, Sprite, Texture, TilingSprite } from "pixi.js";
import type { AssetStore } from "./assets";
import { PROP_ANCHOR } from "../modes/prop_anchors";
import { ART_SCALE, STYLE, Y_SCALE } from "./style";
import {
  lerpC, lighten, darken, tintOf, type DressProp, type DungeonDress, type Gust, WALL_HEIGHT, addGust, flameFlicker, gateRise, gustAt, sceneFlicker,
} from "./dungeon_dress";

const FACE_FOOT_DARK = 0.55, CAP_RIM_LIGHT = 0.35, CAP_RIM_ALPHA = 0.5, CAP_DARK = 0.62, WALL_SEE_THROUGH = 0.4;
const PLINTH_HEIGHT = 9, PLINTH_TOP = 3, PLINTH_LIGHT = 0.16, PLINTH_DARK = 0.2;
const WALL_CAST_ALPHA = 0.6, WALL_CAST_LAYERS = 3;
const SHADE_BANDS: Record<string, [number, number]> = { n: [0.8, 0.75], w: [0.55, 0.6], e: [0.3, 0.35], s: [0.25, 0.3] };
const BARS_GAP = 18, BARS_WIDTH = 2.5, BARS_TIP = 6, BARS_IRON_DARK = 0.55, BARS_LIT_ALPHA = 0.55;
const GATE_HEIGHT = 180, SPIKE_HEIGHT = 22;
const MIST_DRIFT = 0.006;
const STEP_HEIGHT = 12, STEP_FACE_DARK = 0.22;
const GUST_DIP = 0.7, GUST_LIGHT_DIP = 0.45, GUST_LEAN = 7;
/** How far a scene source reaches past its drawn glow (SceneLight.SOURCE_REACH) and how much it flickers. */
export const SOURCE_REACH = 2.1, SOURCE_FLICKER = 0.07;

export { lerpC, lighten, darken, tintOf };

function gradientTexture(w: number, h: number, dir: "down" | "up" | "right" | "left"): Texture {
  const c = document.createElement("canvas");
  c.width = w; c.height = h;
  const g = c.getContext("2d")!;
  const x1 = dir === "right" ? w : dir === "left" ? 0 : 0, y1 = dir === "down" ? h : dir === "up" ? 0 : 0;
  const x0 = dir === "left" ? w : 0, y0 = dir === "up" ? h : 0;
  const grad = g.createLinearGradient(x0, y0, x1, y1);
  grad.addColorStop(0, "rgba(255,255,255,0)");
  grad.addColorStop(1, "rgba(255,255,255,1)");
  g.fillStyle = grad;
  g.fillRect(0, 0, w, h);
  return Texture.from(c);
}

/** What changes every frame, read from the run (the mode fills it). */
export interface DungeonDyn {
  tick: number;
  /** Per spike (the dress's order): 0 down, 1 about to rise, 2 up. */
  spikes: number[];
  /** The way out is open (the floor is cleared). */
  ready: boolean;
  /** Per chest slot: already opened. */
  opened: boolean[];
}

interface WallBox { box: Container; x: number; y: number; w: number; h: number; foot: number; torches: { g: Graphics; foot: [number, number]; h: number; prop: DressProp; px: number; py: number }[] }
interface Anim { x: number; y: number; tick: (t: number) => void }

export class DungeonPaint {
  /** Static floor dressing; goes into the world's floor layer. */
  readonly deco = new Container();
  private walls: WallBox[] = [];
  private things: Container | null = null;
  private waiting: [Sprite | TilingSprite, string][] = [];
  private anims: Anim[] = [];
  private gateBox: Container | null = null;
  private doorway = new Graphics();
  private gateGlow = new Graphics();
  private portcullis: Sprite | null = null;
  private portMask = new Graphics();
  private spotG = new Graphics();
  private spikeSprites: { s: Sprite[]; plate: Graphics; x: number; y: number }[] = [];
  private gusts: Gust[] = [];
  private openSince = -1;
  private gradDown = gradientTexture(2, 32, "down");
  private gradUp = gradientTexture(2, 32, "up");
  private gradRight = gradientTexture(32, 2, "right");
  private gradLeft = gradientTexture(32, 2, "left");
  private seenTick = 0;

  /** `cells` is the tile map's floor ("1" floor, "0" rock), row by row. */
  constructor(private dress: DungeonDress, cells: string, private assets: AssetStore) {
    this.floorTiles = Uint8Array.from(cells, (c) => (c === "1" ? 1 : 0));
    this.buildFloorDeco();
    this.buildWalls();
    this.buildGate();
    this.buildSpikes();
  }

  // ---- textures
  private tex(name: string): Texture { return this.assets.tex(name); }
  private sprite(name: string, x: number, y: number, tint: number, alpha = 1, sx = 1, sy = 1, parent: Container = this.deco): Sprite {
    const a = PROP_ANCHOR[name] ?? [0.5, 0.5];
    const s = new Sprite({ texture: this.tex(name), anchor: { x: a[0], y: a[1] } });
    s.position.set(x, y); s.tint = tint; s.alpha = alpha; s.scale.set(ART_SCALE * sx, ART_SCALE * sy);
    if (s.texture === Texture.EMPTY) this.waiting.push([s, name]);
    parent.addChild(s);
    return s;
  }
  private tiling(name: string, x: number, y: number, w: number, h: number, tint: number, parent: Container, tileY: number): TilingSprite {
    const t = new TilingSprite({ texture: this.tex(name), width: w, height: h });
    t.position.set(x, y); t.tint = tint; t.tileScale.set(ART_SCALE, ART_SCALE); t.tilePosition.set(0, tileY);
    if (t.texture === Texture.EMPTY) this.waiting.push([t, name]);
    parent.addChild(t);
    return t;
  }
  /** Late-loading pictures get their texture. */
  refresh(): void {
    if (!this.waiting.length) return;
    this.waiting = this.waiting.filter(([s, name]) => { const t = this.tex(name); if (t === Texture.EMPTY) return true; s.texture = t; return false; });
  }

  // ---- the floor: shade bands, wall casts, steps, rugs, decals, stairs
  private buildFloorDeco(): void {
    const d = this.dress, T = d.tile, th = T * Y_SCALE;
    const isFloor = (x: number, y: number) => x >= 0 && y >= 0 && x < d.cols && y < d.rows && this.floorAt(x, y);
    // The shadow the walls throw on the floor tiles next to them: a band along the tile's side, dark at the wall, fading out.
    const sides: [string, number, number][] = [["n", 0, -1], ["s", 0, 1], ["w", -1, 0], ["e", 1, 0]];
    const band = new Container();
    for (let y = 0; y < d.rows; y++) for (let x = 0; x < d.cols; x++) {
      if (!isFloor(x, y)) continue;
      const left = d.ox + x * T, top = (d.oy + y * T) * Y_SCALE;
      for (const [k, dx, dy] of sides) {
        if (isFloor(x + dx, y + dy)) continue;
        const [share, alpha] = SHADE_BANDS[k];
        const s = new Sprite({ texture: k === "n" ? this.gradUp : k === "s" ? this.gradDown : k === "w" ? this.gradLeft : this.gradRight });
        s.tint = STYLE.ink;
        s.alpha = alpha;
        if (k === "n") { s.position.set(left, top); s.width = T; s.height = th * share; }
        else if (k === "s") { s.position.set(left, top + th * (1 - share)); s.width = T; s.height = th * share; }
        else if (k === "w") { s.position.set(left, top); s.width = T * share; s.height = th; }
        else { s.position.set(left + T * (1 - share), top); s.width = T * share; s.height = th; }
        band.addChild(s);
      }
    }
    this.deco.addChild(band);
    // The walls' cast shadows along the one light (Depth.swept): soft, in a few layers.
    const reach: [number, number] = [STYLE.shadowDir[0] * WALL_HEIGHT, STYLE.shadowDir[1] * WALL_HEIGHT];
    const casts = new Graphics();
    for (const w of d.walls) {
      const corners: [number, number][] = [[w.x, w.y], [w.x + w.w, w.y], [w.x + w.w, w.y + w.h], [w.x, w.y + w.h]];
      for (let k = 0; k < WALL_CAST_LAYERS; k++) {
        const f = 0.7 + 0.3 * k / Math.max(WALL_CAST_LAYERS - 1, 1);
        const pts = hull(corners.flatMap(([x, y]) => [[x, y], [x + reach[0] * f, y + reach[1] * f]] as [number, number][]));
        casts.poly(pts.flat()).fill({ color: STYLE.ink, alpha: WALL_CAST_ALPHA / WALL_CAST_LAYERS });
      }
    }
    this.deco.addChild(casts);
    this.buildSteps();
    // Rugs (draw_rugs): a field, an inset border, a diamond, fringe along the short sides.
    for (const r of d.rugs) {
      const g = new Graphics(), p = r.prop;
      g.rect(r.x, r.y, r.w, r.h).fill({ color: p.color, alpha: p.colorA });
      const inset = 10, insetY = 10 * Y_SCALE;
      g.rect(r.x + inset, r.y + insetY, r.w - 2 * inset, r.h - 2 * insetY).stroke({ color: p.color2, width: 2 });
      const mx = r.x + r.w / 2, my = r.y + r.h / 2, rx = Math.min(r.w * 0.16, 36), ry = rx * Y_SCALE * 1.4;
      g.poly([mx - rx, my, mx, my - ry, mx + rx, my, mx, my + ry]).fill({ color: p.color2, alpha: 0.55 });
      for (let k = 1; k < Math.floor(r.h / 9); k++) {
        const y = r.y + 9 * k;
        g.moveTo(r.x - 4, y).lineTo(r.x, y).moveTo(r.x + r.w, y).lineTo(r.x + r.w + 4, y).stroke({ color: p.color2, width: 1.5 });
      }
      g.rect(r.x, r.y, r.w, r.h).stroke({ color: STYLE.ink, width: 1.5, alpha: 0.6 });
      this.deco.addChild(g);
    }
    for (const f of d.floor) this.floorPiece(f.prop, f.x, f.y, f.size, f.h);
    // The way back up, in the start room: two rings.
    const st = new Graphics();
    st.ellipse(d.stairs.x, d.stairs.y, 56, 56 * Y_SCALE).stroke({ color: STYLE.grace, width: 3, alpha: 0.35 });
    st.ellipse(d.stairs.x, d.stairs.y, 44, 44 * Y_SCALE).stroke({ color: STYLE.grace, width: 1.5, alpha: 0.2 });
    this.deco.addChild(st);
  }

  private floorTiles: Uint8Array;
  private floorAt(x: number, y: number): boolean { return this.floorTiles ? this.floorTiles[y * this.dress.cols + x] === 1 : false; }

  /** Depth.steps: where two neighbor tiles lie at different levels, a riser (masonry) or a lit lip. */
  private buildSteps(): void {
    const d = this.dress, T = d.tile, th = T * Y_SCALE;
    const lvl = (x: number, y: number) => (x < 0 || y < 0 || x >= d.cols || y >= d.rows || !this.floorAt(x, y) ? null : d.levels[y * d.cols + x]);
    const g = new Graphics();
    for (let y = 0; y < d.rows; y++) for (let x = 0; x < d.cols; x++) {
      const here = lvl(x, y);
      if (here === null) continue;
      for (const [sx, sy] of [[0, -1], [-1, 0]]) {
        const there = lvl(x + sx, y + sy);
        if (there === null || there === here) continue;
        const left = d.ox + x * T, top = (d.oy + y * T) * Y_SCALE;
        const a: [number, number] = [left, top];
        const b: [number, number] = sy !== 0 ? [left + T, top] : [left, top + th];
        // From the edge toward the lower tile: this one when the neighbor is higher.
        const lowX = there > here ? -sx : sx, lowY = there > here ? -sy : sy;
        const fall = STEP_HEIGHT * Math.abs(there - here);
        const facing = lowY > 0.2 && Math.abs(b[0] - a[0]) > 1;
        if (facing) {
          // The riser the camera sees: a lit face from the lip down to a darker foot, a contact shade under it.
          const face = darken(d.look.floors.length ? d.look.floors[1] : 0x29232e, STEP_FACE_DARK);
          g.rect(a[0], a[1] + fall, T, fall * 0.8).fill({ color: STYLE.ink, alpha: 0.32 * 0.5 });
          g.rect(a[0], a[1], T, fall * 0.5).fill(lighten(face, 0.06));
          g.rect(a[0], a[1] + fall * 0.5, T, fall * 0.5).fill(lerpC(face, STYLE.ink, 0.35));
          g.moveTo(a[0], a[1] + fall).lineTo(b[0], b[1] + fall).stroke({ color: STYLE.ink, width: 1.5, alpha: 0.55 });
          g.moveTo(a[0], a[1]).lineTo(b[0], b[1]).stroke({ color: STYLE.bone, width: 1.5, alpha: 0.42 });
        } else {
          // The far or side edge: a soft dark band past the lip and the lip lit.
          const f = [lowX * fall * 1.1, lowY * fall * 1.1];
          g.poly([a[0], a[1], b[0], b[1], b[0] + f[0], b[1] + f[1], a[0] + f[0], a[1] + f[1]]).fill({ color: STYLE.ink, alpha: 0.42 });
          g.moveTo(a[0], a[1]).lineTo(b[0], b[1]).stroke({ color: STYLE.bone, width: 1.5, alpha: 0.3 });
        }
      }
    }
    this.deco.addChild(g);
  }

  /** One floor decal (dungeon_dressing.gd `_floor_piece`). */
  private floorPiece(p: DressProp, cx: number, cy: number, size: number, h: number): void {
    const c = tintOf(p.color), c2 = tintOf(p.color2);
    switch (p.kind) {
      case "grave": {
        const g = new Graphics(), pts: number[] = [];
        for (let k = 0; k < 8; k++) { const a = Math.PI * 2 * k / 8, r = 0.78 + 0.22 * ((h >> (k * 2)) & 3) / 3; pts.push(cx + Math.cos(a) * 11 * r, cy + 4 + Math.sin(a) * 11 * Y_SCALE * r); }
        g.poly(pts).fill({ color: p.color, alpha: p.colorA });
        this.deco.addChild(g);
        this.sprite("terrain/prop_headstone", cx, cy - 1, c2, p.color2A);
        break;
      }
      case "bones": this.sprite(h % 3 === 0 ? "terrain/prop_bone_pile" : "terrain/prop_bones", cx, cy, c, p.colorA); break;
      case "bone_pile": this.sprite("terrain/prop_bone_pile", cx, cy, c, p.colorA); break;
      case "rubble": this.sprite("terrain/prop_rubble", cx, cy, c, p.colorA); break;
      case "puddle": { const k = size * 0.3 / 12; this.sprite("terrain/prop_puddle", cx, cy, c, p.colorA, k, k); break; }
      case "blood": { const k = size * 0.26 / 10; this.sprite("terrain/prop_blood", cx, cy, c, p.colorA, k, k); break; }
      case "crack": { const k = size * 0.8 / 34; this.sprite("terrain/prop_crack", cx, cy, c, p.colorA, k, k); break; }
      case "moss": this.sprite("terrain/prop_moss", cx, cy, c, p.colorA); break;
      case "coffin": this.sprite("terrain/prop_coffin", cx, cy, c, p.colorA); break;
      case "candles": {
        const flames = new Graphics();
        this.deco.addChild(flames);
        const offs: [number, number][] = [0, 1, 2].map((k) => [(k - 1) * 8, (k % 2) * 4 - 2]);
        for (const [ox, oy] of offs) this.sprite("terrain/prop_candle", cx + ox, cy + oy + 2, c, p.colorA);
        this.anims.push({ x: cx, y: cy, tick: (t) => {
          flames.clear();
          offs.forEach(([ox, oy], k) => {
            const f = Math.sin(t * 0.3 + k * 2 + (h % 7));
            flame(flames, cx + ox, cy + oy - 6, 6 + f, 2.2, f, p.color2);
          });
        } });
        break;
      }
      case "flowers": this.sprite("terrain/prop_flowers", cx - 6, cy + 2, c, p.colorA); this.sprite("terrain/prop_flowers", cx + 6, cy - 3, c2, p.color2A); break;
      case "weeds": this.sprite("terrain/prop_weeds", cx - 6, cy + 2, c, p.colorA); this.sprite("terrain/prop_weeds", cx + 6, cy - 3, c2, p.color2A); break;
      case "mushrooms": this.sprite("terrain/prop_mushrooms", cx, cy + 2, c, p.colorA); break;
      case "mist": {
        const k = size / 32;
        const s = this.sprite("terrain/prop_mist", cx, cy, c, p.colorA, k, k);
        this.anims.push({ x: cx, y: cy, tick: (t) => { s.x = cx + Math.sin(t * MIST_DRIFT + (h % 13)) * 14; } });
        break;
      }
    }
  }

  // ---- the walls
  private buildWalls(): void {
    const d = this.dress, T = d.tile;
    const items = new Map<number, typeof d.wallItems>();
    for (const it of d.wallItems) { const l = items.get(it.wall) ?? []; l.push(it); items.set(it.wall, l); }
    const face0 = d.look.face, cap0 = d.look.top;
    d.walls.forEach((w, wi) => {
      const box = new Container();
      const bottom = w.y + w.h; // c.y: the foot of the face
      const faceRect = { x: w.x, y: bottom - WALL_HEIGHT, w: w.w, h: WALL_HEIGHT };
      const topRect = { x: w.x, y: w.y - WALL_HEIGHT, w: w.w, h: w.h };
      const face = face0;
      const cap = lerpC(cap0, d.look.void, CAP_DARK); // the mass of rock between rooms: darker than the floor
      const px = w.x, py = Math.round(w.y / Y_SCALE);
      const variant = Math.abs(Math.trunc(px / T) + Math.trunc(py / T)) % 2;
      // The face: courses tiled from the foot up, the top course cut.
      this.tiling(`terrain/wall_face_${variant}`, faceRect.x, faceRect.y, faceRect.w, faceRect.h, tintOf(face), box, faceRect.h % 22);
      // Light falls from above: the face darkens toward the floor.
      const dark = new Sprite({ texture: this.gradDown });
      dark.tint = STYLE.ink; dark.alpha = FACE_FOOT_DARK; dark.position.set(faceRect.x, faceRect.y); dark.width = faceRect.w; dark.height = faceRect.h;
      box.addChild(dark);
      if (!d.look.fence) {
        // The base course (plinth): its top catches the light, its front is a shade darker.
        const g = new Graphics();
        const ty = faceRect.y + faceRect.h - PLINTH_HEIGHT;
        g.rect(faceRect.x, ty + PLINTH_TOP, faceRect.w, PLINTH_HEIGHT - PLINTH_TOP).fill(darken(face, PLINTH_DARK));
        g.rect(faceRect.x, ty, faceRect.w, PLINTH_TOP).fill(lighten(face, PLINTH_LIGHT));
        g.moveTo(faceRect.x, ty).lineTo(faceRect.x + faceRect.w, ty).stroke({ color: STYLE.ink, width: 1, alpha: 0.35 });
        box.addChild(g);
      }
      // The cap: stones of the tile's size, the last ones cut (a tiling of cap_N).
      const cv = Math.abs(Math.trunc(px / T) * 7 + Math.trunc(py / T) * 3) % 2;
      this.tiling(`terrain/cap_${cv}`, topRect.x, topRect.y, topRect.w, topRect.h, tintOf(cap), box, 0).tileScale.set(ART_SCALE, ART_SCALE * Y_SCALE);
      const line = new Graphics();
      line.rect(faceRect.x, faceRect.y, faceRect.w, faceRect.h).stroke({ color: STYLE.ink, width: 2, alpha: 0.8 });
      line.rect(topRect.x, topRect.y, topRect.w, topRect.h).stroke({ color: STYLE.ink, width: 2, alpha: 0.8 });
      // A thin lit rim inside the cap's edge: the wall top reads as a block, not a hole.
      line.rect(topRect.x + 2, topRect.y + 2, topRect.w - 4, topRect.h - 4).stroke({ color: lighten(cap, CAP_RIM_LIGHT), width: 1.5, alpha: CAP_RIM_ALPHA });
      // A lit edge along the top of the face, where the cap meets it.
      line.moveTo(w.x, faceRect.y).lineTo(w.x + w.w, faceRect.y).stroke({ color: lighten(cap, 0.25), width: 2, alpha: 0.6 });
      box.addChild(line);
      if (d.look.fence) this.bars(box, w.x, w.x + w.w, w.y, bottom);
      const torches: WallBox["torches"] = [];
      for (const it of items.get(wi) ?? []) this.wallPiece(box, it.prop, it.x, it.y, it.h, it.px, it.py, torches);
      box.zIndex = bottom;
      this.walls.push({ box, x: w.x, y: w.y - WALL_HEIGHT, w: w.w, h: w.h + WALL_HEIGHT, foot: bottom, torches });
    });
  }

  /** A wall as an iron fence: bars along its face with pointed tips (DungeonPainter._draw_bars). */
  private bars(box: Container, ax: number, cx: number, ay: number, cy: number): void {
    const tall = cy - ay > cx - ax, d = this.dress;
    const iron = lerpC(d.look.line, STYLE.ink, BARS_IRON_DARK), lit = lerpC(d.look.line, 0xffffff, 0.1);
    const top = WALL_HEIGHT + 4;
    const g = new Graphics();
    for (let x = ax + BARS_GAP * 0.5; x < cx; x += tall ? 1000 : BARS_GAP) {
      g.moveTo(x, cy).lineTo(x, cy - top).stroke({ color: iron, width: BARS_WIDTH });
      g.moveTo(x - 1, cy).lineTo(x - 1, cy - top).stroke({ color: lit, width: 1, alpha: BARS_LIT_ALPHA });
      g.poly([x - BARS_WIDTH, cy - top, x + BARS_WIDTH, cy - top, x, cy - top - BARS_TIP]).fill(iron);
    }
    if (!tall) for (const rail of [0.3, 0.7]) g.moveTo(ax, cy - WALL_HEIGHT * rail).lineTo(cx, cy - WALL_HEIGHT * rail).stroke({ color: iron, width: 2 });
    else g.moveTo(ax + (cx - ax) * 0.5, cy).lineTo(ax + (cx - ax) * 0.5, ay - WALL_HEIGHT).stroke({ color: iron, width: BARS_WIDTH });
    box.addChild(g);
  }

  /** The art on a wall's face (dungeon_dressing.gd `_wall_piece`); (fx, fy) is the foot of the face in the view plane. */
  private wallPiece(box: Container, p: DressProp, fx: number, fy: number, h: number, px: number, py: number, torches: WallBox["torches"]): void {
    const top = fy - WALL_HEIGHT;
    const c = tintOf(p.color), c2 = tintOf(p.color2);
    switch (p.kind) {
      case "torch": {
        this.sprite("terrain/prop_torch", fx, fy - 17, 0xffffff, 1, 1, 1, box);
        const g = new Graphics();
        box.addChild(g);
        torches.push({ g, foot: [fx, fy], h, prop: p, px, py });
        break;
      }
      case "lantern": {
        const g = new Graphics();
        g.moveTo(fx, fy - WALL_HEIGHT - 6).lineTo(fx, fy - WALL_HEIGHT - 16).stroke({ color: STYLE.iron, width: 1.5 });
        g.rect(fx - 5, fy - WALL_HEIGHT - 16, 10, 12).fill({ color: p.color2, alpha: 0.9 });
        box.addChild(g);
        this.sprite("terrain/prop_lantern", fx, fy - WALL_HEIGHT - 10, 0xffffff, 1, 1, 1, box);
        break;
      }
      case "banner": {
        const w = 8, g = new Graphics();
        g.moveTo(fx - w - 2, top + 1).lineTo(fx + w + 2, top + 1).stroke({ color: STYLE.iron, width: 3 });
        g.poly([fx - w, top + 1, fx + w, top + 1, fx + w, top + 22, fx, top + 17, fx - w, top + 22]).fill(p.color).stroke({ color: STYLE.ink, width: 1 });
        switch (h % 3) {
          case 0: g.circle(fx, top + 9, 3.5).fill(p.color2); break;
          case 1: g.poly([fx, top + 4, fx + 4, top + 10, fx, top + 15, fx - 4, top + 10]).fill(p.color2); break;
          default: g.moveTo(fx, top + 4).lineTo(fx, top + 15).moveTo(fx - 4, top + 8).lineTo(fx + 4, top + 8).stroke({ color: p.color2, width: 2.5 });
        }
        box.addChild(g);
        break;
      }
      case "carving": {
        const s = new Sprite({ texture: this.tex(`terrain/prop_carving_${h % 3}`) });
        s.position.set(fx - 8, top + 4); s.width = 16; s.height = 14; s.tint = c;
        if (s.texture === Texture.EMPTY) this.waiting.push([s, `terrain/prop_carving_${h % 3}`]);
        const g = new Graphics();
        g.rect(fx - 8, top + 4, 16, 14).stroke({ color: STYLE.ink, width: 1.5, alpha: 0.7 });
        box.addChild(s, g);
        break;
      }
      case "crack": this.sprite("terrain/prop_wall_crack", fx + (h % 17) - 8, top, c, p.colorA, 1, WALL_HEIGHT / 22, box); break;
      case "chains": for (let k = 0; k < 2; k++) this.sprite("terrain/prop_chain", fx + k * 14 - 7, top + 3, tintOf(lighten(STYLE.iron, 0.1)), 1, 1, 1, box); break;
      case "vines": this.sprite(`terrain/prop_vines_${h % 2}`, fx - 22, top - 2, c2, p.color2A, 1, 1, box); break;
      case "cobweb": this.sprite("terrain/prop_cobweb", fx - 30, top, c, p.colorA, 1, 1, box); break;
    }
  }

  // ---- the exit gate, the spots, the spikes
  private buildGate(): void {
    const d = this.dress;
    if (!d.gate) return;
    const a: [number, number] = [d.gate.low[0], d.gate.low[1] * Y_SCALE], c: [number, number] = [d.gate.high[0], d.gate.high[1] * Y_SCALE];
    const mid: [number, number] = [(a[0] + c[0]) / 2, (a[1] + c[1]) / 2 + 10];
    const half = Math.max(Math.abs(c[0] - a[0]) / 2 + 70, 90), height = GATE_HEIGHT;
    const left = mid[0] - half, right = mid[0] + half, top = mid[1] - height, pw = 34;
    const box = new Container();
    const inner = { x: left + pw, y: top + 40, w: half * 2 - pw * 2, h: height - 40 };
    this.gateInner = inner;
    box.addChild(this.doorway);
    const port = new Sprite({ texture: this.tex("terrain/prop_portcullis") });
    port.tint = tintOf(STYLE.iron); port.position.set(inner.x, inner.y); port.width = inner.w; port.height = inner.h;
    if (port.texture === Texture.EMPTY) this.waiting.push([port, "terrain/prop_portcullis"]);
    this.portMask.rect(inner.x, inner.y, inner.w, inner.h).fill(0xffffff);
    port.mask = this.portMask;
    this.portcullis = port;
    box.addChild(this.portMask, port);
    const stone = tintOf(lighten(STYLE.stoneLight, 0.15));
    for (const x of [left + pw / 2, right - pw / 2]) this.sprite("terrain/prop_exit_pillar", x, mid[1], stone, 1, 1, 1, box);
    this.sprite("terrain/prop_exit_lintel", mid[0], top + 44, stone, 1, (half * 2 + 12) / 100, 1, box);
    box.addChild(this.gateGlow);
    this.gateKey = { x: mid[0] - 5, y: top + 18 };
    box.zIndex = (d.gate.low[1] - 40) * Y_SCALE;
    this.gateBox = box;
  }
  private gateInner = { x: 0, y: 0, w: 0, h: 0 };
  private gateKey = { x: 0, y: 0 };

  private buildSpikes(): void {
    for (const sp of this.dress.spikes) {
      const T = this.dress.tile, th = T * Y_SCALE;
      const plate = new Graphics();
      plate.rect(sp.x + 6, sp.y + 6, T - 12, th - 12).fill({ color: STYLE.ink, alpha: 0.7 });
      this.deco.addChild(plate);
      const s: Sprite[] = [];
      for (let k = 0; k < 4; k++) {
        const sprite = this.sprite("terrain/prop_spike", sp.x + T * (0.2 + 0.2 * k), sp.y + th * 0.55, 0xffffff, 1, 1, 3 / 24, this.deco);
        s.push(sprite);
      }
      this.spikeSprites.push({ s, plate, x: sp.x, y: sp.y });
    }
  }

  // ---- per frame
  /** Adds the depth-sorted parts (the walls and the gate) to the scene's `things` container. */
  attach(things: Container): void {
    this.things = things;
    for (const w of this.walls) things.addChild(w.box);
    if (this.gateBox) things.addChild(this.gateBox);
    this.spotG.zIndex = -1e5;
    things.addChild(this.spotG);
  }

  /** A blow of `rung` landed at map px (x, y): torches near it duck and gutter. */
  gust(x: number, y: number, rung: number, tick: number): void { addGust(this.gusts, x, y, rung, tick); }

  /** `view` is the camera's visible rectangle in the view plane; `feet` the fighters' feet there. */
  update(dyn: DungeonDyn, view: { x0: number; y0: number; x1: number; y1: number }, feet: { x: number; y: number }[]): void {
    const tick = dyn.tick;
    this.seenTick = tick;
    const m = 120;
    for (const w of this.walls) {
      const on = w.x + w.w > view.x0 - m && w.x < view.x1 + m && w.y + w.h > view.y0 - m && w.y < view.y1 + m;
      w.box.visible = on;
      if (!on) continue;
      // See-through when a fighter stands where the wall is drawn over them (behind it on screen).
      let hides = false;
      for (const f of feet) if (f.x > w.x - 18 && f.x < w.x + w.w + 18 && f.y > w.y && f.y < w.y + w.h - 2) { hides = true; break; }
      w.box.alpha = hides ? WALL_SEE_THROUGH : 1;
      for (const t of w.torches) {
        const f = flameFlicker(tick, t.h);
        const gu = gustAt(this.gusts, t.px, t.py, tick);
        const tall = 1 - GUST_DIP * gu.dip, lean = f + GUST_LEAN * gu.lean;
        t.g.clear();
        flame(t.g, t.foot[0], t.foot[1] - 17, (20 + 5 * f) * tall, 6.5, lean, t.prop.color);
        flame(t.g, t.foot[0], t.foot[1] - 17, (12 + 4 * f) * tall, 3.4, lean, t.prop.color2);
      }
    }
    for (const a of this.anims) if (a.x > view.x0 - m && a.x < view.x1 + m && a.y > view.y0 - m && a.y < view.y1 + m) a.tick(tick);
    // The exit gate: shut and dark until the floor is cleared, then the grille rises and the doorway glows.
    if (this.gateBox && this.portcullis) {
      if (!dyn.ready || this.openSince > tick) this.openSince = -1; else if (this.openSince < 0) this.openSince = tick;
      const rise = dyn.ready && this.openSince >= 0 ? gateRise(tick - this.openSince) : 0;
      const pulse = 0.5 + 0.5 * Math.sin(tick * 0.08), i = this.gateInner;
      this.doorway.clear().rect(i.x, i.y, i.w, i.h).fill(STYLE.voidColor);
      this.gateGlow.clear();
      if (rise > 0) {
        this.gateGlow.rect(i.x, i.y, i.w, i.h).fill({ color: STYLE.grace, alpha: rise * (0.35 + 0.3 * pulse) });
        this.gateGlow.rect(i.x + i.w * 0.2, i.y, i.w * 0.6, i.h).fill({ color: STYLE.gracePale, alpha: rise * (0.25 + 0.25 * pulse) });
      }
      this.portcullis.visible = rise < 1;
      this.portcullis.y = i.y - rise * i.h;
      this.gateGlow.rect(this.gateKey.x, this.gateKey.y, 10, 10).fill(rise >= 1 ? STYLE.graceDark : STYLE.iron);
    }
    // Each chest's spot: a ring on the floor that breathes once the way out is open.
    this.spotG.clear();
    this.dress.spots.forEach((s) => {
      const opened = !!dyn.opened[s.slot];
      if (!dyn.ready || opened) return;
      const pulse = 0.5 + 0.5 * Math.sin(tick * 0.12);
      this.spotG.ellipse(s.x, s.y * Y_SCALE + 8, 44 + 4 * pulse, (44 + 4 * pulse) * Y_SCALE).stroke({ color: STYLE.grace, width: 3, alpha: 0.35 + 0.35 * pulse });
    });
    // The spikes: a dark pit plate, four spikes that warn before they rise.
    dyn.spikes.forEach((state, i) => {
      const sp = this.spikeSprites[i];
      if (!sp) return;
      const lift = state === 2 ? SPIKE_HEIGHT : state === 1 ? 6 : 0;
      for (const s of sp.s) { s.scale.y = ART_SCALE * Math.max(lift, 3) / 24; s.tint = tintOf(state === 2 ? lighten(STYLE.iron, 0.25) : darken(STYLE.iron, 0.3)); }
    });
  }

  /** The scene's lights (DungeonPainter.light_sources, SceneLight's flicker and the gusts): view-plane position, reach, color. */
  lights(tick: number, view: { x0: number; y0: number; x1: number; y1: number }): { x: number; y: number; radius: number; color: number; intensity: number }[] {
    const out: { x: number; y: number; radius: number; color: number; intensity: number }[] = [];
    for (const l of this.dress.lights) {
      const reach = l.radius * SOURCE_REACH;
      if (l.x < view.x0 - reach || l.x > view.x1 + reach || l.y < view.y0 - reach || l.y > view.y1 + reach) continue;
      const f = 1 + SOURCE_FLICKER * sceneFlicker(tick, l.h);
      const dim = 1 - GUST_LIGHT_DIP * gustAt(this.gusts, l.x, l.y / Y_SCALE - 44, tick).dip;
      out.push({ x: l.x, y: l.y, radius: reach * f * dim, color: l.color, intensity: 0.9 * f });
    }
    return out;
  }

  /** Wall tops, where no light reaches (DungeonPainter.light_occluders), as rects in the view plane. */
  occluders(view: { x0: number; y0: number; x1: number; y1: number }): { x: number; y: number; w: number; h: number }[] {
    const out: { x: number; y: number; w: number; h: number }[] = [];
    for (const w of this.dress.walls) {
      const y = w.y - WALL_HEIGHT;
      if (w.x + w.w < view.x0 || w.x > view.x1 || y + w.h < view.y0 || y > view.y1) continue;
      out.push({ x: w.x, y, w: w.w, h: w.h });
    }
    return out;
  }

  destroy(): void {
    this.deco.destroy({ children: true });
    for (const w of this.walls) w.box.destroy({ children: true });
    this.gateBox?.destroy({ children: true });
    this.spotG.destroy();
    this.walls = []; this.anims = []; this.waiting = [];
  }
}

/** A flame: a teardrop of `height` and `width` at (x, y), leaning with `lean` (dungeon_dressing.gd `_flame`). */
function flame(g: Graphics, x: number, y: number, height: number, width: number, lean: number, color: number): void {
  g.poly([x - width, y, x - width * 0.7, y - height * 0.5, x + lean * 1.5, y - height, x + width * 0.7, y - height * 0.5, x + width, y]).fill(color);
}

/** Convex hull (Andrew's monotone chain), counter-clockwise. */
function hull(pts: [number, number][]): [number, number][] {
  const p = [...pts].sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const cross = (o: [number, number], a: [number, number], b: [number, number]) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
  const lo: [number, number][] = [], up: [number, number][] = [];
  for (const q of p) { while (lo.length >= 2 && cross(lo[lo.length - 2], lo[lo.length - 1], q) <= 0) lo.pop(); lo.push(q); }
  for (const q of [...p].reverse()) { while (up.length >= 2 && cross(up[up.length - 2], up[up.length - 1], q) <= 0) up.pop(); up.push(q); }
  lo.pop(); up.pop();
  return lo.concat(up);
}

export type { DressProp };
