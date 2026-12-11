// The Open World as a client Mode: WorldGenerator's map (the same land every outing), the WorldRunner (camps that sleep, wake and give chests, field
// bosses, the god), and the glue world.gd has: Interact at a chest, the castle gate, the Quartermaster, a flame, the god's gate; a fall wakes you at the
// outpost; messages, the prompt, the minimap and the full map. Rewards (chests, XP, coins) are paid into the browser save when there is one (rewards.ts).
import { WorldSounds } from "./world_sounds";
import * as G from "../gd/runtime";
import type { Mode } from "../client/shell";
import type { ClientInput, Snapshot } from "../client/contract";
import { SnapshotBuilder, type ViewHooks } from "../view/snapshot";
import { CombatSim } from "../sim/combat_sim";
import { SimInput } from "../sim/sim_input";
import { FighterState } from "../sim/fighter_state";
import { WorldGenerator } from "../sim/world_generator";
import { WorldRunner } from "../sim/world_runner";
import { monsterLook } from "./monster_look";
import { presetStats, touchButton, visibleSnapshot } from "./mode_kit";
import { WorldPaint } from "./world_paint";
import { SCENE_DRAWN } from "./world_yards";
import { Minimap } from "./minimap";
import { tune } from "../client/sfx";
import { campTune, heard, landOf } from "../client/sound_score";
import { facingTo, npcParts } from "../client/courtyard_view";
import type { FighterView } from "../client/contract";
import { WorldLoot } from "../sim/world_loot";
import { WorldRun } from "../game/world_run";
import { GDDict } from "../gd/runtime";
import type { Save } from "../client/local_save";
import { reportDeed } from "./shared_kingdom";
import { worldPerks, myRanks } from "./feast";
import { FeastEffects } from "../sim/feast_effects";
import { PassiveEffects } from "../sim/passive_effects";
import { CharacterSheet } from "../game/character_sheet";
import { newTally, payTally } from "./skill_xp";
import { gearPool, heroStats, line, lootConfig, nothing, payGold, payLoot, payXp, store, xpFraction, xpGiven } from "./rewards";

const FALL_TICKS = 150;
const MESSAGE_TICKS = 220;
const USE_COOLDOWN = 20;
const U = CombatSim.UNITS_PER_PX;

export interface WorldOptions {
  /** Region id: a zone (scrapmoor, barrowfields, warcamp, ember_marches, cinderspine, deepmoss) or a god's arena (hoard_arena, ...). */
  region?: string;
  preset?: string;
  level?: number;
  seed?: number;
  /** data/kingdom/npc_cast.json: the Quartermaster stands in the outpost when given. */
  cast?: Record<string, any>;
  /** The saved character and chest: plays as that character and is paid. */
  save?: Save;
  /** Called when the party walks out through the castle gate. */
  onLeave?: () => void;
}

export class WorldMode implements Mode {
  title = "Open World";
  /** The land's tune, a field boss's or a god phase's own while it fights (WorldSounds). */
  get music(): string { return this.sounds?.music ?? "scrapmoor"; }
  get ambience(): string { const b = this.sounds?.bed ?? ""; return b === "scrapmoor" && this.paint?.alive.rainy ? "scrapmoor_rain" : b; }
  get space(): string { return this.sounds?.space ?? ""; }
  private sounds: WorldSounds | null = null;
  sim: any;
  runner: any;
  map: any;
  paint!: WorldPaint;
  me = 0;
  message = "";
  messageTicks = 0;
  fallTicks = 0;
  cooldown = USE_COOLDOWN;
  fade = 0;
  fadeColor = 0xffffff;
  /** Names of the field bosses beaten this outing (the braziers light). */
  private pendingUse = false;
  private pendingMap = false;
  private mapOpen = false;
  private minimap = new Minimap();
  private mapButton: { remove(): void } | null = null;
  private hooks: ViewHooks;
  private builder: SnapshotBuilder;
  private regionId: string;
  private lastSnap: Snapshot | null = null;
  private bankedXp = 0;
  /** What the fighter did this outing, for Skill experience and Skill quests (SuperTally); bank() writes it into the sheet. */
  tally = newTally();
  readonly log: string[] = [];

  constructor(private opts: WorldOptions = {}) {
    this.regionId = opts.region ?? "scrapmoor";
    this.hooks = {
      player: 0,
      look: monsterLook,
      area: () => this.paint.area,
      hint: () => (this.messageTicks > 0 ? this.message : this.prompt()),
      // With Hints off, a god's arena that the party lost still says how to try again (nothing else shows it).
      hintIsStatus: () => (!!this.map?.arena && !!this.runner?.failed) || (this.messageTicks > 0 && this.messageIsReport),
      gold: () => Number(this.sim?.gold ?? 0),
      xp01: () => xpFraction(this.opts.save, Number(this.runner?.xp ?? 0) - this.bankedXp),
      god: () => {
        const g = this.map?.region?.god;
        if (!g) return undefined;
        const gf = this.runner?.god_fight?.();
        return { unit: String(g.unit), id: String(g.id), phase: [gf ? Number(gf.phase_no) : 0, 5] };
      },
    };
    this.builder = new SnapshotBuilder(this.hooks);
  }

  get region(): any { return this.map.region; }

  restart(): void {
    // A restart from the pause menu keeps what the outing earned so far (the first start has nothing yet).
    if (this.runner) this.bank();
    else if (this.opts.save) { this.opts.save.sheet.bump_quest("world_outings"); store(this.opts.save); } // an outing, for the quest log
    const region = G.res(`res://data/world/regions/${this.regionId}.tres`);
    const arena = region.god != null;
    const level = this.opts.level ?? Math.min(region.levels.y, Math.max(region.levels.x, 30));
    const monsterLevel = Math.max(region.levels.x, Math.min(region.levels.y, level));
    const seed = this.opts.seed ?? (region.layout_seed || 1);
    this.map = arena ? WorldGenerator.generate_arena(region, seed, 1, monsterLevel) : WorldGenerator.generate(region, seed, 1, monsterLevel);
    const config = G.res("res://data/sim_config.tres").$duplicate();
    config.walls = this.map.wall_rects();
    config.arena_half_width = this.map.half_px;
    config.arena_half_height = this.map.half_px;
    this.sim = new CombatSim(config, seed);
    this.sim.cache_stats = true;
    const player = this.opts.save ? heroStats(this.opts.save) : presetStats(this.opts.preset ?? "barbarian_war_hammer", level);
    player.refill_on_ko = false;
    this.me = this.sim.add_fighter(player, this.map.spawn, 2);
    this.runner = new WorldRunner(this.map, this.sim, [this.me], level);
    this.paint = new WorldPaint(this.map, arena ? 0.78 : 0.9);
    this.sounds = new WorldSounds(region, this.map, this.runner, this.me, this.sim, U);
    this.fallTicks = 0;
    this.bankedXp = 0;
    this.tally = newTally();
    this.cooldown = USE_COOLDOWN;
    this.say(arena ? `${region.name}. The god waits.` : `${region.name}. Follow the paths; a banner marks a camp.`);
    this.minimap.setMap(this.paint.minimap());
    this.lastSnap = null;
    this.lifeTick = -1;
    this.mapOpen = false;
    this.pendingMap = false;
    this.minimap.setOpen(false);
    this.mapButton ??= touchButton("Map", () => { this.pendingMap = true; });
    this.builder = new SnapshotBuilder(this.hooks);
  }

  onInput(inp: ClientInput): void {
    if (inp.pressed.interact) this.pendingUse = true;
    if (inp.pressed.map) this.pendingMap = true;
  }

  step(input: SimInput): void {
    if (this.pendingMap) { this.mapOpen = !this.mapOpen; this.minimap.setOpen(this.mapOpen); this.pendingMap = false; }
    this.runner.step();
    const inputs = this.sim.fighters.map((_: any, i: number) => (i === this.me ? input : new SimInput()));
    this.sim.step(inputs);
    this.tally.observe(this.sim, this.me, this.sim.events);
    this.readEvents();
    if (this.cooldown > 0) this.cooldown--;
    if (this.pendingUse && this.cooldown === 0 && this.fallTicks === 0) this.use();
    this.pendingUse = false;
    if (this.fallTicks > 0 && --this.fallTicks === 0) this.standUp();
    if (this.messageTicks > 0) this.messageTicks--;
    this.fade = Math.max(0, this.fade - 0.035);
    // A camp's musician practising the land's tune: heard from afar, gone the moment they see you (SoundPlayer.tune).
    { const p = this.sim.fighters[this.me].pos; tune(campTune(landOf(String(this.region.music))), this.paint.life.musicHeard(p.x / U, p.y / U, heard)); }
    if (this.sim.tick % 6 === 0) this.minimap.update(this.sim.fighters[this.me].pos.x / U, this.sim.fighters[this.me].pos.y / U);
  }

  snapshot(): Snapshot {
    const me = this.sim.fighters[this.me].pos, tick = this.sim.tick, mx = me.x / U, my = me.y / U;
    this.paint.setTick(tick);
    if (tick !== this.lifeTick) { this.lifeTick = tick; this.paint.life.update(mx, my, tick); }
    this.hooks.props = this.paint.props(this.runner, mx, my, tick);
    let s = visibleSnapshot(this.builder.build(this.sim), this.sim, this.me, undefined, !!this.map.arena);
    s = { ...s, floorOps: this.paint.floorOps(this.runner, mx, my, tick), airOps: this.paint.airOps(this.runner, mx, my, tick) };
    if (this.map.arena && this.region.god) s = { ...s, ...this.godCamera() };
    // Helpers whose body the scene draws itself (her hands, the drums, the eggs): their figure stays hidden, the ring and the bar stay.
    s = { ...s, fighters: s.fighters.map((f) => { const id = this.sim.fighters[f.id]?.stats?.unit?.id; return id && SCENE_DRAWN.includes(String(id)) ? { ...f, parts: [] } : f; }) };
    const qm = this.quartermasterView();
    s = { ...s, fighters: [...s.fighters, ...(qm ? [qm] : []), ...this.civilians()] };
    this.lastSnap = s;
    return s;
  }

  /** A god's arena is seen from further back, looking from the player toward the god's chest (world.gd god_zoom, camera_focus). */
  private godCamera(): { zoom: number; cameraFocus?: { x: number; y: number } } {
    const GOD_ZOOM = 0.85, FIT = 340, LOOK = 0.6, LOOK_MAX = 280, CHEST = 0.5, FIGHTER_PX = 100;
    const unit = String(this.region.god.unit);
    const god = this.sim.fighters.find((f: any) => f.health() > 0 && f.stats.unit && String(f.stats.unit.resource_path).split("/").pop()!.replace(".tres", "") === unit);
    if (!god) return { zoom: GOD_ZOOM };
    const size = god.stats.size_percent();
    const zoom = GOD_ZOOM * Math.min(1, FIT / size);
    const me = this.sim.fighters[this.me].pos;
    const chest = (FIGHTER_PX * CHEST * size) / 100;
    let dx = (god.pos.x - me.x) / U, dy = (god.pos.y - me.y) / U - chest / 0.8;
    const far = GOD_ZOOM / zoom;
    dx *= LOOK * far; dy *= LOOK * far;
    const len = Math.hypot(dx, dy), lim = LOOK_MAX * far;
    if (len > lim) { dx = (dx / len) * lim; dy = (dy / len) * lim; }
    return { zoom, cameraFocus: { x: me.x + dx * U, y: me.y + dy * U } };
  }

  private lifeTick = -1;
  /** The camp folk of a land that has them at their jobs (WorldLife: a tent to run to when the player comes near) and the Kingdom's folk of the outpost, turned toward the player. */
  private civilians(): FighterView[] {
    if (this.map.arena) return [];
    const out: FighterView[] = this.region.civilians ? this.paint.life.figures(String(this.map.region.civilian_figure || "goblin"), this.sim.tick) : [];
    const me = this.sim.fighters[this.me].pos;
    this.paint.life.things.forEach((t, i) => {
      const c = t.kind === "folk" ? this.opts.cast?.[t.who!] : null;
      if (!c || Math.hypot(t.pos[0] - me.x / U, t.pos[1] - me.y / U) > 1500) return;
      out.push({ id: 4000 + i, x: t.pos[0] * 100, y: t.pos[1] * 100, z: 0, facing: facingTo(t.pos[0], t.pos[1], me.x / U, me.y / U), faction: "npc", parts: npcParts(c), size: (c.size ?? 100) / 100, radius: 14, moving: false, speed: 0, hp: 1, maxHp: 1, flags: {} });
    });
    return out;
  }

  /** The Quartermaster as a still figure at his post, turned toward the player. */
  private quartermasterView(): FighterView | null {
    const c = this.opts.cast?.quartermaster;
    if (!c || this.map.arena) return null;
    const q = this.map.quartermaster, me = this.sim.fighters[this.me].pos;
    return {
      id: 1000, x: q.x * 100, y: q.y * 100, z: 0, facing: facingTo(q.x, q.y, me.x / 100, me.y / 100), faction: "npc", name: "Quartermaster",
      parts: npcParts(c), size: (c.size ?? 100) / 100, radius: 14, moving: false, speed: 0, hp: 1, maxHp: 1, flags: {},
    };
  }

  playerShield(): boolean { return !!this.sim.fighters[this.me].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.sim.fighters[this.me].pos; return [p.x / U, p.y / U]; }
  leave(): void { this.bank(); this.mapButton?.remove(); this.mapButton = null; this.opts.onLeave?.(); }

  // --- the glue of world.gd ---

  /** A report (what a chest paid, what was banked, what was lost) is not a hint: it stays with Hints off. */
  private messageIsReport = false;
  say(text: string, report = false): void { this.message = text; this.messageIsReport = report; this.messageTicks = MESSAGE_TICKS; this.log.push(text); }

  private bossName(id: string): string {
    const data = G.res(`res://data/units/${this.region.unit_prefix}${id}.tres`);
    return (data && data.display_name) || id[0].toUpperCase() + id.slice(1);
  }

  private readEvents(): void {
    for (const e of this.runner.events) {
      this.sounds?.read(e);
      const t = String(e.get("type"));
      const camp = e.get("camp");
      if (t === "camp_woke") this.say(`${this.campName(camp)} wakes`);
      else if (t === "camp_cleared") { if (!this.map.camps[camp].$has("boss")) this.say("Camp cleared. Its chest is ready."); }
      else if (t === "boss_beaten") { this.bossBeaten(String(e.get("boss"))); this.say(`${this.bossName(String(e.get("boss")))} is down. Its flame burns in the clearing.`); }
      else if (t === "patrol_spotted") this.say("A patrol spots you!");
      else if (t === "patrol_cleared") this.say("The patrol is broken.");
      else if (t === "ambush") this.say(`${e.$has("fighter") && e.get("fighter") ? WorldRun.fighter_name(e.get("fighter")) : "An ambusher"} ambushes you!`);
      else if (t === "ambush_cleared") this.say("The ambusher is down.");
      else if (t === "burrow_start") this.say("The ground trembles. Keep moving!");
      else if (t === "charge_aim") this.say("The throne is winding up! Step aside, toward a post.");
      else if (t === "jam") this.say(Number(e.get("wheels")) > 0 ? "Jammed! A wheel breaks." : "The last wheel breaks! The throne is stuck.");
      else if (t === "fire_out") this.say(Number(e.get("left")) > 0 ? `A ritual fire goes out. ${e.get("left")} burn.` : "Every fire is out!");
      else if (t === "fire_relit") this.say("Mazka relights a fire!");
      else if (t === "checkpoint") this.say(`The whole party fell. Phase ${e.get("phase")} starts again. Retries left: ${e.get("retries")}.`);
      else if (t === "cart_eaten") this.say(`She ate a cart (${e.get("delivered")} of 5).`);
      else if (t === "coin") this.say("Shiny! Your hits hurt more, but her slams hunt you.");
      else if (t === "god_beaten") this.say(String(this.region.god.down_line) + (this.region.god.title ? ` You are now ${this.region.god.title}.` : ""));
      else if (t === "phase_start") this.say(String(this.region.god.phase_lines?.[e.get("phase") - 1] ?? "A new phase."));
      else if (t === "phase_rest") this.say(`Phase ${e.get("phase")}. Catch your breath: everyone is healed.`);
      else if (t === "fell") { if (this.map.arena) this.say("You fell. The god stands. Press interact to try again"); else { this.fallTicks = FALL_TICKS; this.say("You fell..."); } }
      else if (t === "flame_ride") { this.fade = 1; this.say("The flame carries you."); }
      else if (e.has && e.$has("say")) this.say(String(e.get("say")));
    }
  }

  /** A field boss or a god fell: remembered on the character at once (a fall later does not undo it), its Renown earned (world.gd _boss_beaten). */
  private bossBeaten(id: string): void {
    const save = this.opts.save;
    if (!save) return;
    const sheet = save.sheet, ranks = myRanks(save.chest), arena = !!this.map.arena;
    // A god is kept by its own id: the camp names Zul-Vahar "zulvahar" (his unit's name), his title and the quests "Break a god" look for "zul_vahar".
    sheet.note_quest(WorldRun.boss_flag(arena ? String(this.region.god.id) : id));
    sheet.earn_renown(FeastEffects.more_renown(ranks, PassiveEffects.more(ranks, "wanderer_renown", arena ? CharacterSheet.KINGDOM.god_renown : CharacterSheet.KINGDOM.field_boss_renown)));
    if (!arena) sheet.note_quest("world_bosses", Number(this.runner.braziers_lit()));
    store(save);
  }

  private campName(k: number): string {
    const c = this.map.camps[k];
    const purpose = String(c.get("purpose"));
    const names = this.region.purpose_names;
    return names?.$has?.(purpose) ? String(names.get(purpose)) : purpose[0].toUpperCase() + purpose.slice(1).replace(/_/g, " ");
  }

  private near(at: any, px = 0): boolean { return this.runner.near(this.me, at, px); }

  prompt(): string {
    const r = this.runner, m = this.map;
    if (m.arena && r.failed) return "Press interact to try the god again";
    if (this.fallTicks > 0 || this.sim.fighters[this.me].status === FighterState.Status.KO) return "";
    if (r.chest_at(this.me) >= 0) return "Press interact to open the chest";
    if (this.near(m.gate)) return "Press interact to return to the castle";
    if (!m.arena && this.near(m.quartermaster, 100)) return r.needs_restock(this.me) ? `Press interact to restock (${r.restock_cost()} gold)` : "The Quartermaster";
    if (!m.arena && this.flameHere() >= 0) return "Press interact to ride the flame";
    if (this.near(m.hoard_gate, 170)) return r.hoard_gate_open() ? `Press interact to enter the ${this.region.gate_name}` : `Press interact to look at the ${this.region.gate_name}`;
    if (m.braziers.some((b: any) => this.near(b, 90))) return "Press interact to look at the brazier";
    if (this.near(m.mast, 140)) return "Press interact to climb the Beacon Mast";
    return "";
  }

  private flameHere(): number {
    const spot = this.runner.flame_spot(this.me);
    return spot >= 0 && this.runner.flame_ready(spot % 100) ? spot : -1;
  }

  private use(): void {
    this.cooldown = USE_COOLDOWN;
    const r = this.runner, m = this.map;
    // The whole party is down in a god's arena: nothing wakes them at an outpost, so Interact tries the fight again.
    if (m.arena && r.failed) { this.restart(); return; }
    const chest = r.chest_at(this.me);
    if (chest >= 0) {
      if (r.open_chest(chest)) this.say(this.openedChest(chest), true);
    } else if (this.near(m.gate)) { const paid = this.bank(); this.say(paid ? `Back to the courtyard. Paid: ${paid}` : "Back to the courtyard.", true); this.leave(); if (!this.opts.onLeave) { this.regionId = this.baseRegion(); this.restart(); } }
    else if (!m.arena && this.near(m.quartermaster, 100)) {
      if (r.needs_restock(this.me)) { const cost = r.restock_cost(); r.restock(this.me); this.say(`Quartermaster: "Patched up. ${cost} gold from the party's coins."`, true); } else this.say("Quartermaster: \"You look fine to me.\"");
    } else if (!m.arena && r.flame_spot(this.me) >= 0 && this.flameHere() >= 0) {
      if (r.ride_flame(this.me)) { this.fade = 1; this.say("The flame carries you."); }
    } else if (this.near(m.hoard_gate, 170)) {
      if (r.hoard_gate_open()) this.enterGod();
      else this.say(`The ${this.region.gate_name} is barred. Light all four braziers in the clearing to open it.`);
    } else if (m.braziers.some((b: any) => this.near(b, 90))) {
      const i = m.braziers.findIndex((b: any) => this.near(b, 90));
      const boss = String(this.region.boss_camps[i]);
      this.say(r.beaten.includes(boss) ? `${this.bossName(boss)}'s brazier burns.` : `A cold brazier. It will burn when ${this.bossName(boss)} falls.`);
    } else if (this.near(m.mast, 140)) { this.minimap.revealAll(); r.mast_lit = true; this.say("From the top of the Mast you can see every camp on the moor."); }
  }

  /** The chest's loot into the save, rolled as world.gd does (a god's, a field boss's with its unique, a camp's). */
  private openedChest(k: number): string {
    const save = this.opts.save;
    if (!save) return "Chest opened.";
    const camp = this.map.camps[k], sheet = save.sheet, stats = sheet.fighter_stats();
    const level = this.map.monster_level, seed = this.opts.seed ?? (this.region.layout_seed || 1);
    let loot;
    if (camp.$has("god")) loot = WorldLoot.god_chest(this.region, lootConfig(), gearPool(), level, sheet.archetype, seed, stats, 0, worldPerks(save.chest));
    else {
      let boss = "";
      if (camp.$has("boss")) for (const sp of camp.get("spawns")) if (String(sp.get("rank")) === "boss") boss = String(sp.get("unit"));
      loot = WorldLoot.camp_chest(this.region, lootConfig(), gearPool(), level, sheet.archetype, seed, k, !!camp.get("fighter"), stats, camp.$has("boss"), boss, 0, this.runner.is_hard(k), worldPerks(save.chest));
    }
    // The deed for the castle's trophies (docs/design/shared-castle.md): a god, a field boss.
    const shown = (path: string, fallback: string): string => { try { return String(G.res(path)?.display_name || fallback); } catch { return fallback; } };
    if (camp.$has("god")) reportDeed(save, "god", shown(`res://data/units/${String(this.region.god.unit)}.tres`, String(this.region.name)));
    else if (camp.$has("boss")) { const id = String(camp.get("boss")); reportDeed(save, "boss", shown(`res://data/units/${this.region.unit_prefix}${id}.tres`, id.replace(/_/g, " "))); }
    const paid = payLoot(save, loot);
    save.sheet.bump_quest("world_chests");
    store(save);
    return `Chest opened: ${line(paid) || "empty"}`;
  }

  /** The outing's XP and the coins picked up go to the character and the chest (what is new since the last time). */
  bank(): string {
    const save = this.opts.save;
    if (!save) return "";
    const p = nothing();
    const earned = Math.max(0, Number(this.runner.xp) - this.bankedXp);
    p.xp = xpGiven(save, earned);
    this.bankedXp += earned;
    p.levels = payXp(save, earned);
    p.gold = Math.max(0, Number(this.sim.gold ?? 0));
    payGold(save, p.gold);
    this.sim.gold = 0;
    const skills = payTally(this.tally, save.sheet).lines;
    store(save);
    return [line(p), ...skills].filter(Boolean).join(", ");
  }

  private baseRegion(): string { return this.regionId.endsWith("_arena") || this.regionId === "sky_roost" ? this.baseOf(this.regionId) : this.regionId; }
  private baseOf(arena: string): string {
    const zones = ["scrapmoor", "barrowfields", "ember_marches", "warcamp", "cinderspine", "deepmoss"];
    return zones.find((z) => G.res(`res://data/world/regions/${z}.tres`).arena?.id === G.res(`res://data/world/regions/${arena}.tres`).id) ?? "scrapmoor";
  }

  private enterGod(): void {
    const arena = this.region.arena;
    if (!arena) { this.say(`The ${this.region.gate_name} is sealed. What waits beyond is not yet awake.`); return; }
    this.regionId = String(arena.resource_path.split("/").pop()!.replace(".tres", ""));
    this.bank();
    this.restart();
    this.fade = 1;
  }

  private standUp(): void {
    const lost = this.runner.lose_unopened_chests();
    this.runner.respawn_party();
    this.say("You wake at the outpost." + (lost > 0 ? ` The chest${lost > 1 ? "s" : ""} you left behind ${lost > 1 ? "are" : "is"} gone.` : ""), lost > 0);
  }
}
