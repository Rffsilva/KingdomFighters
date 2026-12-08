// A dungeon floor as a client scene: the DungeonMap's tiles drawn in the theme's colors (art/style/dungeon_looks.tres, read by
// tools/gen_dungeon_looks.py into dungeon_looks.json), the chest and the spikes as props. View-side only.
import type { AreaView, PropView, TileMapView } from "./contract";
import type { DungeonDyn } from "./dungeon_paint";
import looks from "./dungeon_looks.json";
import { STYLE } from "./style";
import { buildDress, darken, lerpC, lighten, tintOf } from "./dungeon_dress";

type Look = { void_color?: number; floor_colors?: number[]; floor_style?: string; wall_face?: number; wall_top?: number; ambient?: number };
const LOOKS = looks as Record<string, Look>;

/** Floor textures of a theme's floor style (art/terrain/floor_<style>_N); no style is the 8 plain paving stones (TerrainArt.draw_floor). */
const STYLE_TILES: Record<string, string[]> = {
  "": [0, 1, 2, 3, 4, 5, 6, 7].map((i) => `terrain/floor_${i}`),
  cobble: ["terrain/floor_cobble_0", "terrain/floor_cobble_1", "terrain/floor_cobble_2", "terrain/floor_cobble_3"],
  plank: ["terrain/floor_plank_0", "terrain/floor_plank_1", "terrain/floor_plank_2", "terrain/floor_plank_3"],
  cave: ["terrain/floor_cave_0", "terrain/floor_cave_1", "terrain/floor_cave_2", "terrain/floor_cave_3"],
  plate: ["terrain/floor_plate_0", "terrain/floor_plate_1", "terrain/floor_plate_2", "terrain/floor_plate_3"],
  scale: ["terrain/floor_scale_0", "terrain/floor_scale_1", "terrain/floor_scale_2", "terrain/floor_scale_3"],
};

/** The room kinds' floor tints (DungeonPainter.tint_of), from the palette; how much of it tints the floor is TINT. */
const KIND_TINT: Record<string, number> = { start: STYLE.graceDark, rest: STYLE.moss, ambush: STYLE.health, boss: STYLE.health, mini_boss: STYLE.barrier, chest: STYLE.grace, trap: STYLE.dirt };
const TINT = 0.16, PATCH_STRENGTH = 0.09, STEP_TINT = 0.11;

export interface DungeonScene { area: AreaView; ambientColor: number }

/** A floor tile's color (DungeonPainter._tile_color): its stone, tinted by its room, patches of lighter and darker stone, its level. */
function tileColor(map: any, x: number, y: number, stones: number[], level: number): number {
  let base = stones[Number((BigInt(x) * 73856093n ^ BigInt(y) * 19349663n) % 3n)];
  const room = map.room_at(new (map.size.constructor)(x, y));
  if (room >= 0) base = lerpC(base, KIND_TINT[String(map.rooms[room].get("kind"))] ?? STYLE.stone, TINT);
  const patch = Math.sin(x * 0.37 + y * 0.21) * 0.6 + Math.sin(x * 0.13 - y * 0.29 + 1.7) * 0.4;
  base = patch > 0 ? lighten(base, patch * PATCH_STRENGTH) : darken(base, -patch * PATCH_STRENGTH);
  return level > 0 ? lighten(base, level * STEP_TINT) : darken(base, -level * STEP_TINT);
}

export function dungeonArea(map: any, themeId: string): DungeonScene {
  const look = LOOKS[themeId] ?? {};
  const cols = map.size.x, rows = map.size.y;
  const cells: string[] = [];
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) cells.push(map.is_floor(new (map.size.constructor)(x, y)) ? "1" : "0");
  const dress = buildDress(map, themeId);
  const stones = look.floor_colors?.length === 3 ? look.floor_colors : [STYLE.stoneDark, STYLE.stone, STYLE.stoneLight];
  const tints: Record<number, number> = {};
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
    if (cells[y * cols + x] !== "1") continue;
    tints[y * cols + x] = tintOf(tileColor(map, x, y, stones, dress?.levels[y * cols + x] ?? 0));
  }
  const o = map.origin_px();
  const tm: TileMapView = {
    tile: map.tile_size, ox: o.x, oy: o.y, cols, rows, cells: cells.join(""), tints, exact: true,
    wallHeight: 60, wallTop: look.wall_top ?? 0x3a3342, wallFront: look.wall_face ?? 0x29232e,
  };
  const half = map.half_size_px();
  // A key, so the renderer does not rebuild the key from the whole tile map (a 15 KB string) on every frame.
  let hash = 2166136261;
  const eat = (n: number) => { hash = Math.imul(hash ^ n, 16777619) >>> 0; };
  for (let i = 0; i < cells.length; i++) eat(cells[i] === "1" ? 1 : 0);
  for (const k of Object.keys(tints)) { eat(Number(k)); eat(tints[Number(k)]); }
  return {
    ambientColor: look.ambient ?? 0x8888aa,
    area: {
      key: `dungeon:${themeId}:${cols}x${rows}:${hash.toString(36)}`,
      halfWidth: half.x, halfHeight: half.y, theme: (themeId as AreaView["theme"]) ?? "plain", ambient: 0.5,
      floorTiles: STYLE_TILES[look.floor_style ?? ""] ?? STYLE_TILES[""], floorTint: stones[1], walls: [], tileMap: tm,
      dungeon: dress ?? undefined, voidColor: look.void_color,
    },
  };
}

/** The chest of the map; `opened` shows it open. The spikes, torches and the gate are the dress's (client/dungeon_paint.ts). */
export function dungeonProps(map: any, opened: boolean): PropView[] {
  const out: PropView[] = [];
  let id = 5000;
  for (const f of map.features) {
    if (String(f.get("kind")) !== "chest") continue;
    const p = map.tile_to_px(f.get("tile"));
    out.push({ id: id++, x: p.x * 100, y: p.y * 100, texture: opened ? "terrain/chest_open" : "terrain/chest_closed", shadow: true, anchor: [0.5, 0.8], light: { radius: 150, color: 0xe8b84a, intensity: 0.7 } });
  }
  return out;
}

/** The floor's per-frame state for the painter: the spikes (down, about to rise, up), whether the way out is open, the opened chests. */
export function dungeonDyn(map: any, runner: any, tick: number, spikesUp: (f: any, tick: number) => boolean): DungeonDyn {
  const spikes: number[] = [];
  for (const f of map.features) {
    if (String(f.get("kind")) !== "spikes") continue;
    // Warns for a few ticks before the spikes rise.
    spikes.push(spikesUp(f, tick) ? 2 : spikesUp(f, tick + 20) ? 1 : 0);
  }
  return { tick, spikes, ready: !!runner?.chests_ready?.(), opened: (runner?.chest_opened ?? []).map(Boolean) };
}
