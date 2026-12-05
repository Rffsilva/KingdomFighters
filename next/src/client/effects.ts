// Effects: hit sparks, bursts, projectiles with trails, ground telegraphs, floating numbers, screen shake and hit stop.
// View-side only: the sim reports events, this plays their look (art/style/effects.tres decides the element looks; the table below is
// its small port). Particles are pooled sprites of one soft dot, additive, so a crowd of hits costs one texture.
import { Container, Graphics, Sprite, Text, Texture, type TextStyleOptions } from "pixi.js";
import type { GameEvent, GroundShapeView, ProjectileView } from "./contract";
import { FACING_UNIT } from "./iso";
import { STYLE, Y_SCALE } from "./style";

interface Particle { s: Sprite; vx: number; vy: number; vz: number; life: number; max: number; grow: number; gravity: number; fade: number }
interface FloatText { t: Text; vy: number; life: number; max: number; x: number; y: number }

const ELEMENT_COLOR: Record<string, number> = { ...STYLE.element, bolt: STYLE.element.lightning, arrow: 0xd9c9a0 };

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

export class Effects {
  /** Drawn above the fighters (sparks, numbers). */
  readonly top = new Container();
  /** Drawn on the floor under the fighters (telegraphs, rings). */
  readonly floor = new Container();
  /** Projectiles are sorted with the fighters by the renderer. */
  readonly projectileLayer = new Container();
  shake = 0;
  /** Seconds of frozen time the renderer should apply (hit stop); the sim is never paused by this. */
  hitStop = 0;
  private dot = dotTexture();
  private particles: Particle[] = [];
  private free: Sprite[] = [];
  private texts: FloatText[] = [];
  private textFree: Text[] = [];
  private projSprites = new Map<number, { s: Sprite; trail: Sprite[]; hist: [number, number][] }>();
  private groundG = new Graphics();
  private rings: { g: Graphics; life: number; max: number; r: number; color: number }[] = [];
  reducedEffects = false;

  constructor() {
    this.floor.addChild(this.groundG);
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
        const heavy = Math.min(5, Math.max(1, e.weight));
        const n = this.reducedEffects ? 3 : 6 + heavy * 3;
        for (let i = 0; i < n; i++) {
          const a = Math.random() * Math.PI * 2, sp = 60 + Math.random() * 120 * (0.6 + heavy * 0.2);
          this.spawn(x, y, e.z + 20, i % 3 === 0 ? 0xffffff : color, 6 + Math.random() * 6, Math.cos(a) * sp, Math.sin(a) * sp * 0.6, 30 + Math.random() * 90, 0.25 + Math.random() * 0.2, -6, 300);
        }
        this.spawn(x, y, e.z + 22, e.blocked ? STYLE.element.frost : STYLE.flash, 26 + heavy * 8, 0, 0, 0, 0.12, 120);
        this.ring(x, y, 14 + heavy * 6, color, 0.22);
        this.text(x, y - e.z - 34, e.blocked ? "Blocked" : String(e.amount), e.crit ? STYLE.grace : e.blocked ? STYLE.staggered : 0xffffff, e.crit ? 26 : 18 + heavy * 1.5);
        if (heavy >= 3) { this.shake = Math.max(this.shake, 1.5 + heavy); this.hitStop = Math.max(this.hitStop, 0.02 + 0.012 * heavy); }
        break;
      }
      case "heal":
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

  /** Projectiles: a glowing head with a short fading trail, in the element's color. */
  syncProjectiles(list: ProjectileView[]): void {
    const seen = new Set<number>();
    for (const p of list) {
      seen.add(p.id);
      let e = this.projSprites.get(p.id);
      if (!e) {
        const s = new Sprite({ texture: this.dot, anchor: 0.5 });
        s.blendMode = "add";
        this.projectileLayer.addChild(s);
        e = { s, trail: [], hist: [] };
        for (let i = 0; i < 6; i++) {
          const t = new Sprite({ texture: this.dot, anchor: 0.5 });
          t.blendMode = "add";
          this.projectileLayer.addChild(t);
          e.trail.push(t);
        }
        this.projSprites.set(p.id, e);
      }
      const x = p.x / 100, y = (p.y / 100) * Y_SCALE - p.z;
      const color = ELEMENT_COLOR[p.look] ?? STYLE.grace;
      e.s.position.set(x, y);
      e.s.tint = 0xffffff;
      e.s.scale.set((p.radius * 2.6) / 64);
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
      e.s.destroy(); e.trail.forEach((t) => t.destroy());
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
      g.setTransform?.(0, 0);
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
    this.shake = Math.max(0, this.shake - dt * 20);
    this.hitStop = Math.max(0, this.hitStop - dt);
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
