// A dungeon floor as a client scene: the DungeonMap's tiles drawn in the theme's colors (art/style/dungeon_looks.tres, read by
// tools/gen_dungeon_looks.py into dungeon_looks.json), the chest and the spikes as props. View-side only.
import type { AreaView, PropView, TileMapView } from "./contract";
import looks from "./dungeon_looks.json";

type Look = { void_color?: number; floor_colors?: number[]; floor_style?: string; wall_face?: number; wall_top?: number; ambient?: number };
const LOOKS = looks as Record<string, Look>;

/** Floor textures of a theme's floor style (art/terrain/floor_<style>_N). */
const STYLE_TILES: Record<string, string[]> = {
  "": ["terrain/floor_slab_0", "terrain/floor_slab_1", "terrain/floor_slab_2", "terrain/floor_slab_3"],
  cobble: ["terrain/floor_cobble_0", "terrain/floor_cobble_1", "terrain/floor_cobble_2", "terrain/floor_cobble_3"],
  plank: ["terrain/floor_plank_0", "terrain/floor_plank_1", "terrain/floor_plank_2", "terrain/floor_plank_3"],
  cave: ["terrain/floor_cave_0", "terrain/floor_cave_1", "terrain/floor_cave_2", "terrain/floor_cave_3"],
  plate: ["terrain/floor_plate_0", "terrain/floor_plate_1", "terrain/floor_plate_2", "terrain/floor_plate_3"],
  scale: ["terrain/floor_scale_0", "terrain/floor_scale_1", "terrain/floor_scale_2", "terrain/floor_scale_3"],
};

/** Room kinds' tint (a multiplier toward a color), like DungeonPainter.tint_of. */
const KIND_TINT: Record<string, number> = { start: 0xb89a55, rest: 0x5e8a50, ambush: 0xa04a4a, boss: 0xa04a4a, mini_boss: 0x8a78c8, chest: 0xd8b04a, trap: 0x8a6a48 };

function mix(a: number, b: number, t: number): number {
  const r = (a >> 16) & 255, g = (a >> 8) & 255, bl = a & 255, r2 = (b >> 16) & 255, g2 = (b >> 8) & 255, b2 = b & 255;
  return (Math.round(r + (r2 - r) * t) << 16) | (Math.round(g + (g2 - g) * t) << 8) | Math.round(bl + (b2 - bl) * t);
}
/** A dark theme floor color lifted to a tint for the (grey) floor sprites. */
function lift(c: number): number {
  const k = 3.1;
  const f = (v: number) => Math.min(255, Math.round(v * k));
  return (f((c >> 16) & 255) << 16) | (f((c >> 8) & 255) << 8) | f(c & 255);
}

export interface DungeonScene { area: AreaView; ambientColor: number }

export function dungeonArea(map: any, themeId: string): DungeonScene {
  const look = LOOKS[themeId] ?? {};
  const cols = map.size.x, rows = map.size.y;
  const cells: string[] = [];
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) cells.push(map.is_floor(new (map.size.constructor)(x, y)) ? "1" : "0");
  const base = lift(look.floor_colors?.[1] ?? 0x2a2631);
  const tints: Record<number, number> = {};
  for (const r of map.rooms) {
    const kind = String(r.get("kind"));
    const t = KIND_TINT[kind];
    if (!t) continue;
    const rect = r.get("rect");
    for (let y = rect.position.y; y < rect.end.y; y++) for (let x = rect.position.x; x < rect.end.x; x++) tints[y * cols + x] = mix(base, t, 0.28);
  }
  const o = map.origin_px();
  const tm: TileMapView = {
    tile: map.tile_size, ox: o.x, oy: o.y, cols, rows, cells: cells.join(""), tints,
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
      floorTiles: STYLE_TILES[look.floor_style ?? ""] ?? STYLE_TILES[""], floorTint: base, walls: [], tileMap: tm,
    },
  };
}

/** The chest and the spikes of the map; `opened` shows the chest open. */
export function dungeonProps(map: any, opened: boolean, spikesUp: (f: any) => boolean): PropView[] {
  const out: PropView[] = [];
  let id = 5000;
  for (const f of map.features) {
    const kind = String(f.get("kind"));
    if (kind === "chest") {
      const p = map.tile_to_px(f.get("tile"));
      out.push({ id: id++, x: p.x * 100, y: p.y * 100, texture: opened ? "terrain/chest_open" : "terrain/chest_closed", shadow: true, anchor: [0.5, 0.8], light: { radius: 150, color: 0xe8b84a, intensity: 0.7 } });
    } else if (kind === "spikes" && spikesUp(f)) {
      const p = map.tile_to_px(f.get("tile"));
      out.push({ id: id++, x: p.x * 100, y: p.y * 100, texture: "terrain/prop_spike", anchor: [0.5, 0.8] });
    }
  }
  // Wall torches: on the south wall of a room, every few tiles, each with its own pool of light.
  const cols = map.size.x;
  for (let y = 0; y < map.size.y - 1; y++) for (let x = 0; x < cols; x++) {
    if (map.is_floor(new (map.size.constructor)(x, y)) || !map.is_floor(new (map.size.constructor)(x, y + 1))) continue;
    if ((x * 7 + y * 13) % 6 !== 0) continue;
    const p = map.tile_to_px(new (map.size.constructor)(x, y));
    out.push({ id: id++, x: p.x * 100, y: (p.y + 26) * 100, texture: "terrain/prop_torch", anchor: [0.5, 1], light: { radius: 190, color: 0xffa040, intensity: 0.7 } });
  }
  // Braziers in the rooms that matter pool light on the floor (the Godot painter lights the rooms with torches).
  for (const r of map.rooms) {
    const kind = String(r.get("kind"));
    if (!["start", "rest", "chest", "boss", "mini_boss"].includes(kind)) continue;
    const c = map.tile_to_px(r.get("rect").$get_center());
    out.push({ id: id++, x: c.x * 100, y: c.y * 100, texture: "castle/brazier", shadow: true, anchor: [0.5, 0.85], light: { radius: 300, color: kind === "rest" ? 0x7ad08a : 0xffa040, intensity: 0.85 } });
  }
  return out;
}
