// A dungeon floor as a sim scene: DungeonRun makes the map, DungeonRunner wakes the packs, the combat sim fights them, the chest
// at the end pays. Mirrors scripts/game/dungeon.gd's build (walls from the map, runner.step then sim.step each tick).
import * as G from "../gd/runtime";
import { CombatSim } from "../sim/combat_sim";
import { DungeonRunner } from "../sim/dungeon_runner";
import { SimInput } from "../sim/sim_input";
import { DungeonRun } from "../game/dungeon_run";
import { SnapshotBuilder } from "../view/snapshot";
import type { AreaView, PropView, Snapshot } from "../client/contract";
import { dungeonArea, dungeonProps } from "../client/dungeon_view";
import { lookOf } from "../client/look";
import { monsterLook } from "./monster_look";

export type Outcome = "" | "cleared" | "fell";

export class DungeonScene {
  readonly run: any;
  readonly map: any;
  readonly sim: CombatSim;
  readonly runner: any;
  readonly themeId: string;
  private builder: SnapshotBuilder;
  private area: AreaView;
  private props: PropView[] = [];
  outcome: Outcome = "";
  /** Ticks since the outcome, so the end card waits a moment. */
  outcomeTicks = 0;
  hint = "";

  /** `run` is a DungeonRun; `preset` the character's FighterStats. */
  constructor(run: any, preset: any) {
    this.run = run;
    this.map = run.make_map();
    this.themeId = String(run.theme.id);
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
    this.builder = new SnapshotBuilder({ player: 0, look: (sim: any, i: number) => (i === 0 ? { ...lookOf(sim, i), light: { radius: 230, color: 0xffd9a0, intensity: 0.8 } } : monsterLook(sim, i)), area: () => this.area, props: undefined, hint: () => this.hint });
    this.refreshProps();
  }

  private spikesUp = (f: any) => DungeonRunner.spikes_up(f, this.sim.tick);

  private refreshProps(): void {
    this.props = dungeonProps(this.map, !!this.runner.chest_opened[0], this.spikesUp);
  }

  step(input: SimInput): void {
    if (this.outcome) this.outcomeTicks++;
    if (!this.outcome || this.outcome === "cleared") {
      this.runner.step();
      this.sim.step([this.outcome ? new SimInput() : input]);
    }
    if (!this.outcome) {
      if (this.runner.finished) this.outcome = "cleared";
      else if (this.runner.failed) this.outcome = "fell";
    }
    if (this.sim.tick % 6 === 0) this.refreshProps();
    this.hint = this.hintText();
  }

  private hintText(): string {
    const r = this.runner;
    if (this.outcome === "fell") return "You fell. Press interact to leave";
    if (r.finished) return r.at_chest(0) ? "Press interact at the chest to leave with your loot" : "The floor is clear. Walk to the chest";
    if (r.has_clock()) return `Sand left: ${Math.max(0, Math.ceil(r.clock_left() / 60))} s`;
    return "";
  }

  /** The chest is within reach and the floor is clear. */
  atChest(): boolean { return !!this.runner.finished && this.runner.at_chest(0); }

  snapshot(): Snapshot {
    const s = this.builder.build(this.sim);
    return { ...s, props: this.props };
  }
}
