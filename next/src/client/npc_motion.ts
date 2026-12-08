// The life of the courtyard's people, ported from scripts/game/npc_motion.gd (breathing, acts, sway, glancing at the player, idle facing, pacing).
// Pure and deterministic: a function of the id, the tick and where the player stands. View-side only (the NPCs are figures, not sim fighters).
const BREATH_AMOUNT = 0.018, GREET_SPEED = 0.22, GREET_BOB = 2.5;
/** Per NPC: [breath period, act period, act start, act length, phase] in ticks. */
export const DEFS: Record<string, [number, number, number, number, number]> = {
  blacksmith: [170, 2880, 250, 70, 0], trainer: [150, 2640, 220, 70, 71], helper: [180, 2160, 180, 60, 13], weapon_master: [175, 2560, 230, 70, 47],
  timeline: [190, 2400, 200, 80, 37], gambler: [155, 2080, 170, 60, 61], marshal: [165, 2480, 200, 70, 83], gatekeeper: [200, 2720, 240, 80, 101],
  arena: [160, 2400, 200, 70, 53], duel_pit: [140, 2240, 190, 60, 89], online: [185, 2880, 240, 90, 29], kingdom_bank: [0, 90, 0, 90, 0],
  armory: [165, 2480, 210, 80, 19], banker: [175, 2640, 100, 60, 7], folk_farrier: [170, 2400, 180, 90, 23], folk_healer: [190, 3360, 260, 80, 59], folk_farmer: [160, 2880, 240, 80, 97],
};
/** Facing steps in the client's numbering (0 E, 1 SE, 2 S, 3 SW, 4 W, 5 NW, 6 N, 7 NE) are the same as Godot's FACE_STEPS. */
const NOTICE_RANGE = 420, GLANCE_RANGE = 230, GLANCE_EVERY = 1800, GLANCE_LENGTH = 60, CLOSE_RANGE = 70;
const LOOKS: Record<string, number[]> = {
  helper: [750, 2, 3, 2, 1, 2, 4], trainer: [650, 0, 1, 0, 2, 0, 7], blacksmith: [850, 2, 3, 2, 2, 1], weapon_master: [1000, 2, 0, 2, 1, 2, 4], timeline: [1050, 2, 3, 2, 1, 2],
  gambler: [700, 2, 1, 2, 3, 2, 2], marshal: [850, 2, 1, 2, 0, 2, 3, 2, 4], steward: [1150, 1, 2, 1, 0, 1], gatekeeper: [550, 2, 1, 2, 3, 2, 0, 2, 4], arena: [700, 2, 3, 2, 1, 7],
  duel_pit: [800, 2, 1, 2, 3, 0, 4], online: [600, 2, 1, 2, 3, 2, 4, 2, 0], armory: [950, 2, 3, 2, 4, 2], kingdom_bank: [1100, 2, 1, 2], banker: [1100, 2, 1, 2],
  quartermaster: [900, 2, 3, 2, 1], folk_farrier: [800, 0, 0, 1, 2, 0], folk_healer: [1000, 4, 3, 4, 2], folk_farmer: [750, 2, 1, 0, 2, 3],
};
const DEFAULT_LOOK = [800, 2, 1, 2, 3];
/** Pacing: [axis x, axis y, amplitude px, cycle ticks]. */
const PACE: Record<string, [number, number, number, number]> = {
  gatekeeper: [1, 0, 17, 5400], trainer: [0, 1, 13, 4920], helper: [1, 0, 15, 5760], arena: [1, 0, 15, 5280], duel_pit: [1, 0, 13, 5640], online: [1, 0, 15, 5160], weapon_master: [0, 1, 9, 6000],
};
const PACE_WALK_SHARE = 0.05;
const REPEAT: Record<string, number> = { blacksmith: 3, folk_farrier: 3, trainer: 2, gambler: 2, marshal: 2 };

const posmod = (a: number, n: number): number => ((a % n) + n) % n;
export const breath = (id: string, tick: number): number => { const d = DEFS[id]; return !d || d[0] === 0 ? 0 : Math.sin((Math.PI * 2 * (tick + d[4])) / d[0]) * BREATH_AMOUNT; };
export function actProgress(id: string, tick: number): number {
  const d = DEFS[id];
  if (!d) return 0;
  const at = (tick + d[4]) % d[1];
  return at < d[2] || at >= d[2] + d[3] ? 0 : (at - d[2]) / d[3];
}
export const act = (id: string, tick: number): number => { const p = actProgress(id, tick); return p <= 0 ? 0 : Math.sin(Math.PI * p); };
export function actRepeating(id: string, tick: number): number { const p = actProgress(id, tick); return p <= 0 ? 0 : Math.max(posmod(p * (REPEAT[id] ?? 1), 1), 0.001); }
export const sway = (id: string, tick: number, speed = 0.03): number => Math.sin((tick + (DEFS[id]?.[4] ?? 0)) * speed);
export const greet = (tick: number, lit: boolean): number => (lit ? -Math.abs(Math.sin(tick * GREET_SPEED)) * GREET_BOB : 0);
export function facingIndex(dx: number, dy: number): number { return posmod(Math.round(Math.atan2(dy, dx) / (Math.PI / 4)), 8); }
/** The facing (0..7) toward the player when he is near enough to be noticed, else -1. */
export function facingToward(fx: number, fy: number, px: number, py: number): number {
  const d = Math.hypot(px - fx, py - fy);
  return d < 1 || d > NOTICE_RANGE ? -1 : facingIndex(px - fx, py - fy);
}
export function glancing(id: string, tick: number, dist: number): boolean {
  if (dist > GLANCE_RANGE) return false;
  if (dist <= CLOSE_RANGE) return true;
  return (tick + (DEFS[id]?.[4] ?? 0) * 7) % GLANCE_EVERY < GLANCE_LENGTH;
}
export function idleFacing(id: string, tick: number): number {
  const l = LOOKS[id] ?? DEFAULT_LOOK, ph = DEFS[id]?.[4] ?? 0, n = l.length - 1;
  return l[1 + (Math.trunc((tick + ph * 13) / l[0]) % n)];
}
/** Where a pacing NPC stands (px offset) and whether it is walking, with the facing it walks in. */
export function pace(id: string, clock: number): { dx: number; dy: number; walking: boolean; facing: number } {
  const d = PACE[id];
  if (!d) return { dx: 0, dy: 0, walking: false, facing: -1 };
  const at = posmod(clock, d[3]) / d[3], rest = 0.5 - PACE_WALK_SHARE;
  let t: number, dir = 0;
  if (at < rest) t = -1; else if (at < 0.5) { t = -1 + (2 * (at - rest)) / PACE_WALK_SHARE; dir = 1; } else if (at < 0.5 + rest) t = 1; else { t = 1 - (2 * (at - 0.5 - rest)) / PACE_WALK_SHARE; dir = -1; }
  return { dx: d[0] * d[2] * t, dy: d[1] * d[2] * t, walking: dir !== 0, facing: dir !== 0 ? facingIndex(d[0] * dir, d[1] * dir) : -1 };
}

/** What one NPC does this tick: where it stands, which way it faces, whether it walks, the swing of its act and how it breathes. */
export interface NpcLife { dx: number; dy: number; facing: number; moving: boolean; breath: number; act: number; bob: number }
export function npcLife(id: string, tick: number, home: { x: number; y: number }, player: { x: number; y: number } | null, lit: boolean): NpcLife {
  const p = pace(id, tick), x = home.x + p.dx, y = home.y + p.dy;
  let facing = idleFacing(id, tick);
  if (p.walking) facing = p.facing;
  else if (player) { const f = facingToward(x, y, player.x, player.y); if (f >= 0) facing = f; }
  return { dx: p.dx, dy: p.dy, facing, moving: p.walking, breath: breath(id, tick), act: actRepeating(id, tick), bob: greet(tick, lit) };
}
