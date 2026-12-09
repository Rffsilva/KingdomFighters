// The body language of a fighter: port of character_painter.gd's _animate, _pose, _twist_target and their helpers, from the rig's numbers
// (art/human/rig.tres), the races' looks (art/style/races.tres) and the boss builds (data/boss_builds.json). It reads the sim after each
// step and keeps the eased state per fighter (springs, knock, hold), exactly the view-side state the Godot painter kept. The client only draws
// what it returns (`MotionView`): arm poses in (forward, outward, up), body and head offsets, twist, squash, step, fall. View-side only.
import { ActionData } from "../sim/action_data";
import { FighterState } from "../sim/fighter_state";
import { UnitData } from "../sim/unit_data";
import type { MotionView, V3 } from "../client/contract";

const STATUS = FighterState.Status, PHASE = FighterState.Phase;
const RIGHT = 1, LEFT = -1;
const GUARD: V3 = [0.6, 0.15, -0.6], REST: V3 = [0.1, 0.25, -1.0], WIND_BACK: V3 = [-0.4, 0.2, -0.6], EXTENDED: V3 = [1.0, 0.0, 0.05];
const BLOCK: V3 = [0.6, -0.15, 0.6], TUCK: V3 = [0.2, 0.3, -0.9], REELING: V3 = [-0.5, 0.4, -0.5];
/** Px the body of a fighter that got hit jumps side to side through the hold (arena_view.gd `_draw_fighter_body`). */
const HOLD_SHAKE = 3;
const SHIELD_PROP = { is_shield_prop: () => true, family_id: () => "shield", two_handed: false, shield: null };
const RACE_WINDUP_CROUCH = 12, RACE_SKITTER_SPEED = 1.1, RACE_RATTLE_EVERY = 90, RACE_RATTLE_TICKS = 12;
const FACING: [number, number][] = [[1, 0], [0.707, 0.707], [0, 1], [-0.707, 0.707], [-1, 0], [-0.707, -0.707], [0, -1], [0.707, -0.707]];

const clamp = (v: number, a: number, b: number) => Math.max(a, Math.min(b, v));
const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
const len3 = (a: V3) => Math.hypot(a[0], a[1], a[2]);
const zero3 = (a: V3) => len3(a) < 1e-5;
const norm3 = (a: V3): V3 => { const l = len3(a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
const lerp3 = (a: V3, b: V3, t: number): V3 => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
const add3 = (a: V3, b: V3): V3 => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const sub3 = (a: V3, b: V3): V3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const mul3 = (a: V3, k: number): V3 => [a[0] * k, a[1] * k, a[2] * k];
const dot3 = (a: V3, b: V3) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross3 = (a: V3, b: V3): V3 => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const limit2 = (v: [number, number], m: number): [number, number] => { const l = Math.hypot(v[0], v[1]); return l > m && l > 0 ? [(v[0] / l) * m, (v[1] / l) * m] : v; };

/** "(a, b, c)" (how the data export writes a Vector3) or an array to a V3. */
export function parseV3(v: any): V3 {
  if (Array.isArray(v)) return [Number(v[0]) || 0, Number(v[1]) || 0, Number(v[2]) || 0];
  if (typeof v === "string") { const n = v.replace(/[()\s]/g, "").split(",").map(Number); return [n[0] || 0, n[1] || 0, n[2] || 0]; }
  return [0, 0, 0];
}

/** Turns pose a toward b by t along the arc between their directions (a straight blend of near-opposites would flick the arm). */
export function blend(a: V3, b: V3, t: number): V3 {
  if (zero3(a) || zero3(b)) return lerp3(a, b, t);
  const f = norm3(a), to = norm3(b);
  const c = cross3(f, to);
  if (dot3(c, c) < 0.0001) {
    if (dot3(f, to) > 0) return norm3(lerp3(f, to, t));
    let axis = cross3(f, [0, 0, 1]);
    if (zero3(axis)) axis = cross3(f, [1, 0, 0]);
    return rotate3(f, norm3(axis), Math.PI * t);
  }
  const ang = Math.acos(clamp(dot3(f, to), -1, 1)), s = Math.sin(ang);
  return add3(mul3(f, Math.sin((1 - t) * ang) / s), mul3(to, Math.sin(t * ang) / s));
}
function rotate3(v: V3, axis: V3, a: number): V3 {
  const c = Math.cos(a), s = Math.sin(a);
  return add3(add3(mul3(v, c), mul3(cross3(axis, v), s)), mul3(axis, dot3(axis, v) * (1 - c)));
}
const along = (path: V3[], u: number): V3 => {
  if (path.length === 1) return path[0];
  const x = u * (path.length - 1), k = Math.min(Math.trunc(x), path.length - 2);
  return blend(path[k], path[k + 1], x - k);
};

interface Motion { windup: V3; strike: V3[]; off?: V3; both: boolean; crouch: number; lean?: number; wrist?: number; twist?: number; spin: boolean; hop?: number; releases: boolean; unarmed: boolean; barrage: boolean; raw: any }
interface Hold { pose: V3; aim: V3; freeOff: boolean; sway?: number }

export interface FighterMotionData {
  rig: Record<string, any>;
  races: any[];
  builds: { stances: Record<string, any>; builds: Record<string, any>; fighters: Record<string, any>; mini_boss: any } | null;
}

export class MotionBuilder {
  private rig: any;
  private motions = new Map<string, Motion>();
  private restHolds: Record<string, Hold> = {};
  private guardHolds: Record<string, Hold> = {};
  private books: Record<string, any>;
  private raceOf = new Map<string, any>();
  private state = new Map<number, any>();
  private pendingHits = new Map<number, number>();
  private walk = new Map<number, number>();
  private walkAt = new Map<number, [number, number]>();
  private simRef: any = null;
  /** The impact hold (character_painter.gd `_holds`, `_held_pose`): the ticks a body keeps its hit pose, by fighter. */
  /** Which way a hit turns a body: one way for half the fighters, the other for the rest (Godot goes by the instance id; the parity test sets it). */
  hitTwistSign: (i: number) => number = (i) => (i % 2 === 0 ? 1 : -1);
  private holds = new Map<number, number>();
  private heldPose = new Map<number, MotionView>();

  constructor(private data: FighterMotionData) {
    const rig = (this.rig = data.rig);
    for (const [k, m] of Object.entries<any>(rig.motions ?? {})) {
      this.motions.set(k, {
        windup: m.windup !== undefined ? parseV3(m.windup) : WIND_BACK, strike: (m.strike ?? []).length ? m.strike.map(parseV3) : [EXTENDED],
        off: m.off !== undefined ? parseV3(m.off) : undefined, both: !!m.both, crouch: m.crouch ?? 0, lean: m.lean, wrist: m.wrist, twist: m.twist, spin: !!m.spin,
        hop: m.hop, releases: !!m.releases, unarmed: !!m.unarmed, barrage: !!m.barrage, raw: m,
      });
    }
    const hold = (h: any): Hold => ({ pose: parseV3(h.pose), aim: h.aim !== undefined ? parseV3(h.aim) : [0, 0, 0], freeOff: !!h.free_off, sway: h.sway });
    for (const [k, h] of Object.entries<any>(rig.rest_holds ?? {})) this.restHolds[k] = hold(h);
    for (const [k, h] of Object.entries<any>(rig.guard_holds ?? {})) this.guardHolds[k] = hold(h);
    this.books = rig.books ?? {};
    for (const l of data.races) this.raceOf.set(String(l.race_id), { ...l, rest_arms: parseV3(l.rest_arms) });
  }

  /** The view saw fighter `i` hit by a blow of rung `rung` (1..5): its next knock is sized by it. */
  noteHit(i: number, rung: number): void { this.pendingHits.set(i, Math.max(this.pendingHits.get(i) ?? 0, rung)); }
  /** A hit, a block or a parry holds the drawn body for its hitstop frames (the sim does not freeze): the victim's, and a melee attacker's. */
  noteHold(i: number, frames: number): void {
    if (frames <= 0) return;
    this.holds.set(i, Math.max(this.holds.get(i) ?? 0, frames));
    this.heldPose.delete(i);
  }
  holdOf(i: number): number { return this.holds.get(i) ?? 0; }

  private by(table: number[], rung: number, none = 1): number {
    return rung <= 0 || !table || !table.length ? none : table[clamp(rung, 1, table.length) - 1];
  }
  private motionOf(f: any): Motion | null {
    if (f.status !== STATUS.ACTION || f.action.kind !== ActionData.Kind.ATTACK) return null;
    const name = this.rig.attack_motions?.[f.action.id] ?? this.rig.default_motion;
    return this.motions.get(name) ?? this.motions.get(this.rig.default_motion) ?? null;
  }
  private rungNow(f: any, boss: boolean): number {
    if (f.status !== STATUS.ACTION || !f.action || f.action.kind !== ActionData.Kind.ATTACK || boss) return 0;
    return rungOfAction(f.action);
  }
  private family(w: any): string { return w ? String(w.family_id()) : ""; }
  private offHeld(w: any): boolean { return !!w && (this.rig.off_hand_held ?? []).includes(this.family(w)); }
  private grips(f: any): boolean {
    const main = f.main_hand();
    if (!main || !main.two_handed || this.offHeld(main) || this.books[this.family(main)]) return false;
    const m = this.motionOf(f);
    return !m || !m.both;
  }
  private swingSide(f: any, a: any): number {
    const main = f.main_hand();
    if (main && main.two_handed) return RIGHT;
    if (a.kind === ActionData.Kind.BLOCK && main && main.shield) return LEFT;
    return RIGHT;
  }
  private holdable(w: any): boolean { return !(w.is_shield_prop() || this.books[this.family(w)] || (this.rig.dangling ?? {})[this.family(w)]); }
  private restHoldOf(w: any): Hold | null {
    if (!w || !this.holdable(w)) return null;
    const fam = this.family(w);
    const name = this.offHeld(w) ? "bow" : this.rig.rest_hold_of?.[fam] ?? (w.two_handed ? this.rig.rest_default_two : this.rig.rest_default_one);
    return this.restHolds[name] ?? null;
  }
  private guardHoldOf(w: any): Hold | null {
    if (!w || !this.holdable(w)) return null;
    const fam = this.family(w);
    const name = this.offHeld(w) ? "bow" : this.rig.guard_hold_of?.[fam] ?? (w.two_handed ? this.rig.guard_default_two : this.rig.guard_default_one);
    return this.guardHolds[name] ?? null;
  }
  private heldIn(f: any, side: number): any {
    const main = f.main_hand();
    if (main && main.two_handed && this.grips(f)) return side === RIGHT ? main : null;
    if (main && main.two_handed && (this.offHeld(main) || this.books[this.family(main)])) return side === LEFT ? main : null;
    if (side === RIGHT) return main;
    // The shield a shield weapon carries is its own thing in the off hand (ShieldProp.of), never the weapon: the off arm keeps its guard.
    return main && main.shield ? SHIELD_PROP : null;
  }
  private carrying(f: any): boolean {
    if (f.status === STATUS.FREE || f.status === STATUS.KO || f.status === STATUS.HITSTUN) return true;
    return f.status === STATUS.ACTION && f.action.kind === ActionData.Kind.DODGE;
  }
  private guarding(f: any): boolean {
    if (f.status === STATUS.BLOCKSTUN) return true;
    return f.status === STATUS.ACTION && f.action.kind === ActionData.Kind.BLOCK && this.swingSide(f, f.action) !== LEFT;
  }
  private windupCurve(t: number): number { const u = clamp(t / Math.max(this.rig.windup_peak, 0.01), 0, 1); return 1 - (1 - u) * (1 - u); }
  private phaseProgress(f: any): number {
    const a = f.action, p = f.phase();
    if (p === PHASE.STARTUP) return (f.action_tick + 1) / Math.max(1, a.startup);
    if (p === PHASE.ACTIVE) return (f.action_tick - a.startup + 1) / Math.max(1, a.active);
    return (f.action_tick - a.startup - a.active + 1) / Math.max(1, a.recovery);
  }
  private returnOf(f: any, rung: number): number {
    const a = f.action;
    const t = (f.action_tick - a.startup - a.active) / Math.max(a.recovery, 1);
    const hold = this.by(this.rig.rung_hold, rung, 0);
    return clamp((t - hold) / Math.max(1 - hold, 0.01), 0, 1);
  }
  private gatherOf(f: any, rung: number): number {
    if (this.by(this.rig.gather_crouch, rung, 0) <= 0 || f.phase() !== PHASE.STARTUP) return 0;
    const t = (f.action_tick + 1) / Math.max(f.action.startup, 1);
    const part = this.by(this.rig.gather_part, rung, 0.5);
    if (t < part) { const c = t / part; return c * c * (3 - 2 * c); }
    return clamp(1 - (t - part) / Math.max(1 - part, 0.01), 0, 1);
  }
  private isCast(f: any, rung: number): boolean {
    if (rung < this.rig.cast_from_rung || !f.action) return false;
    return f.action.reach === 0 && f.action.required_class !== ActionData.WeaponClass.MELEE;
  }
  private activeStepShare(a: any, since: number): number {
    const r = this.rig;
    if (a.active < r.long_active_ticks) return 1;
    const from = r.attack_step_ticks + r.active_step_hold;
    let u = clamp((since + 1 - from) / Math.max(a.active - from, 1), 0, 1);
    u = u * u * (3 - 2 * u);
    return lerp(1, r.active_step_rest, u);
  }
  private stepsIn(a: any): boolean { return !!a && a.kind !== ActionData.Kind.DODGE && a.kind !== ActionData.Kind.BLOCK && a.move_distance === 0; }
  private hopCurve(f: any): number {
    const a = f.action;
    let from = a.startup, length = a.active;
    if (a.move_frames > 0) { from = a.move_start; length = a.move_frames; }
    const k = f.action_tick - from;
    return k < 0 || k >= length ? 0 : Math.sin((Math.PI * (k + 1)) / (length + 1));
  }
  private sweepOf(m: Motion): number {
    if (!m.raw.strike || !m.raw.strike.length) return 0.5;
    const last = m.strike[m.strike.length - 1];
    const travel = Math.abs(m.windup[1] - last[1]) + 0.5 * Math.abs(m.windup[2] - last[2]);
    return clamp(0.5 + 0.5 * travel, 0.5, 1);
  }
  private offArmFree(f: any, side: number): boolean {
    if (this.grips(f)) return false;
    const held = this.heldIn(f, side);
    return !held || held.is_shield_prop();
  }

  private pose(f: any, side: number, boss: boolean): V3 {
    let held = this.heldIn(f, side);
    // A tome is held in both hands: each keeps it up in front of the chest (`_two_hand_book`).
    const main = f.main_hand();
    if (main && main.two_handed && this.books[this.family(main)]?.both_hands) held = main;
    const bookGuard = held && this.books[this.family(held)]?.guard;
    const guard: V3 = bookGuard ? parseV3(bookGuard) : GUARD;
    const guardPose = (): V3 => (held && held === f.main_hand() ? this.guardHoldOf(held)?.pose : null) ?? BLOCK;
    switch (f.status) {
      case STATUS.HITSTUN: return REELING;
      case STATUS.BLOCKSTUN: return guardPose();
      case STATUS.KO: return REST;
      case STATUS.FREE: { const h = this.restHoldOf(held); return h && held === f.main_hand() ? h.pose : guard; }
    }
    const a = f.action, p = f.phase(), t = this.phaseProgress(f);
    const wind = p === PHASE.STARTUP ? this.windupCurve(t) : 1 - (1 - t) * (1 - t);
    const back = t * t * (3 - 2 * t);
    if (a.kind === ActionData.Kind.DODGE) return TUCK;
    if (a.kind === ActionData.Kind.BLOCK) {
      if (this.swingSide(f, a) === LEFT && side === RIGHT) return guard;
      const raised = guardPose();
      return p === PHASE.STARTUP ? blend(guard, raised, wind) : p === PHASE.ACTIVE ? raised : blend(raised, guard, back);
    }
    const m = this.motionOf(f);
    if (m?.barrage && p === PHASE.ACTIVE) {
      const turn = Math.trunc((f.action_tick - a.startup) / 2) % 2;
      return side === (turn === 0 ? RIGHT : LEFT) ? EXTENDED : WIND_BACK;
    }
    const r = this.rungNow(f, boss);
    if (m && !m.both && side !== this.swingSide(f, a)) {
      const off = m.off ?? guard;
      const throwK = this.by(this.rig.rung_off_throw, r, 0);
      if (throwK > 0 && !m.off && this.offArmFree(f, side)) {
        const reach = blend(guard, parseV3(this.rig.off_reach_pose), throwK), thrown = blend(guard, parseV3(this.rig.off_throw_pose), throwK);
        if (p === PHASE.STARTUP) return blend(guard, reach, wind);
        if (p === PHASE.ACTIVE) return blend(reach, thrown, Math.min((f.action_tick - a.startup + 1) / 2, 1));
        const home = this.returnOf(f, r);
        return blend(thrown, guard, home * home * (3 - 2 * home));
      }
      return p === PHASE.STARTUP ? blend(guard, off, wind) : p === PHASE.ACTIVE ? off : blend(off, guard, back);
    }
    const path: V3[] = [m ? m.windup : WIND_BACK, ...(m ? m.strike : [EXTENDED])];
    if (p === PHASE.STARTUP) return blend(guard, path[0], wind);
    if (p === PHASE.ACTIVE) {
      const first = 1 / (path.length - 1), swept = (f.action_tick - a.startup) / Math.max(1, a.active - 1);
      return along(path, first + swept * (1 - first));
    }
    const last = path[path.length - 1];
    let over = last;
    const carry = this.by(this.rig.rung_overshoot, r, 0);
    if (carry > 0 && !zero3(last) && !zero3(path[0])) {
      const pushed = add3(norm3(last), mul3(sub3(norm3(last), norm3(path[0])), carry));
      if (dot3(pushed, pushed) > 0.01) over = mul3(norm3(pushed), len3(last));
    }
    const hold = this.by(this.rig.rung_hold, r, 0);
    if (hold > 0 && t < hold) { const c = t / hold; return blend(last, over, 1 - (1 - c) * (1 - c)); }
    const home = this.returnOf(f, r);
    return blend(over, guard, home * home * (3 - 2 * home));
  }

  private twistTarget(f: any, index: number, walkTicks: number, boss: boolean): number {
    const r = this.rig;
    if (f.status === STATUS.HITSTUN) return r.hit_twist * this.hitTwistSign(index);
    if (f.status === STATUS.KO) return r.hit_twist * 0.6;
    if (f.status === STATUS.FREE) return walkTicks > 0 ? r.walk_twist * Math.sin((Math.PI * (walkTicks + r.walk_frame_ticks * 0.5)) / (2 * r.walk_frame_ticks)) : 0;
    if (f.status !== STATUS.ACTION) return 0;
    const a = f.action;
    if (!a || a.kind === ActionData.Kind.DODGE || a.kind === ActionData.Kind.BLOCK) return 0;
    const m = this.motionOf(f);
    if (m?.spin) return 0;
    let lead = RIGHT;
    if (this.grips(f) && FACING[f.facing & 7][0] < 0) lead = LEFT;
    const side = this.swingSide(f, a) * lead;
    const rung = this.rungNow(f, boss);
    let coil = side * (m?.twist ?? r.twist_swing * (m ? this.sweepOf(m) : 0.5)) * this.by(r.rung_twist, rung);
    if (this.isCast(f, rung)) { const most = r.cast_twist_max / Math.max(r.twist_release, 1); coil = clamp(coil, -most, most); }
    const p = f.phase();
    if (p === PHASE.STARTUP) {
      const t = (f.action_tick + 1) / Math.max(a.startup, 1);
      if (t < r.twist_coil_part) { const c = t / r.twist_coil_part; return coil * c * c * (3 - 2 * c); }
      return coil * (1 - (t - r.twist_coil_part) / (1 - r.twist_coil_part));
    }
    if (p === PHASE.ACTIVE) {
      let u = Math.min((f.action_tick - a.startup + 1) / Math.max(Math.min(a.active, r.attack_step_ticks + 2), 1), 1);
      u = 1 - (1 - u) * (1 - u);
      return -coil * r.twist_release * u;
    }
    const back = this.returnOf(f, rung);
    return -coil * r.twist_release * (1 - back) * (1 - back);
  }

  /** Call once per sim step, before `motion` for each fighter: counts how long each has been walking and forgets a replaced sim. */
  step(sim: any): void {
    if (this.simRef !== sim) { this.simRef = sim; this.state.clear(); this.walk.clear(); this.walkAt.clear(); this.pendingHits.clear(); this.holds.clear(); this.heldPose.clear(); }
    // Holds count down once a sim step (step_holds), before this step's hits are noted.
    for (const [k, n] of this.holds) { if (n <= 1) { this.holds.delete(k); this.heldPose.delete(k); } else this.holds.set(k, n - 1); }
    for (let i = 0; i < sim.fighters.length; i++) {
      const f = sim.fighters[i];
      // Walking is being free and somewhere else than a tick ago (arena_view.gd `_walking`). `moved_on_tick` is a dash's own counter inside
      // an action, never the walk: read here until 2026-12-09, it left every walk without its arm swing, bob, lean and counter-twist.
      const was = this.walkAt.get(i);
      const moving = f.status === STATUS.FREE && !!was && (was[0] !== f.pos.x || was[1] !== f.pos.y);
      this.walk.set(i, moving ? (this.walk.get(i) ?? 0) + 1 : 0);
      this.walkAt.set(i, [f.pos.x, f.pos.y]);
    }
  }

  /** The motion of fighter `i` at the sim's tick: poses, body and head offsets, twist, squash, step, fall. */
  motion(sim: any, i: number): MotionView {
    const hold = this.holdOf(i);
    if (hold <= 0) return this.motionNow(sim, i);
    // The pose of the hold's first tick is drawn until the hold ends; the fighter that got hit shakes through it.
    let held = this.heldPose.get(i);
    if (!held) { held = this.motionNow(sim, i); this.heldPose.set(i, held); }
    const hit = sim.fighters[i].status !== STATUS.ACTION;
    return hit ? { ...held, shake: hold % 2 === 0 ? HOLD_SHAKE : -HOLD_SHAKE } : held;
  }

  /** The facing the body is drawn in: a spinning move turns it through the facings while it is active (`_draw_facing`). */
  private drawFacing(f: any): number {
    if (f.status === STATUS.ACTION && this.motionOf(f)?.spin && f.phase() === PHASE.ACTIVE)
      return (f.facing + Math.trunc((f.action_tick - f.action.startup) / Math.max(1, this.rig.spin_ticks_per_step ?? 1))) % 8;
    return f.facing;
  }
  /** The legs' frame: 0 standing, 1.. the walk cycle, 2 the stride of a lunge or of a motion that strides (`_leg_frame`). */
  private legFrame(f: any, walkTicks: number, lunge: boolean): number {
    let frame = walkTicks > 0 ? 1 + (Math.trunc(walkTicks / this.rig.walk_frame_ticks) % this.rig.walk_frames) : 0;
    if ((this.motionOf(f)?.raw?.stride && f.phase() !== PHASE.RECOVERY) || lunge) frame = 2;
    return frame;
  }

  private motionNow(sim: any, i: number): MotionView {
    const f = sim.fighters[i];
    const r = this.rig;
    const tick = sim.tick;
    const walkTicks = this.walk.get(i) ?? 0;
    const drawFacing = this.drawFacing(f);
    const facing = FACING[drawFacing & 7] ?? FACING[0];
    const alongV: [number, number] = [facing[0], facing[1] * 0.5];
    const p = f.status === STATUS.ACTION ? f.phase() : -1;
    const active = p === PHASE.ACTIVE;
    const boss = !!f.stats.unit && f.stats.unit.category === UnitData.Category.BOSS;
    const rung = this.rungNow(f, boss);
    const race = this.raceOf.get(String(f.stats.race?.id ?? ""));
    const stance = this.builds()?.stances?.[this.builds()?.builds?.[f.stats.unit?.id]?.stance ?? ""] ?? null;
    const own = f.stats.unit ? this.builds()?.builds?.[String(f.stats.unit.id)] : null;

    const targets: Record<number, V3> = { [LEFT]: this.pose(f, LEFT, boss), [RIGHT]: this.pose(f, RIGHT, boss) };
    if (race) {
      if (f.status === STATUS.FREE) for (const s of [LEFT, RIGHT]) targets[s] = add3(targets[s], race.rest_arms);
      else if (p === PHASE.STARTUP && race.windup_arm_scale !== 1 && f.action.kind !== ActionData.Kind.DODGE && f.action.kind !== ActionData.Kind.BLOCK)
        for (const s of [LEFT, RIGHT]) targets[s] = add3(GUARD, mul3(sub3(targets[s], GUARD), race.windup_arm_scale));
    }
    if (stance && f.status === STATUS.FREE) { targets[LEFT] = add3(targets[LEFT], parseV3(stance.left)); targets[RIGHT] = add3(targets[RIGHT], parseV3(stance.right)); }
    const gather = this.gatherOf(f, rung);
    if (gather > 0) for (const s of [LEFT, RIGHT]) targets[s] = blend(targets[s], parseV3(r.gather_pose), gather * r.gather_arms);

    // A boss carries its weapon its own way while it waits (its stance's hold, data/boss_builds.json).
    const bossHold: Hold | null = stance?.hold ? { pose: parseV3(stance.hold.pose ?? [0, 0, 0]), aim: stance.hold.aim !== undefined ? parseV3(stance.hold.aim) : [0, 0, 0], freeOff: !!stance.hold.free_off, sway: stance.hold.sway } : null;
    const holdNow = f.status === STATUS.KO || this.motionOf(f)?.unarmed ? this.restHolds.lowered : this.guarding(f) ? this.guardHoldOf(f.main_hand()) : this.carrying(f) ? (f.status === STATUS.FREE && bossHold ? bossHold : this.restHoldOf(f.main_hand())) : null;
    const hold = f.main_hand() && this.holdable(f.main_hand()) ? holdNow : null;
    const resting = hold ? 1 : 0;
    let sway = 0;
    const motion = this.motionOf(f);
    let wrist = 1;
    if (motion && motion.wrist !== undefined && p !== PHASE.RECOVERY) wrist = motion.wrist;
    if (f.status === STATUS.FREE && walkTicks > 0) {
      const swing = Math.sin((Math.PI * (walkTicks + r.walk_frame_ticks * 0.5)) / (2 * r.walk_frame_ticks)) * r.walk_arm_swing * (race?.arm_swing_scale ?? 1);
      targets[LEFT] = add3(targets[LEFT], [swing, 0, 0]);
      targets[RIGHT] = sub3(targets[RIGHT], [swing, 0, 0]);
      sway = (swing / Math.max(r.walk_arm_swing, 0.001)) * (hold?.sway ?? r.rest_sway);
    }

    let lean = 0;
    switch (f.status) {
      case STATUS.HITSTUN: lean = r.lean_hit; break;
      case STATUS.FREE: if (walkTicks > 0) lean = r.walk_lean; break;
      case STATUS.KO: lean = r.ko_lean; break;
      case STATUS.BLOCKSTUN: lean = r.lean_block; break;
      case STATUS.ACTION:
        if (f.action.kind === ActionData.Kind.DODGE) lean = r.dodge_lean;
        else if (f.action.kind === ActionData.Kind.BLOCK) lean = r.lean_block;
        else if (p === PHASE.STARTUP) lean = r.lean_startup * (race?.windup_scale ?? 1);
        else if (active) lean = (motion?.lean ?? r.lean_active) * (race?.lean_scale ?? 1);
    }
    if (rung > 0 && (p === PHASE.STARTUP || active)) lean *= this.by(r.rung_lean, rung);
    if (boss && f.status === STATUS.ACTION) lean *= r.boss_lean_mult;
    // The attacker bites into a hit that lands: its lean grows through the hold.
    const holdOf = this.holdOf(i);
    if (active && holdOf > 0) lean *= r.impact_lean ?? 1;
    const pushed0: [number, number] = [f.push_total.x, f.push_total.y * 0.5];
    const pl = Math.hypot(pushed0[0], pushed0[1]);
    const pushed: [number, number] = pl > 0 ? [pushed0[0] / pl, pushed0[1] / pl] : (() => { const l = Math.hypot(...alongV) || 1; return [-alongV[0] / l, -alongV[1] / l] as [number, number]; })();
    const twist = this.twistTarget(f, i, walkTicks, boss);
    const carry = this.carrying(f) ? 1 : 0;

    // Ease from last tick's state.
    let st = this.state.get(i);
    let advanced = false;
    const poseFollowK = (): number => {
      const winding = f.status === STATUS.ACTION && p === PHASE.STARTUP;
      return active ? 1 : (winding ? r.windup_follow : r.pose_follow) * (boss ? r.boss_windup_follow : 1);
    };
    if (!st || st.tick > tick) {
      st = { tick, poses: { [LEFT]: targets[LEFT], [RIGHT]: targets[RIGHT] }, lean, wrist, rest: resting, aim: hold?.aim ?? [0, 0, 0], carry, twist, knock: [0, 0], knock_v: [0, 0], stun: 0, hit_rung: 0, weight: 1, hit_side: 1, vel: {}, hair: [0, 0], at: [f.pos.x / 100, f.pos.y / 100], lean_v: 0 };
      this.state.set(i, st);
    } else if (st.tick !== tick) {
      advanced = true;
      const stunned = f.status === STATUS.HITSTUN ? f.stun_ticks : 0;
      const blow = this.pendingHits.get(i) ?? 0;
      this.pendingHits.delete(i);
      if (stunned > (st.stun ?? 0)) {
        st.weight = clamp(stunned / Math.max(r.hit_weight_ticks, 1), r.hit_weight_min, r.hit_weight_max);
        st.hit_rung = blow; st.stun_from = stunned;
        const k = r.hit_knock * st.weight * this.by(r.victim_knock, blow);
        st.knock_v = [st.knock_v[0] + pushed[0] * k, st.knock_v[1] + pushed[1] * k];
        st.hit_side = pushed[0] * alongV[0] + pushed[1] * alongV[1] > 0 ? -1 : 1;
      } else if (blow > 0) {
        st.hit_rung = 0;
        const give = boss ? r.boss_knock * Math.min(this.by(r.victim_knock, blow), 1) : r.unflinched_knock * this.by(r.victim_knock, blow);
        const k = r.hit_knock * give;
        st.knock_v = [st.knock_v[0] + pushed[0] * k, st.knock_v[1] + pushed[1] * k];
      }
      st.stun = stunned;
      const took = st.hit_rung ?? 0;
      const damping = Math.min(r.hit_knock_damping * this.by(r.victim_settle, took), 0.9);
      st.knock_v = [st.knock_v[0] * damping - st.knock[0] * r.hit_knock_stiffness, st.knock_v[1] * damping - st.knock[1] * r.hit_knock_stiffness];
      st.knock = limit2([st.knock[0] + st.knock_v[0], st.knock[1] + st.knock_v[1]], r.hit_knock_max * this.by(r.victim_knock_max, took));
      if (f.status === STATUS.HITSTUN) lean *= st.weight * st.hit_side * this.by(r.victim_lean, took);
      const here: [number, number] = [f.pos.x / 100, f.pos.y / 100];
      const moved: [number, number] = [here[0] - st.at[0], here[1] - st.at[1]];
      st.at = here;
      const trail = limit2([-moved[0] * r.hair_trail, -moved[1] * 0.5 * r.hair_trail], r.hair_trail_max);
      st.hair = [lerp(st.hair[0], trail[0], r.head_stiffness), lerp(st.hair[1], trail[1], r.head_stiffness)];
      const k = poseFollowK();
      const winding = f.status === STATUS.ACTION && p === PHASE.STARTUP;
      const sprung = !active && !winding && r.spring_stiffness > 0 && f.status !== STATUS.KO;
      for (const side of [LEFT, RIGHT]) {
        const before: V3 = st.poses[side];
        if (sprung) {
          const vOld: V3 = st.vel[side] ?? [0, 0, 0];
          const v = add3(mul3(vOld, r.spring_damping), mul3(sub3(norm3(targets[side]), norm3(before)), r.spring_stiffness));
          const moved3 = add3(norm3(before), v);
          st.poses[side] = dot3(moved3, moved3) > 0.01 ? norm3(moved3) : targets[side];
          st.vel[side] = v;
        } else {
          st.poses[side] = blend(before, targets[side], k);
          const d = sub3(norm3(st.poses[side]), norm3(before));
          const m = r.spring_max_speed / Math.max(r.spring_carry, 0.01), dl = len3(d);
          st.vel[side] = mul3(dl > m ? mul3(d, m / dl) : d, r.spring_carry);
        }
      }
      if (sprung) { st.lean_v = st.lean_v * r.spring_damping + (lean - st.lean) * r.spring_stiffness * (f.status === STATUS.HITSTUN ? 2 : 1); st.lean += st.lean_v; }
      else { const lb = st.lean; st.lean = lerp(st.lean, lean, k); st.lean_v = (st.lean - lb) * r.spring_carry; }
      const twistK = f.status === STATUS.ACTION || f.status === STATUS.HITSTUN ? 1 : r.pose_follow;
      st.twist = lerp(st.twist ?? twist, twist, twistK);
      st.wrist = lerp(st.wrist ?? wrist, wrist, k);
      st.rest = lerp(st.rest ?? resting, resting, k);
      st.carry = lerp(st.carry ?? carry, carry, k);
      if (hold && !zero3(hold.aim)) st.aim = zero3(st.aim ?? [0, 0, 0]) ? hold.aim : lerp3(st.aim, hold.aim, k);
      st.tick = tick;
    }
    let fall = 0;
    if (f.status === STATUS.KO) {
      if (st.ko_from === undefined) st.ko_from = tick;
      const u = clamp((tick - st.ko_from) / Math.max(r.ko_fall_ticks, 1), 0, 1);
      const drop = u < 0.75 ? (u / 0.75) * (u / 0.75) : 1 - Math.sin(((u - 0.75) / 0.25) * Math.PI) * 0.08;
      const away = Math.abs(alongV[0]) > 0.1 ? -Math.sign(alongV[0]) : 1;
      fall = away * r.ko_fall_angle * drop;
    } else delete st.ko_from;

    let bob = 0;
    if (walkTicks > 0) {
      bob = r.walk_bob * (race?.walk_bob_scale ?? 1) * Math.abs(Math.sin((Math.PI * (walkTicks - r.walk_frame_ticks * 0.5)) / (2 * r.walk_frame_ticks)));
      if (boss) bob *= r.boss_walk_bob_mult;
    } else if (f.status === STATUS.FREE) {
      const sp = r.breathe_speed * (race?.breathe_speed_scale ?? 1);
      bob = r.breathe_amount * (race?.breathe_scale ?? 1) * (0.5 + 0.5 * Math.sin(tick * sp));
      if (boss) bob = r.breathe_amount * (race?.breathe_scale ?? 1) * r.boss_breathe_mult * (0.5 + 0.5 * Math.sin(tick * sp * r.boss_breathe_speed_mult)) * (stance?.breath ?? 1);
    }

    let squash: [number, number] = [1, 1];
    if (holdOf > 0 && f.status !== STATUS.ACTION) { const crush = r.hit_squash * this.by(r.victim_squash, st.hit_rung ?? 0); squash = [1 + crush, 1 - crush]; }
    else if (f.status === STATUS.KO) squash = parseV2(r.ko_squash);
    else if (p !== -1 && f.action.kind === ActionData.Kind.DODGE) squash = parseV2(r.dodge_squash);
    else if (active && f.action_tick - f.action.startup < r.stretch_ticks) squash = [1 - r.attack_stretch, 1 + r.attack_stretch];
    else if (gather > 0) squash = [1 + r.gather_squash * gather, 1 - r.gather_squash * gather];
    const unit = f.stats.unit;
    if (unit && unit.category === UnitData.Category.SOLDIER && unit.rank > 0) squash[0] *= (r.rank_width ?? [1])[Math.min(unit.rank, (r.rank_width ?? [1]).length - 1)];
    if (own && f.status !== STATUS.KO) squash = [squash[0] * (own.width ?? 1), squash[1] * (own.height ?? 1)];
    const frame = f.stats.race_fighter ? this.builds()?.fighters?.[String(f.stats.race_fighter)] : null;
    if (frame && f.status !== STATUS.KO) squash = [squash[0] * (frame.width ?? 1), squash[1] * (frame.height ?? 1)];

    let crouch = 0, lift = 0;
    if (p !== -1 && p !== PHASE.RECOVERY) { crouch = motion?.crouch ?? 0; if (f.action.kind === ActionData.Kind.DODGE) crouch = Math.max(crouch, r.dodge_crouch); }
    let step = 0;
    if (p !== -1 && this.stepsIn(f.action)) {
      const a = f.action, since = f.action_tick - a.startup;
      let stride = r.attack_step * (boss ? r.boss_step_mult : 1) * (race?.step_scale ?? 1) * this.by(r.rung_step, rung);
      const plant = this.isCast(f, rung) ? r.cast_step : 1;
      stride *= plant;
      if (p === PHASE.STARTUP) crouch = Math.max(crouch, r.attack_dip * this.by(r.rung_dip, rung) * this.windupCurve((f.action_tick + 1) / Math.max(a.startup, 1)));
      else if (active) step = stride * Math.min((since + 1) / Math.max(r.attack_step_ticks, 1), 1) * this.activeStepShare(a, since);
      else { const back = this.returnOf(f, rung); step = stride * this.activeStepShare(a, a.active - 1) * (1 - back) * (1 - back); }
    }
    if (p === PHASE.STARTUP && this.by(r.gather_crouch, rung, 0) > 0) {
      crouch = Math.max(crouch, r.attack_dip * this.by(r.gather_crouch, rung, 0) * gather);
      const t = (f.action_tick + 1) / Math.max(f.action.startup, 1), part = this.by(r.gather_part, rung, 0.5);
      const rise = clamp((t - part) / Math.max(1 - part, 0.01), 0, 1);
      lift += this.by(r.gather_rise, rung, 0) * rise * rise;
    }
    if (race && p === PHASE.STARTUP) crouch = Math.max(crouch, (race.windup_scale - 1) * RACE_WINDUP_CROUCH);
    if (p !== -1 && motion?.hop !== undefined) lift = motion.hop * this.hopCurve(f);
    let lunge = false;
    if (p !== -1 && f.action.kind === ActionData.Kind.DODGE) lunge = true;
    else if (p !== -1 && this.stepsIn(f.action)) { const a = f.action; lunge = active || (p === PHASE.RECOVERY && f.action_tick - a.startup - a.active < a.recovery * Math.max(r.lunge_recovery_part, this.by(r.rung_hold, rung, 0))); }

    let leanPx: [number, number] = [alongV[0] * st.lean, alongV[1] * st.lean];
    if (boss && f.status === STATUS.FREE && walkTicks === 0) leanPx[0] += Math.sin(tick * r.breathe_speed * r.boss_breathe_speed_mult * 0.5) * r.boss_sway * (stance?.sway ?? 1);
    if (own && f.status !== STATUS.KO) { leanPx[0] += alongV[0] * (own.hunch ?? 0); leanPx[1] += alongV[1] * (own.hunch ?? 0); }
    const sidePx: [number, number] = [0, 0];
    if (race && f.status !== STATUS.KO) {
      leanPx[0] += alongV[0] * race.hunch; leanPx[1] += alongV[1] * race.hunch;
      if (walkTicks > 0 && race.skitter !== 0) sidePx[0] = Math.sin(walkTicks * RACE_SKITTER_SPEED) * race.skitter;
      else if (race.rattle !== 0 && f.status === STATUS.FREE && tick % RACE_RATTLE_EVERY < RACE_RATTLE_TICKS) sidePx[0] = (tick % 2 === 0 ? 1 : -1) * race.rattle;
    }
    leanPx = [leanPx[0] + sidePx[0], leanPx[1] + sidePx[1]];
    const headK = f.status === STATUS.HITSTUN ? r.hit_head_snap * this.by(r.victim_head, st.hit_rung ?? 0) : 1.5;
    let headLean: [number, number] = [leanPx[0] * headK, leanPx[1] * headK];
    if (rung > 0 && (active || p === PHASE.STARTUP)) {
      const lead = p === PHASE.STARTUP ? clamp(((f.action_tick + 1) / Math.max(f.action.startup, 1)) * 2 - 1, 0, 1) : 1;
      const hl = this.by(r.rung_head_lead, rung, 0) * lead;
      headLean = [headLean[0] + alongV[0] * hl, headLean[1] + alongV[1] * hl];
    }
    if (f.status === STATUS.HITSTUN) {
      const fold = this.by(r.victim_fold, st.hit_rung ?? 0, 0);
      if (fold > 0) crouch = Math.max(crouch, fold * clamp(f.stun_ticks / Math.max(st.stun_from ?? 1, 1), 0, 1));
    }
    if (st.head === undefined) { st.head = headLean; st.dip = crouch; st.dip_v = 0; st.head_v = [0, 0]; }
    else if (advanced) {
      if (r.spring_stiffness > 0 && f.status !== STATUS.KO) {
        st.dip_v = (st.dip_v ?? 0) * r.spring_damping + (crouch - st.dip) * r.spring_stiffness * 1.6;
        st.dip += st.dip_v;
        st.head_v = [st.head_v[0] * r.head_damping + (headLean[0] - st.head[0]) * r.head_stiffness, st.head_v[1] * r.head_damping + (headLean[1] - st.head[1]) * r.head_stiffness];
        st.head = [st.head[0] + st.head_v[0], st.head[1] + st.head_v[1]];
      } else { st.dip = crouch; st.head = headLean; }
    }
    crouch = st.dip; headLean = st.head;
    const knock: [number, number] = st.knock;
    const body0 = limit2([leanPx[0] + knock[0], leanPx[1] + knock[1]], r.body_reach_max);
    const body: [number, number] = [body0[0], body0[1] - (bob * 0.6 - crouch)];
    const head: [number, number] = [headLean[0] + knock[0] * r.hit_knock_head, headLean[1] + knock[1] * r.hit_knock_head - (bob - crouch)];
    const hd = limit2([head[0] - body[0], head[1] - body[1]], r.head_reach_max);
    return {
      poses: [st.poses[LEFT], st.poses[RIGHT]], body, head: [body[0] + hd[0], body[1] + hd[1]],
      hair: [st.hair[0] - knock[0] * 0.25, st.hair[1] - knock[1] * 0.25], squash, wrist: st.wrist, rest: st.rest, aim: st.aim ?? [0, 0, 0], carry: st.carry, sway, lift,
      step: [alongV[0] * step, alongV[1] * step], twist: st.twist,
      headTwist: own?.fused_head ? st.twist : (st.twist * r.head_twist_follow) / this.by(r.rung_twist, rung), tilt: st.lean * r.tilt_per_lean * facing[0], lunge, fall,
      facing: drawFacing, legFrame: this.legFrame(f, walkTicks, lunge),
      gripBoth: this.grips(f), bowHand: this.offHeld(f.main_hand()), shot: this.shotOf(f), chain: this.chainOf(f), kick: this.kickOf(f),
    };
  }

  /** A bow's draw: the string's pull (t squared through the startup) and the arrow's flight through the active frames. */
  private shotOf(f: any): [number, number] {
    const m = this.motionOf(f);
    if (!m?.raw?.draw) return [0, -1];
    const t = this.phaseProgress(f), p = f.phase();
    if (p === PHASE.STARTUP) return [t * t, 0];
    if (p === PHASE.ACTIVE) return [0, t];
    return [0, -1];
  }

  /** A dangling weapon in the main hand: which pull its chain feels now, and how much longer than at rest it is drawn (_chain_stretch). */
  private chainOf(f: any): MotionView["chain"] {
    const w = f.main_hand();
    if (!w) return undefined;
    const family = String(w.family && w.family !== "" ? w.family : w.id);
    const spec = this.rig.dangling?.[family];
    if (!spec) return undefined;
    let pull: "rest" | "startup" | "active" = "rest";
    const attacking = f.status === STATUS.ACTION && f.action.kind === ActionData.Kind.ATTACK;
    if (attacking) { const p = f.phase(); if (p === PHASE.STARTUP) pull = "startup"; else if (p === PHASE.ACTIVE) pull = "active"; }
    let stretch = 1;
    const ref = spec.stretch_ref ?? 0;
    if (ref > 0 && attacking && f.action.has_melee_hitbox() && !(f.action.area_radius > 0)) {
      const a = f.action;
      const want = Math.max((f.stats.radius() + f.stats.scaled(a.reach)) / ref, 1);
      let amount = 1;
      const p = f.phase();
      if (p === PHASE.STARTUP) amount = this.windupCurve((f.action_tick + 1) / Math.max(a.startup - 1, 1));
      else if (p === PHASE.RECOVERY) amount = 1 - clamp((f.action_tick - a.startup - a.active) / Math.max(a.recovery, 1), 0, 1);
      stretch = 1 + (want - 1) * amount;
    }
    return { family, id: String(w.id), pull, stretch };
  }

  /** The kicking leg of a kick move (_kick_leg): raise angle and reach through the strike, pulled back over the first recovery ticks. */
  private kickOf(f: any): MotionView["kick"] {
    const m = this.motionOf(f);
    if (!m || m.raw?.kick === undefined || f.status !== STATUS.ACTION) return undefined;
    const r = this.rig, a = f.action, since = f.action_tick - a.startup;
    const retract = r.kick_retract_ticks ?? 6, length = r.kick_length ?? 30, low = r.kick_low ?? -0.5;
    if (since < -2 || since >= a.active + retract) return undefined;
    const high = Number(m.raw.kick);
    let angle = low, reach = length * (since < 0 ? 0.6 : 1);
    if (since >= a.active) {
      const back = (since - a.active + 1) / (retract + 1);
      angle = high + (low - high) * back;
      reach = length * (1 + (0.6 - 1) * back);
    } else if (since >= 0) {
      const t = (since + 1) / Math.max(a.active, 1);
      if (m.raw.kick_flurry) angle = Math.floor(since / 3) % 2 === 0 ? high : (high + low) * 0.5;
      else angle = low + (high - low) * Math.min(t * 2, 1);
    }
    return { angle, reach };
  }

  private builds() { return this.data.builds; }
}

function parseV2(v: any): [number, number] { if (Array.isArray(v)) return [v[0], v[1]]; if (v && v.$v2) return [v.$v2[0], v.$v2[1]]; return [1, 1]; }

import { rungOf as rungOfAction } from "../client/sound_director";
