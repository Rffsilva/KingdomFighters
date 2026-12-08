// The Training Room's arena floor and set dressing, ported from ArenaView (_draw_floor, platform_cells, _arena_pillars, _draw_pillar,
// _draw_pillar_light, _draw_ritual_circle): flagstones in soft patches of lighter and darker stone, a raised basalt platform for the duel lane with
// steps down to the flags, light of grace pooling at the center, a ring of runes, stone pillars and braziers along the edge, mist and a shaded foot
// at the wall. View-side only: pillars are not walls in the sim.
import { Container, Graphics } from "pixi.js";
import type { AreaView, GroundView, SceneryBuild } from "../client/contract";
import { drawSteps } from "../client/steps";
import { darken, lighten } from "../client/dungeon_dress";
import { STYLE, Y_SCALE } from "../client/style";
import { hashCell } from "./world_paint";

const CELL = 80, PATCH = 0.18, DARKEN = 0.12, LANE_HALF_ROWS = 2, PLATFORM_INSET = 2, PLATFORM_MIN = 8, PLATFORM_HEIGHT = 14, PLATFORM_TINT = 0.08, PLATFORM_FACE_DARK = 0.22;
const PILLAR_GAP = 40, PILLAR_WIDTH = 34, PILLAR_HEIGHT = 150, BRAZIER_HEIGHT = 46, PILLAR_LIFT = 0.18, PILLAR_LIGHT = 210, WALL_SHADE = 26;
const TONES: number[] = [STYLE.stoneDark, STYLE.stone, STYLE.stoneLight];
const tint = (c: number, f: number): number => { const k = (v: number) => Math.max(0, Math.min(255, Math.round(v * f))); return (k((c >> 16) & 255) << 16) | (k((c >> 8) & 255) << 8) | k(c & 255); };

/** The fighting platform's cells in a floor of nx by ny cells: [first column, first row, columns, rows], or null when the arena is too small. */
export function platformCells(nx: number, ny: number): [number, number, number, number] | null {
  if (nx < PLATFORM_MIN || ny < LANE_HALF_ROWS * 2 + 3) return null;
  return [PLATFORM_INSET, Math.floor(ny / 2) - LANE_HALF_ROWS, nx - PLATFORM_INSET * 2, LANE_HALF_ROWS * 2 + 1];
}

/** Where the pillars and braziers stand (px, sim plane) and whether each is a brazier. */
export function pillarSpots(hw: number, hh: number): { x: number; y: number; brazier: boolean }[] {
  const g = PILLAR_GAP;
  return [[-hw + g, -hh + g, false], [hw - g, -hh + g, false], [-hw / 3, -hh + g, true], [hw / 3, -hh + g, true],
    [-hw + g, 0, true], [hw - g, 0, true], [-hw + g, hh - g / 2, false], [hw - g, hh - g / 2, false]].map(([x, y, b]) => ({ x: x as number, y: y as number, brazier: b as boolean }));
}

/** The flagstone floor of an arena `hw` by `hh` px (half sizes), the duel lane a raised platform. */
export function trainingGround(hw: number, hh: number): GroundView {
  const nx = Math.ceil((2 * hw) / CELL), ny = Math.ceil((2 * hh) / CELL);
  const c0x = -Math.floor(nx / 2), c0y = -Math.floor(ny / 2);
  const plat = platformCells(nx, ny);
  const onPlat = (i: number, j: number) => !!plat && i >= plat[0] && j >= plat[1] && i < plat[0] + plat[2] && j < plat[1] + plat[3];
  const inside = (i: number, j: number) => i >= 0 && j >= 0 && i < nx && j < ny;
  const baseOf = (i: number, j: number): number => {
    const patch = Math.sin(i * 0.37 + j * 0.21) * 0.6 + Math.sin(i * 0.13 - j * 0.29 + 1.7) * 0.4;
    let c = TONES[Math.abs((i * 73856093) ^ (j * 19349663)) % 3];
    c = patch > 0 ? lighten(c, patch * PATCH) : darken(c, -patch * PATCH);
    return onPlat(i, j) ? lighten(c, PLATFORM_TINT) : c;
  };
  // The floor art is a light picture multiplied by the tint, so the style's dark stones are lifted to it.
  const lift = (c: number) => tint(darken(c, DARKEN), 1 / 0.72);
  return {
    cell: CELL,
    at: (cx, cy) => {
      const i = cx - c0x, j = cy - c0y;
      if (!inside(i, j)) return { tex: "terrain/floor_slab_0", tint: STYLE.voidColor };
      const h = hashCell(cx, cy);
      return { tex: `terrain/floor_slab_${(h >>> 16) % 3}`, tint: lift(baseOf(i, j)) };
    },
    decorate: (box, cx0, cy0, n) => {
      if (!plat) return;
      const g = new Graphics();
      drawSteps(g, cx0, cy0, cx0 + n, cy0 + n, CELL, (x, y) => { const i = x - c0x, j = y - c0y; return inside(i, j) ? (onPlat(i, j) ? 1 : 0) : null; },
        (x, y) => [x * CELL, y * CELL * Y_SCALE], PLATFORM_HEIGHT, (x, y) => darken(baseOf(x - c0x, y - c0y), DARKEN + PLATFORM_FACE_DARK));
      box.addChild(g);
    },
  };
}

function ritualCircle(g: Graphics): void {
  const gold = { color: STYLE.grace, alpha: 0.16 };
  g.ellipse(0, 0, 150, 150 * Y_SCALE).stroke({ ...gold, width: 3 });
  g.ellipse(0, 0, 132, 132 * Y_SCALE).stroke({ ...gold, width: 1.5 });
  for (let k = 0; k < 20; k++) {
    const a = (Math.PI * 2 * k) / 20, dx = Math.cos(a), dy = Math.sin(a) * Y_SCALE, r2 = k % 2 === 0 ? 147 : 141;
    g.moveTo(dx * 135, dy * 135).lineTo(dx * r2, dy * r2).stroke({ ...gold, width: 2 });
  }
  const star: number[] = [];
  for (let k = 0; k < 6; k++) { const a = -Math.PI / 2 + (Math.PI * 2 * ((k * 2) % 5)) / 5; star.push(Math.cos(a) * 128, Math.sin(a) * 128 * Y_SCALE); }
  g.poly(star, false).stroke({ color: STYLE.grace, alpha: 0.1, width: 2 });
}

function drawPillar(g: Graphics, x: number, y: number, brazier: boolean, t: number): void {
  const w = PILLAR_WIDTH * (brazier ? 0.6 : 1), h = brazier ? BRAZIER_HEIGHT : PILLAR_HEIGHT, fy = y * Y_SCALE, face = lighten(STYLE.stoneLight, PILLAR_LIFT);
  g.ellipse(x + h * 0.18, fy, w * 0.75 + h * 0.12, (w * 0.75 + h * 0.12) * Y_SCALE * 0.7).fill({ color: STYLE.ink, alpha: 0.2 });
  g.ellipse(x, fy, w * 1.1, w * 1.1 * Y_SCALE).fill({ color: STYLE.ink, alpha: 0.45 });
  const parts: [number, number, number, number][] = [[-w * 0.7, -12, w * 1.4, 12], [-w / 2, -h, w, h - 12], [-w * 0.7, -h - 10, w * 1.4, 10]];
  for (const [rx, ry, rw, rh] of parts) {
    g.rect(x + rx, fy + ry, rw, rh).fill(face);
    g.rect(x + rx + rw * 0.72, fy + ry, rw * 0.28, rh).fill({ color: STYLE.ink, alpha: 0.28 });
    g.rect(x + rx, fy + ry, rw, rh).stroke({ color: STYLE.ink, width: 2 });
  }
  if (!brazier) return;
  const top = fy - h - 10, flick = Math.sin(t * 22 + x) * 3;
  g.poly([x - 16, top, x + 16, top, x + 12, top - 10, x - 12, top - 10]).fill(STYLE.ink);
  for (let k = 0; k < 3; k++) g.circle(x, top - 18, 46 - k * 12).fill({ color: STYLE.grace, alpha: 0.06 + 0.04 * k });
  g.poly([x - 11, top - 10, x - 5, top - 32 - flick, x + 1, top - 22, x + 6, top - 36 + flick, x + 11, top - 10]).fill(0xefa13f);
  g.poly([x - 5, top - 10, x, top - 24 + flick, x + 5, top - 10]).fill(STYLE.gracePale);
}

/** The ritual circle, the center's glow, the braziers' light on the floor, the mist and the wall's shaded foot; the pillars stand sorted with the fighters. */
export function trainingScenery(hw: number, hh: number): NonNullable<AreaView["scenery"]> {
  return {
    build(): SceneryBuild {
      const ground = new Container(), g = new Graphics();
      ground.addChild(g);
      for (let k = 0; k < 16; k++) g.ellipse(0, 0, 80 + k * 30, (80 + k * 30) * Y_SCALE).fill({ color: STYLE.grace, alpha: 0.014 });
      ritualCircle(g);
      const spots = pillarSpots(hw, hh);
      for (const s of spots) if (s.brazier) for (let k = 0; k < 6; k++) { const r = PILLAR_LIGHT * (1 - 0.15 * k); g.ellipse(s.x, s.y * Y_SCALE + 10, r, r * Y_SCALE).fill({ color: STYLE.grace, alpha: 0.035 }); }
      const ring = [-hw, -hh * Y_SCALE, hw, -hh * Y_SCALE, hw, hh * Y_SCALE, -hw, hh * Y_SCALE];
      for (let k = 0; k < 4; k++) g.poly(ring, true).stroke({ color: STYLE.voidColor, alpha: 0.35, width: 40 - k * 9 });
      g.poly(ring, true).stroke({ color: STYLE.ink, alpha: 0.5, width: WALL_SHADE });
      g.poly(ring, true).stroke({ color: STYLE.stoneLight, alpha: 0.55, width: 3 });
      const props = spots.map((s) => { const pg = new Graphics(); return { y: s.y, node: pg as Container, s, pg }; });
      const draw = (t: number) => { for (const p of props) { p.pg.clear(); drawPillar(p.pg, p.s.x, p.s.y, p.s.brazier, t); } };
      draw(0);
      return { ground, props: props.map(({ y, node }) => ({ y, node })), tick: draw };
    },
  };
}
