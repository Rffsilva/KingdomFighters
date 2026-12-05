// The shapes of effects, drawn from vectors in the element's colors (EffectLooks: projectile, area, strike and melee shapes; ArtStyle: the colors).
// Every draw function paints one frame into a cleared Graphics: projectiles point along +x (the caller rotates them), areas and strikes
// take `k` 0..1 through their life. Sizes grow with the impact rung (ImpactWeight, skill look pass 2026-11-12). View-side only.
import type { Graphics } from "pixi.js";
import type { Pair } from "./palette";
import { Y_SCALE } from "./style";

/** impact_weight.gd tables by rung (index 0 is rung 1). */
export const LADDER = {
  shakePx: [0, 2.5, 4.5, 7, 11], shakeTicks: [0, 6, 8, 11, 16], burst: [1, 1.35, 1.7, 2.3, 3], ring: [1, 1.2, 1.6, 2.2, 3],
  chips: [5, 7, 10, 14, 20], life: [16, 20, 26, 32, 42], flash: [0, 0, 0.6, 0.85, 1], flashTicks: [0, 0, 1, 2, 2],
  punch: [0, 0, 0, 4, 6], dim: [0, 0, 0, 0.4, 0.5], dimTicks: [0, 0, 0, 10, 14],
  head: [1, 1.1, 1.3, 1.6, 1.9], headMin: [0, 0, 16, 26, 34], pillar: [1, 1.1, 1.25, 1.55, 1.9], overdraw: [0, 0, 0.12, 0.25, 0.4],
  areaMin: [0, 0, 0, 70, 100], beamEdge: [1.4, 1.6, 2, 2.6, 3.2], beamFlare: [1, 1.1, 1.3, 1.7, 2.2],
} as const;
export const at = (t: readonly number[], rung: number): number => t[Math.max(1, Math.min(5, rung)) - 1];

const TAU = Math.PI * 2;

/** One flying projectile head, pointing along +x, at the origin. `r` is its radius in px, `t` seconds alive (for spin and flicker). */
export function drawProjectile(g: Graphics, shape: string, c: Pair, r: number, rung: number, t: number): void {
  g.clear();
  const glow = c[0], core = c[1];
  const R = Math.max(r * at(LADDER.head, rung), at(LADDER.headMin, rung));
  switch (shape) {
    case "arrow": case "spear": {
      const L = shape === "spear" ? R * 4.5 : R * 3;
      g.moveTo(-L, 0).lineTo(L * 0.2, 0).stroke({ color: 0x8a6a3a, width: Math.max(2, R * 0.18) });
      g.poly([L * 0.2, -R * 0.35, L * 0.75, 0, L * 0.2, R * 0.35]).fill(core);
      g.poly([-L, 0, -L * 1.2, -R * 0.35, -L * 0.8, 0, -L * 1.2, R * 0.35]).fill(glow);
      return;
    }
    case "knife": case "twin_knife": {
      const one = (oy: number) => g.poly([-R * 0.6, oy, R * 1.4, oy + 0, -R * 0.6, oy + R * 0.35]).fill(core).stroke({ color: glow, width: 1.5 });
      one(shape === "twin_knife" ? -R * 0.5 : -R * 0.18);
      if (shape === "twin_knife") one(R * 0.2);
      return;
    }
    case "axe": case "shuriken": case "chakram": case "boulder": case "shard": {
      const a = t * (shape === "boulder" ? 6 : 14);
      const pts: number[] = [];
      if (shape === "chakram") { g.circle(0, 0, R).stroke({ color: core, width: R * 0.3 }); g.circle(0, 0, R).stroke({ color: glow, width: 1.5 }); return; }
      const n = shape === "shuriken" ? 8 : shape === "boulder" ? 9 : shape === "shard" ? 4 : 6;
      for (let i = 0; i < n; i++) {
        const rr = shape === "shuriken" ? (i % 2 ? R * 0.35 : R * 1.2) : shape === "boulder" ? R * (0.85 + 0.2 * ((i * 7) % 3) / 2) : shape === "shard" ? (i % 2 ? R * 0.4 : R * 1.5) : (i % 3 === 0 ? R * 1.3 : R * 0.6);
        pts.push(Math.cos(a + (i / n) * TAU) * rr, Math.sin(a + (i / n) * TAU) * rr);
      }
      g.poly(pts).fill(shape === "boulder" ? 0x6a6258 : core).stroke({ color: glow, width: 2 });
      return;
    }
    case "beam": case "bolt": case "missile": {
      const L = R * (shape === "missile" ? 3 : 5) * (shape === "beam" ? at(LADDER.beamFlare, rung) : 1);
      const w = R * (shape === "beam" ? 0.7 : 0.45) * (shape === "beam" ? at(LADDER.beamEdge, rung) / 1.4 : 1);
      if (shape === "bolt") {
        const pts: number[] = [-L, 0];
        for (let i = 1; i < 7; i++) pts.push(-L + (i / 7) * 2 * L, Math.sin(t * 40 + i * 2.1) * R * 0.5);
        pts.push(L, 0);
        g.poly(pts, false).stroke({ color: glow, width: w * 1.6, alpha: 0.5 });
        g.poly(pts, false).stroke({ color: core, width: w * 0.6 });
        return;
      }
      g.roundRect(-L, -w, L * 2, w * 2, w).fill({ color: glow, alpha: 0.55 });
      g.roundRect(-L, -w * 0.5, L * 2, w, w * 0.5).fill(core);
      g.circle(L, 0, w * 1.2).fill({ color: core, alpha: 0.9 });
      return;
    }
    case "crescent": {
      g.arc(-R * 0.4, 0, R * 1.4, -1.0, 1.0).stroke({ color: glow, width: R * 0.55, alpha: 0.6 });
      g.arc(-R * 0.4, 0, R * 1.4, -1.0, 1.0).stroke({ color: core, width: R * 0.22 });
      return;
    }
    case "chain": case "vine": {
      const n = 9;
      for (let i = 0; i < n; i++) {
        const x = -R * 3 + (i / (n - 1)) * R * 3.6, y = shape === "vine" ? Math.sin(t * 12 + i) * R * 0.5 : 0;
        if (shape === "chain") g.ellipse(x, y, R * 0.28, R * 0.18).stroke({ color: core, width: 2 });
        else g.circle(x, y, R * 0.22).fill(i % 3 === 0 ? core : glow);
      }
      g.circle(R * 0.6, 0, R * 0.5).fill(glow);
      return;
    }
    case "tornado": {
      for (let i = 0; i < 5; i++) g.ellipse(Math.sin(t * 9 + i) * R * 0.2, -i * R * 0.45 + R, R * (0.4 + i * 0.22), R * (0.14 + i * 0.05)).stroke({ color: i % 2 ? core : glow, width: 2, alpha: 0.85 });
      return;
    }
    case "roar": {
      for (let i = 0; i < 3; i++) g.arc(-R + i * R * 0.9, 0, R * (0.8 + i * 0.5), -0.9, 0.9).stroke({ color: i ? glow : core, width: 3, alpha: 0.9 - i * 0.2 });
      return;
    }
    case "glyph": {
      g.circle(0, 0, R).stroke({ color: glow, width: 2.5 });
      const n = 5;
      for (let i = 0; i < n; i++) { const a = t * 3 + (i / n) * TAU; g.moveTo(Math.cos(a) * R, Math.sin(a) * R).lineTo(Math.cos(a + 2.5) * R, Math.sin(a + 2.5) * R).stroke({ color: core, width: 1.5 }); }
      return;
    }
    case "cloud": {
      for (let i = 0; i < 5; i++) { const a = t * 2 + i * 1.3; g.circle(Math.cos(a) * R * 0.5, Math.sin(a) * R * 0.35, R * (0.5 + 0.15 * (i % 3))).fill({ color: glow, alpha: 0.35 }); }
      return;
    }
    case "fireball": {
      g.circle(0, 0, R * 1.3).fill({ color: glow, alpha: 0.35 });
      g.circle(0, 0, R * 0.95).fill({ color: glow, alpha: 0.9 });
      g.circle(R * 0.1, 0, R * 0.55).fill(core);
      for (let i = 0; i < 4; i++) g.circle(-R * (0.8 + i * 0.6), Math.sin(t * 30 + i * 2) * R * 0.35, R * (0.55 - i * 0.1)).fill({ color: glow, alpha: 0.5 - i * 0.1 });
      return;
    }
    case "palm": case "ki": {
      g.circle(0, 0, R * 1.1).fill({ color: glow, alpha: 0.5 });
      g.circle(0, 0, R * 0.7).fill(core);
      if (shape === "palm") g.circle(0, 0, R * 1.2).stroke({ color: core, width: 2, alpha: 0.8 });
      return;
    }
    case "spark": {
      g.circle(0, 0, R * 0.6).fill(core);
      for (let i = 0; i < 4; i++) { const a = t * 20 + (i / 4) * TAU; g.moveTo(0, 0).lineTo(Math.cos(a) * R * 1.3, Math.sin(a) * R * 1.3).stroke({ color: glow, width: 1.5 }); }
      return;
    }
    default: { // orb
      g.circle(0, 0, R * 1.25).fill({ color: glow, alpha: 0.3 });
      g.circle(0, 0, R * 0.85).fill({ color: glow, alpha: 0.9 });
      g.circle(0, 0, R * 0.45).fill(core);
    }
  }
}

/** The look of a Skill at its first active frame, on the floor (areas) or standing up (strikes). x, y at the origin; `k` is 0..1 through the life. */
export function drawSkillFx(g: Graphics, kind: string, shape: string, c: Pair, size: number, rung: number, k: number, angle: number): void {
  g.clear();
  const glow = c[0], core = c[1];
  const R = Math.max(size * (1 + at(LADDER.overdraw, rung)), kind === "area" ? at(LADDER.areaMin, rung) : 0);
  const fade = 1 - k;
  const ell = (rx: number, a: number, w: number, col: number) => g.ellipse(0, 0, rx, rx * Y_SCALE).stroke({ color: col, width: w, alpha: a });
  if (kind === "melee" || kind === "reach") {
    const reach = size;
    const dx = Math.cos(angle), dy = Math.sin(angle) * Y_SCALE;
    const x = dx * reach * 0.7, y = dy * reach * 0.7 - 18;
    if (shape === "fist" || shape === "palm" || shape === "crash" || shape === "knee") {
      g.circle(x, y, 10 + 22 * k).fill({ color: glow, alpha: 0.6 * fade });
      g.circle(x, y, 4 + 10 * k).fill({ color: core, alpha: fade });
      if (shape === "palm") g.circle(x, y, 20 + 22 * k).stroke({ color: core, width: 2, alpha: fade });
    } else if (shape === "kick") {
      g.arc(x - dx * 10, y - dy * 10, 30 + 10 * k, angle - 0.9, angle + 0.9).stroke({ color: glow, width: 10 * fade + 2, alpha: 0.8 * fade });
      g.arc(x - dx * 10, y - dy * 10, 30 + 10 * k, angle - 0.7, angle + 0.7).stroke({ color: core, width: 3, alpha: fade });
    } else {
      g.moveTo(dx * 20, dy * 20 - 18).lineTo(dx * reach * (0.5 + k * 0.7), dy * reach * (0.5 + k * 0.7) - 18).stroke({ color: glow, width: 12 * fade + 2, alpha: 0.6 * fade, cap: "round" });
      g.moveTo(dx * 20, dy * 20 - 18).lineTo(dx * reach * (0.5 + k * 0.7), dy * reach * (0.5 + k * 0.7) - 18).stroke({ color: core, width: 3, alpha: fade, cap: "round" });
    }
    return;
  }
  if (kind === "strike") {
    const h = 140 * at(LADDER.pillar, rung);
    switch (shape) {
      case "lightning": {
        const pts: number[] = [0, -h];
        for (let i = 1; i < 8; i++) pts.push(Math.sin(i * 12.9 + Math.floor(k * 6)) * 16, -h + (i / 8) * h);
        pts.push(0, 0);
        g.poly(pts, false).stroke({ color: glow, width: 10 * fade + 2, alpha: 0.6 * fade });
        g.poly(pts, false).stroke({ color: core, width: 3, alpha: fade });
        break;
      }
      case "meteor": {
        const t = Math.min(1, k * 1.6);
        g.circle(0, -h * (1 - t), R * 0.22).fill({ color: glow, alpha: 0.95 });
        g.circle(0, -h * (1 - t), R * 0.12).fill(core);
        if (k > 0.55) { ell(R * (k - 0.5) * 2, 1 - k, 4, glow); g.ellipse(0, 0, R * 0.8 * (1 - k), R * 0.8 * (1 - k) * Y_SCALE).fill({ color: core, alpha: 0.4 * (1 - k) }); }
        break;
      }
      case "arrow_rain": {
        for (let i = 0; i < 14; i++) {
          const ax = Math.sin(i * 7.3) * R * 0.9, ay = Math.cos(i * 3.1) * R * 0.7 * Y_SCALE;
          const phase = (k * 2 + i * 0.13) % 1;
          g.moveTo(ax, ay - h * (1 - phase)).lineTo(ax, ay - h * (1 - phase) + 22).stroke({ color: core, width: 2, alpha: fade });
        }
        ell(R, 0.4 * fade, 2, glow);
        break;
      }
      case "rune": case "clap": {
        ell(R * (0.6 + 0.4 * k), 0.9 * fade, 3, glow);
        ell(R * 0.65 * (0.6 + 0.4 * k), 0.8 * fade, 2, core);
        for (let i = 0; i < 6; i++) { const a = (i / 6) * TAU + k * 2; g.moveTo(Math.cos(a) * R * 0.6, Math.sin(a) * R * 0.6 * Y_SCALE).lineTo(Math.cos(a + 2) * R * 0.6, Math.sin(a + 2) * R * 0.6 * Y_SCALE).stroke({ color: glow, width: 2, alpha: fade }); }
        break;
      }
      case "flames": case "thorns": {
        for (let i = 0; i < 9; i++) {
          const a = (i / 9) * TAU, d = R * (0.3 + 0.55 * ((i * 5) % 9) / 9), px = Math.cos(a) * d, py = Math.sin(a) * d * Y_SCALE;
          const hh = (shape === "flames" ? 46 : 34) * Math.sin(Math.min(1, k * 1.5) * Math.PI) * at(LADDER.pillar, rung);
          g.poly([px - 7, py, px, py - hh, px + 7, py]).fill({ color: i % 3 ? glow : core, alpha: 0.85 * fade + 0.1 });
        }
        break;
      }
      default: { // pillar
        const w = R * 0.5 * (1 - 0.4 * k);
        g.rect(-w, -h, w * 2, h).fill({ color: glow, alpha: 0.5 * fade });
        g.rect(-w * 0.45, -h, w * 0.9, h).fill({ color: core, alpha: 0.9 * fade });
        g.ellipse(0, 0, R * (0.5 + k), R * (0.5 + k) * Y_SCALE).stroke({ color: glow, width: 3, alpha: fade });
      }
    }
    return;
  }
  // areas: flat on the floor around the user
  switch (shape) {
    case "nova": case "shockwave": case "roar": case "gale": case "chi": case "holy_light": {
      const rr = R * (0.15 + 0.85 * Math.sqrt(k));
      g.ellipse(0, 0, rr, rr * Y_SCALE).fill({ color: glow, alpha: 0.22 * fade });
      ell(rr, 0.9 * fade, 3 + 5 * fade, glow);
      ell(rr * 0.92, 0.9 * fade, 2, core);
      if (shape === "holy_light") for (let i = 0; i < 8; i++) { const a = (i / 8) * TAU; g.moveTo(0, 0).lineTo(Math.cos(a) * rr, Math.sin(a) * rr * Y_SCALE).stroke({ color: core, width: 2, alpha: 0.5 * fade }); }
      break;
    }
    case "quake": case "fissure": {
      ell(R * (0.3 + 0.7 * k), 0.8 * fade, 5, glow);
      for (let i = 0; i < 10; i++) { const a = (i / 10) * TAU + 0.3, r1 = R * 0.15, r2 = R * (0.35 + 0.6 * k) * (0.7 + 0.3 * ((i * 3) % 4) / 3); g.moveTo(Math.cos(a) * r1, Math.sin(a) * r1 * Y_SCALE).lineTo(Math.cos(a + 0.08) * r2, Math.sin(a + 0.08) * r2 * Y_SCALE).stroke({ color: 0x1a1418, width: 4 * fade + 1, alpha: 0.9 * fade }); }
      break;
    }
    case "spin": case "sweep": case "vortex": case "clock": {
      const turns = shape === "vortex" ? 3 : 1.4;
      for (let j = 0; j < 3; j++) {
        const pts: number[] = [];
        for (let i = 0; i <= 24; i++) { const u = i / 24, a = k * 7 + j * 2.1 + u * turns * Math.PI, rr = R * (0.2 + 0.8 * u); pts.push(Math.cos(a) * rr, Math.sin(a) * rr * Y_SCALE); }
        g.poly(pts, false).stroke({ color: j ? glow : core, width: 3, alpha: 0.85 * fade });
      }
      ell(R, 0.35 * fade, 2, glow);
      break;
    }
    case "frost": case "bloom": case "thorns": case "flames": case "rune_ring": {
      ell(R * (0.4 + 0.6 * Math.min(1, k * 2)), 0.8 * fade + 0.15, 3, glow);
      const n = 12;
      for (let i = 0; i < n; i++) {
        const a = (i / n) * TAU, d = R * 0.85, px = Math.cos(a) * d, py = Math.sin(a) * d * Y_SCALE, hh = 30 * Math.sin(Math.min(1, k * 1.6) * Math.PI) * (shape === "bloom" ? 0.7 : 1);
        g.poly([px - 6, py, px, py - hh, px + 6, py]).fill({ color: i % 2 ? glow : core, alpha: 0.85 * fade + 0.1 });
      }
      break;
    }
    case "sky_bolts": case "sky_lightning": case "meteor_shower": {
      ell(R, 0.3 * fade, 2, glow);
      for (let i = 0; i < 7; i++) {
        const a = i * 2.4, d = R * 0.8 * ((i * 5) % 7) / 7, px = Math.cos(a) * d, py = Math.sin(a) * d * Y_SCALE, ph = (k * 2.2 - i * 0.12);
        if (ph < 0 || ph > 1) continue;
        g.moveTo(px + (1 - ph) * 30, py - 150 * (1 - ph)).lineTo(px, py).stroke({ color: shape === "meteor_shower" ? glow : core, width: shape === "meteor_shower" ? 6 : 3, alpha: 1 - ph * 0.5 });
        if (ph > 0.85) g.circle(px, py, 12).fill({ color: core, alpha: 0.7 });
      }
      break;
    }
    default: {
      const rr = R * (0.2 + 0.8 * Math.sqrt(k));
      ell(rr, 0.9 * fade, 4, glow);
    }
  }
}
