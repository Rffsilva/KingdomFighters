// SnapshotBuilder: reads a CombatSim (after a step) and fills the client's `Snapshot` (src/client/contract.ts).
// View-side only: it never writes to the sim. Things the sim does not know (what a fighter looks like, the area, props, walls,
// effect looks) come from the injected `ViewHooks`; the defaults draw plain human fighters so a runner works without art data.
import { CombatSim } from "../sim/combat_sim";
import { ActionData } from "../sim/action_data";
import { FighterState } from "../sim/fighter_state";
import { FighterStats } from "../sim/fighter_stats";
import { SoundDirector } from "../client/sound_director";
import { rungOf } from "../client/sound_director";
import { soundData, viewData } from "../client/view_data";
import { BuffTiers } from "../sim/buff_tiers";
import { BossRules } from "../sim/boss_rules";
import { MotionBuilder } from "./fighter_motion";
import { skillElement, skillIcon } from "../client/icons";
import { ARCHETYPE_ACCENTS, elementColors } from "../client/palette";
import { archetypeOf } from "../client/skill_arch";
import stageMap from "../client/stage_map.json";
import { PartyRole } from "../game/party_role";
import { POPUPS, POPUP_RISE, popupOf } from "./popup_tints";
import { bossFx } from "./boss_fx";
import { Facing } from "../sim/facing";
import { UnitData } from "../sim/unit_data";
import type {
  ActionView, AreaView, AuraView, BossBarView, Faction, FighterMarks, FighterView, GameEvent, SkillRunView, GroundShapeView, HudView, PartSpec, PickupView, ProjectileView, SlotView, Snapshot, WeaponView,
} from "../client/contract";

/** How long a hit counter lingers after the combo ends (arena_view.gd COMBO_LINGER). */
export const COMBO_LINGER = 60;

const PHASE = FighterState.Phase;
const STATUS = FighterState.Status;

export interface FighterLook {
  parts: PartSpec[];
  weapon?: WeaponView;
  size?: number;
  build?: { width: number; height: number };
  radius?: number;
  light?: FighterView["light"];
  glow?: number;
  glowK?: number;
  gear?: FighterView["gear"];
  /** The folder of the pile of bones a race that comes back leaves (art/<folder>/pile). */
  bonesFolder?: string;
  groundDrop?: number;
  fusedHead?: boolean;
}

/** What the sim cannot say. Every hook is optional. */
export interface ViewHooks {
  /** Index of the fighter the HUD and camera follow (default 0). */
  player?: number;
  /** Faction of a fighter (default: the player's team is "player", other players' team "ally", the rest enemy or boss by rank). */
  faction?: (sim: any, index: number) => Faction;
  /** Parts, weapon and size of a fighter (default: a plain human; bosses bigger). */
  look?: (sim: any, index: number) => FighterLook;
  /** Effect look key of a projectile ("arrow", "fire", ...), from the action that fired it. */
  projectileLook?: (action: any) => string;
  /** Element of a hit, for the hit effect color. */
  elementOf?: (action: any) => string | undefined;
  /** The area (floor, walls, light) around the fight. */
  area?: () => AreaView;
  props?: Snapshot["props"];
  /** Short guidance line for the HUD. */
  hint?: () => string | undefined;
  /** True while the hint line is a status (a run's counters, the sand clock), which stays on when the Hints setting is off. */
  hintIsStatus?: () => boolean;
  /** The kinds the sim fires by itself here (AutoFlags bits), when the mode decides it (Survivor); else the Combat options show. */
  autoMask?: () => number | undefined;
  gold?: () => number | undefined;
  /** Icon texture of an action ("" for none). */
  iconOf?: (action: any) => string;
  /** The recolorable icon of a Skill (glyph, element colors, marks): see client/icons.ts `skillIcon`. */
  skillIconOf?: (action: any, sim: any, fighter: any) => SlotView["skill"];
  /** Texture name of the weapon's icon (Combo and Unique slots), default art/icons/weapons/<id>. */
  weaponIconOf?: (weapon: any) => string;
  /** Key legend per slot ("Q", "LB"). */
  keys?: Partial<Record<keyof HudView["slots"], string>>;
  xp01?: () => number;
  /** A god's fight: the unit that is the god, its id (the bar's frame) and its phase [now, of] (the Open World scene). */
  god?: () => { unit: string; id: string; phase: [number, number] } | undefined;
  /** Set false to build no sound cues (tools and tests); the default plays the SoundDirector when the view data is installed. */
  sound?: boolean;
  /** Set false for the plain client pose (tools); the default builds each fighter's motion from the rig when the view data is installed. */
  motion?: boolean;
}

const DEFAULT_AREA: AreaView = { halfWidth: 1200, halfHeight: 800, theme: "plain", ambient: 1, floorTiles: [], floorTint: 0xffffff, walls: [] };

const HUMAN_PARTS: PartSpec[] = [
  { slot: "legs", pattern: "human/base/legs_{d}_{f}" },
  { slot: "body", pattern: "human/male/body_{d}" },
  { slot: "head", pattern: "human/male/head_0_{d}" },
];

function defaultLook(sim: any, i: number): FighterLook {
  const f = sim.fighters[i];
  const rank = f.stats.effective_rank();
  const boss = rank >= FighterStats.Rank.BOSS;
  const unit = f.stats.unit;
  const size = unit && unit.size_percent ? unit.size_percent / 100 : boss ? 1.6 : 1;
  const w = f.stats.weapon;
  return {
    parts: HUMAN_PARTS,
    weapon: w ? { pattern: `weapons/${w.id}/weapon_{d}`, twoHanded: !!w.two_handed, length: 60 } : undefined,
    size,
    radius: Math.round(f.stats.body_radius * size),
  };
}

const PHYSICAL = new Set(["blunt", "slash", "pierce"]);
/** [glow, core] of a blow: a physical Skill of rung 2 and up in its attacker's archetype accent, else its element's (arena_view.gd `_hit_colors`). */
export function blowColors(att: any, element: string | undefined, rung: number): [number, number] {
  const el = element ?? "blunt";
  if (PHYSICAL.has(el) && rung >= 2) {
    const acc = ARCHETYPE_ACCENTS[archetypeOf(att?.action, att?.stats)];
    if (acc) return [acc[0], acc[1]];
  }
  const c = elementColors(el);
  return [c[0], c[1]];
}

/** The caster's archetype id ("wizard", ...), "" for none. */
function archOf(f: any): string {
  return archetypeOf(f.action, f.stats);
}

/** Pose family of an action: the client draws arms and weapon from it. */
export function actionKind(a: any): ActionView["kind"] {
  if (a.kind === ActionData.Kind.BLOCK) return "block";
  if (a.kind === ActionData.Kind.DODGE) return "dodge";
  if (a.cast_shape === ActionData.CastShape.CAST || a.cast_shape === ActionData.CastShape.CHANNEL) return "cast";
  if (a.projectile) return "shoot";
  if (a.poise >= ActionData.Poise.HEAVY) return "slam";
  return a.poise === ActionData.Poise.LIGHT ? "swing" : "thrust";
}

function actionView(f: any): ActionView | undefined {
  const a = f.action;
  if (f.status === STATUS.KO) return { kind: "ko", phase: "recovery", t: 1, phaseT: 1, rung: 1 };
  if (f.status === STATUS.HITSTUN || f.status === STATUS.BLOCKSTUN) {
    const total = Math.max(1, f.stagger_ticks || 1);
    return { kind: "hurt", phase: "recovery", t: 0.5, phaseT: 0.5, rung: 1 };
  }
  if (f.status !== STATUS.ACTION || !a) return undefined;
  const total = Math.max(1, a.startup + a.active + a.recovery);
  const tick = f.action_tick;
  const phase = f.phase();
  const [name, from, len] =
    phase === PHASE.STARTUP ? (["startup", 0, a.startup] as const) : phase === PHASE.ACTIVE ? (["active", a.startup, a.active] as const) : (["recovery", a.startup + a.active, a.recovery] as const);
  return {
    kind: actionKind(a),
    phase: name,
    t: Math.min(1, tick / total),
    phaseT: Math.min(1, Math.max(0, (tick - from) / Math.max(1, len))),
    rung: Math.min(5, Math.max(1, a.poise + 1)),
  };
}

/** The boss bar's name: the boss's own title ("Boom the Bomb King"), not the shared fighter name ("Brigand"). */
/** Where a fighter's action points, in radians (0 is east, y grows down): its free aim when it has one, else the way it faces
 *  (a zero `aim_dir` used to read as east, so every stage and cast picture pointed right whatever the facing). */
export function aimAngle(f: any): number {
  const x = Number(f.aim_dir?.x ?? 0), y = Number(f.aim_dir?.y ?? 0);
  if (x !== 0 || y !== 0) return Math.atan2(y, x);
  return (((Number(f.facing) || 0) % 8 + 8) % 8) * (Math.PI / 4);
}

export function bossTitle(boss: any): string {
  let t = "";
  try { t = String(boss.stats.title() || ""); } catch { /* a fighter without a unit has no title */ }
  return t || String(boss.stats.display_name || "");
}

export class SnapshotBuilder {
  /** Events since the last build are the sim's `events` of that step; the builder keeps no history. */
  private director: SoundDirector | null = null;
  private motions: MotionBuilder | null = null;
  private combos = new Map<number, { hits: number; age: number }>();
  private comboTick = -1;
  private comboSim: any = null;
  private fxSerial = new Map<number, number>();
  private fxSim: any = null;

  constructor(private hooks: ViewHooks = {}) {
    const sd = hooks.sound === false ? null : soundData();
    const vd = viewData();
    if (vd && hooks.motion !== false) this.motions = new MotionBuilder({ rig: vd.rig, races: vd.races, builds: vd.builds });
    if (sd) { this.director = new SoundDirector(sd); this.director.localFighters = [hooks.player ?? 0]; }
  }

  get player(): number {
    return this.hooks.player ?? 0;
  }

  build(sim: any): Snapshot {
    const h = this.hooks;
    const fighters: FighterView[] = [];
    this.motions?.step(sim);
    const events = this.events(sim);
    // A blow tells the victim's body how hard it was hit (its knock is sized by the rung).
    if (this.motions) for (const e of events) if (e.type === "hit" && !e.blocked) this.motions.noteHit(e.targetId, e.rung ?? e.weight);
    if (this.motions) this.noteHolds(sim);
    this.trackCombos(sim);
    for (let i = 0; i < sim.fighters.length; i++) fighters.push(this.fighter(sim, i));
    // A blink is a teleport: its fighter is marked so the client never draws it sliding across.
    for (const t of this.teleported(sim)) if (fighters[t]) fighters[t].teleported = true;
    if (this.director) for (const c of this.director.cues(sim)) events.push({ type: "cue", ...c });
    this.skillEffects(sim, events);
    this.bossEvents(sim, events);
    const runs = this.skillRuns(sim);
    return {
      tick: sim.tick,
      area: h.area ? h.area() : DEFAULT_AREA,
      fighters,
      projectiles: this.projectiles(sim),
      ground: this.ground(sim),
      props: h.props ?? [],
      pickups: this.pickups(sim),
      events,
      hud: this.hud(sim),
      cameraTarget: this.player < sim.fighters.length ? this.player : null,
      runs,
      bossFx: bossFx(sim, this.player),
    };
  }

  /** The impact hold (arena_view.gd `_note_holds`): a hit, block or parry event carries its hitstop frames; the bodies keep their hit pose for them. */
  private noteHolds(sim: any): void {
    for (const e of sim.events) {
      const get = (k: string) => (e.has ? e.get(k) : e[k]);
      const frames = Number(get("hitstop") ?? 0), target = get("target");
      if (!(frames > 0) || target === undefined || target === null || !sim.fighters[target]) continue;
      this.motions!.noteHold(target, frames);
      const att = get("attacker");
      if (get("melee") && sim.fighters[att]) this.motions!.noteHold(att, frames);
    }
  }

  private skyStrikeSerial = new Map<number, number>();
  private skySim: any = null;
  /** The short effects of arena_view.gd (bursts, the frost beam, heal waves, broken Barrier, lightning bolts, sky strikes, the hard wave) as `bossfx` events. */
  private bossEvents(sim: any, out: GameEvent[]): void {
    const vd = viewData();
    const colorsOf = (id: any): [number, number] => {
      let a: any = null;
      for (const f of sim.fighters) if (f.action && f.action.id === id) { a = f.action; break; }
      const c = vd && a ? elementColors(skillElement(a, vd.looks)) : elementColors("fire");
      return [c[0], c[1]];
    };
    const COL = (n: readonly number[]): [number, number] => [n[0], n[1]];
    for (const e of sim.events) {
      const get = (k: string) => (e.has ? e.get(k) : e[k]);
      const has = (k: string) => (e.has ? e.has(k) : k in e);
      const type = get("type");
      if (type === "heal_wave") { const p = get("pos"); out.push({ type: "bossfx", kind: "heal_wave", x: p.x, y: p.y, radius: get("radius") ?? 0, colors: colorsOf(get("action")) }); }
      else if (type === "heal" && has("healer")) { const f = sim.fighters[get("target")]; if (f) out.push({ type: "bossfx", kind: "heal_col", x: f.pos.x, y: f.pos.y, colors: COL(elementColors("holy")) }); }
      else if (type === "beam") { const pts: number[] = []; for (const p of get("points")) pts.push(p.x, p.y); out.push({ type: "bossfx", kind: "beam", x: pts[0], y: pts[1], points: pts }); }
      else if (type === "burst") { const p = get("pos"); if (p) out.push({ type: "bossfx", kind: "burst", x: p.x, y: p.y, radius: get("radius") ?? 60, colors: colorsOf(get("action")) }); }
      else if (type === "blink") { const a = get("from"), b = get("to"); const c: [number, number] = [0x8c6bb3, 0xf299f2]; if (a) out.push({ type: "bossfx", kind: "burst", x: a.x, y: a.y, radius: 90, colors: c }); if (b) out.push({ type: "bossfx", kind: "burst", x: b.x, y: b.y, radius: 54, colors: c }); }
      else if (type === "bless") { const f = sim.fighters[get("fighter")]; if (f) out.push({ type: "bossfx", kind: "burst", x: f.pos.x, y: f.pos.y, radius: 70, colors: COL(elementColors("holy")) }); }
      else if (type === "link") { for (const k of ["fighter", "ally"]) { const f = sim.fighters[get(k)]; if (f) out.push({ type: "bossfx", kind: "burst", x: f.pos.x, y: f.pos.y, radius: 60, colors: COL(elementColors("holy")) }); } }
      else if (type === "barrier_gift") { const f = sim.fighters[get("fighter")]; if (f) out.push({ type: "bossfx", kind: "burst", x: f.pos.x, y: f.pos.y, radius: 55, colors: COL(elementColors("nature")) }); }
      else if (type === "weaken" || type === "briar" || type === "ring_root") { const f = sim.fighters[get("target")]; if (f) out.push({ type: "bossfx", kind: "burst", x: f.pos.x, y: f.pos.y, radius: 50, colors: COL(elementColors(type === "weaken" ? "blunt" : "nature")) }); }
      else if (type === "molt") { const f = sim.fighters[get("target")]; if (f) out.push({ type: "bossfx", kind: "burst", x: f.pos.x, y: f.pos.y, radius: 110, colors: [0x9e1a0f, 0xff9e33] }); }
      else if (type === "sacrifice") { const a = get("pos"), b = get("to"); const c: [number, number] = [0x734dbf, 0xccb3ff]; if (a) out.push({ type: "bossfx", kind: "burst", x: a.x, y: a.y, radius: 80, colors: c }); if (b) out.push({ type: "bossfx", kind: "burst", x: b.x, y: b.y, radius: 40, colors: c }); }
      else if (type === "summon" && !has("at")) { const f = sim.fighters[get("fighter")]; if (f && f.stats.is_boss()) out.push({ type: "bossfx", kind: "hardwave", x: 0, y: 0 }); }
      else if (type === "hit") {
        const t = sim.fighters[get("target")];
        if (t && (get("barrier") ?? 0) > 0 && t.barrier() <= 0) out.push({ type: "bossfx", kind: "shard", x: t.pos.x, y: t.pos.y });
        if (t && get("lightning")) out.push({ type: "bossfx", kind: "bolt", x: t.pos.x, y: t.pos.y });
      }
    }
    // A strike (a projectile with speed 0) comes down where its caster aimed: the flash it leaves.
    if (this.skySim !== sim) { this.skySim = sim; this.skyStrikeSerial.clear(); }
    if (!vd) return;
    for (let i = 0; i < sim.fighters.length; i++) {
      const f = sim.fighters[i];
      const proj = f.status === STATUS.ACTION ? f.action?.projectile : null;
      if (!proj || proj.speed !== 0 || proj.burst_radius !== 0 || f.action_tick <= f.action.startup || (this.skyStrikeSerial.get(i) ?? -1) === f.action_serial) continue;
      this.skyStrikeSerial.set(i, f.action_serial);
      if ((stageMap.skills as Record<string, string>)[f.action.id]) continue;
      const dir = Facing.VECTORS[f.facing];
      const dist = (CombatSim.spawn_distance_of(f.stats, proj) * CombatSim.UNITS_PER_PX) / Facing.SCALE;
      const c = elementColors(skillElement(f.action, vd.looks));
      out.push({ type: "bossfx", kind: "sky", x: f.pos.x + dir.x * dist, y: f.pos.y + dir.y * dist, radius: proj.radius, colors: [c[0], c[1]], shape: vd.looks.projectile_shapes[f.action.id] ?? "pillar", rung: rungOf(f.action) });
    }
  }

  /** The Skills being cast now (a Special or Super in its action), for the staging: cast floor and aura, gather and release, stages. */
  private skillRuns(sim: any): SkillRunView[] {
    const out: SkillRunView[] = [];
    const vd = viewData();
    if (!vd) return out;
    for (let i = 0; i < sim.fighters.length; i++) {
      const f = sim.fighters[i];
      const a = f.action;
      if (f.status !== STATUS.ACTION || !a) continue;
      const look = (stageMap.skills as Record<string, string>)[a.id] ?? "";
      const isSuper = !!(a.is_gauge_move && a.super_cost > 0) || a.super_cost > 0;
      if (!look && !a.is_special && !isSuper) continue;
      const element = skillElement(a, vd.looks);
      const rung = rungOf(a);
      const shot = !!a.projectile && a.projectile.speed > 0;
      const reach = a.area_radius > 0 ? a.area_radius : shot ? Math.min(420, (a.projectile.speed * a.projectile.lifetime) / 60) : a.reach || 90;
      out.push({
        id: i, serial: f.action_serial, x: f.pos.x, y: f.pos.y, angle: aimAngle(f),
        aid: String(a.id), look, element, colors: blowColors(f, element, rung), rung, arch: archOf(f), sky: rung >= 5 && (a.area_radius > 0 || (!!a.projectile && (a.projectile.rain_count > 0 || a.projectile.speed === 0))), isSuper, isSpecial: !!a.is_special,
        tick: f.action_tick, startup: a.startup, active: a.active, total: a.startup + a.active + a.recovery, reach,
        area: a.area_radius > 0, shot, friendly: a.heal > 0 || (!!a.self_buff && a.damage <= 0), rush: !!a.pass_through || a.move_distance > 0,
      });
    }
    return out;
  }

  private factionOf(sim: any, i: number): Faction {
    if (this.hooks.faction) return this.hooks.faction(sim, i);
    const f = sim.fighters[i];
    const me = sim.fighters[this.player];
    if (i === this.player) return "player";
    if (me && f.stats.team === me.stats.team) return sim._is_player_like(f) ? "ally" : "ally";
    return f.stats.effective_rank() >= FighterStats.Rank.BOSS ? "boss" : "enemy";
  }

  private fighter(sim: any, i: number): FighterView {
    const f = sim.fighters[i];
    const look = (this.hooks.look ?? defaultLook)(sim, i);
    const ko = f.status === STATUS.KO || f.lies_dead();
    const a = f.status === STATUS.ACTION ? f.action : null;
    const poiseMax = Math.max(1, sim.poise_max_of(f) * 1000);
    const faction = this.factionOf(sim, i);
    const view: FighterView = {
      id: i,
      x: f.pos.x,
      y: f.pos.y,
      z: Math.round((f.stats.unit?.hover_px ?? 0) + (f.leap_px ?? 0)),
      facing: Math.max(0, f.facing),
      faction,
      name: f.stats.display_name || undefined,
      parts: look.parts,
      weapon: look.weapon,
      size: look.size ?? 1,
      build: look.build,
      radius: look.radius ?? Math.round(f.stats.body_radius),
      moving: f.moved_on_tick === sim.tick - 1 || f.moved_on_tick === sim.tick,
      speed: f.stats.move_speed,
      action: actionView(f),
      hp: Math.max(0, Math.ceil(f.health_milli / 1000)),
      maxHp: f.max_health(),
      flags: {
        invulnerable: f.is_invulnerable() || undefined,
        stunned: sim.is_stunned(f) || undefined,
        ko: ko || undefined,
        blocking: (a && a.kind === ActionData.Kind.BLOCK) || f.defense_held || undefined,
        casting: sim.is_casting(f) || undefined,
      },
    };
    if (!ko) {
      if (f.boss_ramp > 0) view.bodyTint = { color: 0xf22a1f, k: Math.min(0.45, 0.05 * f.boss_ramp) };
      if (f.molt_cracks > 0) view.bodyTint = { color: 0xff9e33, k: 0.07 * f.molt_cracks * (0.8 + 0.2 * Math.sin(sim.tick * 0.15)) };
      if (f.raised) { view.bodyTint = { color: 0xb799ff, k: 0.85 }; view.bodyAlpha = 0.5 + 0.1 * Math.sin(sim.tick * 0.08 + i); }
      if (faction === "boss" && view.z > 0) view.bodyAlpha = (view.bodyAlpha ?? 1) * (1 - 0.55 * Math.min(1, view.z / 150));
    }
    const rid = f.stats.race?.id ? String(f.stats.race.id) : "";
    if (rid && !ko) {
      const rl = viewData()?.races.find((l: any) => String(l.race_id) === rid);
      if (rl && (rl.motes || rl.footfall_dust > 0)) view.motes = { kind: String(rl.motes || ""), color: parseInt(String(rl.mote_color?.$color ?? "#ffffffff").slice(1, 7), 16), dust: Number(rl.footfall_dust) || 0 };
    }
    if (a && a.guard_cut_percent > 0 && f.phase() === PHASE.ACTIVE) view.guard = { half: ((a.block_arc + 0.5) * Math.PI) / 4, ang: (Math.max(0, f.facing) * Math.PI) / 4, r: f.stats.body_radius + 24 };
    if (f.is_blocking()) view.parry = { shape: viewData()?.looks.defense_shapes[a?.id] ?? "plain", fresh: !!a && f.action_tick - a.startup < 3 };
    if (a && a.kind === ActionData.Kind.ATTACK && !look.weapon?.book && f.phase() === PHASE.ACTIVE && (a.has_melee_hitbox() || (a.area_radius > 0 && f.main_hand()?.melee))) {
      const element = skillElement(a, viewData()?.looks ?? ({ elements: {}, buff_types: {} } as any));
      const rung = rungOf(a);
      view.swing = { live: true, serial: f.action_serial, rung, colors: blowColors(f, element, rung) };
    }
    if (faction !== "player" && faction !== "ally") view.poise = Math.min(1, Math.max(0, f.poise_milli / poiseMax));
    if (this.motions) view.motion = this.motions.motion(sim, i);
    view.marks = this.marks(sim, f, i);
    if (look.light) view.light = look.light;
    if (look.glow) { view.glow = look.glow; view.glowK = look.glowK; }
    if (look.gear) view.gear = look.gear;
    if (look.groundDrop) view.groundDrop = look.groundDrop;
    if (look.fusedHead) view.fusedHead = true;
    if (look.bonesFolder && f.is_bones()) view.bones = { folder: look.bonesFolder, ticks: f.bones_ticks };
    return view;
  }

  private auraOf(kind: "buff" | "status", d: any, ticks: number): AuraView {
    const looks = viewData()?.looks;
    const map: Record<string, string> | undefined = kind === "buff" ? looks?.buff_types : looks?.status_types;
    const id = String(d.id);
    return {
      id, name: String(d.display_name || id), ticks, type: map?.[id] ?? looks?.elements?.[id] ?? "rage",
      rooted: kind === "status" ? !!d.rooted : undefined, form: kind === "buff" ? !!d.is_form?.() : undefined,
    };
  }

  /** Rank marks, head bar, auras and the like of one fighter: arena_view.gd `_draw_fighter_body`, as data. */
  private marks(sim: any, f: any, i: number): FighterMarks {
    const unit = f.stats.unit;
    const ko = f.status === STATUS.KO;
    const boss = BossRules.is_boss(f);
    const monster = !!unit && unit.category !== UnitData.Category.FIGHTER;
    const maxHp = Math.max(1, f.max_health());
    const real = sim._is_player_like(f) && f.stats.appearance != null;
    const me = sim.fighters[this.player];
    const seat = real && i !== this.player && me && f.stats.team === me.stats.team;
    const m: FighterMarks = {
      ring: i,
      monster,
      rank: unit ? Number(unit.rank) || 0 : 0,
      rankRing: !boss && !ko && !!unit && unit.rank >= 1 && unit.category === UnitData.Category.SOLDIER,
      miniBoss: !boss && !!unit && unit.category === UnitData.Category.SOLDIER && f.stats.drop_coins > 0 && f.stats.race_fighter === "",
      boss: boss && !ko,
      dormant: !!f.dormant,
      hp01: Math.min(1, Math.max(0, f.health_milli / (maxHp * 1000))),
      stagger01: Math.min(1, Math.min(f.stagger_milli, f.health_milli) / (maxHp * 1000)),
      barrier01: f.max_barrier() > 0 ? Math.min(1, f.barrier() / f.max_barrier()) : 0,
      hasBarrier: f.max_barrier() > 0,
      bar: !ko && !f.lies_dead() && !(boss && !f.dormant) && !f.is_bones() && !f.is_tombstone(),
    };
    if (seat) m.seat = { name: String(f.stats.display_name || ""), role: PartyRole.role_of(f.stats) };
    if (!ko) {
      if (f.status_effect) m.status = this.auraOf("status", f.status_effect, f.status_ticks);
      if (sim.is_stunned(f)) m.stun = f.stun_ticks;
      if (f.mark_ticks > 0) m.markTicks = f.mark_ticks;
      if (f.taunt_ticks > 0) m.taunt = true;
      if (f.barrier() > 0 && f.max_barrier() > 0) m.shell = f.barrier() / f.max_barrier();
    }
    if (f.buff && f.buff_ticks > 0) m.buff = this.auraOf("buff", f.buff, f.buff_ticks);
    if (!ko && sim.hyperarmor_of(f) > 0) m.hyperarmor = true;
    const casting = sim.is_casting(f), channel = !casting && sim.is_channeling(f);
    if ((casting || channel) && f.action) {
      const len = casting ? f.action.startup : f.action.startup + f.action.active;
      const fill = Math.min(1, Math.max(0, f.action_tick / Math.max(1, len)));
      m.cast = channel ? 1 - fill : fill;
    }
    if (f.is_tombstone()) m.tomb = { taken: Math.max(0, sim.config.tombstone_hits - f.tombstone_hits_left), total: Math.max(1, sim.config.tombstone_hits) };
    else if (f.is_bones()) { const t = f.stats.revive_ticks(); if (t > 0) m.bones = Math.min(1, f.bones_ticks / t); }
    return m;
  }

  /** Hit counters per fighter (arena_view.gd `on_step`): a count of 2 or more shows and lingers 60 ticks after it ends. */
  private trackCombos(sim: any): void {
    if (this.comboSim !== sim) { this.comboSim = sim; this.combos.clear(); this.comboTick = -1; }
    if (this.comboTick === sim.tick) return;
    this.comboTick = sim.tick;
    for (let i = 0; i < sim.fighters.length; i++) {
      const f = sim.fighters[i];
      const hits = f.status === STATUS.KO ? 0 : f.combo_hits;
      if (hits >= 2) this.combos.set(i, { hits, age: 0 });
      else { const c = this.combos.get(i); if (c && ++c.age >= COMBO_LINGER) this.combos.delete(i); }
    }
  }

  private pickups(sim: any): PickupView[] {
    const blink = sim.config.loot?.potion_blink_ticks ?? 300;
    const KIND = ["health", "mana", "gold"] as const;
    return (sim.pickups ?? []).map((p: any, k: number): PickupView => ({
      id: k, x: p.pos.x, y: p.pos.y, kind: KIND[p.kind] ?? "gold", age: p.age, ready: p.ready, from: { x: p.origin.x, y: p.origin.y },
      hidden: p.life > 0 && p.life - p.age < blink && Math.trunc(p.age / 6) % 2 === 0,
    }));
  }

  private bossBar(sim: any, b: any): BossBarView {
    const unit = b.stats.unit;
    const out: BossBarView = {
      unit: unit ? String(unit.id) : undefined,
      name: bossTitle(b), hp: Math.ceil(b.health_milli / 1000), maxHp: b.max_health(),
      poise: Math.min(1, b.poise_milli / Math.max(1, sim.poise_max_of(b) * 1000)),
    };
    if (unit) {
      const ph: number[] = [];
      for (let k = b.boss_phase; k < unit.phases.length; k++) { const pct = unit.phases[k].health_percent; if (pct < 100) ph.push(pct); }
      if (ph.length) out.phases = ph;
      if (unit.ward_max > 0 && b.barrier() > 0) out.ward = { value: b.barrier(), max: unit.ward_max };
      if (unit.molt_hits > 0 && unit.molt_max > 0) out.molt = { max: unit.molt_max, cracks: b.molt_cracks, count: b.molt_count, hits: unit.molt_hits, faster: BossRules.molt_percent(b) };
      const god = this.hooks.god?.();
      if (god && (god.unit === String(unit.id) || god.unit === String(unit.resource_path ?? "").split("/").pop()?.replace(".tres", ""))) out.god = { id: god.id, phase: god.phase[0], phases: god.phase[1] };
    }
    return out;
  }

  private projectiles(sim: any): ProjectileView[] {
    const lookOf = this.hooks.projectileLook ?? ((a: any) => (a && a.heal > 0 ? "holy" : "bolt"));
    const vd = viewData();
    return sim.projectiles.map((p: any, k: number) => {
      const a = p.action;
      const shape = vd && a ? (vd.looks.projectile_shapes[a.id] ?? "orb") : undefined;
      const element = vd && a ? skillElement(a, vd.looks) : undefined;
      return {
        id: p.action_serial * 64 + k,
        x: p.pos.x,
        y: p.pos.y,
        z: 40,
        facing: Math.max(0, p.facing),
        angle: p.dir && (p.dir.x !== 0 || p.dir.y !== 0) ? Math.atan2(p.dir.y, p.dir.x) : undefined,
        familiar: a?.projectile?.familiar ? String(a.projectile.familiar_look || "wisp") : undefined,
        ticksLeft: p.ticks_left,
        look: lookOf(a),
        shape, element,
        rung: a ? rungOf(a) : 1,
        // A planted ground zone (a crack, a pillar, pages, fire) is drawn as wide as it is; any other shot is a small head.
        radius: a?.projectile?.familiar || (a?.projectile && a.projectile.speed === 0 && a.projectile.lifetime >= 90) ? a.projectile.radius : 10,
      };
    });
  }

  /** Painted enemy attacks: fighters in a painted wind-up show the shape of their action, filling as it nears. */
  private ground(sim: any): GroundShapeView[] {
    const out: GroundShapeView[] = [];
    for (let i = 0; i < sim.fighters.length; i++) {
      const f = sim.fighters[i];
      if (!sim.is_telegraphing(f)) continue;
      const a = f.action;
      const radius = a.area_radius > 0 ? a.area_radius : a.reach > 0 ? a.reach : 60;
      const ang = Math.atan2(f.aim_dir.y || 0, f.aim_dir.x || 1);
      out.push({
        id: i,
        x: f.pos.x,
        y: f.pos.y,
        shape: a.area_radius > 0 ? "circle" : "cone",
        size: radius,
        spread: 0.7,
        angle: ang,
        fill: sim.windup_permille(f) / 1000,
        kind: sim.fighters[this.player] && f.stats.team === sim.fighters[this.player].stats.team ? "friendly" : "danger",
      });
    }
    return out;
  }

  /** The fighters the sim teleported on this step (`blink` events: the Ranger's, the shade's, a boss's, which name `fighter` or `target`). */
  private teleported(sim: any): number[] {
    const out: number[] = [];
    for (const e of sim.events) {
      const get = (k: string) => (e.has ? e.get(k) : e[k]);
      if (get("type") !== "blink") continue;
      const who = get("fighter") ?? get("target");
      if (typeof who === "number") out.push(who);
    }
    return out;
  }

  private events(sim: any): GameEvent[] {
    const out: GameEvent[] = [];
    const vd = viewData();
    const el = this.hooks.elementOf ?? (vd ? (a: any) => (a ? skillElement(a, vd.looks) : undefined) : undefined);
    const actionOf = (id: string) => sim.fighters.reduce((r: any, f: any) => r ?? (f.action && f.action.id === id ? f.action : null), null);
    const at = (i: number) => {
      const f = sim.fighters[i];
      return f ? { x: f.pos.x, y: f.pos.y, z: 40 } : { x: 0, y: 0, z: 0 };
    };
    for (const e of sim.events) {
      const get = (k: string) => (e.has ? e.get(k) : e[k]);
      const type = get("type");
      if (type === "hit" || type === "block" || type === "parry") {
        const target = get("target");
        const p = at(target);
        const weight = Math.min(5, Math.max(1, (get("poise") ?? 0) + 1));
        const att = sim.fighters[get("attacker")];
        const rung = att?.action && att.action.id === get("action") ? rungOf(att.action) : undefined;
        const element = el?.(actionOf(get("action")));
        const tf = sim.fighters[target];
        const angle = att && tf ? Math.atan2(tf.pos.y - att.pos.y, tf.pos.x - att.pos.x) : undefined;
        out.push({
          type: "hit", ...p, rung, amount: get("damage") ?? 0, weight, targetId: target, attackerId: get("attacker"),
          blocked: type !== "hit" || undefined, element, angle, colors: att && att.action ? blowColors(att, element, rung ?? 1) : undefined,
          staged: att?.action && (stageMap.skills as Record<string, string>)[att.action.id] ? true : undefined,
        });
        if (weight >= 4 && type === "hit") out.push({ type: "shake", amount: weight - 3 });
      } else if (type === "heal") {
        out.push({ type: "heal", ...at(get("target")), amount: get("amount") ?? 0 });
      } else if (type === "ko") {
        const p = at(get("target"));
        out.push({ type: "death", id: get("target"), x: p.x, y: p.y });
      } else if (type === "burst") {
        const p = get("pos");
        if (p) out.push({ type: "burst", x: p.x, y: p.y, look: "burst", size: (get("radius") ?? 60) });
      } else if (POPUPS.has(type)) {
        // The floating words of arena_view.gd (`_popup`): damage over time in its status's color, DODGED, INTERRUPTED, a status's name, delayed damage.
        const t = popupOf(type, e, get, sim, (id: string) => this.auraOf("status", { id, display_name: id }, 0).type);
        const p = at(get("target"));
        if (t) out.push({ type: "text", x: p.x, y: p.y - POPUP_RISE, text: t.text, color: t.color });
      } else if (type === "blink") {
        const p = get("pos");
        if (p) out.push({ type: "burst", x: p.x, y: p.y, look: "arcane", size: 40 });
      }
    }
    return out;
  }

  private tiers = new BuffTiers();
  /** The effects of the buff the fighter carries, with their tiers, in BuffTiers.Effect order. */
  private buffsOf(f: any): { effect: number; tier: number }[] | undefined {
    if (!f.buff || f.buff_ticks <= 0) return undefined;
    const out: { effect: number; tier: number }[] = [];
    for (let e = 0; e < 6; e++) { const t = this.tiers.tier(f.buff, e); if (t !== 0) out.push({ effect: e, tier: t }); }
    return out.length ? out : undefined;
  }

  private weaponSlot(f: any, key: string, staminaNeed = 0): SlotView {
    const w = f.stats.weapon;
    const icon = w ? (this.hooks.weaponIconOf ? this.hooks.weaponIconOf(w) : `icons/weapons/${w.id}`) : "";
    return { icon, cooldown: 0, cost: 0, affordable: f.stamina_milli >= staminaNeed, key };
  }

  private defaultSkillIcon(a: any, f: any): SlotView["skill"] {
    const vd = viewData();
    if (!vd) return undefined;
    const arch = String(f.stats.archetype?.id ?? f.stats.archetype_id ?? "");
    return skillIcon(a, vd.looks, vd.rig, ARCHETYPE_ACCENTS[arch]);
  }

  /** Looks of Skills at their first active frame: one event per action, placed by the action's own shape. */
  private skillEffects(sim: any, out: GameEvent[]): void {
    const vd = viewData();
    if (!vd) return;
    if (this.fxSim !== sim) { this.fxSim = sim; this.fxSerial.clear(); }
    const L = vd.looks;
    for (let i = 0; i < sim.fighters.length; i++) {
      const f = sim.fighters[i];
      if (f.status !== STATUS.ACTION || !f.action || f.action_tick < f.action.startup) continue;
      if ((this.fxSerial.get(i) ?? 0) >= f.action_serial) continue;
      this.fxSerial.set(i, f.action_serial);
      const a = f.action;
      const element = skillElement(a, L);
      const rung = rungOf(a);
      const angle = aimAngle(f);
      const at = { x: f.pos.x, y: f.pos.y, angle, element, rung };
      if ((stageMap.skills as Record<string, string>)[a.id]) continue; // a Skill stage owns the picture
      if (a.projectile && a.projectile.speed === 0) out.push({ type: "skillfx", kind: "strike", shape: L.projectile_shapes[a.id] ?? "pillar", size: a.area_radius || 60, ...at });
      else if (a.area_radius > 0) out.push({ type: "skillfx", kind: "area", shape: L.area_shapes[a.id] ?? "shockwave", size: a.area_radius, ...at });
      else if (L.melee_shapes[a.id]) out.push({ type: "skillfx", kind: "melee", shape: L.melee_shapes[a.id], size: a.reach || 50, ...at });
      else if (L.reach_shapes[a.id]) out.push({ type: "skillfx", kind: "reach", shape: L.reach_shapes[a.id], size: a.reach || 80, ...at });
    }
  }

  private slot(sim: any, f: any, a: any, key: string): SlotView {
    if (!a) return { icon: "", cooldown: 0, cost: 0, affordable: false, key: "" }; // an empty slot has no key letter (the HUD draws it dim)
    const total = Math.max(1, sim.cooldown_ticks_of(f, a));
    const left = a.is_special ? sim.special_cooldown_left(f, a) : 0;
    // What the sim itself asks: Mana as the Skill's cuts leave it, and the Super gauge for a Super (a Super with an empty gauge is dimmed).
    const manaNeed = Number(sim.mana_cost_milli(f, a)), superNeed = a.super_cost > 0 ? Number(sim.super_cost_milli(a, f)) : 0;
    const cost = Math.round(manaNeed / 1000);
    return {
      icon: this.hooks.iconOf ? this.hooks.iconOf(a) : a.id,
      skill: this.hooks.skillIconOf ? this.hooks.skillIconOf(a, sim, f) : this.defaultSkillIcon(a, f),
      cooldown: Math.min(1, Math.max(0, left / total)),
      cost,
      affordable: f.mana_milli >= manaNeed && f.super_milli >= superNeed && left <= 0,
      key,
    };
  }

  private hud(sim: any): (HudView & { bossBars?: Record<number, BossBarView> }) | null {
    const f = sim.fighters[this.player];
    if (!f) return null;
    const k = this.hooks.keys ?? {};
    const sp = f.stats.specials ?? [];
    const su = f.stats.supers ?? [];
    const bar = sim.config.super_bar_size * 1000;
    const maxMilli = Math.max(bar, sim.super_max_milli(f));
    const bars = Math.max(1, Math.min(3, Math.round(maxMilli / bar)));
    const casting = sim.is_casting(f);
    const bosses = sim.fighters.filter((o: any) => o.status !== STATUS.KO && !o.lies_dead() && o.stats.effective_rank() >= FighterStats.Rank.BOSS && o.stats.team !== f.stats.team);
    const boss = bosses[0];
    const stunned = sim.is_stunned(f);
    const status: AuraView | undefined = stunned ? this.auraOf("status", { id: "stunned", display_name: "Stunned" }, f.stun_ticks) : f.status_effect && f.status !== STATUS.KO ? this.auraOf("status", f.status_effect, f.status_ticks) : undefined;
    const combo = this.combos.get(this.player);
    let other: { hits: number; age: number } | undefined;
    for (const [i, c] of this.combos) {
      if (i === this.player) continue;
      if (!other || c.age < other.age || (c.age === other.age && c.hits > other.hits)) other = c;
    }
    const fade = (c: { hits: number; age: number } | undefined) => (c ? { hits: c.hits, age: c.age / COMBO_LINGER } : undefined);
    const none: SlotView = { icon: "", cooldown: 0, cost: 0, affordable: false, key: "" };
    const uniqueAct = sim.weapon_of(f)?.defense ?? sim.weapon_of(f)?.unique_action?.();
    const uniqueNeed = uniqueAct ? Number(sim.stamina_cost_milli(f, uniqueAct)) : 0;
    const dodgeAct = f.stats.usable_dodge?.();
    const dodgeNeed = dodgeAct ? Number(sim.stamina_cost_milli(f, dodgeAct)) : 0;
    return {
      hp: Math.max(0, Math.ceil(f.health_milli / 1000)),
      maxHp: f.max_health(),
      barrier: f.barrier(),
      buffs: this.buffsOf(f),
      mana: f.mana(),
      maxMana: f.max_mana(),
      stamina: Math.floor(f.stamina_milli / 1000),
      maxStamina: f.max_stamina(),
      superGauge: Math.min(1, f.super_milli / maxMilli),
      superBars: bars,
      superStock: Math.floor(f.super_milli / bar),
      superCapFrac: maxMilli % bar !== 0 ? (maxMilli % bar) / bar : 0,
      armored: Number(f.stats.total_defense(sim.rules)) > 0,
      level: f.stats.level,
      xp01: this.hooks.xp01?.() ?? 0,
      slots: {
        combo: this.weaponSlot(f, k.combo ?? "J"),
        unique: this.weaponSlot(f, k.unique ?? "K", uniqueNeed),
        s1: this.slot(sim, f, sp[0], k.s1 ?? "Q"),
        s2: this.slot(sim, f, sp[1], k.s2 ?? "E"),
        s3: this.slot(sim, f, sp[2], k.s3 ?? "L"),
        super: this.slot(sim, f, su[0], k.super ?? "I"),
        dodge: { icon: "dodge", cooldown: 0, cost: 0, affordable: f.stamina_milli >= dodgeNeed, key: k.dodge ?? "Space" },
      },
      cast: casting ? Math.min(1, f.action_tick / Math.max(1, f.action.startup)) : -1,
      castName: casting ? (String(f.action.display_name || "") || String(f.action.id).replace(/_/g, " ").replace(/^./, (c: string) => c.toUpperCase())) : undefined,
      boss: boss ? this.bossBar(sim, boss) : undefined,
      moreBosses: bosses.length > 1 ? bosses.slice(1).filter((o: any) => !o.dormant).map((o: any) => this.bossBar(sim, o)) : undefined,
      bossBars: Object.fromEntries(bosses.filter((o: any) => !o.dormant).map((o: any) => [sim.fighters.indexOf(o), this.bossBar(sim, o)])),
      poise: f.poise_milli > 0 ? Math.min(1, f.poise_milli / Math.max(1, sim.poise_max_of(f) * 1000)) : undefined,
      stagger: f.stagger_milli > 0 ? Math.min(1, Math.min(f.stagger_milli, f.health_milli) / (Math.max(1, f.max_health()) * 1000)) : undefined,
      status,
      buff: f.buff && f.buff_ticks > 0 ? this.auraOf("buff", f.buff, f.buff_ticks) : undefined,
      combo: fade(combo),
      comboOther: fade(other),
      hint: this.hooks.hint?.(),
      hintIsStatus: this.hooks.hintIsStatus?.() || undefined,
      ...(this.hooks.autoMask?.() != null ? { autoMask: this.hooks.autoMask() } : {}),
      // A shield's Unique is the Block: the game never fires it by itself, so its slot carries no AUTO tag.
      ...(sim.weapon_of(f)?.defense != null ? { uniqueBlocks: true } : {}),
      party: sim.fighters
        .map((o: any, i: number) => ({ o, i }))
        .filter(({ o, i }: any) => i !== this.player && o.stats.team === f.stats.team && sim._is_player_like(o) && o.stats.appearance != null) // a real character has a look: a dummy, a gate and an empty seat do not
        .map(({ o }: any) => ({
          name: o.stats.display_name, hp: Math.ceil(o.health_milli / 1000), maxHp: o.max_health(), role: PartyRole.role_of(o.stats),
          down: o.status === STATUS.KO || o.lies_dead() || undefined,
          rise: o.is_tombstone() ? 1 - o.tombstone_hits_left / Math.max(1, sim.config.tombstone_hits) : o.is_bones() && o.stats.revive_ticks() > 0 ? 1 - o.bones_ticks / o.stats.revive_ticks() : undefined,
        })),
      gold: this.hooks.gold?.(),
    };
  }
}
