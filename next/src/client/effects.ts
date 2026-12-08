// Effects: hit sparks, bursts, projectiles with trails, ground telegraphs, floating numbers, screen shake and hit stop.
// View-side only: the sim reports events, this plays their look (art/style/effects.tres decides the element looks; the table below is
// its small port). Particles are pooled sprites of one soft dot, additive, so a crowd of hits costs one texture.
import { Container, Graphics, Rectangle, Sprite, Text, Texture, type TextStyleOptions } from "pixi.js";
import type { AssetStore } from "./assets";
import type { GameEvent, GroundShapeView, ProjectileView } from "./contract";
import { FACING_UNIT } from "./iso";
import { STYLE, Y_SCALE } from "./style";
import { elementColors } from "./palette";
import { LADDER, at, drawGroundProjectile, drawProjectile, drawSkillFx, GROUND_SHAPES } from "./effect_shapes";
import { ImpactLook } from "./impact_look";
import { SkillStages } from "./skill_stages";

interface Particle { s: Sprite; vx: number; vy: number; vz: number; life: number; max: number; grow: number; gravity: number; fade: number }
interface FloatText { t: Text; vy: number; life: number; max: number; x: number; y: number }

/** The glow color of an element (ArtStyle: blunt, slash, pierce, arcane, holy, fire, nature, ice, sacred, lightning, ki; older client names map over). */
const ELEMENT_COLOR = new Proxy({} as Record<string, number>, { get: (_t, k: string) => elementColors(k)[0] });

function dotTexture(): Texture {
  const c = document.createElement("canvas");
  c.width = c.height = 64;
  const g = c.getContext("2d")!;
  const grad = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  grad.addColorStop(0, "rgba(255,255,255,1)");
  grad.addColorStop(0.35, "rgba(255,255,255,0.8)");
  grad.addColorStop(1, "rgba(255,255,255,0)");
  g.fillStyle = grad;
  g.fillRect(0, 0, 64, 64);
  return Texture.from(c);
}

const numberStyle = (color: number, size: number): TextStyleOptions => ({
  fontFamily: "Cinzel, Georgia, serif", fontWeight: "700", fontSize: size, fill: color,
  stroke: { color: STYLE.ink, width: 4, join: "round" },
});

/** Familiar art (tools/gen_familiar_art.py, as the Godot ArenaView): 4 frames by 5 rows (E, NE/SE, N/S...), the model's center in a cell, its file pixels per screen pixel, ticks a frame, the radius each look is built for. */
const FAMILIAR_CENTER: [number, number] = [36, 40];
const FAMILIAR_ART_RES = 3, FAMILIAR_FRAMES = 4, FAMILIAR_FRAME_SECONDS = 0.1, FAMILIAR_HALO = 1.12, FAMILIAR_TINT = 0.55, FAMILIAR_ELEMENT = 0.7;
const FAMILIAR_RADIUS: Record<string, number> = { owl: 14, raven: 14, phoenix: 18, wisp: 12, serpent: 14, dragon: 26, tome: 16, bear: 24, cat: 12, fox: 22, wolf: 14, salamander: 14 };
const FLYING_FAMILIARS = new Set(["owl", "raven", "phoenix", "wisp", "serpent", "dragon", "tome"]);
const FAMILIAR_ROW = [2, 1, 0, 1, 2, 3, 4, 3];
const lerpColor = (a: number, b: number, t: number): number => {
  const ch = (c: number, sh: number) => (c >> sh) & 255;
  const m = (sh: number) => Math.round(ch(a, sh) + (ch(b, sh) - ch(a, sh)) * t);
  return (m(16) << 16) | (m(8) << 8) | m(0);
};

export class Effects {
  /** The art store the familiars' sheets come from (set by the renderer). */
  assets: AssetStore | null = null;
  private familiarCuts = new Map<string, Texture>();
  private familiarFrame(look: string, row: number, frame: number): Texture {
    const sheet = this.assets?.tex(`familiars/${look}`);
    if (!sheet || sheet === Texture.EMPTY) return Texture.EMPTY;
    const key = `${look}:${row}:${frame}:${sheet.uid}`;
    let t = this.familiarCuts.get(key);
    if (!t) {
      const cell = sheet.frame.width / FAMILIAR_FRAMES;
      t = new Texture({ source: sheet.source, frame: new Rectangle(sheet.frame.x + frame * cell, sheet.frame.y + row * cell, cell, cell) });
      this.familiarCuts.set(key, t);
    }
    return t;
  }

  /** Drawn above the fighters (sparks, numbers). */
  readonly top = new Container();
  /** Drawn on the floor under the fighters (telegraphs, rings). */
  readonly floor = new Container();
  /** Projectiles are sorted with the fighters by the renderer. */
  readonly projectileLayer = new Container();
  shake = 0;
  /** The zoom-in (percent) and the screen dim (0..1) of a rung 4 or 5 blow; they fall away by themselves. The renderer may read them. */
  punch = 0;
  dim = 0;
  private fxList: { g: Graphics; life: number; max: number; kind: string; shape: string; colors: readonly [number, number]; size: number; rung: number; angle: number }[] = [];
  /** Seconds of frozen time the renderer should apply (hit stop); the sim is never paused by this. */
  hitStop = 0;
  private dot = dotTexture();
  private particles: Particle[] = [];
  private free: Sprite[] = [];
  private texts: FloatText[] = [];
  private textFree: Text[] = [];
  private projSprites = new Map<number, { s: Sprite; trail: Sprite[]; hist: [number, number][]; shape: Graphics; born: number; model?: Sprite; halo?: Sprite }>();
  private clock = 0;
  private groundG = new Graphics();
  private rings: { g: Graphics; life: number; max: number; r: number; color: number }[] = [];
  reducedEffects = false;
  /** The blow's burst, scars and swing trails (impact_fx.gd): its floor part sits under the fighters, its air part over them. */
  readonly look = new ImpactLook();
  /** Skill staging: cast marks, Super gather and release, the stages, aftermath, the sky wash. */
  readonly stages = new SkillStages(this.look);

  constructor() {
    this.floor.addChild(this.groundG, this.look.floor, this.stages.floor);
    this.top.addChild(this.look.air, this.stages.air);
  }

  private spawn(x: number, y: number, z: number, color: number, size: number, vx: number, vy: number, vz: number, life: number, grow = 0, gravity = 0): void {
    if (this.particles.length > 900) return;
    const s = this.free.pop() ?? new Sprite({ texture: this.dot, anchor: 0.5 });
    s.blendMode = "add";
    s.tint = color;
    s.alpha = 1;
    s.scale.set(size / 64);
    s.visible = true;
    s.position.set(x, y - z);
    this.top.addChild(s);
    this.particles.push({ s, vx, vy, vz, life, max: life, grow, gravity, fade: 1 });
    (s as any)._z = z;
  }

  /** Plays one event's look. Positions arrive in sim units. */
  play(e: GameEvent): void {
    switch (e.type) {
      case "hit": {
        const x = e.x / 100, y = (e.y / 100) * Y_SCALE;
        const color = ELEMENT_COLOR[e.element ?? "physical"] ?? 0xffffff;
        const heavy = Math.min(5, Math.max(1, e.rung ?? e.weight));
        const n = e.blocked ? (this.reducedEffects ? 3 : at(LADDER.chips, heavy)) : 0;
        const core = elementColors(e.element)[1];
        if (!e.blocked) { this.look.reduced = this.reducedEffects; this.look.addHit(e); }
        for (let i = 0; i < n; i++) {
          const a = Math.random() * Math.PI * 2, sp = 60 + Math.random() * 120 * (0.6 + heavy * 0.2);
          this.spawn(x, y, e.z + 20, i % 3 === 0 ? core : color, 6 + Math.random() * 6, Math.cos(a) * sp, Math.sin(a) * sp * 0.6, 30 + Math.random() * 90, 0.25 + Math.random() * 0.2, -6, 300);
        }
        this.spawn(x, y, e.z + 22, e.blocked ? STYLE.element.frost : STYLE.flash, (26 + heavy * 8) * at(LADDER.burst, heavy), 0, 0, 0, 0.12, 120);
        if (e.blocked) this.ring(x, y, (14 + heavy * 6) * at(LADDER.ring, heavy), color, 0.22 + at(LADDER.life, heavy) / 300);
        // The impact ladder: the shake, the punch-in and the dim of a rung 4 and 5 blow are read by the renderer (`punch`, `dim`).
        if (!this.reducedEffects) { this.shake = Math.max(this.shake, at(LADDER.shakePx, heavy)); this.punch = Math.max(this.punch, at(LADDER.punch, heavy)); this.dim = Math.max(this.dim, at(LADDER.dim, heavy)); }
        this.text(x, y - e.z - 34, e.blocked ? "Blocked" : String(e.amount), e.crit ? STYLE.grace : e.blocked ? STYLE.staggered : 0xffffff, e.crit ? 26 : 18 + heavy * 1.5);
        if (heavy >= 3) this.hitStop = Math.max(this.hitStop, 0.02 + 0.012 * heavy);
        break;
      }
      case "heal":
        if (e.amount <= 0) break; // a heal on a full bar: no "+0" floating text
        for (let i = 0; i < 8; i++) this.spawn(e.x / 100 + (Math.random() - 0.5) * 24, (e.y / 100) * Y_SCALE, e.z + Math.random() * 20, 0x7ae08a, 8, 0, -10, 50 + Math.random() * 40, 0.6, 0, 0);
        this.text(e.x / 100, (e.y / 100) * Y_SCALE - e.z - 34, `+${e.amount}`, 0x7ae08a, 18);
        break;
      case "death": {
        const x = e.x / 100, y = (e.y / 100) * Y_SCALE;
        for (let i = 0; i < 14; i++) {
          const a = Math.random() * Math.PI * 2;
          this.spawn(x, y, 16, 0xcfc2b0, 10, Math.cos(a) * 70, Math.sin(a) * 40, 40 + Math.random() * 60, 0.5, 8, 200);
        }
        this.ring(x, y, 40, STYLE.staggered, 0.4);
        break;
      }
      case "burst": {
        const x = e.x / 100, y = (e.y / 100) * Y_SCALE;
        const color = ELEMENT_COLOR[e.look] ?? STYLE.grace;
        const size = e.size ?? 40;
        this.ring(x, y, size, color, 0.35);
        for (let i = 0; i < 16; i++) {
          const a = (i / 16) * Math.PI * 2;
          this.spawn(x, y, e.z ?? 8, color, 12, Math.cos(a) * size * 2, Math.sin(a) * size * 1.2, 20, 0.4, -10, 0);
        }
        break;
      }
      case "skillfx": {
        const g = new Graphics();
        g.position.set(e.x / 100, (e.y / 100) * Y_SCALE);
        (e.kind === "area" ? this.floor : this.top).addChild(g);
        const rung = Math.max(1, Math.min(5, e.rung));
        this.fxList.push({ g, life: at(LADDER.life, rung) / 60 * (e.kind === "area" ? 1.6 : 1.2), max: at(LADDER.life, rung) / 60 * (e.kind === "area" ? 1.6 : 1.2), kind: e.kind, shape: e.shape, colors: elementColors(e.element), size: e.size / 1, rung, angle: e.angle });
        if (e.kind === "strike") g.zIndex = 5;
        break;
      }
      case "shake": this.shake = Math.max(this.shake, e.amount); break;
      case "text": this.text(e.x / 100, (e.y / 100) * Y_SCALE, e.text, e.color ?? STYLE.bone, 18); break;
      case "spawn": this.ring(e.x / 100, (e.y / 100) * Y_SCALE, 36, STYLE.grace, 0.5); break;
      case "pickup": this.spawn(e.x / 100, (e.y / 100) * Y_SCALE, 14, STYLE.grace, 18, 0, 0, 80, 0.4, 0, 0); break;
      default: break; // sounds are the audio layer's
    }
  }

  private ring(x: number, y: number, r: number, color: number, life: number): void {
    const g = new Graphics();
    g.position.set(x, y);
    this.floor.addChild(g);
    this.rings.push({ g, life, max: life, r, color });
  }

  private text(x: number, y: number, str: string, color: number, size: number): void {
    const t = this.textFree.pop() ?? new Text({ text: "", style: numberStyle(color, size) });
    t.text = str;
    t.style = numberStyle(color, size);
    t.anchor.set(0.5);
    t.visible = true;
    t.alpha = 1;
    t.scale.set(0.6);
    this.top.addChild(t);
    this.texts.push({ t, vy: -42, life: 0.9, max: 0.9, x: x + (Math.random() - 0.5) * 14, y });
  }

  /** Projectiles: the shape's own drawing over a soft glow, with a short fading trail, in the element's colors. */
  syncProjectiles(list: ProjectileView[]): void {
    const seen = new Set<number>();
    for (const p of list) {
      seen.add(p.id);
      let e = this.projSprites.get(p.id);
      if (!e) {
        const s = new Sprite({ texture: this.dot, anchor: 0.5 });
        s.blendMode = "add";
        this.projectileLayer.addChild(s);
        const shape = new Graphics();
        this.projectileLayer.addChild(shape);
        e = { s, trail: [], hist: [], shape, born: this.clock };
        for (let i = 0; i < 6; i++) {
          const t = new Sprite({ texture: this.dot, anchor: 0.5 });
          t.blendMode = "add";
          this.projectileLayer.addChild(t);
          e.trail.push(t);
        }
        this.projSprites.set(p.id, e);
      }
      const age = this.clock - e.born;
      const x = p.x / 100;
      let zLift = p.shape && GROUND_SHAPES.has(p.shape) ? 0 : p.z;
      let fAlpha = 1;
      if (p.familiar) {
        const flying = FLYING_FAMILIARS.has(p.familiar);
        zLift = (flying ? 36 : p.radius * 1.1) + Math.sin(age * 10.8) * (flying ? 4 : 1.5);
        fAlpha = Math.max(0, Math.min(1, age * 12 / 5, (p.ticksLeft ?? 99) / 20));
      }
      const y = (p.y / 100) * Y_SCALE - zLift;
      const colors = elementColors(p.element ?? p.look);
      const color = colors[0];
      e.s.position.set(x, y);
      e.s.tint = colors[1];
      e.s.alpha = p.shape ? 0.55 : 1;
      e.s.scale.set((p.radius * 2.6) / 64);
      if (p.familiar) {
        // A spirit animal of light: its low-poly model tinted with the Skill's glow, over a soft halo of its own shape and a ground shadow.
        const glow = lerpColor(STYLE.familiarGlow, colors[0], FAMILIAR_ELEMENT);
        e.s.tint = glow; e.s.alpha = 0.18 * fAlpha; e.s.scale.set((p.radius * 3.2) / 64);
        if (!e.model) {
          e.halo = new Sprite({ texture: Texture.EMPTY, anchor: 0 }); e.halo.blendMode = "add";
          e.model = new Sprite({ texture: Texture.EMPTY, anchor: 0 });
          this.projectileLayer.addChild(e.halo, e.model);
        }
        const u = p.angle !== undefined ? [Math.cos(p.angle), Math.sin(p.angle) * Y_SCALE] : (FACING_UNIT[p.facing] ?? [1, 0]).map((v, i) => (i ? v * Y_SCALE : v));
        const octant = ((Math.round(Math.atan2(u[1], u[0]) / (Math.PI / 4)) % 8) + 8) % 8;
        const flip = octant === 3 || octant === 4 || octant === 5 ? -1 : 1;
        const tex = this.familiarFrame(p.familiar, FAMILIAR_ROW[octant], Math.floor(age / FAMILIAR_FRAME_SECONDS) % FAMILIAR_FRAMES);
        const k = p.radius / (FAMILIAR_RADIUS[p.familiar] ?? 14) / FAMILIAR_ART_RES;
        for (const [spr, mul, tint, al] of [[e.halo!, FAMILIAR_HALO, glow, 0.6], [e.model, 1, lerpColor(0xffffff, glow, FAMILIAR_TINT), 1]] as [Sprite, number, number, number][]) {
          spr.texture = tex; spr.tint = tint; spr.alpha = al * fAlpha;
          spr.scale.set(flip * k * mul, k * mul);
          spr.position.set(x - flip * FAMILIAR_CENTER[0] * FAMILIAR_ART_RES * k * mul, y - FAMILIAR_CENTER[1] * FAMILIAR_ART_RES * k * mul);
          spr.zIndex = y + 31;
        }
        e.shape.clear();
        e.shape.ellipse(x, y + zLift, p.radius * 1.1, p.radius * 1.1 * Y_SCALE).fill({ color: STYLE.ink, alpha: 0.3 * fAlpha });
        e.shape.position.set(0, 0); e.shape.rotation = 0;
        e.shape.zIndex = y + zLift - 1;
      } else if (p.shape && GROUND_SHAPES.has(p.shape)) {
        // Roots, stampede, crawl_rune: drawn flat on the floor along the way (arena_view.gd `_draw_ground_projectile`).
        const u = p.angle !== undefined ? [Math.cos(p.angle), Math.sin(p.angle)] : FACING_UNIT[p.facing] ?? [1, 0];
        e.shape.position.set(x, y); e.shape.rotation = 0; e.shape.zIndex = y - 2;
        drawGroundProjectile(e.shape, p.shape, colors, p.radius, [u[0], u[1] * Y_SCALE], age);
      } else if (p.shape) {
        const u = p.angle !== undefined ? [Math.cos(p.angle), Math.sin(p.angle)] : FACING_UNIT[p.facing] ?? [1, 0];
        e.shape.position.set(x, y);
        e.shape.rotation = Math.atan2(u[1] * Y_SCALE, u[0]);
        e.shape.zIndex = y + 31;
        drawProjectile(e.shape, p.shape, colors, p.radius, p.rung ?? 1, this.clock - e.born);
      }
      e.s.zIndex = y + 30;
      e.hist.unshift([x, y]);
      if (e.hist.length > 7) e.hist.pop();
      e.trail.forEach((t, i) => {
        const h = e!.hist[i + 1] ?? e!.hist[e!.hist.length - 1];
        t.position.set(h[0], h[1]);
        t.tint = color;
        t.alpha = 0.7 - i * 0.11;
        t.scale.set(((p.radius * 2.2) / 64) * (1 - i * 0.12));
        t.zIndex = y + 29 - i;
      });
    }
    for (const [id, e] of this.projSprites) {
      if (seen.has(id)) continue;
      e.s.destroy(); e.shape.destroy(); e.model?.destroy(); e.halo?.destroy(); e.trail.forEach((t) => t.destroy());
      this.projSprites.delete(id);
    }
  }

  /** The painted enemy attacks and Skill indicators on the ground: they fill as the hit gets close. */
  syncGround(list: GroundShapeView[], time: number): void {
    const g = this.groundG;
    g.clear();
    for (const s of list) {
      const x = s.x / 100, y = (s.y / 100) * Y_SCALE;
      const color = s.kind === "danger" ? STYLE.telegraph : s.kind === "heal" ? 0x7ae08a : STYLE.grace;
      const pulse = 0.5 + 0.5 * Math.sin(time * 14 * (0.5 + s.fill));
      const a = 0.14 + 0.2 * s.fill + 0.06 * pulse;
      if (s.shape === "circle" || s.shape === "ring") {
        g.ellipse(x, y, s.size, s.size * Y_SCALE).fill({ color, alpha: s.shape === "ring" ? 0 : a * 0.6 });
        g.ellipse(x, y, s.size * s.fill, s.size * s.fill * Y_SCALE).fill({ color, alpha: a });
        g.ellipse(x, y, s.size, s.size * Y_SCALE).stroke({ color, width: 2, alpha: 0.7 });
      } else if (s.shape === "cone") {
        this.cone(g, x, y, s.size, s.spread, s.angle, color, a, 1);
        this.cone(g, x, y, s.size, s.spread, s.angle, color, a * 1.4, s.fill);
      } else {
        const ax = Math.cos(s.angle), ay = Math.sin(s.angle) * Y_SCALE;
        const nx = -Math.sin(s.angle) * s.spread * 0.5, ny = Math.cos(s.angle) * s.spread * 0.5 * Y_SCALE;
        const ex = x + ax * s.size, ey = y + ay * s.size;
        g.poly([x + nx, y + ny, ex + nx, ey + ny, ex - nx, ey - ny, x - nx, y - ny]).fill({ color, alpha: a * 0.7 });
        const fx = x + ax * s.size * s.fill, fy = y + ay * s.size * s.fill;
        g.poly([x + nx, y + ny, fx + nx, fy + ny, fx - nx, fy - ny, x - nx, y - ny]).fill({ color, alpha: a * 1.3 });
        g.poly([x + nx, y + ny, ex + nx, ey + ny, ex - nx, ey - ny, x - nx, y - ny]).stroke({ color, width: 2, alpha: 0.7 });
      }
    }
  }

  private cone(g: Graphics, x: number, y: number, len: number, half: number, ang: number, color: number, alpha: number, frac: number): void {
    const pts: number[] = [x, y];
    const n = 14;
    for (let i = 0; i <= n; i++) {
      const a = ang - half + (2 * half * i) / n;
      pts.push(x + Math.cos(a) * len * frac, y + Math.sin(a) * len * frac * Y_SCALE);
    }
    g.poly(pts).fill({ color, alpha });
    if (frac >= 1) g.poly(pts).stroke({ color, width: 2, alpha: 0.7 });
  }

  /** Advance particles, numbers and rings by dt seconds. */
  update(dt: number): void {
    this.clock += dt;
    this.look.reduced = this.reducedEffects;
    this.look.update(dt);
    this.hitStop = Math.max(0, this.hitStop - dt);
    // During a hit stop the effects hold still for a moment; the stop itself always runs down.
    const real = dt;
    if (this.hitStop > 0) dt = 0;
    this.shake = Math.max(0, this.shake - real * 20);
    this.punch = Math.max(0, this.punch - dt * 40);
    this.dim = Math.max(0, this.dim - dt * 3);
    for (let i = this.fxList.length - 1; i >= 0; i--) {
      const f = this.fxList[i];
      f.life -= dt;
      if (f.life <= 0) { f.g.destroy(); this.fxList.splice(i, 1); continue; }
      drawSkillFx(f.g, f.kind, f.shape, f.colors, f.size, f.rung, 1 - f.life / f.max, f.angle);
    }
    for (let i = this.particles.length - 1; i >= 0; i--) {
      const p = this.particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        p.s.visible = false;
        this.top.removeChild(p.s);
        this.free.push(p.s);
        this.particles.splice(i, 1);
        continue;
      }
      const z = ((p.s as any)._z ?? 0) + p.vz * dt;
      p.vz -= p.gravity * dt;
      (p.s as any)._z = z;
      const baseY = p.s.y + (((p.s as any)._z ?? 0) - z) * 0;
      p.s.x += p.vx * dt;
      p.s.y += p.vy * dt - p.vz * dt;
      void baseY;
      const k = p.life / p.max;
      p.s.alpha = k;
      p.s.scale.set(Math.max(0.02, p.s.scale.x + (p.grow * dt) / 64));
    }
    for (let i = this.texts.length - 1; i >= 0; i--) {
      const t = this.texts[i];
      t.life -= dt;
      if (t.life <= 0) { t.t.visible = false; this.top.removeChild(t.t); this.textFree.push(t.t); this.texts.splice(i, 1); continue; }
      t.y += t.vy * dt;
      t.vy *= 0.94;
      const k = t.life / t.max;
      t.t.position.set(t.x, t.y);
      t.t.alpha = Math.min(1, k * 2.2);
      t.t.scale.set(Math.min(1, 0.6 + (1 - k) * 4));
    }
    for (let i = this.rings.length - 1; i >= 0; i--) {
      const r = this.rings[i];
      r.life -= dt;
      if (r.life <= 0) { r.g.destroy(); this.rings.splice(i, 1); continue; }
      const k = 1 - r.life / r.max;
      r.g.clear().ellipse(0, 0, r.r * (0.4 + k), r.r * (0.4 + k) * Y_SCALE).stroke({ color: r.color, width: 3 * (1 - k) + 1, alpha: 1 - k });
    }
  }

  /** The shake offset to add to the camera this frame. */
  shakeOffset(): [number, number] {
    if (this.shake <= 0) return [0, 0];
    return [(Math.random() - 0.5) * this.shake * 2, (Math.random() - 0.5) * this.shake * 2];
  }
}

export { FACING_UNIT };
