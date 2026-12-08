// The Kingdom courtyard as a client scene: the castle's outline, the six quarters on the ground, streets, buildings as lit blocks, and
// the NPCs standing at their spots. Everything comes from CourtyardLayout (data/kingdom/courtyard.tres) and data/kingdom/npc_cast.json,
// the same data the Godot painter reads; this is the client's own drawing of it (view-side only, nothing here touches the sim).
import * as G from "../gd/runtime";
import type { AreaView, FighterView, PartSpec, PropView } from "./contract";
import { CLOTHES_TONES, EYE_TONES, HAIR_TONES, SKIN_TONES } from "./rig_tones";
import { STYLE } from "./style";
import * as proc from "./procedural";
import { YARD_COLORS, yardAnchor, yardArt } from "./yard_art";
import { isSpotParked, parkedSign } from "../modes/parked";

/** Quarter ground by the layout's `ground` word: flat color and the floor textures it is laid with. */
const GROUND: Record<string, { color: number; tile: string[]; alpha: number }> = {
  stone: { color: 0x6b6676, tile: ["terrain/floor_slab_0", "terrain/floor_slab_1", "terrain/floor_slab_2"], alpha: 1 },
  earth: { color: 0x8a6c48, tile: ["terrain/earth_0", "terrain/earth_1"], alpha: 1 },
  sand: { color: 0xc2a874, tile: ["terrain/earth_0", "terrain/earth_1"], alpha: 1 },
  packed: { color: 0x7d6850, tile: ["terrain/earth_0", "terrain/earth_1"], alpha: 1 },
  cobble: { color: 0x8a8594, tile: ["terrain/floor_cobble_0", "terrain/floor_cobble_1", "terrain/floor_cobble_2", "terrain/floor_cobble_3"], alpha: 1 },
  gate: { color: 0x5a5260, tile: ["terrain/floor_plate_0", "terrain/floor_plate_1", "terrain/floor_plate_2"], alpha: 1 },
};

/** Roof colors of the castle's buildings: tile red, thatch, slate. */
const ROOFS = [0x9a4a3c, 0xc2a05a, 0x56607a];

export const TURF = ["terrain/ground_moss_0", "terrain/ground_moss_1", "terrain/ground_moss_2", "terrain/earth_0"];

const rectOf = (r: any) => ({ x: r.position.x, y: r.position.y, w: r.size.x, h: r.size.y });

/** Walls that are the castle's edge or its invisible bounds, not buildings: they are drawn as the outline instead. */
function isBoundary(r: { x: number; y: number; w: number; h: number }, layout: any): boolean {
  const b = rectOf(layout.bounds);
  return r.w > 1500 || r.h > 1300 || r.x < b.x - 1 || r.y < b.y - 1 || r.x + r.w > b.x + b.w + 1 || r.y + r.h > b.y + b.h + 1;
}

/** Names written beside the places of the layout (the spots' own names, plus the quarters). */
export function courtyardArea(layout: any, npcAt: { x: number; y: number }[] = []): AreaView {
  const b = rectOf(layout.bounds);
  const outline: [number, number][] = [...layout.outline].map((p: any) => [p.x, p.y]);
  const patches: NonNullable<AreaView["patches"]> = [];
  // The streets: the gatehouse to the square, the square to the keep's steps.
  const cobble = GROUND.cobble;
  patches.push({ x: -64, y: 340, w: 128, h: 650, color: cobble.color, tile: cobble.tile });
  patches.push({ x: -64, y: -440, w: 128, h: 370, color: cobble.color, tile: cobble.tile });
  const sq = layout.square; // (x, y, radius)
  patches.push({ x: sq.x - sq.z, y: sq.y - sq.z, w: sq.z * 2, h: sq.z * 2, color: 0x9a95a6, tile: cobble.tile });
  const labels: NonNullable<AreaView["labels"]> = [];
  for (const q of layout.quarters) {
    const r = rectOf(q.get("rect"));
    const g = GROUND[String(q.get("ground"))] ?? GROUND.packed;
    patches.push({ x: r.x, y: r.y, w: r.w, h: r.h, color: g.color, tile: g.tile, alpha: 0.9 });
    labels.push({ x: r.x + r.w / 2, y: r.y + r.h - 34, text: String(q.get("name")).toUpperCase(), size: 30, alpha: 0.28 });
  }
  const walls: AreaView["walls"] = [];
  // The castle's curtain wall: the layout's outline cuts, drawn in dark battlement stone.
  const curtain = new Set<string>();
  for (const w of [...layout.outline_cuts(), ...layout.bastions]) { const r = rectOf(w); curtain.add(`${r.x},${r.y},${r.w},${r.h}`); }
  for (const w of layout.walls()) {
    const r = rectOf(w);
    if (curtain.has(`${r.x},${r.y},${r.w},${r.h}`)) { walls.push({ ...r, height: 70, top: 0x5e5570, front: 0x3e3750 }); continue; }
    if (isBoundary(r, layout)) continue;
    // An NPC's own standing rect is a wall for the sim; the figure is drawn instead of a block.
    if (r.w <= 120 && r.h <= 50 && npcAt.some((n) => n.x >= r.x && n.x <= r.x + r.w && n.y >= r.y && n.y <= r.y + r.h)) continue;
    const thin = Math.min(r.w, r.h) <= 24;
    if (thin) walls.push({ ...r, height: 22, top: 0x8a6a46, front: 0x6a4e32 });
    else if (r.w * r.h > 60000) walls.push({ ...r, height: 110, top: 0xa39a8c, front: 0x7a7164 });
    else walls.push({ ...r, height: 64, top: 0x9a8a78, front: 0x6c5e50, roof: Math.min(r.w, r.h) < 60 ? undefined : ROOFS[Math.abs(Math.round(r.x * 7 + r.y * 13)) % ROOFS.length] });
  }
  return {
    halfWidth: Math.max(-b.x, b.x + b.w), halfHeight: Math.max(-b.y, b.y + b.h), theme: "courtyard", ambient: 0.88,
    floorTiles: TURF, floorTint: 0x8fa070, walls, outline, patches, labels,
  };
}

/** Place names written under the spots a player can use (the interact areas), as ground labels. */
export function spotLabels(layout: any): NonNullable<AreaView["labels"]> {
  const out: NonNullable<AreaView["labels"]> = [];
  for (const s of layout.spots()) {
    const id = String(s.get("id"));
    if (/^duel\d/.test(id) || id === "stands") continue;
    const sign = parkedSign(id);
    if (isSpotParked(id) && !sign) continue;
    const r = rectOf(s.get("area"));
    out.push({ x: r.x + r.w / 2, y: r.y + r.h + 14, text: sign || String(s.get("name")), size: 15, alpha: 0.55 });
  }
  return out;
}

/** The courtyard's props: the well, the braziers and tables the castle art has. Positions come from the layout. */
export function courtyardProps(layout: any): PropView[] {
  const props: PropView[] = [];
  // Scenery on the turf: shrubs, flowers and boulders along the inside of the curtain wall (hash-placed, never on a quarter).
  const kinds = ["terrain/prop_weeds", "terrain/prop_flowers", "terrain/prop_boulder_0", "terrain/prop_moss", "terrain/prop_mushrooms"];
  const hash = (n: number) => { let h = (n * 374761393) | 0; h = (h ^ (h >>> 13)) * 1274126177; return ((h ^ (h >>> 16)) >>> 0) / 4294967295; };
  const poly: [number, number][] = [...layout.outline].map((p: any) => [p.x, p.y]);
  const inside = (x: number, y: number) => { let c = false; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) if ((poly[i][1] > y) !== (poly[j][1] > y) && x < ((poly[j][0] - poly[i][0]) * (y - poly[i][1])) / (poly[j][1] - poly[i][1]) + poly[i][0]) c = !c; return c; };
  let n = 0;
  for (let k = 0; k < 400 && n < 70; k++) {
    const x = Math.round(-1300 + hash(k * 2 + 1) * 2600), y = Math.round(-900 + hash(k * 2 + 2) * 1800);
    if (!inside(x, y) || layout.quarter_at(new G.V2i(x, y)) !== "" && String(layout.quarter_at(new G.V2i(x, y))) !== "") continue;
    if (Math.abs(x) < 90) continue;
    props.push({ id: 8000 + n, x: x * 100, y: y * 100, texture: kinds[n % kinds.length], anchor: [0.5, 0.8], scale: 0.8 + hash(k) * 0.5 });
    n++;
  }
  props.push(...dressingProps(layout));
  const sq = layout.square;
  const th = rectOf(layout.throne);
  props.push({ id: 9001, x: (th.x + th.w / 2) * 100, y: (th.y + th.h) * 100, texture: "castle/throne_long", shadow: true, anchor: [0.5, 0.9] });
  void sq;
  const mt = rectOf(layout.map_table);
  props.push({ id: 9002, x: (mt.x + mt.w / 2) * 100, y: (mt.y + mt.h / 2) * 100, texture: "castle/map_table", shadow: true, anchor: [0.5, 0.8] });
  const keepSteps = layout.keep_steps_x;
  void keepSteps;
  let id = 9010;
  for (const [x, y] of [[-140, -450], [140, -450], [-120, 340], [120, 340]] as const) {
    props.push({ id: id++, x: x * 100, y: y * 100, texture: "castle/brazier", shadow: true, anchor: [0.5, 0.85], light: { radius: 190, color: 0xffa040, intensity: 0.9 } });
  }
  return props;
}

/** Which NPC (cast key) stands at which spot id. */
const CAST_OF: Record<string, string> = {
  online: "online", arena: "arena", duel_pit: "duel_pit", gatekeeper: "gatekeeper", armory: "armory", blacksmith: "blacksmith",
  kingdom_bank: "banker", trainer: "trainer", helper: "helper", weapon_master: "weapon_master", timeline: "timeline", gambler: "gambler",
  marshal: "marshal", throne: "steward",
};

const tone = (table: number[], i: number | undefined, fallback: number): number => (i !== undefined && i >= 0 && i < table.length ? table[i] : fallback);

/** Art folder of a gear resource path ("res://data/npc_gear/npc_guide_hat.tres"), by its own `art_folder()`. */
function folderOf(path: string | undefined): string | null {
  if (!path) return null;
  try { return G.res(path).art_folder(); } catch { return null; }
}

/** A cast entry as a fighter's paper-doll parts (the base human dressed in the NPC's gear). */
export function npcParts(c: any): PartSpec[] {
  const a = c.look ?? {};
  const sex = a.sex === 1 ? "female" : "male";
  const skin = tone(SKIN_TONES, a.skin, SKIN_TONES[2]);
  const cloth = tone(CLOTHES_TONES, a.clothes_color, CLOTHES_TONES[0]);
  const armor = c.armor ?? {};
  const pants = folderOf(armor.pants), chest = folderOf(armor.chest), helm = folderOf(armor.helm);
  const parts: PartSpec[] = [{ slot: "legs", pattern: "human/base/legs_{d}_{f}" }];
  if (pants) parts.push({ slot: "pants", pattern: `armor/${pants}/legs_{d}_{f}` });
  parts.push({ slot: "body", pattern: `human/${sex}/body_{d}`, dyes: { skin, cloth } });
  if (chest) parts.push({ slot: "chest", pattern: `armor/${chest}/body_{d}` });
  parts.push({ slot: "head", pattern: `human/${sex}/head_${a.face ?? 0}_{d}`, dyes: { skin, eyes: tone(EYE_TONES, a.eye_color, EYE_TONES[0]) } });
  if ((a.facial_hair ?? 0) > 0) parts.push({ slot: "beard", pattern: `human/${sex}/beard_${a.facial_hair}_{d}`, dyes: { hair: tone(HAIR_TONES, a.hair_color, HAIR_TONES[0]) } });
  if (!helm) parts.push({ slot: "hair", pattern: `human/${sex}/hair_${a.hair ?? 0}_{d}`, dyes: { hair: tone(HAIR_TONES, a.hair_color, HAIR_TONES[0]) } });
  else parts.push({ slot: "helm", pattern: `armor/${helm}/head_{d}` });
  return parts;
}

export interface NpcSpot { id: string; name: string; x: number; y: number }

/** The NPCs of the courtyard as still fighters standing at their spots, plus where each stands (for hints and turning to the player). */
export function courtyardNpcs(layout: any, cast: Record<string, any>): { fighters: FighterView[]; spots: NpcSpot[] } {
  const fighters: FighterView[] = [];
  const spots: NpcSpot[] = [];
  let id = 1000;
  const seen = new Set<string>();
  const put = (spotId: string, name: string, cx: number, cy: number) => {
    const key = CAST_OF[spotId];
    const c = key && cast[key];
    if (!c || c.race || seen.has(key)) return;
    seen.add(key);
    spots.push({ id: spotId, name, x: cx, y: cy });
    const w = c.weapon ? String(c.weapon) : "";
    let weapon: FighterView["weapon"];
    if (w) {
      try { const wid = String(G.res(w).id); weapon = { pattern: `weapons/${wid}/weapon_{d}`, twoHanded: !!G.res(w).two_handed, length: 50 }; } catch { weapon = undefined; }
    }
    fighters.push({
      id: id++, x: cx * 100, y: cy * 100, z: 0, facing: 2, faction: "npc", name, parts: npcParts(c), weapon, size: (c.size ?? 100) / 100,
      radius: 14, moving: false, speed: 0, hp: 1, maxHp: 1, flags: {},
    });
  };
  for (const s of layout.spots()) {
    if (isSpotParked(String(s.get("id")))) continue;
    const r = rectOf(s.get("area"));
    put(String(s.get("id")), String(s.get("name")), r.x + r.w / 2, r.y + r.h / 2);
  }
  // The steward and the herald-side figures stand on their own rects (the throne spot is the dais, the steward beside it).
  const st = rectOf(layout.steward);
  const ix = fighters.findIndex((f) => f.name === "Throne");
  if (ix >= 0) { fighters[ix].x = (st.x + st.w / 2) * 100; fighters[ix].y = (st.y + st.h / 2) * 100; fighters[ix].name = "Steward"; }
  return { fighters, spots };
}

/** The NPC to turn toward the player: the facing (0..7) from a figure to a point. */
export function facingTo(fx: number, fy: number, px: number, py: number): number {
  const a = Math.atan2(py - fy, px - fx);
  return ((Math.round(a / (Math.PI / 4)) % 8) + 8) % 8;
}

export const COURTYARD_GROUND = GROUND;
export const STONE = STYLE.stone;


/** The layout's set dressing as Godot draws it (CourtyardPainter._draw_dressing): lamps on the roads, shrubs where it says tree or pine
 *  (the painter keeps a real tree only at its KEPT_TREES spots, none of which the layout uses). Textures are named `proc/...`. */
export function dressingProps(layout: any): PropView[] {
  const out: PropView[] = [];
  let id = 7000;
  for (const d of layout.dressing) {
    const at = d.get("at"), kind = String(d.get("kind"));
    const seed = kind === "pine" ? Math.trunc(at.x - at.y) : Math.trunc(at.x + at.y);
    if (kind === "lamp") out.push({ id: id++, x: at.x * 100, y: at.y * 100, texture: "proc/lamp", anchor: [0.33, 0.96], shadow: true, light: { radius: 170, color: 0xe8b84a, intensity: 0.8 } });
    else out.push({ id: id++, x: at.x * 100, y: at.y * 100, texture: `proc/shrub_${seed}`, anchor: [0.5, 0.91], shadow: true });
  }
  return out;
}

/** The canvases the dressing needs, by texture name (register them on the asset store before the first frame). */
export function proceduralTextures(layout: any): Record<string, HTMLCanvasElement> {
  const out: Record<string, HTMLCanvasElement> = { "proc/lamp": proc.lamp(), "proc/chimney": proc.chimney(), "proc/dice_sign": proc.diceSign() };
  for (const [n, [w, h, seed]] of Object.entries(facadeProps(courtyardArea(layout)).names)) out[n] = proc.facade(w, h, seed);
  for (const p of dressingProps(layout)) if (p.texture.startsWith("proc/shrub_")) out[p.texture] = proc.shrub(Number(p.texture.slice(11)));
  return out;
}

/** Fronts for the buildings (wall blocks that are neither the curtain wall, a fence nor a bare mass): a door and lit windows on each front face. */
export function facadeProps(area: AreaView): { props: PropView[]; names: Record<string, [number, number, number]> } {
  const props: PropView[] = [], names: Record<string, [number, number, number]> = {};
  let id = 6000;
  for (const w of area.walls) {
    if ((w.height !== 64 && w.height !== 110) || w.w < 60) continue;
    const seed = Math.abs(Math.round(w.x * 7 + w.y * 13)), name = `proc/facade_${w.w}x${w.height}_${seed}`;
    names[name] = [w.w, w.height, seed];
    props.push({ id: id++, x: (w.x + w.w / 2) * 100, y: (w.y + w.h) * 100 + 1, texture: name, anchor: [0.5, 1] });
  }
  return { props, names };
}

const WORK_YARDS = ["work_farm", "work_lumber", "work_quarry", "work_build", "work_pond", "work_stall", "work_bench", "work_forge"];

/** The work yards' stands as props (`proc/yard_<id>`), and the yards' earth as patches on the ground. */
export function yardProps(layout: any): { props: PropView[]; patches: NonNullable<AreaView["patches"]> } {
  const props: PropView[] = [], patches: NonNullable<AreaView["patches"]> = [];
  let id = 5000;
  const pw = layout.pond_water;
  patches.push({ x: pw.position.x - 14, y: pw.position.y - 14, w: pw.size.x + 28, h: pw.size.y + 28, color: 0x3d3125, alpha: 0.9 });
  patches.push({ x: pw.position.x, y: pw.position.y, w: pw.size.x, h: pw.size.y, color: 0x2b4b66, alpha: 1 });
  patches.push({ x: pw.position.x + 6, y: pw.position.y + 6, w: pw.size.x - 12, h: pw.size.y - 12, color: 0x1d3247, alpha: 1 });
  for (const y of WORK_YARDS) {
    if (isSpotParked(y)) continue; // a parked trade's yard is not drawn: no stand without a stop
    const r = layout[y];
    patches.push({ x: r.position.x - 10, y: r.position.y - 10, w: r.size.x + 20, h: r.size.y + 20, color: YARD_COLORS[y], alpha: 0.85 });
    props.push({ id: id++, x: r.position.x * 100, y: (r.position.y + r.size.y) * 100, texture: `proc/yard_${y}`, anchor: yardAnchor(r.size.x, r.size.y) });
  }
  return { props, patches };
}

export function yardTextures(layout: any): Record<string, HTMLCanvasElement> {
  const out: Record<string, HTMLCanvasElement> = {};
  for (const y of WORK_YARDS) if (!isSpotParked(y)) out[`proc/yard_${y}`] = yardArt(y, layout[y].size.x, layout[y].size.y).canvas;
  return out;
}

/** Chimneys on the timber buildings (Tavern, Cookhouse, Barracks) and the Tavern's dice sign, as the Godot painter stands them. */
export function extraProps(layout: any): PropView[] {
  const out: PropView[] = [];
  const at = (r: any, dx: number) => ({ x: r.position.x + r.size.x + dx, y: r.position.y + r.size.y });
  const tav = layout.tavern;
  for (const [r, dx] of [[layout.tavern, -26], [layout.cookhouse, -30], [layout.barracks, -26]] as const) {
    const f = at(r, dx);
    out.push({ id: 4000 + out.length, x: f.x * 100, y: (f.y - 105) * 100, texture: "proc/chimney", anchor: [0.5, 1] });
  }
  const s = at(tav, 2);
  out.push({ id: 4010, x: s.x * 100, y: s.y * 100, texture: "proc/dice_sign", anchor: [0.1, 1] });
  return out;
}
