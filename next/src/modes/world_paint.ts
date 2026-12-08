// The Open World's look in the new client: the map (WorldMap, made by the seed) and the runner's state become an AreaView (the cell floor and its
// barrier), props (camps, chests, braziers, flames, gates, landmarks, wild rock), lights and the minimap data. Port of the choosing half of
// world_painter.gd: which ground, which prop, where the light is; the Godot painter draws shapes with code, here the baked pictures of art/terrain
// stand in, so the places match and the finish differs. View-side only: reads the map and the runner, never writes.
import * as G from "../gd/runtime";
import type { AreaView, PropView } from "../client/contract";
import { PROP_ANCHOR } from "./prop_anchors";
import type { Op } from "../client/vec_ops";
import { WorldArt, flameKey, hillLight } from "./world_art";
import { VECTOR_DECOR } from "./world_decor";
import { WorldAlive } from "./world_alive";
import { WorldLife } from "./world_life";
import { YardCtx, yardOps } from "./world_yards";
import { Pen, darken, lighten } from "./world_ops";
import { GATE, drawBrazier, drawCastleGate, drawCrypt, drawFlame, drawHoard, drawMast, drawPortal, drawStakeGate, flameRing, portalRing } from "./world_marks";

const CELL = 64;
const GROUND_WOBBLE = 110;
const GROUND_REACH = 22, GROUND_EDGE_STEPS = 6, GROUND_ORDER = ["water", "mud", "midden", "rocks", "reeds", "moss"];
const VARIANTS: Record<string, number> = { moss: 8, reeds: 2, mud: 8, water: 2, rocks: 6, midden: 6 };
const BARRIER_OF: Record<string, string> = { crypt: "water", warcamp: "trees", graveyard: "trees", troll_caverns: "rock", ember_forge: "rock", dragons_roost: "rock" };
const BARRIER_COLOR: Record<string, string> = { water: "water", trees: "moss", rock: "rocks" };

const num = (c: any): number => ((Math.round(c.r * 255) << 16) | (Math.round(c.g * 255) << 8) | Math.round(c.b * 255));
/** A palette color as the 0xRRGGBB tint that, over the (grey, about 0.72) ground picture, gives that color. */
function tintOf(c: any, dark = 1): number {
  const k = (v: number) => Math.round(Math.min(1, (v * dark) / 0.75) * 255);
  return (k(c.r) << 16) | (k(c.g) << 8) | k(c.b);
}
const mix = (c: number, k: number) => (Math.min(255, Math.round(((c >> 16) & 255) * k)) << 16) | (Math.min(255, Math.round(((c >> 8) & 255) * k)) << 8) | Math.min(255, Math.round((c & 255) * k));

export function hashCell(x: number, y: number): number {
  let h = Math.imul(x, 83492791) ^ Math.imul(y, 38299673);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return (h ^ (h >>> 16)) >>> 0;
}

/** Decor kind -> the picture that stands for it, its height anchor, scale and the light it throws. */
const DECOR: Record<string, { tex: string; scale?: number; light?: [number, number, number]; shadow?: boolean; tint?: string }> = {
  cauldron: { tex: "terrain/prop_camp_cauldron", shadow: true }, soul_cauldron: { tex: "terrain/prop_camp_cauldron", shadow: true, light: [140, 0x6fe0a0, 0.7] },
  rack: { tex: "terrain/prop_weapon_rack", tint: "wood", shadow: true }, tent: { tex: "terrain/prop_cloth", tint: "hide", scale: 2.2, shadow: true },
  fire: { tex: "terrain/prop_torch", shadow: true, light: [230, 0xffa840, 1] }, barrel: { tex: "terrain/prop_camp_barrel", shadow: true },
  banner: { tex: "terrain/prop_stake_post", tint: "wood", shadow: true }, hard_banner: { tex: "terrain/prop_stake_post", tint: "pennant_a", shadow: true, light: [120, 0xff4030, 0.6] },
  anvil: { tex: "terrain/prop_camp_anvil", shadow: true }, bomb_crate: { tex: "terrain/prop_camp_bomb_crate", shadow: true },
  pen: { tex: "terrain/prop_stake_post", tint: "wood_dark", shadow: true }, shrine_goblin: { tex: "terrain/prop_shrine_goblin", shadow: true, light: [160, 0xffd060, 0.8] },
  shrine_skeleton: { tex: "terrain/prop_shrine_skeleton", shadow: true, light: [160, 0x9fd0ff, 0.8] }, shrine_orc: { tex: "terrain/prop_shrine_orc", shadow: true, light: [160, 0xff6030, 0.8] },
  shrine_demon: { tex: "terrain/prop_shrine_demon", shadow: true, light: [160, 0xff7040, 0.8] }, shrine_dragonkin: { tex: "terrain/prop_shrine_dragonkin", shadow: true, light: [160, 0xffc050, 0.8] },
  shrine_troll: { tex: "terrain/prop_shrine_troll", shadow: true, light: [160, 0xa0e0a0, 0.8] },
  board: { tex: "terrain/prop_carving_0", tint: "wood", shadow: true }, quartermaster: { tex: "terrain/prop_lantern", shadow: true, light: [200, 0xffd080, 0.9] },
  sign: { tex: "terrain/prop_carving_1", tint: "wood", shadow: true }, cart: { tex: "terrain/prop_junk_heap", tint: "wood", scale: 0.8, shadow: true },
  puddle: { tex: "terrain/prop_puddle" }, tuft: { tex: "terrain/prop_weeds" }, reed: { tex: "terrain/prop_weeds" }, stone: { tex: "terrain/prop_boulder_0", tint: "stone", shadow: true },
  junk: { tex: "terrain/prop_junk_heap", tint: "iron", shadow: true }, bone_heap: { tex: "terrain/prop_bone_pile", tint: "bone" }, gravestone: { tex: "terrain/prop_headstone", tint: "stone", shadow: true },
  candles: { tex: "terrain/prop_candle", light: [120, 0xffe090, 0.7] }, coffin: { tex: "terrain/prop_coffin", tint: "wood_dark", shadow: true }, gibbet: { tex: "terrain/prop_chain", shadow: true },
  crypt_door: { tex: "terrain/prop_vault_door", tint: "stone", shadow: true }, urn: { tex: "terrain/prop_boulder_1", tint: "rust", scale: 0.6, shadow: true },
  brimstone_vent: { tex: "terrain/prop_crack", light: [160, 0xff6020, 0.9] }, contract_pillar: { tex: "terrain/prop_exit_pillar", tint: "stone", shadow: true },
  egg_clutch: { tex: "terrain/prop_boulder_1", scale: 0.8, shadow: true }, scale_pile: { tex: "terrain/prop_junk_heap", tint: "rust", shadow: true }, rune_stone: { tex: "terrain/prop_carving_2", tint: "stone", shadow: true, light: [120, 0xffb060, 0.6] },
  ice_spire: { tex: "terrain/prop_spike", tint: "smoke", scale: 1.6, shadow: true, light: [110, 0x9fd8ff, 0.6] },
};

/** Where the boss's flame and brazier take their color (WorldPainter._flame_color). */
const FLAME_COLORS = [0xff4c40, 0xff9a26, 0x73e659, 0x66a0ff];

export interface MinimapData {
  half: number;
  cell: number;
  open: [number, number][];
  gate: [number, number];
  places: { kind: string; x: number; y: number }[];
}

export class WorldPaint {
  readonly map: any;
  readonly region: any;
  readonly arena: boolean;
  private statics: PropView[] = [];
  private nextId = 1;
  private barrier: string;
  private solid = new Map<number, boolean>();
  private openCache: Map<number, boolean> | null = null;
  readonly area: AreaView;
  readonly art: WorldArt;
  readonly alive: WorldAlive;
  readonly life: WorldLife;

  constructor(map: any, private ambient = 0.88) {
    this.map = map;
    this.region = map.region;
    this.arena = !!map.arena;
    this.barrier = BARRIER_OF[String(this.region.theme)] ?? "trees";
    this.art = new WorldArt(map, this.region);
    this.alive = new WorldAlive(map, (k) => this.art.col(k));
    this.life = new WorldLife(map, this.alive.rng, (k) => this.art.col(k));
    this.area = this.makeArea();
    this.buildStatics();
  }

  /** The light of the outing's hour (WorldAlive.ambient): the area's ambient color follows the sim tick. */
  setTick(tick: number): void { this.area.ambientColor = this.alive.ambient(tick); }

  private color(key: string, fallback = 0x888888): any {
    const c = this.region.palette?.get?.(key);
    return c ?? { r: ((fallback >> 16) & 255) / 255, g: ((fallback >> 8) & 255) / 255, b: (fallback & 255) / 255 };
  }

  // --- the ground ---

  private kindAt(x: number, y: number): string {
    const h = Math.abs((Math.imul(x, 73856093) ^ Math.imul(y, 19349663)) | 0);
    const wx = ((h % 101) / 101 - 0.5) * GROUND_WOBBLE, wy = (((h >> 8) % 103) / 103 - 0.5) * GROUND_WOBBLE;
    return String(this.map.ground_at(new G.V2i(Math.trunc((x + 0.5) * CELL + wx), Math.trunc((y + 0.5) * CELL + wy))));
  }

  /** Ground tile (x, y) lies wholly in closed cells: nothing of the ground is drawn there, the barrier stands. */
  private tileSolid(x: number, y: number): boolean {
    const m = this.map;
    if (this.arena || m.open_cells.length === 0) return false;
    const key = (x + 4096) * 8192 + (y + 4096);
    const hit = this.solid.get(key);
    if (hit !== undefined) return hit;
    let solid = true;
    for (const [dx, dy] of [[0, 0], [CELL - 1, 0], [0, CELL - 1], [CELL - 1, CELL - 1]]) {
      if (m.is_open(new G.V2i(x * CELL + dx, y * CELL + dy))) { solid = false; break; }
    }
    this.solid.set(key, solid);
    return solid;
  }

  private swell(x: number, y: number): number { return (Math.abs((Math.imul(x, 73856093) ^ Math.imul(y, 19349663)) | 0) % 1001) / 500 - 1; }

  private groundColor(kind: string, x: number, y: number): number {
    const fx = x / 5, fy = y / 5, x0 = Math.floor(fx), y0 = Math.floor(fy);
    const sm = (t: number) => t * t * (3 - 2 * t);
    const tx = sm(fx - x0), ty = sm(fy - y0);
    const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
    const v = lerp(lerp(this.swell(x0, y0), this.swell(x0 + 1, y0), tx), lerp(this.swell(x0, y0 + 1), this.swell(x0 + 1, y0 + 1), tx), ty);
    const c = this.color(kind in VARIANTS ? kind : "mud");
    // lightened or darkened in broad swells so big patches breathe
    const mixTo = (ch: number) => (v > 0 ? ch + (1 - ch) * v * 0.12 : ch * (1 + v * 0.16));
    return tintOf({ r: mixTo(c.r), g: mixTo(c.g), b: mixTo(c.b) });
  }

  /** Pale ripples on the water cells of the chunk (WorldPainter._shimmer, still here: two strokes a cell, from the cell's own hash). */
  private waterOps(x0: number, y0: number, x1: number, y1: number): Op[] {
    const out: Op[] = [];
    if (this.arena) return out;
    const bone = this.art.col("bone");
    for (let cy = Math.floor(y0 / CELL); cy < Math.ceil(y1 / CELL); cy++) for (let cx = Math.floor(x0 / CELL); cx < Math.ceil(x1 / CELL); cx++) {
      if (this.tileSolid(cx, cy) || this.kindAt(cx, cy) !== "water") continue;
      for (let k = 0; k < 2; k++) {
        const o = Math.sin(hashCell(cx + k, cy) % 100 * 0.3), ax = cx * CELL + CELL * (0.2 + 0.3 * k) + o * 8, ay = cy * CELL + CELL * (0.35 + 0.3 * k);
        out.push({ t: "line", p: [ax, ay, ax + 26, ay], c: bone, w: 2, a: 0.25 + 0.15 * o });
      }
    }
    return out;
  }

  /** Where two kinds of ground meet, the one on top (moss over mud, mud over water) reaches over the border in a ragged tongue with a soft
   *  shadow under it, so patches have no straight seams (WorldPainter._edge, _edge_kept; flat color where Godot draws the cell picture). */
  private tongueOps(x0: number, y0: number, x1: number, y1: number): Op[] {
    const out: Op[] = [];
    if (this.arena) return out;
    const n = GROUND_EDGE_STEPS;
    for (let cy = Math.floor(y0 / CELL); cy < Math.ceil(y1 / CELL); cy++) for (let cx = Math.floor(x0 / CELL); cx < Math.ceil(x1 / CELL); cx++) {
      if (this.tileSolid(cx, cy)) continue;
      const here = this.kindAt(cx, cy);
      for (const [sx, sy] of [[1, 0], [0, 1]]) {
        const there = this.kindAt(cx + sx, cy + sy);
        if (there === here || this.tileSolid(cx + sx, cy + sy)) continue;
        const topA = GROUND_ORDER.indexOf(here) >= GROUND_ORDER.indexOf(there), top = topA ? here : there;
        const from = topA ? [cx, cy] : [cx + sx, cy + sy], dir = topA ? [sx, sy] : [-sx, -sy];
        const e0 = [(cx + sx) * CELL, (cy + sy) * CELL], along = [sy, sx], seed = Math.abs(cx * 9973 + cy * 7919 + sx * 31);
        const pts: number[] = [], back: number[] = [];
        for (let k = 0; k <= n; k++) pts.push(e0[0] + along[0] * CELL * k / n, e0[1] + along[1] * CELL * k / n);
        for (let k = n; k >= 0; k--) {
          let reach = GROUND_REACH * (0.35 + 0.65 * (Math.abs(seed * 31 + k * 977) % 89) / 89);
          if (k === 0 || k === n) reach *= 0.3;
          back.push(e0[0] + along[0] * CELL * k / n + dir[0] * reach, e0[1] + along[1] * CELL * k / n + dir[1] * reach);
        }
        const all = [...pts, ...back];
        const col = this.groundColor(top in VARIANTS ? top : "mud", from[0], from[1]);
        const flat = this.hillTint(col, from[0], from[1]);
        const c = this.color(top in VARIANTS ? top : "mud");
        const base = ((Math.round(c.r * 255) & 255) << 16) | ((Math.round(c.g * 255) & 255) << 8) | (Math.round(c.b * 255) & 255);
        void flat;
        const shade: number[] = []; for (let i = 0; i < all.length; i += 2) shade.push(all[i], all[i + 1] + 3);
        out.push({ t: "poly", p: shade, f: 0x000000, fa: 0.18 });
        out.push({ t: "poly", p: all, f: base, fa: 1 });
      }
    }
    return out;
  }

  /** The land's edge: its last 150 px sink into the dark, so the ground does not stop at a straight cut (WorldPainter._draw_land_edge). */
  private edgeOps(x0: number, y0: number, x1: number, y1: number): Op[] {
    const out: Op[] = [], h = this.map.half_px, FADE = 150, N = 6, void_ = this.art.col("void");
    if (x0 > -h + FADE && x1 < h - FADE && y0 > -h + FADE && y1 < h - FADE) return out;
    const rect = (ax: number, ay: number, bx: number, by: number, a: number) => {
      const l = Math.max(ax, x0), r = Math.min(bx, x1), t = Math.max(ay, y0), b = Math.min(by, y1);
      if (l < r && t < b) out.push({ t: "poly", p: [l, t, r, t, r, b, l, b], f: void_, fa: a });
    };
    const step = FADE / N;
    for (let i = 0; i < N; i++) {
      const a = 0.16 + (0.84 * (i + 1)) / N * 0.55, d = i * step; // darker toward the edge
      rect(-h - 400, -h - 400, -h + (N - i) * step * 0 + step * (N - i), h + 400, a / 2.2);
      rect(h - step * (N - i), -h - 400, h + 400, h + 400, a / 2.2);
      rect(-h - 400, -h - 400, h + 400, -h + step * (N - i), a / 2.2);
      rect(-h - 400, h - step * (N - i), h + 400, h + 400, a / 2.2);
    }
    return out;
  }

  /** Rolling hills lit by the world's one light (WorldPainter._hill_colors): slopes facing the upper left catch it, the others fall into shade. */
  private hillTint(tint: number, cx: number, cy: number): number {
    const lit = (hillLight(cx, cy) + hillLight(cx + 1, cy) + hillLight(cx + 1, cy + 1) + hillLight(cx, cy + 1)) / 4;
    return lit > 0 ? lighten(tint, lit * 0.14) : darken(tint, -lit * 0.3);
  }

  private unit(a: number, b: number): number { const v = Math.sin(a * 127 + b * 311 + 0.5) * 43758.5453; return v - Math.floor(v); }

  /** Ground clutter (WorldPainter._clutter_of): weeds, flowers, stones and bones gather in clumps on the kinds that grow them. */
  private clutterOf(x: number, y: number): { tex: string; tint: number; dx: number; dy: number; scale: number; anchor: [number, number] }[] {
    if (this.arena) return [];
    const CL: Record<string, [string, string][]> = {
      moss: [["prop_weeds", "reeds"], ["prop_weeds", "moss"], ["prop_flowers", "bone"]],
      rocks: [["prop_boulder_0", "stone"], ["prop_boulder_1", "stone"], ["prop_rubble", "rocks"]],
      mud: [["prop_weeds", "reeds"], ["prop_rubble", "rocks"]],
      midden: [["prop_bones", "bone"], ["prop_rubble", "rocks"], ["prop_junk_heap", "wood"]],
    };
    const kind = this.kindAt(x, y);
    const pieces = CL[kind];
    if (!pieces || this.tileSolid(x, y)) return [];
    const clump = this.unit(Math.trunc(x / 3), Math.trunc(y / 3)) * 0.6 + this.unit(x, y) * 0.4;
    if (clump < 0.5) return [];
    const n = 1 + Math.floor(this.unit(y, x) * 3);
    const out = [];
    for (let k = 0; k < n; k++) {
      const [prop, col] = pieces[Math.floor(this.unit(x + k, y - k) * pieces.length) % pieces.length];
      const c = this.color(col);
      const lift = (v: number) => Math.min(1, v + (1 - v) * 0.12);
      const t = { r: lift(c.r), g: lift(c.g), b: lift(c.b) };
      out.push({ tex: `terrain/${prop}`, tint: tintOf(t), dx: this.unit(x * 7 + k, y) * CELL, dy: this.unit(x, y * 5 + k) * CELL, scale: 0.8 + 0.6 * this.unit(k, x + y), anchor: PROP_ANCHOR[`terrain/${prop}`] ?? [0.5, 0.9] });
    }
    return out;
  }

  private makeArea(): AreaView {
    const m = this.map;
    const half = m.half_px;
    const walls: AreaView["walls"] = [];
    const textures = new Set<string>();
    for (const k of Object.keys(VARIANTS)) for (let i = 0; i < VARIANTS[k]; i++) textures.add(`terrain/ground_${k}_${i}`);
    const barrierKind = BARRIER_COLOR[this.barrier] ?? "moss";
    const dark = (t: number) => mix(t, 0.5);
    return {
      key: `world:${this.region.id}:${m.seed_value}:${m.arena}`,
      halfWidth: half + 160,
      halfHeight: half + 60,
      theme: ({ crypt: "scrapmoor", warcamp: "warcamp", graveyard: "graveyard", troll_caverns: "troll", ember_forge: "ember", dragons_roost: "roost" } as any)[String(this.region.theme)] ?? "plain",
      ambient: this.ambient,
      ambientColor: this.alive.ambient(0),
      groundOps: (x0, y0, x1, y1) => [...this.tongueOps(x0, y0, x1, y1), ...this.waterOps(x0, y0, x1, y1), ...this.art.groundOps(x0, y0, x1, y1), ...this.edgeOps(x0, y0, x1, y1)],
      floorTiles: [],
      floorTint: 0xffffff,
      walls,
      groundTextures: [...textures],
      ground: {
        cell: CELL,
        clutter: (cx: number, cy: number) => this.clutterOf(cx, cy),
        at: (cx: number, cy: number) => {
          const lim = Math.ceil(half / CELL);
          if (cx < -lim || cx >= lim || cy < -lim || cy >= lim) return { tex: `terrain/ground_${barrierKind}_0`, tint: 0x0b0d08 };
          if (this.tileSolid(cx, cy)) {
            // The barrier mass (water, trees, rock) of the closed cells, darker than the ground.
            const c = this.color(barrierKind === "rocks" ? "rocks" : barrierKind);
            const vi = hashCell(cx, cy) % VARIANTS[barrierKind];
            return { tex: `terrain/ground_${barrierKind}_${vi}`, tint: dark(tintOf(c)) };
          }
          const kind = this.arena ? (cx * cx + cy * cy < (half / CELL) * 0.36 * (half / CELL) ? "midden" : "mud") : this.kindAt(cx, cy);
          const key = kind in VARIANTS ? kind : "mud";
          const vi = (hashCell(cx, cy) >>> 16) % VARIANTS[key];
          return { tex: `terrain/ground_${key}_${vi}`, tint: key === "water" ? this.groundColor(key, cx, cy) : this.hillTint(this.groundColor(key, cx, cy), cx, cy) };
        },
      },
    };
  }

  // --- props ---

  private addStatic(p: Omit<PropView, "id">): void { this.statics.push({ id: this.nextId++, ...p }); }

  private decorProp(d: any): void {
    const kind = String(d.get("kind"));
    const pos = d.get("pos");
    if (kind === "castle_gate") return; // the vector gate (world_marks.ts drawCastleGate) stands there
    const info = DECOR[kind];
    if (!info || VECTOR_DECOR.has(kind)) return; // vector dressing is drawn by WorldArt.standing
    this.addStatic({ x: pos.x * 100, y: pos.y * 100, texture: info.tex, tint: info.tint ? this.propTint(info.tint) : undefined, scale: info.scale ?? 1, shadow: info.shadow, anchor: PROP_ANCHOR[info.tex] ?? [0.5, 0.95], light: info.light ? { radius: info.light[0], color: info.light[1], intensity: info.light[2] } : undefined });
  }

  /** A palette color as the multiplier over a white-grey prop picture. */
  private propTint(key: string): number {
    const c = this.color(key);
    const k = (v: number) => Math.round(Math.min(1, v / 0.75) * 255);
    return (k(c.r) << 16) | (k(c.g) << 8) | k(c.b);
  }

  /** The castle's south gate: an arch with towers either side, and a torch at each post. */
  private gateProps(pos: any): void {
    const half = this.map.half_px;
    const y = (half - 20) * 100;
    this.addStatic({ x: pos.x * 100, y, texture: "terrain/prop_gate_arch", tint: this.propTint("stone"), scale: 1.2, shadow: true, anchor: [0.5, 0.95] });
    for (const dx of [-210, 210]) this.addStatic({ x: (pos.x + dx) * 100, y, texture: "terrain/prop_torch", shadow: true, anchor: [0.5, 0.95], light: { radius: 220, color: 0xffa840, intensity: 1 } });
  }

  private obstacleProps(o: any): void {
    const kind = String(o.get("kind"));
    const r = o.get("rect");
    const cx = r.position.x + r.size.x / 2, cy = r.position.y + r.size.y / 2;
    const tex = ({ post: "terrain/prop_stake_post", wagon: "terrain/prop_junk_heap", boat: "terrain/prop_junk_heap", reeds: "terrain/prop_weeds", crates: "terrain/prop_camp_barrel" } as any)[kind];
    if (tex) { this.addStatic({ x: cx * 100, y: (r.position.y + r.size.y) * 100, texture: tex, shadow: kind !== "reeds", anchor: [0.5, 0.9], scale: kind === "wagon" ? 0.9 : 1 }); return; }
    // wild: a wall of stone along the rect (the sim stops the party there), pieces at 90 px
    const long = Math.max(r.size.x, r.size.y), n = Math.max(1, Math.round(long / 90));
    for (let i = 0; i < n; i++) {
      const t = (i + 0.5) / n;
      const px = r.size.x >= r.size.y ? r.position.x + r.size.x * t : cx, py = r.size.x >= r.size.y ? cy : r.position.y + r.size.y * t;
      this.addStatic({ x: px * 100, y: (py + 30) * 100, texture: `terrain/prop_boulder_${(hashCell(px | 0, py | 0) >>> 3) & 1}`, tint: this.propTint(BARRIER_COLOR[this.barrier] ?? "rocks"), shadow: true, anchor: [0.5, 0.9], scale: 1.1 });
    }
  }

  private buildStatics(): void {
    const m = this.map;
    for (const o of m.obstacles) this.obstacleProps(o);
    for (const d of m.decor) this.decorProp(d);
    // Wayside shrines (the outpost's and one or two by the roads): the race's shrine picture, a little taller than a fighter, with its small light.
    for (const w of this.art.shrines) {
      const info = DECOR[w.kind];
      if (info) this.addStatic({ x: w.x * 100, y: w.y * 100, texture: info.tex, scale: 1.45, shadow: true, shadowR: 32, shadowH: 60, anchor: PROP_ANCHOR[info.tex] ?? [0.5, 0.95], light: info.light ? { radius: info.light[0], color: info.light[1], intensity: info.light[2] } : undefined });
    }
    // Where the stakes' gate and the crypt's mouth show the picture too (the vectors stand behind them).
    if (!this.arena) {
      const cm = m.crypt_gate, rg = m.region_gate;
      if (cm && (cm.x !== 0 || cm.y !== 0)) this.addStatic({ x: cm.x * 100, y: (cm.y + 14) * 100, texture: "terrain/prop_cave_mouth", tint: this.propTint("stone"), scale: 1.7, anchor: [0.5, 0.92] });
      if (rg && (rg.x !== 0 || rg.y !== 0)) for (const sx of [-1, 1]) {
        this.addStatic({ x: (rg.x + sx * 92) * 100, y: (rg.y - 6) * 100, texture: "terrain/prop_stake_post", tint: this.propTint("wood_dark"), scale: 1.6, anchor: PROP_ANCHOR["terrain/prop_stake_post"] ?? [0.5, 0.95], shadow: true });
        this.addStatic({ x: (rg.x + sx * 72) * 100, y: (rg.y + 4) * 100, texture: "terrain/prop_stake_post", tint: this.propTint("wood"), scale: 2, anchor: PROP_ANCHOR["terrain/prop_stake_post"] ?? [0.5, 0.95], shadow: true });
        this.addStatic({ x: (rg.x + sx * 98) * 100, y: (rg.y + 12) * 100, texture: "terrain/prop_boulder_1", tint: this.propTint("rocks"), scale: 1.4, anchor: [0.5, 0.9], shadow: true });
      }
      const sp = m.spring;
      if (sp && (sp.x !== 0 || sp.y !== 0)) {
        // The pond's rim rocks (the back half stands behind the water, the front half before it) and reeds.
        for (let k = 0; k < 12; k++) {
          const a = k < 6 ? Math.PI + (Math.PI * 2 * (k + 0.5)) / 12 : (Math.PI * 2 * (k - 6 + 0.5)) / 12;
          this.addStatic({ x: (sp.x + Math.cos(a) * 130) * 100, y: (sp.y + (Math.sin(a) * 64) / 0.8) * 100, texture: `terrain/prop_boulder_${k % 2}`, tint: this.propTint("rocks"), scale: 1.2 + 0.3 * (k % 3), anchor: [0.5, 0.9], shadow: true });
        }
        for (let k = 0; k < 3; k++) this.addStatic({ x: (sp.x - 150 + k * 14) * 100, y: (sp.y + 10 - k * 6) * 100, texture: "terrain/prop_weeds", tint: this.propTint("reeds"), scale: 2, anchor: [0.5, 0.9] });
      }
    }
  }

  /** The kept vector pieces of the marks (they flicker, so they are made again every few ticks), by id. */
  private markKept = new Map<number, { tick: number; prop: PropView }>();

  private mark(id: number, x: number, y: number, tick: number, draw: (pen: Pen) => { shadowR: number; shadowH: number; light?: { radius: number; color: number } }, light = 0.8): PropView {
    const hit = this.markKept.get(id);
    if (hit && tick - hit.tick < 3) return hit.prop;
    const pen = new Pen((k) => this.art.col(k), tick);
    const meta = draw(pen);
    const prop: PropView = { id, x: x * 100, y: y * 100, texture: "", ops: pen.ops, shadow: meta.shadowR > 0, shadowR: meta.shadowR, shadowH: meta.shadowH, light: meta.light ? { radius: meta.light.radius, color: meta.light.color, intensity: light } : undefined };
    this.markKept.set(id, { tick, prop });
    return prop;
  }

  /** Every prop this tick: the static ones, the standing set pieces and landmarks near the player (px, py in px), plus what the runner changes (chests, braziers, flames). */
  props(runner: any, px = 0, py = 0, tick = 0): PropView[] {
    const m = this.map;
    const out = this.statics.slice();
    let id = 10000;
    const near = (x: number, y: number, mx = 0) => Math.abs(x - px) < 820 + mx && Math.abs(y - py) < 640;
    out.push(...this.art.standing(px, py, tick), ...this.life.props(tick));
    m.camps.forEach((camp: any, k: number) => {
      const st = runner.camps[k]?.get?.("chest") ?? 0;
      if (st === 0) return; // none: no chest yet
      const chest = camp.get("chest");
      const opened = st === 2 || st === 3;
      if (st === 3) return;
      out.push({ id: id++, x: chest.x * 100, y: (chest.y + 14) * 100, texture: opened ? "terrain/chest_open" : "terrain/chest_closed", scale: camp.$has("boss") || camp.$has("god") ? 0.5 : 0.36, shadow: true, anchor: [0.5, 0.8], light: opened ? undefined : { radius: 110, color: 0xffd060, intensity: 0.8 } });
    });
    const beaten: string[] = runner.beaten ?? [];
    const bosses: string[] = this.region.boss_camps ?? [];
    if (!this.arena) {
      const mk = (key: string, pos: any, dy: number, draw: (p: Pen) => any, mx = 0) => { if (pos && (pos.x !== 0 || pos.y !== 0) && near(pos.x, pos.y, mx)) out.push(this.mark(60000 + key.charCodeAt(0) * 7 + key.length, pos.x, pos.y + dy, tick, draw)); };
      mk("mast", m.mast, 30, drawMast);
      mk("crypt", m.crypt_gate, 30, drawCrypt, 120);
      mk("hoard", m.hoard_gate, 30, (p) => drawHoard(p, runner.hoard_gate_open?.() ?? false), 120);
      mk("gate", m.region_gate, 0, drawStakeGate, 120);
      const gx = m.gate.x, gy = m.half_px - 24;
      if (near(gx, gy, 300)) out.push(this.mark(60100, gx, gy, tick, (p) => drawCastleGate(p, m.cell_px / 2)));
    } else if (near(m.gate.x, m.gate.y, 100)) out.push(this.mark(60101, m.gate.x, m.gate.y, tick, drawPortal, 0.8));
    m.braziers.forEach((b: any, i: number) => {
      if (!near(b.x, b.y)) return;
      const lit = i < bosses.length && beaten.includes(bosses[i]);
      out.push(this.mark(61000 + i, b.x, b.y + 20, tick, (p) => drawBrazier(p, i, lit ? this.art.col(flameKey(bosses[i])) : null), 1));
    });
    m.flames.forEach((f: any, i: number) => {
      if (!near(f.x, f.y) || i >= bosses.length || !beaten.includes(bosses[i])) return;
      const ready = typeof runner.flame_ready === "function" ? runner.flame_ready(i) : false;
      out.push(this.mark(62000 + i, f.x, f.y + 20, tick, (p) => drawFlame(p, i, this.art.col(flameKey(bosses[i]))), ready ? 1 : 0.6));
    });
    if (this.markKept.size > 200) for (const [k, v] of this.markKept) if (tick - v.tick > 60) this.markKept.delete(k);
    return out;
  }

  private artTick = -1;
  private artFloor: Op[] = [];
  private artAir: Op[] = [];

  /** The tick's floor and air art: a beaten boss's flame ring, the arena portal's ring, the yards' floors and airs, fireflies and rain. Made once a tick, kept for the frames of it. */
  private makeArt(runner: any, px: number, py: number, tick: number): void {
    if (tick === this.artTick) return;
    this.artTick = tick;
    const pen = new Pen((k) => this.art.col(k), tick), m = this.map;
    const beaten: string[] = runner.beaten ?? [], bosses: string[] = this.region.boss_camps ?? [];
    if (!this.arena) m.flames.forEach((f: any, i: number) => {
      if (i < bosses.length && beaten.includes(bosses[i]) && Math.abs(f.x - px) < 900 && Math.abs(f.y - py) < 700) flameRing(pen, f.x, f.y + 20, i, this.art.col(flameKey(bosses[i])), typeof runner.flame_ready === "function" && runner.flame_ready(i));
    });
    else portalRing(pen, m.gate.x, m.gate.y + 10);
    const yards = yardOps(new YardCtx((k) => this.art.col(k), tick, runner.sim, runner, m, px, py));
    this.artFloor = [...pen.ops, ...yards.floor];
    this.artAir = [...this.alive.weather(tick, px, py * 0.8), ...yards.air];
  }

  floorOps(runner: any, px: number, py: number, tick: number): Op[] { this.makeArt(runner, px, py, tick); return this.artFloor; }

  /** What floats over the world: yard air, fireflies at dusk, rain in a rainy seed (WorldAlive.weather), around the player. */
  airOps(runner: any, px: number, py: number, tick: number): Op[] { this.makeArt(runner, px, py, tick); return this.artAir; }

  /** What the minimap draws. */
  minimap(): MinimapData {
    const m = this.map;
    const open: [number, number][] = m.open_cells.map((c: any) => [c.x, c.y]);
    const places = m.camps.map((c: any, k: number) => ({ kind: c.$has("boss") || c.$has("god") ? "boss" : c.get("hard") ? "hard" : "camp", x: c.get("center").x, y: c.get("center").y, k }));
    places.push({ kind: "mast", ...m.mast }, { kind: "crypt", ...m.crypt_gate }, { kind: "hoard", ...m.hoard_gate });
    m.braziers.forEach((b: any) => places.push({ kind: "brazier", x: b.x, y: b.y }));
    return { half: m.half_px, cell: m.cell_px, open, gate: [m.gate.x, m.gate.y], places };
  }
}

export { num as colorNum };
