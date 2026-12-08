// The shapes of effects, drawn from vectors in the element's colors (EffectLooks: projectile, area, strike and melee shapes; ArtStyle: the colors).
// Every draw function paints one frame into a cleared Graphics: projectiles point along +x (the caller rotates them), areas and strikes
// take `k` 0..1 through their life. Sizes grow with the impact rung (ImpactWeight, skill look pass 2026-11-12). View-side only.
import type { Graphics } from "pixi.js";
import type { Pair } from "./palette";
import { STYLE, Y_SCALE } from "./style";
import { crackStar, facet, floorWash, hash, inked, rune, spike, star, arcRing, mix } from "./gfx";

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
    } else if (shape === "hook" || shape === "wave" || shape === "lance" || shape === "sigil" || shape === "verse" || shape === "frost_stab") {
      reachLooks(g, shape, c, reach, angle, k);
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

/**
 * The reach and melee looks the plain line stood in for (skill_staging.gd `_draw_hook`, `_draw_wave`, `_draw_lance`; arena_view.gd `_draw_melee_strike`
 * sigil, verse, frost_stab). Drawn at the fighter's feet, along the aim, `reach` px long, `k` 0..1 through the look's life.
 */
function reachLooks(g: Graphics, shape: string, c: Pair, reach: number, angle: number, k: number): void {
  const fade = 1 - k, RW = 12;
  let ax = Math.cos(angle), ay = Math.sin(angle) * Y_SCALE;
  const al = Math.hypot(ax, ay) || 1; ax /= al; ay /= al;
  const sx = -ay, sy = ax, root: [number, number] = [ax * 16, ay * 16 - 49], length = Math.max(20, reach - 16);
  const out = Math.min(1, k * 8 + 0.2);
  const poly = (pts: number[], col: number, w: number, a: number) => g.poly(pts, false).stroke({ color: col, width: w, alpha: a, join: "round", cap: "round" });
  switch (shape) {
    case "hook": {
      const drag = k > 0.5 ? Math.min(1, (k - 0.5) * 2) * 0.55 : 0, rr = length * out * (1 - drag), pts: number[] = [];
      for (let i = 0; i <= 16; i++) { const u = i / 16, sw = Math.sin(u * TAU_ * 1.5 + k * 30) * length * 0.05 * Math.sin(u * Math.PI); pts.push(root[0] + ax * rr * u + sx * sw, root[1] + ay * rr * u + sy * sw); }
      const tx = pts[pts.length - 2], ty = pts[pts.length - 1], claw = length * 0.12;
      for (let i = 1; i <= 6; i++) { const a = (i / 6) * Math.PI; pts.push(tx + ax * Math.sin(a) * claw * 0.6 - sx * (1 - Math.cos(a)) * claw * 0.5, ty + ay * Math.sin(a) * claw * 0.6 - sy * (1 - Math.cos(a)) * claw * 0.5); }
      poly(pts, STYLE.ink, RW * 0.8, 0.7 * fade); poly(pts, c[0], RW * 0.5, 0.95 * fade); poly(pts, c[1], 2.2, fade);
      if (k < 0.35) star(g, tx, ty, RW * 1.2, 5, c, fade, 3);
      break;
    }
    case "wave": {
      const radius = length * 0.3, far = out * length, cx = root[0] + ax * (far - radius), cy = root[1] + ay * (far - radius), outer: number[] = [], inner: number[] = [];
      for (let i = 0; i <= 16; i++) { const a = -1.3 + (2.6 * i) / 16, dx = ax * Math.cos(a) + sx * Math.sin(a), dy = ay * Math.cos(a) + sy * Math.sin(a); outer.push(cx + dx * radius, cy + dy * radius); inner.push(cx + dx * radius * 0.65 - ax * radius * 0.1 * (1 - Math.abs(Math.sin(a))), cy + dy * radius * 0.65 - ay * radius * 0.1 * (1 - Math.abs(Math.sin(a)))); }
      const rev: number[] = []; for (let i = inner.length - 2; i >= 0; i -= 2) rev.push(inner[i], inner[i + 1]);
      g.poly([...outer, ...rev]).fill({ color: c[0], alpha: 0.55 * fade });
      poly(outer, STYLE.ink, RW * 0.5, 0.7 * fade); poly(outer, c[0], RW * 0.3, 0.95 * fade); poly(outer, c[1], 2.5, fade);
      g.moveTo(root[0], root[1]).lineTo(cx + ax * radius * 0.2, cy + ay * radius * 0.2 - 14).stroke({ color: c[1], width: 2.5, alpha: 0.6 * fade });
      break;
    }
    case "lance": {
      const shoot = Math.min(1, k * 14 + 0.3), tx = root[0] + ax * length * shoot, ty = root[1] + ay * length * shoot, half = RW * 0.8;
      inked(g, [root[0] + sx * half, root[1] + sy * half, tx + ax * half * 0.6, ty + ay * half * 0.6, root[0] - sx * half, root[1] - sy * half, root[0] - ax * half * 0.8, root[1] - ay * half * 0.8], c[0], 0.45 * fade, 1.5);
      g.moveTo(root[0], root[1]).lineTo(tx, ty).stroke({ color: c[1], width: 3, alpha: fade });
      for (let i = 0; i < 4; i++) { const lane = (i < 2 ? 1 : -1) * half * (1.4 + 0.5 * (i % 2)), x0 = root[0] + ax * length * (0.25 + 0.15 * i) * shoot + sx * lane, y0 = root[1] + ay * length * (0.25 + 0.15 * i) * shoot + sy * lane; g.moveTo(x0, y0).lineTo(x0 + ax * length * 0.35 * shoot, y0 + ay * length * 0.35 * shoot).stroke({ color: c[1], width: 2, alpha: 0.6 * fade }); }
      if (k < 0.35) star(g, tx, ty, RW * 1.3, 5, c, fade, 3);
      break;
    }
    case "sigil": {
      const px = ax * reach, py = ay * reach - 55, r = 10 + 8 * k, sq: number[] = [];
      facet(g, px, py, r * 1.5, c[0], 0.22 * fade);
      g.circle(px, py, r).stroke({ color: STYLE.ink, width: 4, alpha: 0.6 * fade }); g.circle(px, py, r).stroke({ color: c[0], width: 2, alpha: fade });
      for (let i = 0; i < 5; i++) { const a = k * 15 + (TAU_ * i) / 4; sq.push(px + Math.cos(a) * r * 0.75, py + Math.sin(a) * r * 0.75); }
      poly(sq, c[1], 2, fade);
      g.moveTo(sq[0], sq[1]).lineTo(sq[4], sq[5]).stroke({ color: c[1], width: 1.5, alpha: 0.6 * fade }); g.moveTo(sq[2], sq[3]).lineTo(sq[6], sq[7]).stroke({ color: c[1], width: 1.5, alpha: 0.6 * fade });
      if (k < 0.2) star(g, px, py, 8 + 6 * k, 4, c, fade, 1);
      break;
    }
    case "frost_stab": {
      const len = length * (0.5 + 0.5 * k), tx = root[0] + ax * len, ty = root[1] + ay * len, wv: number[] = [];
      for (let i = 0; i <= 12; i++) { const u = i / 12, o = Math.sin(u * TAU_ * 1.5 + k * 24) * 5 * (1 - u * 0.5); wv.push(root[0] + ax * len * u + sx * o, root[1] + ay * len * u + sy * o); }
      poly(wv, STYLE.ink, 5, 0.6 * fade); poly(wv, c[0], 3, fade); poly(wv, c[1], 1.2, 0.9 * fade);
      for (let i = 0; i < 4; i++) { const bx = tx - ax * (6 + 5 * i) + sx * (i - 1.5) * 7, by = ty - ay * (6 + 5 * i) + sy * (i - 1.5) * 7; inked(g, [bx + ax * (14 - 2 * i), by + ay * (14 - 2 * i), bx + sx * 2.5, by + sy * 2.5, bx - sx * 2.5, by - sy * 2.5], c[1], fade, 1.2); }
      facet(g, tx, ty, 9 + 5 * k, c[0], 0.3 * fade);
      if (k < 0.2) star(g, tx, ty, 10 + 6 * k, 6, c, fade, 2);
      break;
    }
    default: { // verse: lines of glowing script streaking out of the scroll across the hit's width
      for (let i = 0; i < 5; i++) {
        const lane = ((i - 2) / 2) * 16 * (0.4 + 0.6 * k), hx = root[0] + ax * length * (0.4 + 0.6 * k) + sx * lane, hy = root[1] + ay * length * (0.4 + 0.6 * k) + sy * lane, tl = 16 + 6 * (i % 2);
        g.moveTo(hx - ax * tl, hy - ay * tl).lineTo(hx, hy).stroke({ color: STYLE.ink, width: 4, alpha: 0.6 * fade });
        g.moveTo(hx - ax * tl, hy - ay * tl).lineTo(hx, hy).stroke({ color: c[0], width: 2.5, alpha: fade });
        facet(g, hx, hy, 1.8, c[1], fade);
      }
    }
  }
}
const TAU_ = Math.PI * 2;

/** Projectile shapes drawn flat on the floor rather than as a head in the air. */
export const GROUND_SHAPES: ReadonlySet<string> = new Set(["roots", "stampede", "crawl_rune"]);

/** One ground projectile at the origin, moving along the screen vector `u` (arena_view.gd `_draw_ground_projectile`): roots bursting up along the way, spirit beasts galloping, a rune creeping and leaving a trail. */
export function drawGroundProjectile(g: Graphics, shape: string, c: Pair, r: number, u: [number, number], age: number): void {
  g.clear();
  const l = Math.hypot(u[0], u[1]) || 1, ax = u[0] / l, ay = u[1] / l, sx = -ay, sy = ax;
  const t = age * 60;
  switch (shape) {
    case "roots": {
      const traveled = Math.max(0, age * 300);
      for (let k = 0; k < 6; k++) {
        const d = k * r * 0.8;
        if (d > traveled) break;
        const side = (hash(k, 1) - 0.5) * r;
        spike(g, -ax * d + sx * side, -ay * d + sy * side, r * 0.25, r * (1.8 - k * 0.25), (hash(k, 2) - 0.5) * r, mix(STYLE.graceDark, c[0], 0.5), c[1]);
      }
      arcRing(g, 0, 0, r * 0.8, c[0], 0.6, 2);
      break;
    }
    case "stampede": {
      for (let k = 0; k < 3; k++) {
        const off = (k - 1) * r * 1.1, back = Math.abs(k - 1) * r, bx = sx * off - ax * back, by = sy * off - ay * back - Math.abs(Math.sin(t * 0.5 + k * 1.3)) * 4;
        // a see-through beast: a body, a head toward the way, legs scissoring
        g.ellipse(bx, by - r * 0.5, r * 0.9, r * 0.45).fill({ color: c[0], alpha: 0.45 }).stroke({ color: c[1], width: 1.5, alpha: 0.8 });
        g.circle(bx + ax * r * 0.9, by - r * 0.7, r * 0.35).fill({ color: c[1], alpha: 0.6 });
        for (let i = 0; i < 4; i++) { const sw = Math.sin(t * 0.6 + i * 1.7 + k) * r * 0.3; g.moveTo(bx + (i - 1.5) * r * 0.4, by - r * 0.3).lineTo(bx + (i - 1.5) * r * 0.4 + sw, by + 3).stroke({ color: c[0], width: 2, alpha: 0.6 }); }
      }
      for (let k = 0; k < 4; k++) facet(g, -ax * r * (1.5 + k), -ay * r * (1.5 + k), r * (0.5 - k * 0.08), c[0], 0.2);
      break;
    }
    default: { // crawl_rune
      for (let k = 0; k < 3; k++) arcRing(g, -ax * r * (1.2 + k * 0.9), -ay * r * (1.2 + k * 0.9), r * (0.6 - k * 0.12), c[0], 0.4 - k * 0.1, 2);
      rune(g, 0, 0, r * 1.3, c, 1, t * 3);
    }
  }
  void floorWash; void crackStar;
}
