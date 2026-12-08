// Boss floor and sky effects (arena_view.gd): the hunter's ring, rising heat, the burning or frozen floor and its islands, the closing ring of flames,
// a raised ghost's wisp, ice walls and rubble, the gate slab, eggs, crystals and the forge anvil, the blizzard, the Veil of Ash and the Unbound room's
// fire, the doubles' whispers; and the short-lived effects the sim reports as events: bursts, the frost beam, heal waves, broken Barrier shards,
// the lightning bolts and sky strikes of a hit or a Skill, the hard wave's red edge. Retained Graphics redrawn each frame, capped.
// View only: it reads `Snapshot.bossFx` (view/boss_fx.ts) and `bossfx` events, never the sim.
import { Container, Graphics, Sprite, Text, Texture } from "pixi.js";
import { STYLE, Y_SCALE } from "./style";
import { TAU, arcRing, arcScreen, bolt, clamp, darken, facet, flame, floorWash, hash, inked, lighten, mix, rock } from "./gfx";
import { elementColors } from "./palette";

export type P = { x: number; y: number };
export interface BossFx {
  tick: number;
  hunts: P[];
  heats: (P & { share: number })[];
  floors: { look: "embers" | "frost" | "dry"; share: number; cx: number; cy: number; safe: number; spots: [number, number][] }[];
  rings: (P & { r: number })[];
  raised: P[];
  walls: { kind: "ice" | "rubble"; x: number; y: number; w: number; h: number; life: number; k: number }[];
  gates: (P & { dx: number; dy: number; size: number })[];
  helpers: (P & { kind: "egg" | "crystal" | "anvil"; charge: number })[];
  whispers: (P & { text: string; grow: number })[];
  blizzard?: boolean;
  veil?: boolean;
  unbound?: boolean;
  /** The fighter the HUD follows (ground px): the veil and the blizzard clear round it. */
  focus: P;
}

/** What the sim told the view of a short effect (`type: "bossfx"` events). Positions are sim units. */
export type BossEvent = { type: "bossfx"; kind: "burst" | "heal_wave" | "heal_col" | "beam" | "shard" | "bolt" | "sky" | "hardwave"; x: number; y: number; radius?: number; colors?: [number, number]; points?: number[]; shape?: string; rung?: number };

const BURST_LIFE = 22, BEAM_LIFE = 26, HEAL_WAVE_LIFE = 30, HEAL_COLUMN_HEIGHT = 90, BARRIER_BREAK_LIFE = 16, BOLT_LIFE = 12, SKY_STRIKE_LIFE = 16, HARD_WAVE_TICKS = 90, HARD_WAVE_ALPHA = 0.35;
const FLOOR_GLOW = 0.2, FLOOR_STEP = 96, FLOOR_CELLS: [number, number] = [8, 6];
const FLOOR_EMBERS: [number, number] = [0xe63814, 0xff9e33], FLOOR_FROST: [number, number] = [0x9ed1ff, 0xebf7ff];
const DRY_MOSS = 0x739e40, GHOST_COLOR = 0xb899ff, WOOD = 0x6b4a32;
const RING_COLORS: [number, number] = [0xe63314, 0xff9e33], RING_FLAMES = 36, RING_GLOW = 70;
const GATE_SLAB = [44, 84], GATE_THICK = 9, GATE_SKEW = 0.7, GATE_REACH = 58, RUBBLE_RISE = 20, ANVIL_SCALE = 1.35;
const VEIL_COLOR = 0x0d0814, VEIL_ALPHA = 0.86, VEIL_CLEAR = 250, UNBOUND_LIGHT = 0xff6b1f, UNBOUND_ALPHA = 0.14;
const BLIZZARD_CLEAR = 230, BLIZZARD_ALPHA = 0.9, BLIZZARD_COLOR = 0xe6f2ff, WHISPER_COLOR = 0xebc7ff;
const MAX_ITEMS = 24, MAX_STAND = 28;
const FIRE: [number, number] = [0xff8a3d, 0xffd27a], ICE: [number, number] = [0x8fd3e8, 0xe8f7ff];

interface Timed { age: number; x: number; y: number }
interface Burst extends Timed { radius: number; colors: [number, number] }
interface Beam { age: number; pts: number[] }
interface HealWave extends Timed { radius: number; colors: [number, number] }
interface Sky extends Timed { radius: number; colors: [number, number]; shape: string; rung: number }

/** A radial gradient with a clear middle and an opaque rim, for the veil and the blizzard (made once per color and clear radius). */
function veilTexture(color: number, clearFrac: number, alpha: number): Texture {
  const c = document.createElement("canvas");
  c.width = c.height = 256;
  const g = c.getContext("2d")!;
  const gr = g.createRadialGradient(128, 128, 0, 128, 128, 128);
  const rgba = (a: number) => `rgba(${(color >> 16) & 255},${(color >> 8) & 255},${color & 255},${a})`;
  gr.addColorStop(0, rgba(0)); gr.addColorStop(Math.min(0.9, clearFrac), rgba(0)); gr.addColorStop(Math.min(0.95, clearFrac * 2.1), rgba(alpha)); gr.addColorStop(1, rgba(alpha));
  g.fillStyle = gr; g.fillRect(0, 0, 256, 256);
  return Texture.from(c);
}

export class BossLook {
  /** Under the fighters (floor marks, washes, rings, beams on the floor). */
  readonly floor = new Graphics();
  /** Over the fighters (flames, columns, bolts, sky strikes). */
  readonly air = new Graphics();
  /** Screen-space, over the world: the veil, the blizzard, the Unbound light, the hard wave's red edge. */
  readonly screen = new Container();
  private screenG = new Graphics();
  private veilSprite = new Sprite();
  private veilKey = "";
  private whisperTexts: Text[] = [];
  private stand: Graphics[] = [];
  private standUsed = 0;
  private fx: BossFx | undefined;
  private bursts: Burst[] = [];
  private beams: Beam[] = [];
  private waves: HealWave[] = [];
  private shards: Timed[] = [];
  private bolts: Timed[] = [];
  private skies: Sky[] = [];
  private hardWave = 0;
  private acc = 0;
  reduced = false;
  /** Counts of what was drawn last frame (the Hal feature and the tests read them). */
  made = { floors: 0, rings: 0, walls: 0, helpers: 0, gates: 0, screen: 0, events: 0, hunts: 0, heats: 0, whispers: 0 };
  totalEvents = 0;

  constructor(private things: Container) {
    this.veilSprite.anchor.set(0.5);
    this.veilSprite.visible = false;
    this.screen.addChild(this.screenG, this.veilSprite);
  }

  /** A short effect from the sim's events. */
  add(e: BossEvent): void {
    this.totalEvents++;
    const x = e.x / 100, y = e.y / 100, colors = e.colors ?? FIRE;
    switch (e.kind) {
      case "burst": if (this.bursts.length < MAX_ITEMS) this.bursts.push({ age: 0, x, y, radius: e.radius ?? 60, colors }); break;
      case "heal_wave": this.waves.push({ age: 0, x, y, radius: e.radius ?? 0, colors }); break;
      case "heal_col": this.waves.push({ age: 0, x, y, radius: 0, colors }); break;
      case "beam": if (e.points && e.points.length >= 4) this.beams.push({ age: 0, pts: e.points.map((v) => v / 100) }); break;
      case "shard": this.shards.push({ age: 0, x, y }); break;
      case "bolt": if (this.bolts.length < MAX_ITEMS) this.bolts.push({ age: 0, x, y }); break;
      case "sky": this.skies.push({ age: 0, x, y, radius: e.radius ?? 60, colors, shape: e.shape ?? "pillar", rung: e.rung ?? 1 }); break;
      case "hardwave": this.hardWave = HARD_WAVE_TICKS; break;
    }
    if (this.waves.length > MAX_ITEMS) this.waves.shift();
    if (this.shards.length > MAX_ITEMS) this.shards.shift();
    if (this.skies.length > MAX_ITEMS) this.skies.shift();
  }

  /** The snapshot's boss state for this frame. */
  set(fx: BossFx | undefined): void { this.fx = fx; }

  /** One frame: age the events by `dt` seconds (60 a second) and draw everything. `view` is the screen size and `focus` the followed fighter's screen point (px) and the zoom. */
  update(dt: number, view: { w: number; h: number; fx: number; fy: number; zoom: number }): void {
    this.acc += dt * 60;
    const step = Math.floor(this.acc);
    this.acc -= step;
    if (step > 0) {
      const age = <T extends { age: number }>(l: T[], life: number): T[] => { for (const i of l) i.age += step; return l.filter((i) => i.age < life); };
      this.bursts = age(this.bursts, BURST_LIFE); this.beams = age(this.beams, BEAM_LIFE); this.waves = age(this.waves, HEAL_WAVE_LIFE);
      this.shards = age(this.shards, BARRIER_BREAK_LIFE); this.bolts = age(this.bolts, BOLT_LIFE); this.skies = age(this.skies, SKY_STRIKE_LIFE);
      this.hardWave = Math.max(0, this.hardWave - step);
    }
    const f = this.floor, a = this.air;
    f.clear(); a.clear();
    this.standUsed = 0;
    const fx = this.fx;
    const t = fx ? fx.tick : 0;
    const made = { floors: 0, rings: 0, walls: 0, helpers: 0, gates: 0, screen: 0, events: 0, hunts: 0, heats: 0, whispers: 0 };
    if (fx) {
      made.hunts = fx.hunts.length; made.heats = fx.heats.length; made.floors = fx.floors.length; made.rings = fx.rings.length;
      made.walls = fx.walls.length; made.helpers = fx.helpers.length; made.gates = fx.gates.length; made.whispers = fx.whispers.length;
      for (const h of fx.hunts) this.hunt(f, a, h, t);
      for (const h of fx.heats) this.heat(f, h);
      for (const fl of fx.floors) this.burningFloor(f, a, fl, t);
      for (const r of fx.rings) this.ring(f, a, r, t);
      for (const w of fx.raised) { floorWash(f, w.x, w.y * Y_SCALE, 34, GHOST_COLOR, 0.22 + 0.08 * Math.sin(t * 0.1)); arcRing(f, w.x, w.y * Y_SCALE, 30, GHOST_COLOR, 0.7, 2); }
      for (const w of fx.walls) this.wall(w);
      for (const gt of fx.gates) this.gate(gt);
      for (const h of fx.helpers) this.helper(h, t);
    }
    for (const bu of this.bursts) this.burst(f, a, bu);
    for (const bm of this.beams) this.beam(a, bm);
    for (const hw of this.waves) this.wave(f, a, hw);
    for (const sh of this.shards) this.shard(a, sh);
    for (const st of this.skies) this.sky(f, a, st);
    for (const b of this.bolts) this.boltOf(a, b);
    made.events = this.bursts.length + this.beams.length + this.waves.length + this.shards.length + this.skies.length + this.bolts.length;
    for (let i = this.standUsed; i < this.stand.length; i++) this.stand[i].visible = false;
    this.drawScreen(fx, view, made);
    this.made = made;
  }

  /** A standing thing sorted with the fighters by its foot: its own Graphics from a pool in the things layer. */
  private upright(foot: number): Graphics {
    let g = this.stand[this.standUsed];
    if (!g) { if (this.standUsed >= MAX_STAND) return this.stand[MAX_STAND - 1]; g = new Graphics(); this.stand.push(g); this.things.addChild(g); }
    this.standUsed++;
    g.clear(); g.visible = true; g.zIndex = foot;
    return g;
  }

  // ---- floor marks of the boss reworks ------------------------------------------------------------------------------------------------

  private hunt(f: Graphics, a: Graphics, p: P, t: number): void {
    const pulse = 0.5 + 0.5 * Math.sin(t * 0.2), x = p.x, y = p.y * Y_SCALE;
    arcRing(f, x, y, 46 + 4 * pulse, STYLE.ink, 0.7, 7);
    arcRing(f, x, y, 46 + 4 * pulse, 0xd91f1a, 0.85, 3.5);
    for (let k = 0; k < 3; k++) { const an = (TAU * k) / 3 + t * 0.03; flame(a, x + Math.cos(an) * 46, y + Math.sin(an) * 46 * Y_SCALE, 14, [0xe62619, 0xff8033], 0.8, k, t / 60); }
  }

  private heat(f: Graphics, h: P & { share: number }): void {
    const r = 60 + 70 * h.share, x = h.x, y = h.y * Y_SCALE;
    floorWash(f, x, y, r, mix(0xff5919, 0xff8c1a, h.share), 0.12 + 0.3 * h.share);
    arcRing(f, x, y, r, 0xff8026, 0.3 + 0.6 * h.share, 2 + 3 * h.share);
  }

  private disc(g: Graphics, x: number, y: number, r: number, color: number, alpha: number): void {
    g.ellipse(x, y * Y_SCALE, r, r * Y_SCALE).fill({ color, alpha });
  }

  /** `_draw_burning_floor`: the whole floor glows with flames or rime but for its islands (slabs of bare stone, the warm ground round a brazier). */
  private burningFloor(f: Graphics, a: Graphics, fl: BossFx["floors"][number], t: number): void {
    const frost = fl.look === "frost", safe = fl.safe;
    if (fl.look === "dry") {
      for (const [sx, sy] of fl.spots) {
        this.disc(f, sx, sy, safe + 8, darken(DRY_MOSS, 0.35), 0.9);
        this.disc(f, sx, sy, safe, darken(STYLE.stoneLight, 0.2), 0.97);
        this.disc(f, sx, sy, safe - 16, STYLE.stoneLight, 0.97);
        arcRing(f, sx, sy * Y_SCALE, safe + 8, STYLE.ink, 0.8, 5);
        arcRing(f, sx, sy * Y_SCALE, safe + 8, DRY_MOSS, 0.6 + 0.2 * Math.sin(t * 0.08), 2.5);
      }
      return;
    }
    const colors = frost ? FLOOR_FROST : FLOOR_EMBERS, share = fl.share;
    const w = (FLOOR_CELLS[0] + 1) * FLOOR_STEP, h = (FLOOR_CELLS[1] + 1) * FLOOR_STEP;
    f.rect(fl.cx - w, (fl.cy - h) * Y_SCALE, w * 2, h * 2 * Y_SCALE).fill({ color: colors[0], alpha: FLOOR_GLOW * share });
    let drawn = 0;
    for (let gx = -FLOOR_CELLS[0]; gx <= FLOOR_CELLS[0]; gx++) {
      for (let gy = -FLOOR_CELLS[1]; gy <= FLOOR_CELLS[1]; gy++) {
        const seed = gx * 31 + gy * 17;
        const cx = fl.cx + Math.trunc((gx + hash(seed, 3) * 0.7) * FLOOR_STEP), cy = fl.cy + Math.trunc((gy + hash(seed, 5) * 0.7) * FLOOR_STEP);
        let clear = true;
        for (const [sx, sy] of fl.spots) if (Math.hypot(cx - sx, cy - sy) < safe + 26) clear = false;
        if (!clear) continue;
        const px = cx, py = cy * Y_SCALE;
        if (frost) {
          const size = 9 + 7 * hash(seed, 9);
          for (let k = 0; k < 3; k++) { const an = (Math.PI * k) / 3 + seed, ax = Math.cos(an) * size, ay = Math.sin(an) * Y_SCALE * size; f.moveTo(px - ax, py - ay).lineTo(px + ax, py + ay).stroke({ color: colors[1], width: 2, alpha: 0.8 * share }); }
        } else if (drawn++ < 90) flame(a, px, py, (16 + 10 * hash(seed, 9)) * (0.5 + 0.5 * share), colors, 0.8 * share, seed, t / 60);
      }
    }
    for (const [sx, sy] of fl.spots) {
      if (frost) floorWash(f, sx, sy * Y_SCALE, safe, STYLE.grace, 0.3 + 0.05 * Math.sin(t * 0.11));
      else { this.disc(f, sx, sy, safe, darken(STYLE.stoneLight, 0.15), 0.96); this.disc(f, sx, sy, safe - 14, STYLE.stoneLight, 0.96); }
      arcRing(f, sx, sy * Y_SCALE, safe, STYLE.ink, 0.8, 5);
      arcRing(f, sx, sy * Y_SCALE, safe, frost ? STYLE.grace : STYLE.bone, 0.9, 2.5);
    }
  }

  /** The closing ring: a wall of flames on its edge, and the floor outside it glows. */
  private ring(f: Graphics, a: Graphics, r: P & { r: number }, t: number): void {
    const y = r.y * Y_SCALE;
    arcRing(f, r.x, y, r.r + RING_GLOW * 0.5, RING_COLORS[0], 0.2 + 0.05 * Math.sin(t * 0.12), RING_GLOW);
    arcRing(f, r.x, y, r.r, STYLE.ink, 0.7, 7);
    arcRing(f, r.x, y, r.r, RING_COLORS[1], 0.9, 3.5);
    for (let k = 0; k < RING_FLAMES; k++) { const an = (TAU * k) / RING_FLAMES + t * 0.004; flame(a, r.x + Math.cos(an) * r.r, y + Math.sin(an) * r.r * Y_SCALE, 20 + 6 * Math.sin(k * 1.7), RING_COLORS, 0.85, k, t / 60); }
  }

  /** Ice walls and rubble: a box with its two faces and its top, rubble with boulders heaped on it. */
  private wall(w: BossFx["walls"][number]): void {
    const x0 = w.x, y0 = w.y * Y_SCALE, x1 = w.x + w.w, y1 = (w.y + w.h) * Y_SCALE;
    const fade = clamp(w.life / 40, 0, 1);
    const foot = y1;
    const g = this.upright(foot);
    const rise = w.kind === "ice" ? 64 : RUBBLE_RISE;
    const d = [x0, y1], c = [x1, y1], b = [x1, y0], a = [x0, y0];
    const face = (p: number[], q: number[], col: number, al: number) => inked(g, [p[0], p[1], q[0], q[1], q[0], q[1] - rise, p[0], p[1] - rise], col, al, 2);
    if (w.kind === "ice") {
      const ice = elementColors("ice");
      face(d, c, ice[1], 0.9 * fade); face(c, b, darken(ice[1], 0.2), 0.9 * fade);
      inked(g, [a[0], a[1] - rise, b[0], b[1] - rise, c[0], c[1] - rise, d[0], d[1] - rise], ice[0], 0.85 * fade, 2);
      return;
    }
    const stone = lighten(STYLE.stoneLight, 0.3);
    face(d, c, stone, fade); face(c, b, darken(stone, 0.3), fade);
    inked(g, [a[0], a[1] - rise, b[0], b[1] - rise, c[0], c[1] - rise, d[0], d[1] - rise], lighten(stone, 0.12), fade, 2);
    const mx = (a[0] + c[0]) / 2, my = (a[1] + c[1]) / 2;
    for (let n = 0; n < 5; n++) {
      const ox = ((w.k * 7 + n * 13) % 23) - 11, oy = ((w.k * 5 + n * 11) % 9) - 4, size = 15 - n * 2;
      const px = mx + ox * 1.5, py = my - rise + oy - size * 0.6;
      inked(g, [px - size, py, px - size * 0.4, py - size, px + size * 0.6, py - size * 0.8, px + size, py + 0.1 * size, px + 0.2 * size, py + size * 0.6], lighten(stone, 0.1 * (n % 3)), fade, 2);
    }
    for (let n = 0; n < 3; n++) { const k = 0.15 + 0.35 * n; facet(g, d[0] + (c[0] - d[0]) * k, d[1] + (c[1] - d[1]) * k + 7, 5 + n, darken(stone, 0.3), fade); }
  }

  /** The slab of a gate Dukar holds before him: iron-bound planks standing across his facing. */
  private gate(gt: BossFx["gates"][number]): void {
    const size = gt.size, dx = gt.dx, dy = gt.dy;
    const rot = (x: number, y: number, an: number): [number, number] => [x * Math.cos(an) - y * Math.sin(an), x * Math.sin(an) + y * Math.cos(an)];
    const at = [gt.x + dx * GATE_REACH * size, (gt.y + dy * GATE_REACH * size) * Y_SCALE];
    const [hx, hy] = rot(-dy, dx, GATE_SKEW), [ex, ey] = rot(dx, dy, GATE_SKEW);
    const half = [hx * GATE_SLAB[0] * size, hy * GATE_SLAB[0] * size * Y_SCALE], deep = [ex * GATE_THICK * size, ey * GATE_THICK * size * Y_SCALE];
    const upH = GATE_SLAB[1] * size;
    const g = this.upright(at[1] + (dy >= 0 ? 6 : -6));
    const end = half[0] * deep[1] - half[1] * deep[0] < 0 ? half : [-half[0], -half[1]];
    const faces: [number[], number[], number][] = [[[at[0] - half[0], at[1] - half[1]], [at[0] + half[0], at[1] + half[1]], WOOD], [[at[0] + end[0] - deep[0], at[1] + end[1] - deep[1]], [at[0] + end[0] + deep[0], at[1] + end[1] + deep[1]], darken(WOOD, 0.25)]];
    for (const [p, q, col] of faces) {
      g.poly([p[0], p[1], q[0], q[1], q[0], q[1] - upH, p[0], p[1] - upH]).fill({ color: col });
      g.poly([p[0], p[1], q[0], q[1], q[0], q[1] - upH, p[0], p[1] - upH], true).stroke({ color: STYLE.ink, width: 3 });
      for (let k = 0; k < 3; k++) { const bd = upH * (0.2 + 0.3 * k); g.moveTo(p[0], p[1] - bd).lineTo(q[0], q[1] - bd).stroke({ color: STYLE.ink, width: 4 * size }); }
    }
    const top = [at[0] - half[0] - deep[0], at[1] - half[1] - deep[1] - upH, at[0] + half[0] - deep[0], at[1] + half[1] - deep[1] - upH, at[0] + half[0] + deep[0], at[1] + half[1] + deep[1] - upH, at[0] - half[0] + deep[0], at[1] - half[1] + deep[1] - upH];
    g.poly(top).fill({ color: lighten(WOOD, 0.15) });
    g.poly(top, true).stroke({ color: STYLE.ink, width: 3 });
  }

  /** Skarn's eggs, Nyssara's crystals and the forge anvil of a dungeon boss. */
  private helper(h: BossFx["helpers"][number], t: number): void {
    const x = h.x, y = h.y * Y_SCALE;
    const g = this.upright(y);
    g.ellipse(x, y + 6, 22, 22 * Y_SCALE).fill({ color: 0x000000, alpha: 0.25 });
    if (h.kind === "anvil") {
      const fire = elementColors("fire"), heat = 0.55 + 0.15 * Math.sin(t * 0.12 + h.x) + 0.3 * h.charge, iron = darken(STYLE.iron, 0.2), k = ANVIL_SCALE;
      const P = (pts: number[]) => pts.map((v, i) => (i % 2 ? y + v * k : x + v * k));
      inked(g, P([-20, 0, 20, 0, 16, -14, -16, -14]), darken(iron, 0.3), 1, 3);
      inked(g, P([-9, -14, 9, -14, 12, -30, -12, -30]), darken(iron, 0.15), 1, 3);
      inked(g, P([-26, -30, 22, -30, 40, -38, 22, -46, -26, -46]), iron, 1, 3);
      g.poly(P([-24, -46, 21, -46, 21, -40, -24, -40])).fill({ color: mix(fire[0], 0xffffff, 0.5 * heat), alpha: 0.95 });
      g.circle(x - 2 * k, y - 46 * k, (20 + 16 * h.charge) * k).fill({ color: fire[1], alpha: 0.14 + 0.2 * heat });
      if (h.charge > 0) flame(g, x - 2 * k, y - 46 * k, 12 + 18 * h.charge, [fire[0], fire[1]], 0.9, Math.trunc(h.x), t / 60);
    } else if (h.kind === "egg") {
      const shiver = Math.sin(t * 0.5) * 1.5, pts: number[] = [];
      for (let k = 0; k < 14; k++) { const an = (TAU * k) / 14; pts.push(x + Math.cos(an) * 17 + shiver, y + Math.sin(an) * 24 - 22); }
      inked(g, pts, 0xdb8c38, 1, 2.5);
      for (let k = 0; k < 4; k++) g.circle(x - 6 + 5 * k + shiver, y - 26 + 4 * ((k * 7) % 3), 3).fill({ color: 0x994d1f });
    } else {
      const ice = elementColors("ice"), glint = 0.6 + 0.4 * Math.sin(t * 0.1 + h.x);
      inked(g, [x, y - 78, x + 16, y - 34, x, y, x - 16, y - 34], ice[0], 0.9, 2.5);
      inked(g, [x, y - 78, x + 16, y - 34, x, y - 26], ice[1], 0.9, 2);
      g.circle(x - 4, y - 50, 3 * glint).fill({ color: 0xffffff, alpha: 0.9 });
    }
  }

  // ---- events -----------------------------------------------------------------------------------------------------------------------

  /** The burst of a bomb or a blink: a flash and a ring of fire spreading to its radius. */
  private burst(f: Graphics, a: Graphics, bu: Burst): void {
    const t = bu.age / BURST_LIFE, al = 1 - t, y = bu.y * Y_SCALE;
    const r = bu.radius * (0.35 + 0.65 * Math.min(t * 2, 1));
    floorWash(f, bu.x, y, r, bu.colors[0], 0.35 * al);
    floorWash(f, bu.x, y, r * 0.6, bu.colors[1], 0.5 * al);
    arcRing(f, bu.x, y, r, STYLE.ink, 0.6 * al, 6);
    arcRing(f, bu.x, y, r, bu.colors[1], al, 3);
    for (let k = 0; k < 6; k++) { const an = (TAU * k) / 6 + hash(bu.age, k); flame(a, bu.x + Math.cos(an) * r * 0.7, y + Math.sin(an) * r * 0.7 * Y_SCALE, 26 * (1 - t * 0.6), bu.colors, al, k, bu.age / 60); }
  }

  /** The Frost Beam: bright lines from point to point with a pulse at every bounce. */
  private beam(a: Graphics, bm: Beam): void {
    const t = bm.age / BEAM_LIFE, al = 1 - t, ice = elementColors("ice");
    for (let k = 2; k < bm.pts.length; k += 2) {
      const ax = bm.pts[k - 2], ay = bm.pts[k - 1] * Y_SCALE - 40, bx = bm.pts[k], by = bm.pts[k + 1] * Y_SCALE - 40;
      a.moveTo(ax, ay).lineTo(bx, by).stroke({ color: STYLE.ink, width: 12 * (1 - t * 0.5), alpha: 0.6 * al, cap: "round" });
      a.moveTo(ax, ay).lineTo(bx, by).stroke({ color: ice[0], width: 7 * (1 - t * 0.5), alpha: al, cap: "round" });
      a.moveTo(ax, ay).lineTo(bx, by).stroke({ color: 0xffffff, width: 2.5, alpha: al });
      a.circle(bx, by, 12 * (1 - t * 0.5)).fill({ color: ice[1], alpha: al });
    }
  }

  private cross(g: Graphics, x: number, y: number, size: number, color: number, al: number): void {
    g.moveTo(x, y - size).lineTo(x, y + size).stroke({ color: STYLE.ink, width: 4, alpha: 0.5 * al });
    g.moveTo(x - size * 0.7, y).lineTo(x + size * 0.7, y).stroke({ color: STYLE.ink, width: 4, alpha: 0.5 * al });
    g.moveTo(x, y - size).lineTo(x, y + size).stroke({ color, width: 2, alpha: al });
    g.moveTo(x - size * 0.7, y).lineTo(x + size * 0.7, y).stroke({ color, width: 2, alpha: al });
  }

  /** Party heals: a ring of light over the healed area with motes rising from its edge, and a column of light and a turning sparkle on each ally healed. */
  private wave(f: Graphics, a: Graphics, hw: HealWave): void {
    const t = hw.age / HEAL_WAVE_LIFE, al = 1 - t, y = hw.y * Y_SCALE;
    if (hw.radius <= 0) {
      const w = 16 * (1 - t * 0.5), height = HEAL_COLUMN_HEIGHT * Math.min(t * 3, 1);
      a.poly([hw.x - w, y, hw.x + w, y, hw.x + w * 0.4, y - height, hw.x - w * 0.4, y - height]).fill({ color: hw.colors[1], alpha: 0.3 * al });
      for (let k = 0; k < 4; k++) { const an = (TAU * k) / 4 + hw.age * 0.25; this.cross(a, hw.x + Math.cos(an) * w, y + Math.sin(an) * w * Y_SCALE - t * height, 4, hw.colors[1], al); }
      return;
    }
    const r = hw.radius * (0.25 + 0.75 * Math.min(t * 2.5, 1));
    floorWash(f, hw.x, y, r, hw.colors[0], 0.18 * al);
    arcRing(f, hw.x, y, r, STYLE.ink, 0.5 * al, 6);
    arcRing(f, hw.x, y, r, hw.colors[1], al, 3);
    arcRing(f, hw.x, y, r * 0.7, hw.colors[1], 0.4 * al, 2);
    for (let k = 0; k < 8; k++) { const an = (TAU * k) / 8 + 0.3; this.cross(a, hw.x + Math.cos(an) * r, y + Math.sin(an) * r * Y_SCALE - t * 34, 5 * (1 - t * 0.5), hw.colors[1], al); }
  }

  /** A Barrier breaking: a ring and facets flying outward. */
  private shard(a: Graphics, sh: Timed): void {
    const t = sh.age / BARRIER_BREAK_LIFE, cx = sh.x, cy = sh.y * Y_SCALE - 47;
    arcScreen(a, cx, cy, 22 + 34 * t, 0, TAU, lighten(STYLE.barrier, 0.3), 0.8 * (1 - t), 3);
    for (let k = 0; k < 8; k++) { const an = (TAU * k) / 8 + hash(k, 5), d = 10 + 34 * t; facet(a, cx + Math.cos(an) * d, cy + Math.sin(an) * d * Y_SCALE, 5 * (1 - t) + 1, lighten(STYLE.barrier, 0.2), 1 - t); }
  }

  /** Small bolts striking targets hit with a lightning buff's bonus damage. */
  private boltOf(a: Graphics, b: Timed): void {
    const L = elementColors("lightning"), al = 1 - b.age / BOLT_LIFE, tx = b.x, ty = b.y * Y_SCALE - 57;
    bolt(a, tx + 10, ty - 90, tx, ty, L[1], 3, al, b.age);
    facet(a, tx, ty, 8 * al, STYLE.flash, al * 0.7);
  }

  /** The flash left where a strike came down: a column of light, a bolt, or a glow on the floor; a meteor's ring and flames. */
  private sky(f: Graphics, a: Graphics, st: Sky): void {
    const al = 1 - st.age / SKY_STRIKE_LIFE, y = st.y * Y_SCALE, c = st.colors;
    floorWash(f, st.x, y, st.radius * 1.3, c[0], 0.35 * al);
    if (st.shape === "lightning") {
      bolt(a, st.x, y - 420, st.x, y, c[1], 5, al, st.age);
      bolt(a, st.x + 20, y - 420, st.x, y, c[0], 3, 0.7 * al, st.age + 5);
    } else if (st.shape === "meteor") {
      const t = st.age / SKY_STRIKE_LIFE;
      arcRing(f, st.x, y, st.radius * (0.6 + t), c[0], al, 4);
      for (let k = 0; k < 6; k++) { const an = (TAU * k) / 6; flame(a, st.x + Math.cos(an) * st.radius * 0.7, y + Math.sin(an) * st.radius * 0.7 * Y_SCALE, st.radius * 0.5, c, al, k, st.age / 60); }
    } else if (st.shape === "pillar") {
      const fall = Math.max(0, 1 - st.age / (SKY_STRIKE_LIFE * 0.5)), w = st.radius * (0.55 + 0.1 * st.rung) * (0.6 + 0.4 * al);
      a.poly([st.x - w, y, st.x + w, y, st.x + w * 0.6, y - 420 * (0.4 + 0.6 * fall), st.x - w * 0.6, y - 420 * (0.4 + 0.6 * fall)]).fill({ color: c[0], alpha: 0.35 * al });
      a.poly([st.x - w * 0.4, y, st.x + w * 0.4, y, st.x + w * 0.25, y - 420 * (0.4 + 0.6 * fall), st.x - w * 0.25, y - 420 * (0.4 + 0.6 * fall)]).fill({ color: c[1], alpha: 0.7 * al });
    }
  }

  // ---- the screen --------------------------------------------------------------------------------------------------------------------

  private drawScreen(fx: BossFx | undefined, v: { w: number; h: number; fx: number; fy: number; zoom: number }, made: { screen: number }): void {
    const g = this.screenG;
    g.clear();
    this.veilSprite.visible = false;
    const far = Math.hypot(v.w, v.h) * 1.2;
    const dark = !!fx && (fx.veil || fx.blizzard);
    if (fx?.unbound) { g.rect(0, 0, v.w, v.h).fill({ color: UNBOUND_LIGHT, alpha: UNBOUND_ALPHA * (0.8 + 0.2 * Math.sin(fx.tick * 0.09)) }); made.screen++; }
    if (dark && fx) {
      const blizzard = !!fx.blizzard && !fx.veil, clear = (blizzard ? BLIZZARD_CLEAR : VEIL_CLEAR) * v.zoom, col = blizzard ? BLIZZARD_COLOR : VEIL_COLOR;
      const key = `${blizzard}:${Math.round((clear / far) * 100)}`;
      if (key !== this.veilKey) { this.veilKey = key; this.veilSprite.texture = veilTexture(col, clear / far, blizzard ? BLIZZARD_ALPHA : VEIL_ALPHA); }
      this.veilSprite.visible = true;
      this.veilSprite.position.set(v.fx, v.fy - 40 * v.zoom);
      this.veilSprite.width = this.veilSprite.height = far * 2;
      made.screen++;
      if (blizzard) {
        for (let k = 0; k < 40; k++) {
          const an = k * 2.399 + fx.tick * 0.004, d = clear * (0.5 + 1.1 * (((k * 0.37 + fx.tick * 0.006) % 1 + 1) % 1));
          const sx = v.fx + Math.cos(an) * d, sy = v.fy - 40 * v.zoom + Math.sin(an) * 0.7 * d;
          g.moveTo(sx, sy).lineTo(sx - 34, sy + 12).stroke({ color: BLIZZARD_COLOR, width: 2, alpha: 0.5 });
        }
      } else {
        for (let k = 0; k < 30; k++) {
          const an = k * 2.399, d = clear * (0.4 + 1.2 * (((k * 0.37) % 1 + 1) % 1)), fall = (fx.tick * 0.6 + k * 53) % 220;
          g.circle(v.fx + Math.cos(an) * d, v.fy - 40 * v.zoom + Math.sin(an) * d * 0.7 - 110 + fall, 2).fill({ color: 0xbfb3cc, alpha: 0.45 });
        }
      }
    }
    if (this.hardWave > 0) {
      const fade = this.hardWave / HARD_WAVE_TICKS, pulse = 0.75 + 0.25 * Math.sin(this.hardWave * 0.35), band = 14;
      for (let k = 0; k < 8; k++) {
        const inset = k * band, al = HARD_WAVE_ALPHA * fade * pulse * (1 - k / 8), col = STYLE.health;
        g.rect(0, inset, v.w, band).fill({ color: col, alpha: al }).rect(0, v.h - inset - band, v.w, band).fill({ color: col, alpha: al });
        g.rect(inset, 0, band, v.h).fill({ color: col, alpha: al }).rect(v.w - inset - band, 0, band, v.h).fill({ color: col, alpha: al });
      }
      made.screen++;
    }
    // The doubles' whisper: the boss's next move over each double's head (Text objects pooled in the things layer).
    const ws = fx?.whispers ?? [];
    for (let i = 0; i < Math.max(ws.length, this.whisperTexts.length); i++) {
      let tx = this.whisperTexts[i];
      const w = ws[i];
      if (!w) { if (tx) tx.visible = false; continue; }
      if (!tx) { tx = new Text({ text: "", style: { fontFamily: "Cinzel, Georgia, serif", fontSize: 15, fill: WHISPER_COLOR, stroke: { color: STYLE.ink, width: 3 } } }); tx.anchor.set(0.5); this.whisperTexts.push(tx); this.things.addChild(tx); }
      if (tx.text !== w.text) tx.text = w.text;
      tx.visible = true; tx.alpha = 0.95 * w.grow;
      tx.position.set(w.x, w.y * Y_SCALE - 118 - 6 * Math.sin((fx?.tick ?? 0) * 0.12));
      tx.zIndex = 99999;
    }
  }
}
