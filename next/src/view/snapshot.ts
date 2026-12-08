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
import { MotionBuilder } from "./fighter_motion";
import { skillElement, skillIcon } from "../client/icons";
import { ARCHETYPE_ACCENTS } from "../client/palette";
import type {
  ActionView, AreaView, Faction, FighterView, GameEvent, GroundShapeView, HudView, PartSpec, ProjectileView, SlotView, Snapshot, WeaponView,
} from "../client/contract";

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
export function bossTitle(boss: any): string {
  let t = "";
  try { t = String(boss.stats.title() || ""); } catch { /* a fighter without a unit has no title */ }
  return t || String(boss.stats.display_name || "");
}

export class SnapshotBuilder {
  /** Events since the last build are the sim's `events` of that step; the builder keeps no history. */
  private director: SoundDirector | null = null;
  private motions: MotionBuilder | null = null;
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
    for (let i = 0; i < sim.fighters.length; i++) fighters.push(this.fighter(sim, i));
    if (this.director) for (const c of this.director.cues(sim)) events.push({ type: "cue", ...c });
    this.skillEffects(sim, events);
    return {
      tick: sim.tick,
      area: h.area ? h.area() : DEFAULT_AREA,
      fighters,
      projectiles: this.projectiles(sim),
      ground: this.ground(sim),
      props: h.props ?? [],
      events,
      hud: this.hud(sim),
      cameraTarget: this.player < sim.fighters.length ? this.player : null,
    };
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
    const poiseMax = Math.max(1, sim.poise_max_of(f));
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
    if (faction !== "player" && faction !== "ally") view.poise = Math.min(1, Math.max(0, f.poise_milli / poiseMax));
    if (this.motions) view.motion = this.motions.motion(sim, i);
    if (look.light) view.light = look.light;
    if (look.glow) view.glow = look.glow;
    return view;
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
        radius: a?.projectile?.familiar ? a.projectile.radius : 10,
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
        out.push({
          type: "hit", ...p, rung, amount: get("damage") ?? 0, weight, targetId: target, attackerId: get("attacker"),
          blocked: type !== "hit" || undefined, element: el?.(actionOf(get("action"))),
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

  private weaponSlot(f: any, key: string): SlotView {
    const w = f.stats.weapon;
    const icon = w ? (this.hooks.weaponIconOf ? this.hooks.weaponIconOf(w) : `icons/weapons/${w.id}`) : "";
    return { icon, cooldown: 0, cost: 0, affordable: true, key };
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
      const angle = Math.atan2(f.aim_dir?.y || 0, f.aim_dir?.x || 1);
      const at = { x: f.pos.x, y: f.pos.y, angle, element, rung };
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

  private hud(sim: any): HudView | null {
    const f = sim.fighters[this.player];
    if (!f) return null;
    const k = this.hooks.keys ?? {};
    const sp = f.stats.specials ?? [];
    const su = f.stats.supers ?? [];
    const bar = sim.config.super_bar_size * 1000;
    const maxMilli = Math.max(bar, sim.super_max_milli(f));
    const bars = Math.max(1, Math.min(3, Math.round(maxMilli / bar)));
    const casting = sim.is_casting(f);
    const boss = sim.fighters.find((o: any) => o.status !== STATUS.KO && !o.lies_dead() && o.stats.effective_rank() >= FighterStats.Rank.BOSS && o.stats.team !== f.stats.team);
    const none: SlotView = { icon: "", cooldown: 0, cost: 0, affordable: false, key: "" };
    const dodgeMax = f.rules?.dodge_charges ?? 2;
    return {
      hp: Math.max(0, Math.ceil(f.health_milli / 1000)),
      maxHp: f.max_health(),
      barrier: f.barrier(),
      buffs: this.buffsOf(f),
      mana: f.mana(),
      maxMana: f.max_mana(),
      superGauge: Math.min(1, f.super_milli / maxMilli),
      superBars: bars,
      level: f.stats.level,
      xp01: this.hooks.xp01?.() ?? 0,
      slots: {
        combo: this.weaponSlot(f, k.combo ?? "J"),
        unique: this.weaponSlot(f, k.unique ?? "K"),
        s1: this.slot(sim, f, sp[0], k.s1 ?? "Q"),
        s2: this.slot(sim, f, sp[1], k.s2 ?? "E"),
        s3: this.slot(sim, f, sp[2], k.s3 ?? "L"),
        super: this.slot(sim, f, su[0], k.super ?? "I"),
        dodge: { icon: "dodge", cooldown: f.dodge_charges >= dodgeMax ? 0 : f.dodge_charges <= 0 ? Math.min(1, Math.max(0, f.dodge_recharge_ticks / Math.max(1, Number(sim._dodge_recharge_of(f))))) : 0, cost: 0, affordable: f.dodge_charges > 0, key: k.dodge ?? "Space" },
      },
      dodgeCharges: f.dodge_charges,
      cast: casting ? Math.min(1, f.action_tick / Math.max(1, f.action.startup)) : -1,
      castName: casting ? (String(f.action.display_name || "") || String(f.action.id).replace(/_/g, " ").replace(/^./, (c: string) => c.toUpperCase())) : undefined,
      boss: boss ? { name: bossTitle(boss), hp: Math.ceil(boss.health_milli / 1000), maxHp: boss.max_health(), poise: Math.min(1, boss.poise_milli / Math.max(1, sim.poise_max_of(boss))) } : undefined,
      hint: this.hooks.hint?.(),
      hintIsStatus: this.hooks.hintIsStatus?.() || undefined,
      ...(this.hooks.autoMask?.() != null ? { autoMask: this.hooks.autoMask() } : {}),
      party: sim.fighters
        .map((o: any, i: number) => ({ o, i }))
        .filter(({ o, i }: any) => i !== this.player && o.stats.team === f.stats.team && sim._is_player_like(o) && o.stats.appearance != null) // a real character has a look: a dummy, a gate and an empty seat do not
        .map(({ o }: any) => ({ name: o.stats.display_name, hp: Math.ceil(o.health_milli / 1000), maxHp: o.max_health() })),
      gold: this.hooks.gold?.(),
    };
  }
}
