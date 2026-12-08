// The look of a blow (impact_fx.gd): the burst, streak, dust, shockwave, speed lines, debris and per-element detonation of a hit, the scars and
// cracks it leaves on the floor, and the swing trail behind a weapon. Everything is drawn each frame into two retained Graphics (`floor` under
// the fighters, `air` over them), capped (MAX_*) and halved with Reduced effects. View only: it reads hit events and the weapon tip, never the sim.
import { Graphics } from "pixi.js";
import { STYLE, Y_SCALE } from "./style";
import { elementColors, type Pair } from "./palette";
import { LADDER, at } from "./effect_shapes";
import { TAU, arcRing, arcScreen, bolt, chip, clamp, crackStar, facet, flame, floorCrack, floorWash, ground, hash, inked, lerp, lighten, darken, mix, rock, rune, spike, star, star4, wedge } from "./gfx";
import type { FighterView, GameEvent } from "./contract";

const MAX_IMPACTS = 48, MAX_SCARS = 10, MAX_TRAILS = 24, TRAIL_SAMPLES = 10;
const SCAR_SECONDS = [0, 0, 2, 3.5, 5], AFTERMATH_SECONDS = [0, 0, 3, 6, 9];
const TRAIL_WIDTH = [5, 8, 12, 15, 19], TRAIL_TICKS = [5, 7, 9, 12, 15];
const BURST_POINTS = [0, 6, 9, 12, 14];
const BURST_RADIUS = 22, BURST_WAIST = 0.42, BURST_POP = 0.1, BURST_HOLD = 0.35;
const SCAR_RADIUS = 26, SCAR_FADE = 0.4, SCAR_CRACKS = 5, IMPACT_RING_REACH = 54, FLASH_RADIUS = 20;
const TRAIL_STEPS_SMALL = 4, TRAIL_STEPS = 6, TRAIL_TURN_STEP = 0.12, TRAIL_MAX_STEPS = 16, TRAIL_DEPTH = 0.22, TRAIL_BODY_ALPHA = 0.45, TRAIL_INK = 3, TRAIL_PIVOT = 0.6;
const STAGED_BURST = 0.6, STAGED_RING = 0.7, STAGED_CORE_ALPHA = 0.45;
const PHYSICAL = new Set(["blunt", "slash", "pierce"]);

type HitEvent = Extract<GameEvent, { type: "hit" }>;
interface Impact { x: number; y: number; cz: number; rung: number; type: string; ang: number; seed: number; age: number; life: number; colors: Pair; staged: boolean }
interface Scar { x: number; y: number; type: string; rung: number; age: number; life: number; seed: number; ang: number }
interface Trail { serial: number; rung: number; colors: Pair; pts: { gx: number; gy: number; tx: number; ty: number; tick: number }[]; px: number; py: number; live: boolean }

export class ImpactLook {
  readonly floor = new Graphics();
  readonly air = new Graphics();
  /** Reduced effects: half the pieces, no aftermath. */
  reduced = false;
  private impacts: Impact[] = [];
  private scars: Scar[] = [];
  private trails = new Map<number, Trail>();
  private tick = 0;
  /** Counts of what was made (the Hal feature and the tests read them). */
  made = { impacts: 0, scars: 0, trails: 0 };

  private cnt(n: number): number { return this.reduced ? Math.max(1, n >> 1) : n; }

  /** A hit event: the burst of the blow and, from rung 3, its scar. */
  addHit(e: HitEvent): void {
    if (e.blocked) return;
    const rung = clamp(e.rung ?? e.weight, 1, 5);
    const x = e.x / 100, y = (e.y / 100) * Y_SCALE;
    const type = e.element ?? "blunt";
    const colors: Pair = e.colors ?? elementColors(type);
    const ang = e.angle ?? 0;
    const seed = Math.abs(Math.floor(e.x / 700 + e.y / 1300 + rung * 3 + this.tick)) % 997;
    this.impacts.push({ x, y, cz: e.z, rung, type, ang, seed, age: 0, life: (at(LADDER.life, rung) / 60) * 1.15, colors, staged: !!e.staged });
    if (this.impacts.length > MAX_IMPACTS) { const k = this.impacts.findIndex((i) => i.rung <= 2); this.impacts.splice(k < 0 ? 0 : k, 1); }
    this.made.impacts++;
    const secs = SCAR_SECONDS[rung - 1];
    if (secs > 0 && !e.staged) this.addScar(x, y, type, rung, secs, ang, seed);
  }

  /** A Skill's aftermath: a decal that lingers where it struck, longer with the rung (none with Reduced effects). */
  addAftermath(x: number, y: number, type: string, rung: number, ang: number): void {
    const secs = this.reduced ? 0 : AFTERMATH_SECONDS[clamp(rung, 1, 5) - 1];
    if (secs <= 0) return;
    for (const s of this.scars) if (s.age < 0.5 && Math.hypot(s.x - x, (s.y - y) / Y_SCALE) < 40) { s.life = Math.max(s.life, s.age + secs); s.rung = Math.max(s.rung, rung); return; }
    this.addScar(x, y, type, rung, secs, ang, Math.abs(Math.floor(x / 7 + y / 13 + rung)) % 997);
  }

  private addScar(x: number, y: number, type: string, rung: number, secs: number, ang: number, seed: number): void {
    this.scars.push({ x, y, type, rung, age: 0, life: secs, seed, ang });
    if (this.scars.length > MAX_SCARS) this.scars.shift();
    this.made.scars++;
  }

  /**
   * A fighter's weapon this tick: `live` while a swing is in its active frames. `gx, gy` is the grip and `tx, ty` the tip, in px from the fighter's
   * feet; `fx, fy` the feet (effect space).
   */
  noteSwing(id: number, live: boolean, serial: number, rung: number, colors: Pair, fx: number, fy: number, gx: number, gy: number, tx: number, ty: number, headTop: number): void {
    let tr = this.trails.get(id);
    if (live) {
      if (!tr || tr.serial !== serial) {
        if (this.trails.size >= MAX_TRAILS) return;
        tr = { serial, rung: Math.max(1, rung), colors, pts: [], px: 0, py: -headTop * TRAIL_PIVOT, live: true };
        this.trails.set(id, tr);
        this.made.trails++;
      }
      tr.live = true; tr.px = 0; tr.py = -headTop * TRAIL_PIVOT;
      const last = tr.pts[tr.pts.length - 1];
      if (!last || last.tick !== this.tick) { tr.pts.push({ gx, gy, tx, ty, tick: this.tick }); if (tr.pts.length > TRAIL_SAMPLES) tr.pts.shift(); }
      void fx; void fy;
    } else if (tr) tr.live = false;
  }

  private defenders: FighterView[] = [];
  /** The fighters this frame: the ones guarding or blocking get their shield arc and parry shape. */
  setDefense(fs: readonly FighterView[]): void { this.defenders = fs.filter((f) => f.guard || f.parry); }

  /** `_draw_guard`: an inked bone arc on the floor in front of a guarding fighter; `_draw_parry`: a ring, flash or bubble round the body. */
  private drawDefense(f: Graphics, g: Graphics): void {
    for (const d of this.defenders) {
      const x = d.x / 100, y = (d.y / 100) * Y_SCALE;
      if (d.guard) {
        const pts: number[] = [];
        for (let k = 0; k <= 12; k++) { const a = d.guard.ang - d.guard.half + (2 * d.guard.half * k) / 12; pts.push(x + Math.cos(a) * d.guard.r, y + Math.sin(a) * d.guard.r * Y_SCALE); }
        f.poly(pts, false).stroke({ color: STYLE.ink, width: 10, alpha: 0.75, join: "round", cap: "round" });
        f.poly(pts, false).stroke({ color: STYLE.bone, width: 6, alpha: 0.95, join: "round", cap: "round" });
      }
      if (d.parry) {
        const head = 95 * d.size, r = head * 0.6, my = y - head * 0.55, fresh = d.parry.fresh, tk = this.tick;
        switch (d.parry.shape) {
          case "flash": {
            const col = 0xffd84a;
            facet(g, x, my, r, col, fresh ? 0.35 : 0.12); arcScreen(g, x, my, r, 0, TAU, col, 1, fresh ? 5 : 3);
            for (let k = 0; k < 4; k++) { const a = (TAU * k) / 4 + tk * 0.3, px = x + Math.cos(a) * r, py = my + Math.sin(a) * r; bolt(g, px, py, px + Math.cos(a) * 12, py + Math.sin(a) * 12, col, 2, 1, Math.floor(tk) + k); }
            break;
          }
          case "bubble": {
            const w = Math.sin(tk * 0.35) * 2, col = 0xa66cff;
            facet(g, x, my, r + 4 + w, col, 0.22); arcScreen(g, x, my, r + 4 + w, 0, TAU, col, 1, 3);
            arcScreen(g, x - r * 0.3, my - r * 0.3, r * 0.45, Math.PI * 1.05, Math.PI * 1.45, 0xffffff, 0.6, 2);
            break;
          }
          case "holy": arcScreen(g, x, my, r, 0, TAU, 0xf6e3a8, 0.9, 4); arcScreen(g, x, my, r * 0.8, 0, TAU, 0xffffff, 0.5, 2); break;
          default: arcScreen(g, x, my, r, 0, TAU, STYLE.parry, 1, 4);
        }
      }
    }
  }

  private motes: { kind: string; x: number; y: number; age: number; seed: number; size: number; color: number; facing: number }[] = [];
  private lastMoteTick = -1;
  /** `_race_effects`: embers off demons, bone dust off the dead-walking, a dragonkin's breath, the dust of a heavy footfall (halved and capped; none with Reduced effects). */
  raceMotes(fs: readonly FighterView[], simTick: number): void {
    if (this.reduced || simTick === this.lastMoteTick) return;
    this.lastMoteTick = simTick;
    for (const f of fs) {
      if (!f.motes || f.flags.ko || this.motes.length > 120) continue;
      const size = clamp(f.size, 0.7, 2), x = f.x / 100, y = (f.y / 100) * Y_SCALE;
      const add = (kind: string, color: number, sz = size) => this.motes.push({ kind, x, y, age: 0, seed: simTick * 7 + f.id * 13, size: sz, color, facing: f.facing });
      const foot = f.moving && simTick % 18 === 0;
      if (foot && f.motes.dust > 0) add("dust", mix(STYLE.stoneLight, STYLE.bone, 0), f.motes.dust * size);
      if (f.motes.kind === "embers" && (simTick + f.id) % 5 === 0) add("embers", f.motes.color);
      else if (f.motes.kind === "bone_dust" && (foot || (!f.moving && simTick % 90 === 0))) add("bone_dust", f.motes.color);
      else if (f.motes.kind === "breath" && (simTick + f.id * 37) % 110 === 0) add("breath", f.motes.color);
    }
  }
  private drawMotes(g: Graphics): void {
    const LIFE: Record<string, number> = { dust: 26, embers: 50, bone_dust: 34, breath: 40 };
    for (const m of this.motes) {
      const t = m.age / (LIFE[m.kind] ?? 30) , fade = 1 - t, head = 95 * m.size;
      switch (m.kind) {
        case "dust": for (let k = 0; k < 3; k++) facet(g, m.x + (k === 0 ? -1 : k === 1 ? 1 : 0) * (8 + 22 * t) * m.size, m.y - 3 - 6 * t, (5 + 9 * t) * m.size, m.color, 0.45 * fade * fade); break;
        case "embers": { const x = m.x + (hash(m.seed, 3) - 0.5) * 30 * m.size + Math.sin(m.age * 0.2 + m.seed) * 4, y = m.y - head * (0.3 + 0.5 * hash(m.seed, 5)) - 40 * t; facet(g, x, y, 2.5 * (1 - 0.5 * t), m.color, fade); facet(g, x, y, 5 * (1 - 0.5 * t), m.color, 0.25 * fade); break; }
        case "bone_dust": for (let k = 0; k < 4; k++) facet(g, m.x + (hash(m.seed, k) - 0.5) * 36 * m.size, m.y - head * 0.6 * (1 - t) - 2, 1.8, m.color, 0.9 * fade); facet(g, m.x, m.y - 2, (6 + 10 * t) * m.size, m.color, 0.18 * fade); break;
        default: { const a = (m.facing * Math.PI) / 4; facet(g, m.x + Math.cos(a) * (12 + 26 * t) * m.size, m.y - head * 0.88 + Math.sin(a) * Y_SCALE * (12 + 26 * t) * m.size - 8 * t, (3 + 8 * t) * m.size, m.color, 0.4 * fade); }
      }
    }
  }

  update(dt: number): void {
    this.tick += dt * 60;
    for (const m of this.motes) m.age += dt * 60;
    this.motes = this.motes.filter((m) => m.age < ({ dust: 26, embers: 50, bone_dust: 34, breath: 40 } as Record<string, number>)[m.kind]);
    for (const s of this.scars) s.age += dt;
    this.scars = this.scars.filter((s) => s.age < s.life);
    for (const i of this.impacts) i.age += dt;
    this.impacts = this.impacts.filter((i) => i.age < i.life);
    const f = this.floor, a = this.air;
    f.clear(); a.clear();
    for (const s of this.scars) this.drawScar(f, s);
    for (const i of this.impacts) this.drawImpact(f, a, i);
    this.drawDefense(f, a);
    this.drawMotes(a);
    for (const [id, tr] of this.trails) {
      const life = TRAIL_TICKS[tr.rung - 1];
      tr.pts = tr.pts.filter((p) => this.tick - p.tick < life);
      if (tr.pts.length === 0 && !tr.live) { this.trails.delete(id); continue; }
      this.drawSwing(a, tr, id);
    }
  }

  // --- the burst of one impact ---

  private drawImpact(f: Graphics, g: Graphics, im: Impact): void {
    const rung = im.rung, t = clamp(im.age / im.life, 0, 1), alpha = 1 - t, colors = im.colors;
    const size = at(LADDER.burst, rung) * (im.staged ? STAGED_BURST : 1);
    const reach = at(LADDER.ring, rung) * (im.staged ? STAGED_RING : 1);
    const core = im.staged ? colors[0] : STYLE.flash, coreA = im.staged ? STAGED_CORE_ALPHA : 1;
    const ax = Math.cos(im.ang), ay = Math.sin(im.ang) * Y_SCALE, al = Math.hypot(ax, ay) || 1;
    const along: P = [ax / al, ay / al];
    const ease = 1 - (1 - t) * (1 - t);
    const cx = im.x, cy = im.y - im.cz;
    if (rung >= 4) {
      this.shockwave(f, im.x, im.y, reach, t, colors);
      if (rung >= 5 && t > 0.3) this.shockwave(f, im.x, im.y, reach * 1.25, (t - 0.3) / 0.7, colors);
      this.speedLines(g, cx, cy, size, t, colors, core, coreA);
      this.debris(f, g, im.x, im.y, size, t, colors, im.seed);
    } else if (rung >= 2) arcRing(f, im.x, im.y, IMPACT_RING_REACH * reach * ease, colors[0], 0.75 * alpha, 2.5);
    if (rung >= 2) this.burst(g, cx, cy, BURST_RADIUS * size, BURST_POINTS[rung - 1], t, colors, im.seed, core, coreA);
    if (rung >= 3) { this.dust(f, im.x, im.y, size, t, im.seed); this.detonate(f, g, im, along, size, t); }
    if (rung >= 2) this.streak(g, cx, cy, along, size, t, colors);
    // every rung: chips thrown along the blow
    const chips = this.cnt(at(LADDER.chips, rung));
    for (let k = 0; k < chips; k++) {
      const sp = Math.atan2(along[1], along[0]) + (hash(k + im.seed, 11) - 0.5) * 2.4;
      const speed = 34 * (0.7 + 0.8 * hash(k + im.seed, 13)) * Math.sqrt(size);
      chip(g, cx + Math.cos(sp) * speed * ease, cy + Math.sin(sp) * speed * ease + 46 * t * t, (2.5 + 2 * hash(k, 17)) * (1 - 0.5 * t) * Math.sqrt(size), sp + t * 6, colors[k % 2], alpha);
    }
    if (rung < 2) {
      arcRing(f, im.x, im.y, IMPACT_RING_REACH * size * ease, colors[1], 0.55 * alpha, 3 * alpha + 1);
    }
    if (rung < 3) this.smallShape(f, g, im, along, size, t, alpha);
    // the white core of the first frames
    const ft = at(LADDER.flashTicks, rung), fl = this.reduced ? 0 : at(LADDER.flash, rung);
    if (fl > 0 && im.age * 60 < ft) {
      const k = 1 - (im.age * 60) / ft;
      star4(g, cx, cy, FLASH_RADIUS * size * 1.1, 0.3, Math.atan2(along[1], along[0]) + 0.785, core, coreA * fl * k, 2);
      facet(g, cx, cy, FLASH_RADIUS * size * 0.4, core, coreA * fl * k);
    }
  }

  /** Rung 1 and 2: a hammer's star, a blade's arc, a point's lines. */
  private smallShape(f: Graphics, g: Graphics, im: Impact, along: P, size: number, t: number, alpha: number): void {
    const colors = im.colors, cx = im.x, cy = im.y - im.cz, a = Math.atan2(along[1], along[0]);
    switch (im.type) {
      case "slash": {
        const r = (20 + 8 * t) * size, ox = cx - along[0] * 6, oy = cy - along[1] * 6;
        arcScreen(g, ox, oy, r, a - 1.2, a + 1.2, STYLE.ink, 0.7 * alpha, 7);
        arcScreen(g, ox, oy, r, a - 1.2, a + 1.2, colors[1], alpha, 3.5);
        break;
      }
      case "pierce":
        for (let k = 0; k < 3; k++) {
          const sx = cx - along[1] * (k - 1) * 6 + along[0] * (4 + 18 * t), sy = cy + along[0] * (k - 1) * 6 + along[1] * (4 + 18 * t);
          g.moveTo(sx, sy).lineTo(sx + along[0] * 16 * size, sy + along[1] * 16 * size).stroke({ color: STYLE.ink, width: 4, alpha: 0.6 * alpha });
          g.moveTo(sx, sy).lineTo(sx + along[0] * 16 * size, sy + along[1] * 16 * size).stroke({ color: colors[1], width: 2, alpha });
        }
        break;
      case "thorns": case "nature": {
        const green = elementColors("nature");
        for (let k = 0; k < 8; k++) {
          const ang = (TAU * k) / 8 + hash(k, 5) * 0.3, d = 8 + 16 * t, [bx, by] = ground(im.x, im.y, Math.cos(ang) * d, Math.sin(ang) * d);
          spike(g, bx, by, 3, (14 + 10 * hash(k, 2)) * (1 - 0.4 * t), (hash(k, 3) - 0.5) * 10, mix(STYLE.stoneDark, green[0], 0.6), green[1], alpha);
        }
        break;
      }
      case "blunt":
        arcRing(f, im.x, im.y, (14 + 40 * t) * size, colors[0], 0.6 * alpha, 4);
        star(g, cx, cy, (10 + 14 * t) * size, 6, colors, alpha, im.seed);
        break;
      default:
        facet(g, cx, cy, (8 + 20 * t) * size, colors[0], 0.3 * alpha);
        star(g, cx, cy, (8 + 16 * t) * size, 8, colors, alpha, im.seed);
    }
  }

  /** Rung 2+: a jagged inked burst of uneven points in the glow, its core inside; pops out in two or three frames, holds, draws in. */
  private burst(g: Graphics, cx: number, cy: number, r: number, points: number, t: number, c: Pair, seed: number, core: number, coreA: number): void {
    const pop = Math.min(t / BURST_POP, 1), close = clamp((t - BURST_HOLD) / (1 - BURST_HOLD), 0, 1);
    const radius = r * (0.55 + 0.45 * pop) * (1 - 0.75 * close), alpha = 1 - close * close;
    if (radius < 2 || alpha <= 0.02 || points < 2) return;
    const turn = hash(seed, 31) * TAU, outer: number[] = [], inner: number[] = [];
    for (let k = 0; k < points * 2; k++) {
      const a = turn + (TAU * k) / (points * 2), tip = k % 2 === 0, d = tip ? 0.7 + 0.5 * hash(seed + k, 33) : BURST_WAIST;
      outer.push(cx + Math.cos(a) * radius * d, cy + Math.sin(a) * 0.85 * radius * d);
      inner.push(cx + Math.cos(a) * radius * d * (tip ? 0.45 : 0.6), cy + Math.sin(a) * 0.85 * radius * d * (tip ? 0.45 : 0.6));
    }
    inked(g, outer, c[0], alpha, 3);
    g.poly(inner).fill({ color: c[1], alpha });
    facet(g, cx, cy, radius * 0.22, core, coreA * alpha);
  }

  /** Rung 2: a tapered inked streak shot through the target along the blow, two thin ones beside it. */
  private streak(g: Graphics, cx: number, cy: number, along: P, size: number, t: number, c: Pair): void {
    const head = Math.min(t * 3.5, 1), tail = clamp((t - 0.15) * 1.6, 0, 1);
    if (head <= tail) return;
    const length = 58 * size;
    for (let s = 0; s < 3; s++) {
      const turn = (s - 1) * 0.42, ca = Math.cos(turn), sa = Math.sin(turn);
      const dir: P = [along[0] * ca - along[1] * sa, along[0] * sa + along[1] * ca];
      const w = 9 * Math.sqrt(size) * (s === 1 ? 1 : 0.45) * (1 - tail), k = s === 1 ? 1 : 0.7;
      const ox = cx - along[0] * 8, oy = cy - along[1] * 8;
      wedge(g, ox + dir[0] * length * tail, oy + dir[1] * length * tail, ox + dir[0] * length * head * k, oy + dir[1] * length * head * k, w, c[1], 0.95 * (1 - tail), 2);
    }
  }

  /** Rung 3+: dust rolling out over the floor. */
  private dust(f: Graphics, x: number, y: number, size: number, t: number, seed: number): void {
    const col = mix(STYLE.stoneLight, STYLE.bone, 0.35), ease = 1 - (1 - t) * (1 - t);
    for (let k = 0, n = this.cnt(6); k < n; k++) {
      const ang = (TAU * (k + hash(k + seed, 41))) / 6, d = 46 * Math.sqrt(size) * (0.4 + 0.8 * ease);
      const [px, py] = ground(x, y, Math.cos(ang) * d, Math.sin(ang) * d);
      facet(f, px, py - 10 * t * size, (7 + 6 * hash(k, 43)) * Math.sqrt(size) * (0.6 + 0.8 * t), col, 0.4 * (1 - t));
    }
  }

  /** Rung 4+: a big inked shockwave over the floor, fast then slowing. */
  private shockwave(f: Graphics, x: number, y: number, reach: number, t: number, c: Pair): void {
    if (t <= 0 || t >= 1) return;
    const ease = 1 - Math.pow(1 - t, 3), radius = IMPACT_RING_REACH * reach * (0.2 + 0.8 * ease), fade = 1 - t;
    floorWash(f, x, y, radius, c[0], 0.22 * fade);
    arcRing(f, x, y, radius, STYLE.ink, 0.75 * fade, 9 * fade + 2);
    arcRing(f, x, y, radius, c[0], fade, 5 * fade + 1);
    arcRing(f, x, y, radius - 1, c[1], fade, 1.5);
  }

  /** Rung 4+: radial speed lines out of the chest in the first part of the burst. */
  private speedLines(g: Graphics, cx: number, cy: number, size: number, t: number, c: Pair, core: number, coreA: number): void {
    const u = t / 0.45;
    if (u >= 1) return;
    const fade = 1 - u;
    for (let k = 0, n = this.cnt(12); k < n; k++) {
      const ang = (TAU * (k + 0.5 * hash(k, 51))) / 12, dx = Math.cos(ang), dy = Math.sin(ang) * Y_SCALE;
      const near = BURST_RADIUS * size * (0.9 + 1.2 * u), far = near + 40 * Math.sqrt(size) * (0.6 + 0.6 * hash(k, 53)) * fade;
      const w = 3.5 * Math.sqrt(size) * fade, sx = -dy * w, sy = dx * w;
      inked(g, [cx + dx * near, cy + dy * near, cx + dx * far + sx, cy + dy * far + sy, cx + dx * far - sx, cy + dy * far - sy], k % 2 === 0 ? c[1] : core, k % 2 === 0 ? fade : coreA * fade, 1.5);
    }
  }

  /** Rung 4+: rocks thrown up from the floor, arcing out and falling back, each with its shadow. */
  private debris(f: Graphics, g: Graphics, x: number, y: number, size: number, t: number, c: Pair, seed: number): void {
    for (let k = 0, n = this.cnt(8); k < n; k++) {
      const ang = (TAU * (k + 0.6 * hash(k + seed, 61))) / 8, out = 70 * Math.sqrt(size) * (0.5 + 0.7 * hash(k, 63));
      const [fx, fy] = ground(x, y, Math.cos(ang) * out * t, Math.sin(ang) * out * t);
      const lift = 70 * Math.sqrt(size) * (0.6 + 0.6 * hash(k, 65)) * 4 * t * (1 - t), r = (3.5 + 3 * hash(k, 67)) * Math.sqrt(size);
      const a = t < 0.8 ? 1 : (1 - t) * 5;
      f.ellipse(fx, fy, r * 0.9, r * 0.9 * Y_SCALE).fill({ color: STYLE.ink, alpha: 0.3 * a });
      rock(g, fx, fy - lift, r, t * 9 + k, c, a, k + seed);
    }
  }

  // --- element detonations (rung 3 and up) ---

  private detonate(f: Graphics, g: Graphics, im: Impact, along: P, size: number, t: number): void {
    const c = im.colors, alpha = 1 - t, ease = 1 - (1 - t) * (1 - t), cx = im.x, cy = im.y - im.cz, seed = im.seed, aAng = Math.atan2(along[1], along[0]);
    const clock = this.tick / 60;
    switch (im.type) {
      case "fire": {
        const ball = (14 + 26 * ease) * size * 0.7;
        facet(g, cx, cy, ball, c[0], 0.55 * alpha); facet(g, cx, cy, ball * 0.6, c[1], 0.8 * alpha * alpha);
        for (let k = 0, n = this.cnt(7); k < n; k++) {
          const ang = (TAU * (k + hash(k + seed, 71))) / 7, [fx, fy] = ground(im.x, im.y, Math.cos(ang) * (14 + 24 * ease) * size * 0.6, Math.sin(ang) * (14 + 24 * ease) * size * 0.6);
          flame(g, fx, fy, (16 + 10 * hash(k, 73)) * size * 0.55 * (1 - 0.7 * t), c, alpha, k + seed, clock);
        }
        for (let k = 0, n = this.cnt(10); k < n; k++) {
          const ang = -Math.PI / 2 + (hash(k + seed, 75) - 0.5) * 2.4, d = (20 + 60 * hash(k, 77)) * ease * size * 0.6;
          chip(g, cx + Math.cos(ang) * d, cy + Math.sin(ang) * d, 2.2 * (1 - t) + 0.6, t * 8 + k, lighten(c[1], 0.3), alpha);
        }
        break;
      }
      case "ice": {
        for (let k = 0, n = this.cnt(10); k < n; k++) {
          const ang = (TAU * (k + 0.5 * hash(k + seed, 81))) / 10, dx = Math.cos(ang), dy = Math.sin(ang) * Y_SCALE, d = (10 + 70 * ease) * size * 0.6;
          const px = cx + dx * d, py = cy + dy * d + 30 * t * t, long = (9 + 7 * hash(k, 83)) * Math.sqrt(size) * (1 - 0.5 * t), sx = -dy * long * 0.28, sy = dx * long * 0.28;
          inked(g, [px + dx * long, py + dy * long, px + sx, py + sy, px - dx * long * 0.5, py - dy * long * 0.5, px - sx, py - sy], mix(c[0], c[1], 0.4 * hash(k, 85)), alpha, 1.5);
        }
        for (let k = 0, n = this.cnt(6); k < n; k++) {
          const ang = (TAU * (k + 0.3)) / 6, [bx, by] = ground(im.x, im.y, Math.cos(ang) * 20 * size * 0.6, Math.sin(ang) * 20 * size * 0.6);
          spike(g, bx, by, 4 * Math.sqrt(size), (18 + 12 * hash(k, 87)) * Math.sqrt(size) * Math.min(t * 5, 1) * alpha, (hash(k, 89) - 0.5) * 8 + Math.cos(ang) * 6, c[0], c[1], alpha);
        }
        break;
      }
      case "lightning": {
        const strike = Math.floor(im.age * 30) * 7 + seed;
        facet(g, cx, cy, 12 * size * 0.6 * alpha, c[1], alpha);
        for (let k = 0, n = this.cnt(5); k < n; k++) {
          const ang = (TAU * (k + hash(k + seed, 91))) / 5, dx = Math.cos(ang), dy = Math.sin(ang) * Y_SCALE, d = (40 + 40 * hash(k, 93)) * size * 0.7;
          const tx = cx + dx * d, ty = cy + dy * d;
          bolt(g, cx, cy, tx, ty, STYLE.ink, 5, 0.8 * alpha, strike + k); bolt(g, cx, cy, tx, ty, c[1], 2, alpha, strike + k);
          const fx = lerp(tx, cx, 0.45), fy = lerp(ty, cy, 0.45), rot = k % 2 === 0 ? 0.8 : -0.8;
          bolt(g, fx, fy, fx + (dx * Math.cos(rot) - dy * Math.sin(rot)) * 24 * size * 0.6, fy + (dx * Math.sin(rot) + dy * Math.cos(rot)) * 24 * size * 0.6, c[0], 1.5, alpha, strike + k + 11);
        }
        break;
      }
      case "arcane": {
        const r0 = 46 * size * 0.7, r = t < 0.35 ? r0 * (1 - (0.7 * t) / 0.35) : r0 * (0.3 + (1.4 * (t - 0.35)) / 0.65);
        rune(f, im.x, im.y, r, c, alpha, seed * 9 + Math.floor(t * 30));
        if (t >= 0.3 && t < 0.55) star4(g, cx, cy, 30 * size * 0.6 * (1 - (t - 0.3) * 3), 0.25, 0, c[1], 0.9, 2);
        break;
      }
      case "holy": case "sacred": {
        const w = 20 * Math.sqrt(size) * (1 - t), top = im.y - 150 * size * 0.6 * Math.min(t * 4, 1);
        inked(g, [im.x - w, im.y, im.x - w * 0.3, top, im.x + w * 0.3, top, im.x + w, im.y], c[0], 0.55 * alpha, 2);
        g.poly([im.x - w * 0.4, im.y, im.x, top, im.x + w * 0.4, im.y]).fill({ color: c[1], alpha: 0.9 * alpha });
        star4(g, cx, cy, 44 * size * 0.6 * (1 - t), 0.12, 0, c[1], alpha, 2);
        break;
      }
      case "nature": {
        for (let k = 0, n = this.cnt(7); k < n; k++) {
          const ang = aAng + (hash(k + seed, 101) - 0.5) * 3, dx = Math.cos(ang), dy = Math.sin(ang), d = (12 + 60 * ease) * size * 0.6;
          const px = cx + dx * d, py = cy + dy * d + 26 * t * t, long = 10 * Math.sqrt(size);
          g.moveTo(px - dx * long, py - dy * long).lineTo(px + dx * long, py + dy * long).stroke({ color: STYLE.ink, width: 4, alpha: 0.8 * alpha });
          g.moveTo(px - dx * long, py - dy * long).lineTo(px + dx * long, py + dy * long).stroke({ color: mix(STYLE.stoneLight, c[0], 0.5), width: 2, alpha });
        }
        for (let k = 0, n = this.cnt(9); k < n; k++) {
          const ang = TAU * hash(k + seed, 103), d = (16 + 46 * ease) * size * 0.6;
          const px = cx + Math.cos(ang) * d + Math.sin(this.tick * 0.25 + k) * 6, py = cy + Math.sin(ang) * 0.6 * d + 40 * t * t, r = 5 * Math.sqrt(size), tr = this.tick * 0.15 + k;
          const dx = Math.cos(tr) * r, dy = Math.sin(tr) * r;
          inked(g, [px + dx, py + dy, px - dy * 0.4, py + dx * 0.4, px - dx, py - dy, px + dy * 0.4, py - dx * 0.4], c[k % 2], alpha, 1);
        }
        break;
      }
      case "ki": {
        for (let ring = 0; ring < 2; ring++) {
          const u = clamp(t * 1.4 - ring * 0.25, 0, 1);
          if (u > 0 && u < 1) arcScreen(g, cx, cy, (16 + 50 * u) * size * 0.6, 0, TAU, c[ring], 1 - u, 3);
        }
        for (let k = 0, n = this.cnt(8); k < n; k++) {
          const a = (TAU * k) / 8 + seed * 0.1, dx = Math.cos(a), dy = Math.sin(a), d = (18 + 44 * ease) * size * 0.6, px = cx + dx * d, py = cy + dy * d, L = 10 * Math.sqrt(size);
          inked(g, [px + dx * L, py + dy * L, px - dy * 3.5, py + dx * 3.5, px - dx * 4, py - dy * 4, px + dy * 3.5, py - dx * 3.5], c[1], alpha, 1.5);
        }
        break;
      }
      case "slash": {
        const a = aAng + Math.PI / 2;
        for (let s = 0; s < 2; s++) {
          const radius = (34 + 12 * t) * size * (1 - 0.25 * s), ox = cx - along[0] * (14 + 8 * s), oy = cy - along[1] * (14 + 8 * s), sweep = 1.1 + 0.4 * Math.min(t * 5, 1);
          arcScreen(g, ox, oy, radius, a - sweep, a + sweep, STYLE.ink, 0.8 * alpha, 10 - 4 * s);
          arcScreen(g, ox, oy, radius, a - sweep, a + sweep, c[s], alpha, 5 - 2 * s);
          arcScreen(g, ox, oy, radius, a - sweep * 0.8, a + sweep * 0.8, STYLE.flash, alpha, 1.5);
        }
        break;
      }
      case "pierce": {
        const length = (40 + 60 * ease) * size * 0.7, w = 7 * Math.sqrt(size) * alpha, fx = cx - along[0] * 20, fy = cy - along[1] * 20, tx = cx + along[0] * length, ty = cy + along[1] * length;
        const nx = -along[1] * w, ny = along[0] * w;
        inked(g, [fx, fy, lerp(fx, tx, 0.2) + nx, lerp(fy, ty, 0.2) + ny, tx, ty, lerp(fx, tx, 0.2) - nx, lerp(fy, ty, 0.2) - ny], c[1], alpha, 2);
        star4(g, tx, ty, 14 * Math.sqrt(size) * alpha, 0.3, aAng, c[0], alpha, 1.5);
        break;
      }
      default: {
        // blunt and the rest: the floor caves in a crater ring and chunks of it are thrown up
        const rr = (14 + 30 * ease) * size * 0.7;
        floorWash(f, im.x, im.y, rr, STYLE.ink, 0.35 * alpha);
        arcRing(f, im.x, im.y, rr, STYLE.ink, 0.7 * alpha, 4); arcRing(f, im.x, im.y, rr - 2, c[0], 0.8 * alpha, 2);
        for (let k = 0, n = this.cnt(6); k < n; k++) {
          const ang = (TAU * (k + 0.5 * hash(k + seed, 97))) / 6, [fx, fy] = ground(im.x, im.y, Math.cos(ang) * (12 + 36 * ease) * size * 0.6, Math.sin(ang) * (12 + 36 * ease) * size * 0.6);
          const lift = 34 * Math.sqrt(size) * (0.5 + 0.7 * hash(k, 99)) * 4 * t * (1 - t);
          rock(g, fx, fy - lift, (3.5 + 2.5 * hash(k, 95)) * Math.sqrt(size), t * 7 + k, c, alpha, k + seed);
        }
      }
    }
  }

  // --- scars on the floor ---

  private drawScar(g: Graphics, s: Scar): void {
    const t = s.age / s.life, alpha = t < 1 - SCAR_FADE ? 1 : (1 - t) / SCAR_FADE, r = SCAR_RADIUS * at(LADDER.ring, s.rung), c = elementColors(s.type), seed = s.seed;
    const x = s.x, y = s.y;
    switch (s.type) {
      case "fire": {
        floorWash(g, x, y, r, STYLE.ink, 0.55 * alpha);
        const heat = clamp(1 - t * 4, 0, 1);
        if (heat > 0) arcRing(g, x, y, r * 0.8, c[0], 0.6 * heat * alpha, 2);
        const burnt = mix(STYLE.ink, c[0], 0.25 + 0.5 * heat);
        for (let k = 0; k < 3; k++) {
          const a = (TAU * k) / 3 + seed, b = a + TAU / 3;
          g.moveTo(x + Math.cos(a) * r * 0.55, y + Math.sin(a) * r * 0.55 * Y_SCALE).lineTo(x + Math.cos(b) * r * 0.55, y + Math.sin(b) * r * 0.55 * Y_SCALE).stroke({ color: burnt, width: 2.5, alpha: 0.7 * alpha });
        }
        break;
      }
      case "lightning": {
        const ux = Math.cos(s.ang), uy = Math.sin(s.ang), heat = clamp(1 - t * 4, 0, 1);
        const mid: number[] = [], widths: number[] = [];
        for (let n = 0; n < 7; n++) {
          const u = n / 6 - 0.5, jag = (hash(n + seed, 141) - 0.5) * r * 0.5;
          mid.push(x + ux * r * 2.4 * u - uy * jag, y + (uy * r * 2.4 * u + ux * jag) * Y_SCALE);
          widths.push(3.2 * (1 - Math.abs(u)) + 0.6);
        }
        floorCrack(g, mid, widths, seed, c, alpha);
        if (heat > 0) g.poly(mid, false).stroke({ color: c[1], width: 2, alpha: heat * alpha });
        break;
      }
      case "poison": {
        const dry = 1 - 0.3 * t, wet = elementColors("nature");
        floorWash(g, x, y, r * dry, darken(wet[0], 0.5), 0.65 * alpha);
        for (let k = 0; k < 3; k++) {
          const a = (TAU * k) / 3 + seed, cx = x + Math.cos(a) * r * 0.6 * dry, cy = y + Math.sin(a) * r * 0.6 * dry * Y_SCALE;
          g.ellipse(cx, cy, r * 0.3 * dry, r * 0.3 * dry * Y_SCALE).fill({ color: darken(wet[0], 0.55), alpha: 0.45 * alpha });
        }
        arcRing(g, x, y, r * 0.9 * dry, wet[1], 0.7 * alpha, 2, Math.PI * 1.05, Math.PI * 1.7);
        break;
      }
      case "blunt": {
        floorWash(g, x, y, r * 0.85, STYLE.ink, 0.6 * alpha);
        g.ellipse(x, y, r * 0.45, r * 0.45 * Y_SCALE).fill({ color: STYLE.ink, alpha: 0.35 * alpha });
        arcRing(g, x, y, r * 0.8, lighten(STYLE.stoneLight, 0.25), 0.8 * alpha, 3, Math.PI * 1.05, Math.PI * 1.95);
        arcRing(g, x, y, r * 0.8, STYLE.ink, 0.7 * alpha, 3, Math.PI * 0.05, Math.PI * 0.95);
        crackStar(g, x, y, r * 1.4, seed, c, alpha, this.cnt(SCAR_CRACKS));
        break;
      }
      case "ice": {
        floorWash(g, x, y, r, c[1], 0.35 * alpha);
        arcRing(g, x, y, r, c[0], 0.5 * alpha, 1.5);
        for (let k = 0, n = this.cnt(5); k < n; k++) {
          const ang = (TAU * (k + hash(k + seed, 111))) / 5, [bx, by] = ground(x, y, Math.cos(ang) * r * 0.6 * hash(k, 113), Math.sin(ang) * r * 0.6 * hash(k, 113));
          spike(g, bx, by, 2.5, 7 + 5 * hash(k, 115), 0, c[0], c[1], alpha);
        }
        break;
      }
      case "holy": case "sacred": case "arcane": {
        const glow = clamp(1 - t * 3, 0, 1);
        let col = mix(STYLE.ink, c[0], 0.3 + 0.5 * glow);
        if (s.type !== "arcane") col = mix(STYLE.gracePale, c[1], 0.3 * glow);
        floorWash(g, x, y, r * 0.9, STYLE.ink, 0.3 * alpha);
        arcRing(g, x, y, r * 0.75, col, 0.7 * alpha, 2);
        if (s.type === "arcane") {
          for (let k = 0; k < 6; k++) {
            const a = (TAU * k) / 6 + seed, b = a + TAU / 3;
            g.moveTo(x + Math.cos(a) * r * 0.75, y + Math.sin(a) * r * 0.75 * Y_SCALE).lineTo(x + Math.cos(b) * r * 0.75, y + Math.sin(b) * r * 0.75 * Y_SCALE).stroke({ color: col, width: 1.5, alpha: 0.6 * alpha });
          }
        } else {
          g.moveTo(x, y - r * 0.6 * Y_SCALE).lineTo(x, y + r * 0.6 * Y_SCALE).stroke({ color: col, width: 3, alpha: 0.7 * alpha });
          g.moveTo(x - r * 0.45, y - r * 0.15 * Y_SCALE).lineTo(x + r * 0.45, y - r * 0.15 * Y_SCALE).stroke({ color: col, width: 3, alpha: 0.7 * alpha });
        }
        break;
      }
      default:
        floorWash(g, x, y, r * 0.6, STYLE.ink, 0.35 * alpha);
        crackStar(g, x, y, r * 1.3, seed, c, alpha, this.cnt(SCAR_CRACKS));
    }
    this.scarLip(g, x, y, r, t, alpha, c, seed);
  }

  /** The scar's lit lip (broken pale arcs on an ink edge) and its embers, which die out over the first part of its life. */
  private scarLip(g: Graphics, x: number, y: number, r: number, t: number, alpha: number, c: Pair, seed: number): void {
    const lip = mix(STYLE.stoneLight, c[1], 0.35);
    for (let k = 0; k < 5; k++) {
      const a0 = (TAU * (k + 0.3 * hash(k + seed, 161))) / 5, a1 = a0 + (TAU / 5) * (0.45 + 0.3 * hash(k + seed, 163)), rr = r * (0.92 + 0.16 * hash(k + seed, 165));
      arcRing(g, x, y, rr + 1, STYLE.ink, 0.6 * alpha, 3.5, a0, a1);
      arcRing(g, x, y, rr, lip, 0.9 * alpha, 2, a0, a1);
    }
    const heat = 1 - t / 0.5;
    if (heat <= 0) return;
    for (let k = 0, n = this.cnt(6); k < n; k++) {
      const ang = (TAU * (k + hash(k + seed, 167))) / 6, d = r * (0.5 + 0.5 * hash(k + seed, 169));
      chip(g, x + Math.cos(ang) * d, y + Math.sin(ang) * d * Y_SCALE - 6 * (1 - heat) * hash(k + seed, 171), 1.5 + 1.5 * heat, ang + t * 4, lighten(c[1], 0.25), heat * alpha);
    }
  }

  // --- swing trail ---

  /** A crescent between the grip's half and the tip, thickest and brightest where the weapon is now, an inked outer edge and a pale core. */
  private drawSwing(g: Graphics, tr: Trail, id: number): void {
    const f = this.fighterAt?.(id);
    if (!f || tr.pts.length < 2) return;
    const rung = tr.rung, life = TRAIL_TICKS[rung - 1], width = TRAIL_WIDTH[rung - 1];
    const minSteps = rung >= 3 ? TRAIL_STEPS : TRAIL_STEPS_SMALL;
    const tips: number[] = [], inner: number[] = [], fades: number[] = [];
    const orbit = (ax: number, ay: number, bx: number, by: number, u: number): [number, number] => {
      const ra = Math.hypot(ax - tr.px, ay - tr.py), rb = Math.hypot(bx - tr.px, by - tr.py), a0 = Math.atan2(ay - tr.py, ax - tr.px), a1 = Math.atan2(by - tr.py, bx - tr.px);
      let d = a1 - a0; while (d > Math.PI) d -= TAU; while (d < -Math.PI) d += TAU;
      return [tr.px + Math.cos(a0 + d * u) * lerp(ra, rb, u), tr.py + Math.sin(a0 + d * u) * lerp(ra, rb, u)];
    };
    const P = tr.pts;
    for (let k = 0; k < P.length; k++) {
      const p = P[k], qx = lerp(p.tx, p.gx, TRAIL_DEPTH), qy = lerp(p.ty, p.gy, TRAIL_DEPTH), fade = clamp(1 - (this.tick - p.tick) / life, 0, 1);
      if (k > 0) {
        const p0 = P[k - 1], q0x = lerp(p0.tx, p0.gx, TRAIL_DEPTH), q0y = lerp(p0.ty, p0.gy, TRAIL_DEPTH), f0 = clamp(1 - (this.tick - p0.tick) / life, 0, 1);
        let turn = Math.atan2(p.ty - tr.py, p.tx - tr.px) - Math.atan2(p0.ty - tr.py, p0.tx - tr.px);
        while (turn > Math.PI) turn -= TAU; while (turn < -Math.PI) turn += TAU;
        const steps = clamp(Math.ceil(Math.abs(turn) / TRAIL_TURN_STEP), minSteps, TRAIL_MAX_STEPS);
        for (let n = 1; n < steps; n++) {
          const u = n / steps, [ox, oy] = orbit(p0.tx, p0.ty, p.tx, p.ty, u), [ix, iy] = orbit(q0x, q0y, qx, qy, u);
          tips.push(f.x + ox, f.y + oy); inner.push(f.x + ix, f.y + iy); fades.push(lerp(f0, fade, u));
        }
      }
      tips.push(f.x + p.tx, f.y + p.ty); inner.push(f.x + qx, f.y + qy); fades.push(fade);
    }
    const n = fades.length;
    if (n < 2) return;
    const c = tr.colors;
    const strip = (a: number[], b: number[], ca: number, cb: number, aa: number, ab: number, bFade: boolean): void => {
      for (let k = 0; k < n - 1; k++) {
        const fa = fades[k], fb = fades[k + 1];
        const poly = [a[k * 2], a[k * 2 + 1], a[k * 2 + 2], a[k * 2 + 3], b[k * 2 + 2], b[k * 2 + 3], b[k * 2], b[k * 2 + 1]];
        const al = (aa * fa + aa * fb) / 2, bl = bFade ? (ab * fa + ab * fb) / 2 : ab;
        g.poly(poly).fill({ color: mix(ca, cb, 0.5), alpha: (al + bl) / 2 });
      }
    };
    if (rung >= 3) strip(tips, inner, c[1], c[0], TRAIL_BODY_ALPHA, 0, true);
    const edges = (w: number): [number[], number[]] => {
      const A: number[] = [], B: number[] = [];
      for (let k = 0; k < n; k++) {
        const pr = Math.max(k - 1, 0), nx = Math.min(k + 1, n - 1);
        let dx = tips[nx * 2] - tips[pr * 2], dy = tips[nx * 2 + 1] - tips[pr * 2 + 1];
        const l = Math.hypot(dx, dy) || 1; dx /= l; dy /= l;
        const half = w * 0.5 * fades[k] * (0.1 + (0.9 * k) / (n - 1));
        A.push(tips[k * 2] - dy * half, tips[k * 2 + 1] + dx * half); B.push(tips[k * 2] + dy * half, tips[k * 2 + 1] - dx * half);
      }
      return [A, B];
    };
    for (const [w, col, al] of [[width + TRAIL_INK, STYLE.ink, 0.9], [width, c[1], 1], [Math.max(width * 0.35, 1), STYLE.flash, 1]] as [number, number, number][]) {
      const [A, B] = edges(w);
      strip(A, B, col, col, al, al, true);
    }
  }

  /** Where a fighter stands (effect space), set by the renderer so the trail follows it. */
  fighterAt: ((id: number) => { x: number; y: number } | undefined) | null = null;
}

type P = [number, number];
export { PHYSICAL, MAX_TRAILS };
