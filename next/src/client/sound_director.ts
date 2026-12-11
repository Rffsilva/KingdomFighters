// Turns what the sim did into sounds, on the view's side (port of sound_map.gd, impact_weight.gd's rung and sound_director.gd).
// The sim only reports events and its state; this reads them after each step and returns cues {sound, pos, volume, pitch, ...}
// for GameAudio. A sound is played once per action and per event. View-side: it never writes to the sim.
import { ActionData } from "../sim/action_data";
import { FighterState } from "../sim/fighter_state";

export interface Cue { sound: string; pos: [number, number]; volume: number; pitch: number; delay_ms?: number; from_ms?: number; dip?: number }

/** The parts of data/audio/sound_map.tres and art/style/effects.tres this module reads (raw JSON of the exported resources). */
export interface SoundData {
  map: { start_overrides: Record<string, string>; hit_overrides: Record<string, string>; weapon_swings: Record<string, string>; pitch_overrides: Record<string, number>; pitch_range: number; status_sounds: Record<string, string>; voiced_races: string[]; default_status: string };
  looks: { elements: Record<string, string>; projectile_shapes: Record<string, string>; area_shapes: Record<string, string>; melee_shapes: Record<string, string>; defense_shapes: Record<string, string> };
}

const FLYING_SOUNDS: Record<string, string> = {
  arrow: "shot_arrow", knife: "shot_throw", twin_knife: "shot_throw", shuriken: "shot_spin", chakram: "shot_spin", axe: "shot_axe", spear: "shot_spear",
  chain: "shot_chain", vine: "shot_chain", boulder: "shot_boulder", beam: "shot_beam", bolt: "shot_beam", tornado: "shot_tornado", crescent: "shot_crescent",
  ki: "shot_ki", palm: "shot_ki", roar: "shot_roar", missile: "shot_missile",
};
const GROUND_SHAPES = ["roots", "fissure", "stampede", "crawl_rune"];
const MELEE_SWINGS: Record<string, string> = { fist: "fist", palm: "fist", kick: "kick", knee: "kick", crash: "kick" };
const TIERS = ["l", "m", "h", "h", "h"];
const MOVE_KIND_PITCH: Record<string, number> = { breaker: -2, rush: 2, shot: 1, smite: -1, impale: -2, lunge: 2, cleave: -1, nova: -3, hook: 1, volley: 3, bolt: -3, repel: -1 };

// --- the mix (impact pass 2026-11-11) ---
const SWING_VOLUME = 0.7, BARRIER_VOLUME = 1.3, ARMOR_VOLUME = 1.1, THORNS_VOLUME = 1.2, STAGGER_VOLUME = 1.3, CAST_VOLUME = 0.6, DOT_VOLUME = 1.0;
const WINDUP_MIN_TICKS = 14;
const WINDUP_LENGTHS: [string, number][] = [["windup_l", 60], ["windup_m", 36], ["windup_s", 18]];
const WINDUP_VOLUME = 1.1;
const PITCH_SPREAD = 6, VOLUME_SPREAD = 10;
const HIT_TAKEN_MIN_PERCENT = 2, HIT_TAKEN_FULL_PERCENT = 25, HIT_TAKEN_VOLUME = 1.1;
const COIN_STREAK_TICKS = 20, COIN_STREAK_MAX = 12;
const HIT_MIX = [1.13, 0.97, 0.77, 0.57, 0.70];
const BLAST_MIX = [0, 0, 0.70, 0.52, 0.63];
const SUPER_MIX = [0, 0, 0, 0.57, 0.70];
const BOOM_MIX = [0, 0, 0, 0.52, 0.84];
const AFTERMATH_MIX = [0, 0, 0.70, 0, 0.70];
const AFTERMATH_DELAY_MS = [0, 0, 60, 0, 80];
const CRY_MIX = [0, 0, 0, 0.40, 0];
const KILL_MIX = [0, 0.56, 0.56, 0.56, 0.56];
const EFFORT_MIX = [0, 0, 0, 0.55, 0.75];
const EFFORT_PITCH = [1, 1, 1, 1, 0.8];
const BIG_SUPER_TRIM = Math.pow(10, -1 / 20);
const BLAST_DELAY_MS = 8, SUPER_DELAY_MS = 16, BOOM_DELAY_MS = 0, CRY_DELAY_MS = 30, KILL_DELAY_MS = 10;
const AFTERMATH_OF: Record<string, string> = { fire: "embers", lightning: "embers", ice: "shards" };
const BIG_SUPER_DIP_SECONDS = 0.35;
const MAX_BLASTS_PER_TICK = 2, MAX_AFTERMATHS_PER_TICK = 1;
const START_MS: Record<string, number> = { super_start: 479, ultimate_start: 770 };
const START_CUT_LEAD_TICKS = 2, SUPER_START_MIN_MS = 120;
const MS_PER_TICK = 1000 / 60;

export const RUNG = { COMBO: 1, ENDER: 2, SPECIAL: 3, SUPER: 4, BIG_SUPER: 5 } as const;

export function rungOf(a: any): number {
  if (!a) return RUNG.COMBO;
  if (a.is_gauge_move || a.super_cost > 0) {
    if (a.super_cost >= 2 || (a.super_cost <= 0 && a.poise >= ActionData.Poise.ULTIMATE)) return RUNG.BIG_SUPER;
    return RUNG.SUPER;
  }
  if (a.is_special) return RUNG.SPECIAL;
  if (a.gatling_slot === ActionData.GatlingSlot.HEAVY) return RUNG.ENDER;
  const s = String(a.id);
  if (s.includes("_ender_") || s.includes("_unique")) return RUNG.ENDER;
  if (a.gatling_slot === ActionData.GatlingSlot.NONE && a.poise >= ActionData.Poise.HEAVY) return RUNG.ENDER;
  return RUNG.COMBO;
}
const clampRung = (r: number) => Math.max(1, Math.min(5, r));

const g = (e: any, k: string, d?: any) => (e.has ? (e.has(k) ? e.get(k) : d) : (e[k] ?? d));
const strHash = (s: string): number => { let h = 0; for (let i = 0; i < s.length; i++) h = (Math.imul(h, 31) + s.charCodeAt(i)) | 0; return h; };

export class SoundDirector {
  localFighters = [0];
  spread = true;
  private tick = -1;
  private simRef: any = null;
  private started = new Map<number, number>();
  private swung = new Map<number, number>();
  private released = new Map<number, number>();
  private raised = new Map<number, number>();
  private rungOfFighter = new Map<number, number>();
  private blasted = new Map<number, string>();
  private killed = new Set<number>();
  private blasts = 0;
  private aftermaths = 0;
  private coinTick = -1000;
  private coinStreak = 0;
  constructor(private data: SoundData) {}

  // ---- SoundMap ----
  private element(id: string): string { return this.data.looks.elements[id] ?? "blunt"; }
  private tier(p: number): string { return TIERS[Math.max(0, Math.min(4, p))]; }
  private weaponOf(id: string): string {
    for (const s of ["_light", "_medium", "_heavy"]) if (id.endsWith(s)) return id.slice(0, -s.length);
    const i = id.lastIndexOf("_ender_");
    return i >= 0 ? id.slice(0, i) : "";
  }
  private swingKind(a: any, type: string): string {
    const w = this.weaponOf(String(a.id));
    if (this.data.map.weapon_swings[w]) return this.data.map.weapon_swings[w];
    const shape = this.data.looks.melee_shapes[a.id] ?? "";
    return MELEE_SWINGS[shape] ?? type;
  }
  startSound(a: any): string {
    const m = this.data.map, L = this.data.looks;
    if (m.start_overrides[a.id]) return m.start_overrides[a.id];
    if (a.kind === ActionData.Kind.BLOCK) return "guard_raise";
    if (a.kind === ActionData.Kind.DODGE) return "dodge";
    const type = this.element(a.id);
    if (a.projectile) {
      const shape = L.projectile_shapes[a.id] ?? (a.projectile.speed > 0 ? "orb" : "pillar");
      if (a.projectile.speed === 0) return `strike_${shape}`;
      if (GROUND_SHAPES.includes(shape)) return `ground_${shape}`;
      return FLYING_SOUNDS[shape] ?? `cast_${type}`;
    }
    if (a.area_radius > 0) return `area_${L.area_shapes[a.id] ?? "shockwave"}`;
    if (a.no_hitbox) {
      if (a.heal > 0) return "heal";
      if (a.move_distance !== 0) return type === "arcane" ? "blink" : "dash";
      switch (type) { case "holy": case "sacred": return "buff_ward"; case "nature": return "buff_nature"; case "arcane": case "ice": return "buff_arcane"; case "lightning": return "buff_haste"; }
      return "buff_power";
    }
    return `swing_${this.swingKind(a, type)}_${this.tier(a.poise)}`;
  }
  startExtra(a: any): string {
    if (a.kind !== ActionData.Kind.ATTACK || a.super_cost <= 0) return "";
    return rungOf(a) >= RUNG.BIG_SUPER ? "ultimate_start" : "super_start";
  }
  hitSound(id: string, poise: number, rung: number): string {
    const o = this.data.map.hit_overrides[id];
    if (o) return o;
    return `hit_${this.element(id)}_${rung <= RUNG.COMBO ? this.tier(poise) : "h"}`;
  }
  defenseSound(id: string, parry: boolean): string {
    const look = this.data.looks.defense_shapes[id] ?? "plain";
    return parry ? `parry_ok_${look}` : look === "holy" ? "block_holy" : "block_ok";
  }
  private voice(race: string): string { return this.data.map.voiced_races.includes(race) ? race : "human"; }
  pitchFor(a: any): number {
    const m = this.data.map;
    let steps = 0;
    const id = String(a.id);
    const kind = (() => { for (const mk of ["_ender_", "_unique_"]) { const i = id.lastIndexOf(mk); if (i >= 0) return id.slice(i + mk.length); } return ""; })();
    if (m.pitch_overrides[id] !== undefined) steps = m.pitch_overrides[id];
    else if (MOVE_KIND_PITCH[kind] !== undefined) steps = MOVE_KIND_PITCH[kind];
    else if (a.is_special || a.is_gauge_move) steps = (((strHash(id) % (2 * m.pitch_range + 1)) + (2 * m.pitch_range + 1)) % (2 * m.pitch_range + 1)) - m.pitch_range;
    return Math.pow(2, steps / 12);
  }
  windupSound(a: any): string {
    if (!a || !a.telegraphed || a.startup < WINDUP_MIN_TICKS) return "";
    for (const [s, len] of WINDUP_LENGTHS) if (a.startup >= len) return s;
    return "windup_s";
  }
  private mix(table: number[], rung: number): number {
    const r = clampRung(rung);
    return r === RUNG.BIG_SUPER ? table[r - 1] * BIG_SUPER_TRIM : table[r - 1];
  }

  // ---- the director ----
  /** The cues of the step the sim just took. Call once after each step. */
  cues(sim: any): Cue[] {
    const out: Cue[] = [];
    if (this.simRef !== sim) { this.simRef = sim; this.tick = -1; this.started.clear(); this.swung.clear(); this.released.clear(); this.raised.clear(); this.rungOfFighter.clear(); this.blasted.clear(); }
    if (sim.tick <= this.tick) return out;
    this.tick = sim.tick;
    this.blasts = 0; this.aftermaths = 0; this.killed.clear();
    const events: any[] = [...sim.events];
    for (const e of events) if (g(e, "type") === "ko") this.killed.add(g(e, "target"));
    for (let i = 0; i < sim.fighters.length; i++) this.actionCues(out, i, sim.fighters[i], sim);
    const mine = events.filter((e) => g(e, "type") === "hit" && (this.localFighters.includes(g(e, "attacker")) || this.localFighters.includes(g(e, "target"))));
    const rest = events.filter((e) => !mine.includes(e));
    for (const e of mine.length && rest.length ? [...mine, ...rest] : events) this.eventCues(out, sim, e);
    return out;
  }

  private add(out: Cue[], sound: string, pos: any, volume = 1, pitch = 1, vary = false, delay_ms = 0, from_ms = 0): Cue | null {
    if (!sound || volume <= 0 || !pos) return null;
    if (vary && this.spread) {
      pitch *= 1 + ((Math.random() * 2 - 1) * PITCH_SPREAD) / 100;
      volume *= 1 + ((Math.random() * 2 - 1) * VOLUME_SPREAD) / 100;
    }
    const cue: Cue = { sound, pos: [pos.x, pos.y], volume, pitch };
    if (delay_ms > 0) cue.delay_ms = delay_ms;
    if (from_ms > 0) cue.from_ms = from_ms;
    out.push(cue);
    return cue;
  }

  /** A shield weapon's Y press raises the guard at once, and a tap within block_tap_ticks turns it into the Unique's strike: its raise sound waits until the hold is sure. */
  private tapGuard(sim: any, f: any): boolean {
    try { const w = sim.weapon_of(f); return !!w && !!w.defense && w.unique_action() != null; } catch { return false; }
  }

  private actionCues(out: Cue[], i: number, f: any, sim: any): void {
    if (f.status !== FighterState.Status.ACTION || !f.action) return;
    const a = f.action;
    if ((this.started.get(i) ?? 0) < f.action_serial) {
      this.started.set(i, f.action_serial);
      this.rungOfFighter.set(i, rungOf(a));
      if (a.kind !== ActionData.Kind.ATTACK && !(a.kind === ActionData.Kind.BLOCK && this.tapGuard(sim, f))) this.add(out, this.startSound(a), f.pos, a.kind !== ActionData.Kind.DODGE ? 0.6 : 0.9);
      this.superStart(out, this.startExtra(a), f.pos, a);
      this.effort(out, f, a);
      this.add(out, this.windupSound(a), f.pos, WINDUP_VOLUME);
      if (a.cast_shape !== ActionData.CastShape.INSTANT) this.add(out, "cast_start", f.pos, CAST_VOLUME);
    }
    if (a.kind === ActionData.Kind.BLOCK && f.guard_ticks > sim.config.block_tap_ticks && (this.raised.get(i) ?? 0) < f.action_serial && this.tapGuard(sim, f)) {
      this.raised.set(i, f.action_serial);
      this.add(out, this.startSound(a), f.pos, 0.6);
    }
    if (a.cast_shape === ActionData.CastShape.CAST && f.action_tick >= a.startup && (this.released.get(i) ?? 0) < f.action_serial) {
      this.released.set(i, f.action_serial);
      this.add(out, "cast_release", f.pos, CAST_VOLUME);
    }
    if (a.kind === ActionData.Kind.ATTACK && f.action_tick >= a.startup && (this.swung.get(i) ?? 0) < f.action_serial) {
      this.swung.set(i, f.action_serial);
      const swing = this.startSound(a);
      this.add(out, swing, f.pos, swing.startsWith("swing_") ? SWING_VOLUME : 1, this.pitchFor(a), true);
    }
  }

  private raceOf(f: any): string { return f.stats.race?.id ? String(f.stats.race.id) : "human"; }
  private voicePitch(f: any): number { const sp = f.stats.size_percent ? f.stats.size_percent() : 100; return Math.max(0.7, Math.min(1.4, 100 / Math.max(sp, 1))); }

  private startTiming(sound: string, startup: number): { delay_ms: number; from_ms: number } | null {
    const length = START_MS[sound] ?? 0;
    const room = Math.round((startup - START_CUT_LEAD_TICKS) * MS_PER_TICK);
    if (room >= length) return { delay_ms: room - length, from_ms: 0 };
    if (room >= SUPER_START_MIN_MS) return { delay_ms: 0, from_ms: length - room };
    return null;
  }
  private superStart(out: Cue[], sound: string, pos: any, a: any): void {
    if (!sound) return;
    const t = this.startTiming(sound, a.startup);
    if (t) this.add(out, sound, pos, 1, 1, false, t.delay_ms, t.from_ms);
  }
  private effort(out: Cue[], f: any, a: any): void {
    const rung = rungOf(a);
    if (rung < RUNG.SUPER) return;
    this.add(out, `effort_${this.voice(this.raceOf(f))}`, f.pos, this.mix(EFFORT_MIX, rung), this.voicePitch(f) * EFFORT_PITCH[rung - 1], false, Math.round(a.startup * MS_PER_TICK));
  }

  private eventCues(out: Cue[], sim: any, e: any): void {
    const type: string = g(e, "type");
    if (type === "drop") { if (g(e, "kind") === "gold") this.add(out, "gold_drop", g(e, "pos"), 0.9); return; }
    if (type === "burst") { this.add(out, "strike_flames", g(e, "pos"), 1, 0.8); return; }
    if (type === "ice_shatter") { this.add(out, "barrier_break", g(e, "pos"), 1, 0.7); return; }
    if (type === "frenzy_pool") { this.add(out, "strike_thorns", g(e, "pos"), 0.5, 0.7); return; }
    if (type === "heal_wave") { this.add(out, "area_holy_light", g(e, "pos"), 0.55, 1.15); return; }
    if (type === "blink") { this.add(out, "strike_flames", g(e, "from"), 0.8, 1.3); return; }
    if (type === "summon") { if (e.has("at")) return; this.add(out, "area_roar", sim.fighters[g(e, "fighter")].pos, 0.9, 0.75); return; }
    if (type === "fighter_wakes") { this.add(out, "area_roar", sim.fighters[g(e, "fighter")].pos, 0.5, 1.2); return; }
    if (type === "reinforcement") { this.add(out, "area_roar", sim.fighters[g(e, "fighter")].pos, 0.7, 0.9); return; }
    if (type === "dash_attack") { this.add(out, "dash", sim.fighters[g(e, "attacker")].pos, 0.7); return; }
    if (!e.has("target")) return;
    const target = sim.fighters[g(e, "target")];
    if (!target) return;
    const p = target.pos;
    switch (type) {
      case "hit": {
        this.hitCues(out, sim, e, target);
        this.hitTaken(out, sim, e, target);
        if (g(e, "barrier", 0) > 0) this.add(out, target.barrier() <= 0 ? "barrier_break" : "barrier_hit", p, BARRIER_VOLUME);
        else if (g(e, "damage", 0) > 0 && target.stats.total_defense(sim.rules) > 0) this.add(out, "armor_clang", p, ARMOR_VOLUME);
        break;
      }
      case "thorns": this.add(out, "thorns_hit", sim.fighters[g(e, "attacker")].pos, THORNS_VOLUME); break;
      case "block": this.add(out, this.defenseSound(g(e, "defense"), false), p); break;
      case "parry": this.add(out, this.defenseSound(g(e, "defense"), true), p); break;
      case "evade": this.add(out, "evade", p, 0.8); break;
      case "ko": this.add(out, "ko", p); this.add(out, `death_${this.voice(this.raceOf(target))}`, p, 1, this.voicePitch(target)); break;
      case "rise": this.add(out, "bones_rise", p, 0.9); break;
      case "bones_broken": this.add(out, "bones_broken", p); break;
      case "tombstone_hit": this.add(out, "tombstone_hit", p, 0.9, 1, true); break;
      case "revive": this.add(out, "tombstone_revive", p); break;
      case "bones_hit": this.add(out, "bones_broken", p, 0.6); break;
      case "status": { const s = g(e, "status"); this.add(out, s === "stunned" ? "stunned" : (this.data.map.status_sounds[s] ?? this.data.map.default_status), p, 0.8); break; }
      case "interrupted": this.add(out, "interrupted", p, CAST_VOLUME); break;
      case "dot": this.add(out, "dot_tick", p, DOT_VOLUME); break;
      case "stagger": this.add(out, "stagger", p, STAGGER_VOLUME); break;
      case "boss_phase": this.add(out, "area_roar", p, 1, 0.7); break;
      case "floor_start": this.add(out, "area_roar", p, 1, 0.55); break;
      case "ring_start": this.add(out, "strike_flames", p, 1, 0.6); break;
      case "molt": this.add(out, "area_roar", p, 0.7, 1.35); break;
      case "boss_ramp": this.add(out, "area_roar", p, 0.6, 1.2); break;
      case "raise_fallen": this.add(out, "bones_rise", p, 0.9, 0.7); break;
      case "sacrifice": this.add(out, "bones_rise", p, 0.8, 1.5); break;
      case "hazard": this.add(out, "strike_thorns", p, 0.9); break;
      case "tombstone": this.add(out, "tombstone_fall", p); break;
      case "pickup":
        if (g(e, "kind") === "gold") {
          this.coinStreak = sim.tick - this.coinTick <= COIN_STREAK_TICKS ? this.coinStreak + 1 : 0;
          this.coinTick = sim.tick;
          this.add(out, "gold_pickup", p, 0.8, Math.pow(2, Math.min(this.coinStreak, COIN_STREAK_MAX) / 12));
        } else this.add(out, "potion_pickup", p, 0.8);
        break;
      case "heal":
        if (e.has("healer")) this.add(out, "heal", p, 0.45, 1.2);
        else if (!target.action || !target.action.no_hitbox) this.add(out, "heal", p, 0.8);
        break;
    }
  }

  private rungOfEvent(sim: any, e: any, remembered: number): number {
    const att = g(e, "attacker", -1);
    if (att >= 0 && att < sim.fighters.length) {
      const f = sim.fighters[att];
      if (f.action && f.action.id === g(e, "action", "")) return rungOf(f.action);
    }
    if (remembered > 0) return clampRung(remembered);
    const poise = g(e, "poise", 0);
    if (g(e, "gauge", false)) return poise >= ActionData.Poise.ULTIMATE ? RUNG.BIG_SUPER : RUNG.SUPER;
    return poise >= ActionData.Poise.HEAVY ? RUNG.ENDER : RUNG.COMBO;
  }

  private hitCues(out: Cue[], sim: any, e: any, target: any): void {
    const attacker = g(e, "attacker");
    const action = String(g(e, "action"));
    const rung = this.rungOfEvent(sim, e, this.rungOfFighter.get(attacker) ?? 0);
    const main = this.add(out, this.hitSound(action, g(e, "poise", 0), rung), target.pos, this.mix(HIT_MIX, rung), 1, true);
    if (rung >= RUNG.BIG_SUPER && main) main.dip = BIG_SUPER_DIP_SECONDS;
    if (rung >= RUNG.SPECIAL && this.blastAllowed(sim, attacker, action)) {
      const element = this.element(action);
      this.add(out, `blast_${element}`, target.pos, this.mix(BLAST_MIX, rung), 1, false, BLAST_DELAY_MS);
      this.add(out, "hit_super", target.pos, this.mix(SUPER_MIX, rung), 1, false, SUPER_DELAY_MS);
      this.add(out, "blast_boom", target.pos, this.mix(BOOM_MIX, rung), 1, false, BOOM_DELAY_MS);
      this.add(out, `pain_${this.voice(this.raceOf(target))}`, target.pos, this.mix(CRY_MIX, rung), this.voicePitch(target), false, CRY_DELAY_MS);
      if (this.aftermaths < MAX_AFTERMATHS_PER_TICK && this.mix(AFTERMATH_MIX, rung) > 0) {
        this.aftermaths++;
        this.add(out, `aftermath_${AFTERMATH_OF[element] ?? "debris"}`, target.pos, this.mix(AFTERMATH_MIX, rung), 1, false, AFTERMATH_DELAY_MS[rung - 1]);
      }
    }
    const tIndex = g(e, "target");
    if (rung >= RUNG.ENDER && this.killed.has(tIndex)) {
      this.killed.delete(tIndex);
      this.add(out, this.raceOf(target) === "skeleton" ? "kill_bone" : "kill_flesh", target.pos, this.mix(KILL_MIX, rung), 1, false, KILL_DELAY_MS);
    }
  }

  private blastAllowed(sim: any, attacker: number, action: string): boolean {
    if (this.blasts >= MAX_BLASTS_PER_TICK) return false;
    const serial = attacker >= 0 && attacker < sim.fighters.length ? sim.fighters[attacker].action_serial : 0;
    const key = `${serial}|${action}`;
    if (this.blasted.get(attacker) === key) return false;
    this.blasted.set(attacker, key);
    this.blasts++;
    return true;
  }

  private hitTaken(out: Cue[], sim: any, e: any, target: any): void {
    const dmg = g(e, "damage", 0);
    if (dmg <= 0 || !this.localFighters.includes(sim.fighters.indexOf(target))) return;
    const percent = Math.trunc((100 * dmg) / Math.max(target.max_health(), 1));
    if (percent < HIT_TAKEN_MIN_PERCENT) return;
    const share = Math.max(0.35, Math.min(1, percent / HIT_TAKEN_FULL_PERCENT));
    this.add(out, "hit_taken", target.pos, HIT_TAKEN_VOLUME * share);
  }
}
