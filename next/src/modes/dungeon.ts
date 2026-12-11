// A dungeon floor as a sim scene: DungeonRun makes the map, DungeonRunner wakes the packs, the combat sim fights them, the chest
// at the end pays. Mirrors scripts/game/dungeon.gd's build (walls from the map, runner.step then sim.step each tick).
import * as G from "../gd/runtime";
import { CombatSim } from "../sim/combat_sim";
import { DungeonRunner } from "../sim/dungeon_runner";
import { SimInput } from "../sim/sim_input";
import { DungeonRun } from "../game/dungeon_run";
import { SnapshotBuilder } from "../view/snapshot";
import type { AreaView, PropView, Snapshot } from "../client/contract";
import { dungeonArea, dungeonDyn, dungeonProps } from "../client/dungeon_view";
import { lookOf } from "../client/look";
import { monsterLook } from "./monster_look";
import { DungeonSounds } from "./mode_sounds";
import { RunCoach } from "./run_coach";
import { newTally } from "./skill_xp";
import { TipTracker } from "./tip_tracker";
import { hintsOn } from "./hints";
import { DeepRules } from "../game/deep_rules";
import { RaceFighters } from "../sim/race_fighters";

export type Outcome = "" | "cleared" | "fell";

export class DungeonScene {
  readonly run: any;
  readonly map: any;
  readonly sim: CombatSim;
  readonly runner: any;
  readonly themeId: string;
  /** The boss's track, the fall sting and the floor's other sounds. */
  readonly sounds: DungeonSounds;
  private builder: SnapshotBuilder;
  private area: AreaView;
  private props: PropView[] = [];
  outcome: Outcome = "";
  /** Ticks since the outcome, so the end card waits a moment. */
  outcomeTicks = 0;
  hint = "";
  /** A line that stays a few seconds (the Deep's start, the sand running out); it shows with Hints off, it is not a hint. */
  private line = "";
  private lineTicks = 0;
  private sandSaid = false;
  /** The hint line shows the sand clock (a status the Hints setting keeps). */
  private hintStatus = false;
  /** A new player's first floor: a line that says what to press, by how many monsters have fallen ("" for none). */
  coach: ((kills: number) => string) | null = null;
  /** The one line tips and the first runs' legend, and the run's lesson for the summary (docs/design/guidance.md); view side, they only read the sim. */
  readonly tips = new TipTracker(hintsOn);
  readonly lesson = new RunCoach();
  /** What the fighter did this run, for Skill experience and Skill quests (SuperTally); the mode writes it into the sheet (skill_xp.ts payTally). */
  readonly tally = newTally();

  /** `run` is a DungeonRun; `preset` the character's FighterStats. */
  constructor(run: any, preset: any) {
    this.run = run;
    this.map = run.make_map();
    this.themeId = String(run.theme.id);
    this.sounds = new DungeonSounds(this.themeId, !!run.is_deep());
    const config = G.res("res://data/sim_config.tres").$duplicate();
    config.walls = this.map.wall_rects();
    config.arena_half_width = this.map.half_size_px().x;
    config.arena_half_height = this.map.half_size_px().y;
    this.sim = new CombatSim(config, run.seed_value);
    this.sim.cache_stats = true;
    preset.refill_on_ko = false; // a fallen character stays down: the run is over
    const index = this.sim.add_fighter(preset, this.map.tile_to_px(this.map.start_tiles[0]), 2);
    this.runner = new DungeonRunner(this.map, run.theme, this.sim, [index]);
    const scene = dungeonArea(this.map, this.themeId);
    this.area = scene.area;
    this.builder = new SnapshotBuilder({ player: 0, look: (sim: any, i: number) => (i === 0 ? { ...lookOf(sim, i), light: { radius: 360, color: 0xfff0d6, intensity: 0.8 } } : monsterLook(sim, i)), area: () => this.area, props: undefined, hint: () => this.hint, hintIsStatus: () => this.hintStatus, gold: () => Number(this.sim.gold ?? 0) });
    this.refreshProps();
    this.tips.enabled = true; this.tips.startRun(); this.lesson.enabled = true;
    if (run.is_deep()) {
      // The Deep's first words (dungeon.gd): the Depth, its sand and the curses it carries.
      const curse = [...this.runner.curses].map((id: any) => ` Cursed: ${DeepRules.CONFIG.curse_name(id)}, ${String(DeepRules.CONFIG.curse_line(id)).toLowerCase()}.`).join("");
      this.say(`The Deep, Depth ${run.depth}: ${run.theme.name}. ${DeepRules.clock_text(this.runner.clock_limit)} on the sand.${curse}`);
    } else this.say(`${run.theme.name}, floor ${Math.max(run.floor_number(), 1)}. Reach the exit gate.`, false);
  }

  private lineStatus = true;
  private say(text: string, status = true, ticks = 150): void { this.line = text; this.lineTicks = ticks; this.lineStatus = status; }

  private spikesUp = (f: any, tick: number) => DungeonRunner.spikes_up(f, tick);

  private refreshProps(): void {
    this.props = dungeonProps(this.map, !!this.runner.chest_opened[0]);
  }

  /** The minimap: tiles the player has been near (SEE_RADIUS), as DungeonMinimap in scripts/game/dungeon_minimap.gd. */
  private seen!: Uint8Array;
  playerTile(): { x: number; y: number } {
    const p = this.sim.fighters[0].pos, half = this.map.half_size_px(), ts = this.map.tile_size;
    return { x: Math.floor((p.x / 100 + half.x) / ts), y: Math.floor((p.y / 100 + half.y) / ts) };
  }
  private explore(): void {
    const t = this.playerTile(), R = 6, w = this.map.size.x, h = this.map.size.y;
    this.seen ??= new Uint8Array(w * h);
    for (let y = t.y - R; y <= t.y + R; y++) for (let x = t.x - R; x <= t.x + R; x++)
      if (x >= 0 && y >= 0 && x < w && y < h && (x - t.x) ** 2 + (y - t.y) ** 2 <= R * R) this.seen[y * w + x] = 1;
  }
  minimap(): { w: number; h: number; floor: Uint8Array; player: { x: number; y: number }; chests: { x: number; y: number }[]; title?: string; sub?: string } {
    this.seen ??= new Uint8Array(this.map.size.x * this.map.size.y);
    const w = this.map.size.x, h = this.map.size.y, floor = new Uint8Array(w * h), chests: { x: number; y: number }[] = [];
    // A cleared floor shows its whole map and the chest, so the way out is never a guess.
    const all = !!this.runner.finished;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if ((all || this.seen[y * w + x]) && this.map.is_floor(new G.V2i(x, y))) floor[y * w + x] = 1;
    for (const f of this.map.features) if (f.get("kind") === "chest") {
      const t = f.has("tile") ? f.get("tile") : f.get("rect").position;
      if (all || this.seen[t.y * w + t.x]) chests.push({ x: t.x, y: t.y });
    }
    // The place's name over the map (dungeon_hud.gd): "Crypt  Floor 2" and the monsters' level; the Deep names its Depth.
    const run = this.run, deep = !!run.is_deep();
    const title = deep ? `The Deep  Depth ${run.depth}` : `${run.theme.name}  Floor ${run.floor_number()}`;
    return { w, h, floor, player: this.playerTile(), chests, title, sub: `Monsters level ${run.monster_level}` };
  }

  step(input: SimInput): void {
    this.explore();
    if (this.outcome) this.outcomeTicks++;
    if (!this.outcome || this.outcome === "cleared") {
      this.runner.step();
      this.sim.step([input]); // a cleared floor is still walked: the chest is somewhere in the last room
      this.tally.observe(this.sim, 0, this.sim.events); // only a tick the sim ran: its events are of this tick
    }
    if (!this.outcome) {
      if (this.runner.finished) { this.outcome = "cleared"; this.tally.floor_cleared(); }
      else if (this.runner.failed) this.outcome = "fell";
    } else if (this.outcome === "cleared" && this.runner.failed && !this.runner.chest_opened[0]) {
      // The floor is clear but the fighter fell on the way to the chest (spikes, a roamer): the chest cannot be opened by the fallen, so it is a fall.
      this.outcome = "fell"; this.outcomeTicks = 0;
    }
    if (!this.outcome) { this.tips.observe(this.sim, 0); this.lesson.observe(this.sim, 0); }
    this.sounds.read(this.runner, this.outcome === "cleared");
    for (const e of this.runner.events) {
      const type = String(e.get("type"));
      if (type === "ambush") this.say("An ambush!");
      else if (type === "fighter_wakes") this.say(String(RaceFighters.name_card(e.get("fighter"))));
      else if (type === "roamer_spotted") this.say("The roaming Race Fighter has seen you!");
    }
    if (this.lineTicks > 0) this.lineTicks--;
    if (this.run.is_deep() && !this.sandSaid && !this.outcome && this.runner.clock_out()) { this.sandSaid = true; this.say("The sand has run out. Clear the floor late: the chest still pays."); }
    if (this.sim.tick % 6 === 0) this.refreshProps();
    this.hint = this.hintText();
  }

  private hintText(): string {
    const r = this.runner;
    this.hintStatus = false;
    if (this.outcome === "fell") return "You fell. Press interact to try again";
    if (r.finished) {
      const late = r.has_clock() ? (r.cleared_in_time() ? "Cleared in time. " : "Cleared late. ") : "";
      if (late) this.hintStatus = true;
      return late + (r.at_chest(0) ? "Press interact at the chest to leave with your loot" : "The floor is clear. The chest is marked on the map");
    }
    const coach = this.coach?.(Number(r.kills)) ?? "";
    if (coach) return coach;
    if (this.lineTicks > 0) { this.hintStatus = this.lineStatus; return this.line; }
    if (r.has_clock()) { this.hintStatus = true; const left = Math.max(0, Math.ceil(r.clock_left() / 60)); return `Sand left: ${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}`; }
    return "";
  }

  /** The chest is within reach and the floor is clear. */
  atChest(): boolean { return !!this.runner.finished && this.runner.at_chest(0); }

  snapshot(): Snapshot {
    const s = this.builder.build(this.sim);
    return { ...s, props: this.props, dungeon: dungeonDyn(this.map, this.runner, this.sim.tick, this.spikesUp) };
  }
}
