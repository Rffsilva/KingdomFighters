// Phase 0 spike: the first slice of scripts/sim/combat_sim.gd in TypeScript.
// Covers walking (FREE fighters only), body separation and the arena clamp, with no walls.
// Rules kept from the GDScript: integers only; "/" truncates toward zero (GDScript int division), so it is `div`.

export const UNITS_PER_PX = 100;
export const TICKS_PER_SECOND = 60;
export const FACING_SCALE = 1000;
export const NONE = -1;

export const FACING_VECTORS: ReadonlyArray<readonly [number, number]> = [
  [1000, 0], [707, 707], [0, 1000], [-707, 707], [-1000, 0], [-707, -707], [0, -1000], [707, -707],
];

<<<<<<< HEAD
/** Integer division that truncates toward zero, like GDScript's `/` on ints. */
export const div = (a: number, b: number): number => Math.trunc(a / b);

export function isqrt(n: number): number {
  if (n < 2) return n;
  let x = n;
  let y = div(x + 1, 2);
  while (y < x) {
    x = y;
    y = div(x + div(n, x), 2);
  }
  return x;
}
=======
import { div, isqrt } from "./util/int";
export { div, isqrt };
>>>>>>> origin/main

const clamp = (v: number, lo: number, hi: number) => (v < lo ? lo : v > hi ? hi : v);

export interface FighterSpec {
  pos_px: [number, number];
  facing: number;
  move_speed: number; // px per second, as CombatSim.move_speed_of gives it
  radius: number; // px
}

export interface SimConfig {
  arena_half_width: number;
  arena_half_height: number;
}

export interface Fighter {
  x: number; // sim units (px * UNITS_PER_PX)
  y: number;
  facing: number;
  speed: number;
  radius: number;
}

export interface Input {
  moveDir: number;
}

export class MoveSim {
  fighters: Fighter[] = [];
  tick = 0;
  constructor(readonly config: SimConfig) {}

  addFighter(spec: FighterSpec): number {
    this.fighters.push({
      x: spec.pos_px[0] * UNITS_PER_PX,
      y: spec.pos_px[1] * UNITS_PER_PX,
      facing: spec.facing,
      speed: spec.move_speed,
      radius: spec.radius,
    });
    return this.fighters.length - 1;
  }

  private unitsPerTick(pxPerSecond: number): number {
    return div(pxPerSecond * UNITS_PER_PX, TICKS_PER_SECOND);
  }

  step(inputs: Input[]): void {
    this.fighters.forEach((f, i) => {
      const dir = inputs[i]?.moveDir ?? NONE;
      if (dir !== NONE) {
        f.facing = dir;
        const v = FACING_VECTORS[dir];
        const u = this.unitsPerTick(f.speed);
        f.x += div(v[0] * u, FACING_SCALE);
        f.y += div(v[1] * u, FACING_SCALE);
      }
    });
    this.separate();
    for (const f of this.fighters) this.clampToArena(f);
    this.tick += 1;
  }

  private separate(): void {
    const n = this.fighters.length;
    for (let i = 0; i < n; i++) {
      const a = this.fighters[i];
      const ra = a.radius * UNITS_PER_PX;
      for (let j = i + 1; j < n; j++) {
        const b = this.fighters[j];
        const minDist = ra + b.radius * UNITS_PER_PX;
        const dx = b.x - a.x;
        const dy = b.y - a.y;
        if (dx >= minDist || dx <= -minDist || dy >= minDist || dy <= -minDist) continue;
        const distSq = dx * dx + dy * dy;
        if (distSq >= minDist * minDist) continue;
        const dist = isqrt(distSq);
        let px: number, py: number;
        if (dist === 0) {
          px = minDist;
          py = 0;
        } else {
          px = div(dx * (minDist - dist), dist);
          py = div(dy * (minDist - dist), dist);
        }
        a.x -= div(px, 2);
        a.y -= div(py, 2);
        b.x += px - div(px, 2);
        b.y += py - div(py, 2);
      }
    }
  }

  private clampToArena(f: Fighter): void {
    const hw = (this.config.arena_half_width - f.radius) * UNITS_PER_PX;
    const hh = (this.config.arena_half_height - f.radius) * UNITS_PER_PX;
    f.x = clamp(f.x, -hw, hw);
    f.y = clamp(f.y, -hh, hh);
  }
}
