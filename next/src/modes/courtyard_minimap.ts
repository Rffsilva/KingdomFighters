// The courtyard's minimap data (scripts/game/courtyard_minimap.gd): the castle's walls, the doors and stations as small gold squares, the player's dot and a dot
// for every friend of the room in their own color. View only: it reads the layout and the positions; client/minimap.ts draws it.
export interface YardMapData {
  kind: "yard";
  /** The castle's bounds in px: x, y, w, h. */
  bounds: { x: number; y: number; w: number; h: number };
  walls: { x: number; y: number; w: number; h: number }[];
  spots: { x: number; y: number }[];
  player: { x: number; y: number };
  others: { x: number; y: number; color: string }[];
}

/** The box the castle is scaled into (px on the page). */
export const YARD_BOX = { w: 240, h: 150 };
/** Pixels per castle pixel. */
export const yardScale = (b: { w: number; h: number }): number => Math.min(YARD_BOX.w / b.w, YARD_BOX.h / b.h);
/** Where a castle point lies on the map, relative to its corner. */
export const toYardMap = (b: { x: number; y: number; w: number; h: number }, p: { x: number; y: number }): { x: number; y: number } => ({ x: (p.x - b.x) * yardScale(b), y: (p.y - b.y) * yardScale(b) });

/** One color for each seat in the room (the friends' dots). */
export const FRIEND_COLORS = ["#6cc4ff", "#8ee37a", "#ff8f6b", "#c99bff", "#ffd36b", "#7be0d0"];

/** The map of a courtyard layout (`layout` is the CourtyardLayout resource); `friends` are positions in px. Parked spots are left off. */
export function yardMap(layout: any, feet: { x: number; y: number }, friends: { x: number; y: number }[], parked: (id: string) => boolean = () => false): YardMapData {
  const b = layout.bounds;
  return {
    kind: "yard",
    bounds: { x: Number(b.position.x), y: Number(b.position.y), w: Number(b.size.x), h: Number(b.size.y) },
    walls: [...layout.walls()].map((r: any) => ({ x: Number(r.position.x), y: Number(r.position.y), w: Number(r.size.x), h: Number(r.size.y) })),
    spots: [...layout.spots()].filter((s: any) => !parked(String(s.get("id")))).map((s: any) => { const a = s.get("area"); return { x: a.position.x + a.size.x / 2, y: a.position.y + a.size.y / 2 }; }),
    player: feet,
    others: friends.map((f, i) => ({ ...f, color: FRIEND_COLORS[i % FRIEND_COLORS.length] })),
  };
}
