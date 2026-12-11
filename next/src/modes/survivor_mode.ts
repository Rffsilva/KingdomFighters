// Survivor as a client Mode: the endless horde on an open field, auto combat (combo, unique and Specials fire by themselves), soul shards to walk over,
// run-level cards, acts with their own floor and boss. SurvivorRun runs the field and SurvivorCards builds the fighter; rewards are the account's.
import { ResultOverlay } from "./result_overlay";
import type { Save } from "../client/local_save";
import { ChestRoller } from "../sim/chest_roller";
import { XpRules } from "../sim/xp_rules";
import { survivorChestTicks, survivorPerks } from "./feast";
import { gearPool, line, lootConfig, nothing, payGold, payLoot, payXp, store, coinsOf, xpFraction, xpGiven } from "./rewards";
import * as G from "../gd/runtime";
import type { Mode } from "../client/shell";
import type { Snapshot } from "../client/contract";
import { SnapshotBuilder, type ViewHooks } from "../view/snapshot";
import { CombatSim } from "../sim/combat_sim";
import { SimInput } from "../sim/sim_input";
import { AutoFlags } from "../sim/auto_flags";
import { SurvivorRun } from "../sim/survivor_run";
import { SurvivorCards } from "../game/survivor_cards";
import { monsterLook } from "./monster_look";
import { backLabel, visibleSnapshot } from "./mode_kit";
import { themeField, themeLook, themeTextures } from "./theme_floor";
import { CardOverlay } from "./card_overlay";
import { sfx, fall } from "../client/sfx";
import { bossTrack, landOf, sting } from "../client/sound_score";
import { spaceOpen } from "../client/sound_space";
import { bedFor, themeTrack } from "./mode_sounds";
import { RunCoach } from "./run_coach";
import { TipTracker } from "./tip_tracker";
import { FightNotes } from "./fight_notes";
import { hintsOn } from "./hints";
import { QuestNote } from "./quest_note";
import { newTally, payTally } from "./skill_xp";
import { SuperTally } from "../game/super_tally";

const U = CombatSim.UNITS_PER_PX;
/** The time a run must last for its chest, in words: "5 minutes", "4 minutes 20 seconds" (Early chest takes seconds off). */
export function surviveFor(ticks: number): string {
  const secs = Math.max(60, Math.ceil(ticks / 60)), min = Math.floor(secs / 60), rest = secs % 60;
  return `${min} minute${min === 1 ? "" : "s"}${rest ? ` ${rest} second${rest === 1 ? "" : "s"}` : ""}`;
}
const BANNER_TICKS = 180;

export interface SurvivorOptions { save?: Save; preset?: string; archetype?: string; level?: number; seed?: number; onLeave?: () => void }

export class SurvivorMode implements Mode {
  title = "Survivor";
  music = "arena";
  /** The act's ambience bed, and the open ground's space (survivors.gd). */
  bed = "";
  get ambience(): string { return this.bed; }
  readonly space = spaceOpen();
  sim: any;
  run: any;
  cards: any;
  cfg: any = G.res("res://data/survivors/survivor_config.tres");
  private overlay = new CardOverlay();
  private hand: any[] = [];
  private builder: SnapshotBuilder;
  private hooks: ViewHooks;
  private banner = "";
  private bannerTicks = 0;
  private endTicks = 0;
  private actSeen = -1;
  private pendingUse = false;
  private settled = false;
  private result = new ResultOverlay();
  private seed = 1;
  readonly log: string[] = [];
  /** The one line tips, the first runs' legend and the run's lesson (docs/design/guidance.md); the page gives `legendName` the buttons of the device in use. */
  readonly tips = new TipTracker(hintsOn);
  lesson = new RunCoach();
  private notes = new FightNotes();
  /** What the fighter did, for Skill experience and Skill quests (a quarter of the counters in a horde run: SuperTally.SURVIVOR_SHARE). */
  tally = newTally(SuperTally.SURVIVOR_SHARE, "survivor_minutes");
  private skillNotes: string[] = [];
  private questNote = new QuestNote();
  legendName: (action: string) => string = (a) => a;
  touch = (): boolean => false;

  constructor(private opts: SurvivorOptions = {}) {
    this.hooks = {
      player: 0, look: monsterLook,
      area: () => this.area(),
      hint: () => this.hint(),
      hintIsStatus: () => !this.run.won && !this.run.fell && this.bannerTicks <= 0,
      autoMask: () => Number(AutoFlags.SURVIVOR),
      gold: () => Number(this.sim?.gold ?? 0),
      xp01: () => xpFraction(this.opts.save, this.settled ? 0 : Number(this.run?.xp ?? 0)),
    };
    this.builder = new SnapshotBuilder(this.hooks);
  }

  private archetype(): string { return this.opts.archetype ?? (this.opts.preset ?? "barbarian").split("_")[0]; }

  restart(): void {
    // A restart from the pause menu mid-run pays what the run earned, as leaving does.
    if (this.run && !this.settled) this.settle();
    const seed = this.seed = this.opts.seed ?? (Date.now() & 0x3fffffff);
    const config = G.res("res://data/sim_config.tres").$duplicate();
    config.arena_half_width = this.cfg.field_half_px;
    config.arena_half_height = this.cfg.field_half_px;
    this.sim = new CombatSim(config, seed);
    this.sim.cache_stats = true;
    this.cards = new SurvivorCards(this.opts.save ? this.opts.save.sheet : SurvivorCards.sample_character(this.archetype(), this.opts.level ?? 12), this.cfg, seed);
    this.sim.add_fighter(this.cards.stats(), new G.V2i(0, 0), 2);
    this.run = new SurvivorRun(this.cfg, this.sim, seed);
    this.overlay.hide();
    this.result.hide();
    this.endTicks = 0;
    this.settled = false;
    this.actSeen = -1;
    this.setAct(this.run.act);
    this.builder = new SnapshotBuilder(this.hooks);
    this.tips.enabled = true; this.tips.text = ""; this.tips.ticks = 0; this.tips.startRun();
    this.lesson = new RunCoach(); this.lesson.enabled = true;
    this.tally = newTally(SuperTally.SURVIVOR_SHARE, "survivor_minutes"); this.skillNotes = [];
  }

  onInput(inp: any): void { if (inp.pressed.interact) this.pendingUse = true; this.overlay.pollPad(); }

  private setAct(act: number): void {
    this.actSeen = act;
    const theme = this.run.themes[act];
    this.music = themeTrack(String(theme.id)) === "battle" ? "arena" : String(theme.id);
    this.bed = bedFor(String(theme.id));
    this.say(`Act ${act + 1}: ${theme.name || String(theme.id).replace(/_/g, " ")}`);
  }

  step(input: SimInput): void {
    const over = this.run.won || this.run.fell;
    if (over) {
      this.endTicks++;
      if (this.pendingUse && this.endTicks > 60 && !this.result.press() && !this.result.answered) { this.restart(); }
      this.pendingUse = false;
      return;
    }
    this.pendingUse = false;
    if (this.overlay.open) return;
    this.run.step();
    input.auto_flags = AutoFlags.SURVIVOR;
    this.sim.step(this.sim.fighters.map((_: any, i: number) => (i === 0 ? input : new SimInput())));
    if (this.sim.tick % 120 === 1) this.questNote.show(this.opts.save);
    this.tally.observe(this.sim, 0, this.sim.events);
    this.tips.observe(this.sim, 0); this.lesson.observe(this.sim, 0);
    this.notes.update(this.tips, this.legendName, this.touch(), !this.overlay.open);
    for (const e of this.run.events) {
      const t = String(e.get("type"));
      if (t === "act") sfx("jingle_fight");
      else if (t === "level_up") sfx("jingle_levelup");
      else if (t === "boss_down") {
        // The silence, the toll and the family's call on the act's own instrument; without one the shared round-win jingle.
        const st = sting(landOf(this.music));
        if (st) fall(st); else sfx("jingle_round_win");
      }
      if (t === "boss") {
        sfx("jingle_hard_wave");
        if (e.get("last")) { const u = this.sim.fighters[e.get("fighter")]?.stats?.unit; this.music = bossTrack(String(u?.resource_path ?? "").split("/").pop()!.replace(".tres", "")); }
      }
      if (t === "boss") this.say(`${e.get("name")} arrives${e.get("last") ? ": the last of them" : ""}`);
      else if (t === "fighter") this.say(`${e.get("name")} wants a duel`);
      else if (t === "fell") this.say("You fell. Press interact to try again");
      else if (t === "won") this.say("You survived the run! Press interact to play again");
    }
    if ((this.run.won || this.run.fell) && !this.settled) this.settle();
    if (this.run.act !== this.actSeen) this.setAct(this.run.act);
    if (this.bannerTicks > 0) this.bannerTicks--;
    if (this.run.levels_waiting > 0) this.showCards();
  }

  /** The run is over: its XP and coins to the character, and a chest (the run lasted long enough, or won) into the account (survivors.gd finish). */
  private settle(): void {
    this.settled = true;
    // The jingle is for a run that ended; leaving or restarting from the pause menu (or a closing tab) pays quietly.
    if (this.run.won || this.run.fell) sfx(this.run.won ? "jingle_victory" : "jingle_defeat");
    const save = this.opts.save;
    if (!save) { this.showResult([]); return; }
    const run = this.run, sheet = save.sheet, cc = lootConfig();
    // The Skills' experience and the Skill quests of the run (survivors.gd finish: the tally is saved into the character).
    this.skillNotes = payTally(this.tally, sheet).lines;
    const p = nothing();
    // The Survive quests read the longest run and a won one (docs/design/quests.md).
    sheet.note_quest("survivors_best_seconds", Math.floor(Number(run.tick) / 60));
    if (run.won) sheet.note_quest("survivors_won");
    let xp = Number(run.xp);
    if (run.tick >= this.chestTicks() || run.won) {
      const loot = ChestRoller.roll(cc, gearPool(), this.cfg.chest_depth(run.boss_kills.$size()), run.top_level, sheet.archetype, this.seed, 0, !!run.won, sheet.fighter_stats(), run.bosses_killed, "", 0, run.boss_kills, new G.GDDict(), true, 0, false, survivorPerks(save.chest), this.cfg.chest_bonus());
      const got = payLoot(save, loot);
      p.gold += got.gold; p.items = got.items;
      xp += Math.trunc((XpRules.chest_xp(G.res("res://data/xp_config.tres"), run.top_level, run.top_level, sheet.level, this.cfg.kill_xp_bonus_percent) * this.cfg.xp_percent) / 100);
    }
    p.xp = xpGiven(save, xp);
    p.levels = payXp(save, xp);
    const coins = coinsOf(save, Number(this.sim.gold ?? 0));
    p.gold += coins;
    payGold(save, coins);
    store(save);
    this.say("Paid: " + (line(p) || "nothing"));
    this.showResult([`Paid: ${line(p) || "nothing"}`, ...this.skillNotes]);
  }

  /** The ticks a run must last for its chest (the Tree's Early chest shortens it). */
  private chestTicks(): number { const save = this.opts.save; return save ? survivorChestTicks(save.chest, Number(this.cfg.chest_after_ticks)) : Number(this.cfg.chest_after_ticks); }

  private showResult(paid: string[]): void {
    const r = this.run, secs = Math.floor(r.tick / 60);
    // A run that ends before the chest's time brings no loot home: the card says so (survivors.gd's summary note).
    const short = !r.won && r.tick < this.chestTicks() ? [`Survive ${surviveFor(this.chestTicks())} to bring loot home.`] : [];
    const lesson = hintsOn() ? this.lesson.lesson() : "";
    this.notes.hide(); this.questNote.hide();
    this.result.show(r.won ? "You survived" : "You fell", !!r.won, [`Act ${r.act + 1} of ${r.themes.length}, ${Math.floor(secs / 60)}:${String(secs % 60).padStart(2, "0")}`, `Run level ${r.run_level}, ${r.kills} kills, ${r.shards} shards`, ...paid, ...short, ...(lesson ? [`Lesson: ${lesson}`] : [])], [
      { label: "Play again", run: () => this.restart() },
      ...(this.opts.onLeave ? [{ label: backLabel(), run: () => this.opts.onLeave!() }] : []),
    ]);
  }

  private showCards(): void {
    const f = this.sim.fighters[0];
    this.hand = this.cards.draw(this.run.pull_bonus_px, Math.trunc((f.health_milli * 100) / Math.max(f.max_health() * 1000, 1)));
    if (this.hand.length === 0) { this.run.card_picked(0); return; }
    this.overlay.show(this.hand, `Run level ${this.run.run_level - this.run.levels_waiting + 1}`, (i) => this.pick(i));
  }

  private pick(i: number): void {
    const card = this.hand[i];
    if (!card) return;
    const kind = String(card.get("kind"));
    if (kind === "magnet") this.run.pull_bonus_px = this.run.pull_bonus_px + this.cfg.magnet_step_px;
    else if (kind === "heal") { const f = this.sim.fighters[0]; this.sim.heal(f, f.max_health() * 10 * this.cfg.heal_percent); }
    else if (this.cards.apply(card)) this.run.set_player_stats(this.cards.stats());
    this.run.card_picked(0);
    if (this.run.levels_waiting > 0) this.showCards();
  }

  private say(t: string): void { this.banner = t; this.bannerTicks = BANNER_TICKS; this.log.push(t); }

  private hint(): string | undefined {
    const r = this.run;
    if (r.won) return "You survived! Press interact to play again";
    if (r.fell) return "You fell. Press interact to try again";
    if (this.bannerTicks > 0) return this.banner;
    const secs = Math.floor(r.tick / 60);
    return `Act ${r.act + 1}/${r.themes.length}  ${String(Math.floor(secs / 60)).padStart(2, "0")}:${String(secs % 60).padStart(2, "0")}  Run level ${r.run_level}  Shards ${r.shards}  Kills ${r.kills}`;
  }

  private area() {
    const theme = String(this.run.themes[this.run.act].id);
    const look = themeLook(theme);
    return {
      key: `survivor:${theme}`, halfWidth: this.cfg.field_half_px + 100, halfHeight: this.cfg.field_half_px + 100, theme: "plain" as const,
      ambient: look.ambient + 0.12, floorTiles: [], floorTint: 0xffffff, walls: [], groundTextures: themeTextures(theme),
      ground: themeField(theme, this.cfg.field_half_px),
    };
  }

  snapshot(): Snapshot {
    const shards = this.run.shard_pos.map((p: any, k: number) => {
      const big = this.run.shard_value[k] >= 8;
      // The shard bobs (survivors.gd _draw_shards): 2 px up and down.
      const bob = Math.sin((this.sim.tick + k * 13) * 0.12) * 2;
      return { id: 20000 + k, x: p.x * 100, y: p.y * 100 + (bob / 0.8) * 100, texture: "terrain/prop_soul_shard", scale: big ? 0.5 : 0.32, anchor: [0.5, 0.6] as [number, number], light: big ? { radius: 70, color: 0x8ab8ff, intensity: 0.5 } : undefined };
    });
    this.hooks.props = shards;
    const s = visibleSnapshot(this.builder.build(this.sim), this.sim, 0, 1800);
    return s;
  }

  playerShield(): boolean { return !!this.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.sim.fighters[0].pos; return [p.x / U, p.y / U]; }
  /** The page is going away: a run still on pays what it earned (no onLeave: the page is closing). */
  settleOnClose(): void { if (this.run && !this.settled) this.settle(); }
  /** Leaving mid-run pays what it earned so far, like survivors.gd finish("left"): XP, coins and the chest once the run lasted long enough. */
  leave(): void { if (!this.settled) this.settle(); this.opts.onLeave?.(); }
}
