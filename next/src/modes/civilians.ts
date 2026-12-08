// The camp folk of a land (WorldRegion.civilians, world_alive.gd _make_civilians): the region's own race at each camp and children at the outpost's edge.
// Still figures in the new client (their jobs' tools and the flight to the tent are not drawn); the race's body, legs and head, as monsterLook does.
import type { FighterView, PartSpec } from "../client/contract";
import { RACE_LOOKS } from "./race_data";

const SPOTS: [number, number][] = [[60, 20], [-100, -20], [-40, 50]];

export function figure(race: string, id: number, x: number, y: number, kid: boolean, facing = 2, moving = false): FighterView {
  const r = RACE_LOOKS[race] ?? RACE_LOOKS.goblin;
  const dyes = { skin: r.skin, cloth: r.cloth };
  const parts: PartSpec[] = [
    { slot: "legs", pattern: `human/${race}/legs_{d}_{f}`, dyes },
    { slot: "body", pattern: `human/${race}/body_{d}`, dyes },
    { slot: "head", pattern: `human/${race}/head_${id % 5}_{d}`, dyes: { skin: r.skin, eyes: r.eyes } },
  ];
  return { id: 2000 + id, x: x * 100, y: y * 100, z: 0, facing, faction: "npc", parts, size: kid ? 0.7 : 0.85, radius: 12, moving, speed: moving ? 300 : 0, hp: 1, maxHp: 1, flags: {} };
}

export function civilianViews(map: any): FighterView[] {
  const race = String(map.region.civilian_figure || "goblin");
  const out: FighterView[] = [];
  let n = 0;
  for (const camp of map.camps) {
    if (camp.$has("boss")) continue;
    const c = camp.get("center");
    const count = String(camp.get("purpose")).match(/^(pig_pen|bone_den|wolf_pen|frost_cave)$/) ? 1 : 2;
    for (let k = 0; k < count; k++) out.push(figure(race, n++, c.x + SPOTS[k][0], c.y + SPOTS[k][1], false));
  }
  const o = map.outpost;
  out.push(figure(race, n++, o.x - 250, o.y + 120, true), figure(race, n++, o.x - 230, o.y + 140, true), figure(race, n++, o.x + 260, o.y + 100, false));
  return out;
}
