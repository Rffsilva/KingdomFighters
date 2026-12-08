// The castle as the Kingdom has built it (castle.md): the great table in the hall shows every building at its look for its level
// (art/castle/table_base and piece_<building>_<0..3>, CastleArt.draw_table), and a stop's surroundings grow with the Kingdom.
// View-side only: the levels are read from KingdomState, nothing is written back.
import type { PropView } from "./contract";

/** The look of a building at `level`: 0 the plot, 1 to 3 (levels 1-3, 4-7, 8-10) (CastleArt.stage_of). */
export function stageOf(level: number): number {
  if (level <= 0) return 0;
  return level <= 3 ? 1 : level <= 7 ? 2 : 3;
}
/** Back to front, each the building id and the file it draws: the wall's far half goes behind the keep, its near half and the tower in front. */
export const TABLE_ORDER: [string, string][] = [["lumber_camp", "piece_lumber_camp_%d"], ["walls", "piece_walls_%d_back"], ["keep", "piece_keep_%d"], ["storehouse", "piece_storehouse_%d"],
  ["barracks", "piece_barracks_%d"], ["quarry", "piece_quarry_%d"], ["walls", "piece_walls_%d_front"], ["watchtower", "piece_watchtower_%d"], ["farm", "piece_farm_%d"]];
export const TABLE_SIZE: [number, number] = [202, 147], TABLE_ANCHOR: [number, number] = [101, 73];

/** The texture names of the table at `levels` (building id to level): the hill, then each building. */
export function tableTextures(levels: Record<string, number>): string[] {
  return ["castle/table_base", ...TABLE_ORDER.map(([id, file]) => `castle/${file.replace("%d", String(stageOf(levels[id] ?? 0)))}`)];
}
/** The table as props standing on the hall's table rect (courtyard px): the same canvas and anchor for every piece, drawn in order. */
export function tableProps(table: { x: number; y: number; w: number; h: number }, levels: Record<string, number>): PropView[] {
  const cx = table.x + table.w / 2, cy = table.y + table.h / 2 + 10;
  return tableTextures(levels).map((texture, i) => ({
    id: 9100 + i, x: cx * 100, y: cy * 100, texture, anchor: [TABLE_ANCHOR[0] / TABLE_SIZE[0], TABLE_ANCHOR[1] / TABLE_SIZE[1]] as [number, number], shadow: i === 0,
    light: i === 0 ? { radius: 100, color: 0xf6e3a8, intensity: 0.5 } : undefined,
  }));
}
/** Levels of the castle's eight table buildings from a KingdomState. */
export function castleLevels(kingdom: any): Record<string, number> {
  const out: Record<string, number> = {};
  for (const [id] of TABLE_ORDER) { try { out[id] = Number(kingdom?.building_level?.(id) ?? 0); } catch { out[id] = 0; } }
  return out;
}
