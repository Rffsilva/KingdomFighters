// The Open World's life that is only drawn (world_alive.gd): the hour of the outing and the ambient light by it (day, dusk, night), fireflies at dusk and rain in
// some seeds. View-side only: made from the map's seed and the sim tick, never sim state, no collision, nothing the sim reads.
import { DungeonRng } from "../sim/dungeon_rng";
import type { Op } from "../client/vec_ops";
import { mix } from "./world_ops";

/** The hour (0 dawn .. 1 night) the outing starts at drifts up by this much a tick (about 15 minutes from dusk to night). */
export const NIGHT_PER_FRAME = 0.0000125, NIGHT_FROM = 0.55, NIGHT_MAX = 0.42, LIGHT_DAY_UNTIL = 0.3;
export const LIGHT_DAY = 0xede8de, LIGHT_DUSK = 0xdbbdad, LIGHT_NIGHT = 0x7585bd, LIGHT_ARENA = 0xccc9d6;
/** A god's arena with a light of its own (no night there). */
export const LIGHT_ARENAS: Record<string, number> = { hoard_arena: 0x998c94, hollow_arena: 0x8f99b8, ember_arena: 0xad8580, warcamp_arena: 0xb29e94, ulgrim_arena: 0x849ea3 };

export class WorldAlive {
  readonly duskBase: number;
  readonly rainy: boolean;
  /** The view's own random stream (WorldAlive._rng): dusk, rain, then the critters and the folk are made from it. */
  readonly rng: DungeonRng;

  constructor(private map: any, private col: (k: string) => number) {
    const rng = new DungeonRng(map.seed_value * 7 + 3);
    this.rng = rng;
    this.duskBase = 0.25 + (0.5 * rng.range_int(0, 100)) / 100;
    this.rainy = rng.range_int(0, 3) === 0;
  }

  /** The hour now: 0 dawn .. 1 night. */
  hour(frame: number): number { return Math.min(this.duskBase + 0.12 * Math.sin(frame * 0.0008) + frame * NIGHT_PER_FRAME, 1); }

  /** The scene light's ambient color now (0xRRGGBB, multiplied over the world): bright by day, warm at dusk, a blue night. A god's arena has no night. */
  ambient(frame: number): number {
    if (this.map.arena) return LIGHT_ARENAS[String(this.map.region.id)] ?? LIGHT_ARENA;
    const h = this.hour(frame);
    if (h <= NIGHT_FROM) return mix(LIGHT_DAY, LIGHT_DUSK, Math.max(0, Math.min(1, (h - LIGHT_DAY_UNTIL) / (NIGHT_FROM - LIGHT_DAY_UNTIL))));
    return mix(LIGHT_DUSK, LIGHT_NIGHT, (h - NIGHT_FROM) / (1 - NIGHT_FROM));
  }

  /** Fireflies at dusk and rain in a rainy seed, around the player's screen-plane point (cx, cy): the 1280 x 720 box of the Godot overlay centered on it. */
  weather(frame: number, cx: number, cy: number, reduced = false): Op[] {
    const out: Op[] = [];
    if (reduced) return out;
    const hour = this.hour(frame), glow = Math.max(0, Math.min(1, (hour - 0.3) * 2));
    const ox = cx - 640, oy = cy - 360, fly = this.col("firefly");
    if (glow > 0.05 && !this.map.arena) {
      for (let i = 0; i < 14; i++) {
        const bx = ((i * 197) % 1280) + Math.sin(frame * 0.013 + i) * 40, by = ((i * 331) % 620) + 60 + Math.cos(frame * 0.017 + i * 2) * 26;
        const blink = 0.5 + 0.5 * Math.sin(frame * 0.05 + i * 1.7);
        out.push({ t: "circ", x: ox + bx, y: oy + by, r: 6, f: fly, fa: 0.12 * blink * glow }, { t: "circ", x: ox + bx, y: oy + by, r: 1.8, f: fly, fa: 0.9 * blink * glow });
      }
    }
    if (this.rainy && !this.map.arena) {
      const bone = this.col("bone");
      for (let i = 0; i < 60; i++) {
        const x = ((i * 97 + frame * 6) % 1340) - 30, y = ((i * 61 + frame * 16) % 780) - 30;
        out.push({ t: "line", p: [ox + x, oy + y, ox + x - 6, oy + y + 16], c: bone, w: 1.5, a: 0.22 });
      }
    }
    return out;
  }
}
