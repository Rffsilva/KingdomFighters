// The Training Room as a client Mode: wraps TrainingRoom (logic) with the SnapshotBuilder hooks (look, area, legends) for the Shell.
import type { Mode } from "../client/shell";
import type { Snapshot } from "../client/contract";
import { lookOf } from "../client/look";
import { SnapshotBuilder } from "../view/snapshot";
import type { SimInput } from "../sim/sim_input";
import { trainingGround, trainingScenery } from "./training_floor";
import { TrainingRoom } from "./training_room";

export class TrainingMode implements Mode {
  title = "Training Room";
  pauseEntries?: Mode["pauseEntries"];

  music = "training";
  readonly room: TrainingRoom;
  private builder: SnapshotBuilder;
  /** Key legends per slot, set by the page from the input device in use. */
  keys: Record<string, string> = {};

  constructor(room = new TrainingRoom()) {
    this.room = room;
    this.builder = new SnapshotBuilder({
      player: 0,
      look: lookOf,
      keys: this.keys,
      area: () => {
        const c = this.room.sim.config;
        return { halfWidth: c.arena_half_width, halfHeight: c.arena_half_height, theme: "plain", ambient: 0.95,
          floorTiles: ["terrain/floor_slab_0", "terrain/floor_slab_1", "terrain/floor_slab_2"], floorTint: 0xa89888, walls: [],
          key: `training:${c.arena_half_width}x${c.arena_half_height}`, ground: trainingGround(c.arena_half_width, c.arena_half_height),
          groundTextures: ["terrain/floor_slab_0", "terrain/floor_slab_1", "terrain/floor_slab_2"], scenery: trainingScenery(c.arena_half_width, c.arena_half_height) };
      },
      hint: () => (this.room.options.frameByFrame ? (this.keys.step ? `Frame by frame: ${this.keys.step} steps` : "Frame by frame: needs a keyboard (switch it off in the options)") : undefined),
    });
  }

  resetKey = true;
  restart(): void { this.room.reset(); }
  step(input: SimInput): void { this.room.step(input); }
  snapshot(): Snapshot { return this.builder.build(this.room.sim); }
  playerShield(): boolean { return !!this.room.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.room.sim.fighters[0].pos; return [p.x / 100, p.y / 100]; }
  frameByFrame(): boolean { return this.room.options.frameByFrame; }
  onResume(): void { this.room.applyOptions(); }
}
