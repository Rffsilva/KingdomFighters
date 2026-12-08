// The castle's standing structures, ported from CourtyardOutside.props (the curtain wall, corner towers, trees past the moat, the bridge's rails),
// CourtyardKeep.props (back wall, side walls, wings, arch), CourtyardPlaces (Tavern, Cookhouse, Clock tower, Barracks, Herald's tower, sally port,
// the Descent), the great gate, the Open World gate, the well and the forge. Each piece is drawn once onto a Layer and sorted by its foot y (px).
import { Graphics } from "pixi.js";
import { Layer, at, darken, lighten, noise, offsetOutline, pal, toRect, type P, type R } from "./courtyard_kit";
import { insideCastle, onRoad, planOf, type Plan } from "./courtyard_ground";
import { Parts, TOWER_W } from "./courtyard_parts";

export type Add = (y: number, draw: (L: Layer) => void) => void;

const WALL_T = 44, WALL_H = 86, TOOTH_W = 15, TOOTH_H = 13, TOOTH_STEP = 26, TOWER_H = 156;
const MOAT_INNER = 46, MOAT_WIDTH = 96, MOAT_GATE_DEPTH = 95, BRIDGE_HALF = 62, TREE_SPACING = 150;
const SIDE_H = 150, BACK_H = 204, WING_H = 76, WING_ROOF = 52, WINDOW_X = [-215, 0, 215], WINDOW_SILL = 130, ARCH_THICK = 24, ARCH_SPRING = 112;
const TAVERN_BASE = 24, TAVERN_WALL = 78, TAVERN_ROOF = 48, BARRACKS_BASE = 22, BARRACKS_WALL = 86, BARRACKS_ROOF = 46, CLOCK_WING = 66, CLOCK_TOWER_WALL = 168, CLOCK_TOWER_ROOF = 64;
const HERALD_W = 124, HERALD_BODY = 150, HERALD_BALCONY = 92, PORT_WALL = 108, DESCENT_WALL = 124, GREAT_GATE_H = 104;
const GATE_TOWER_H = 214, LINTEL_LOW = 128, LINTEL_HIGH = 168, FORGE_H = 64, CHIMNEY_H = 150;

export const DOOR_LOOKS: Record<string, { label: string; frame: number; board: number; trim: number; flame: number; icon: string }> = {
  arena: { label: "SURVIVE", frame: 0x8a7050, board: 0x7a2a2c, trim: 0xe8b84a, flame: 0xe8b84a, icon: "swords" },
  dungeon: { label: "DUNGEON", frame: 0x3a3341, board: 0x1f1c24, trim: 0x6f9a4a, flame: 0x7bc65a, icon: "skull" },
  online: { label: "ONLINE", frame: 0xa8b4c8, board: 0x2f5f9a, trim: 0xecdfc4, flame: 0x8fd3e8, icon: "globe" },
};
const OPEN_WORLD_LOOK = { label: "OPEN WORLD", frame: 0x8a7a5a, board: 0x3a5a32, trim: 0xe8d08a, flame: 0xe8b84a, icon: "road" };

const rectP = (x: number, y: number, w: number, h: number): P[] => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];
const foots = (r: R): [P, P] => [at(r.x, r.y + r.h), at(r.x + r.w, r.y + r.h)];

export function buildCastle(layout: any, parts: Parts, add: Add, opts: { hallClosed?: boolean; openWorldOpen?: boolean } = {}): Plan {
  const pl = planOf(layout), p = pal(), b = pl.bounds, step = layout.cut_step as number;
  // --- The curtain wall on the outline's stepped cuts, the corner towers ---
  for (const r of pl.cuts) {
    if (r.w <= 0 || r.h <= 0) continue;
    let w: R | null = null, side = "";
    if (r.h <= step + 1 && r.w > step) { if (r.x <= b.x) { w = { x: r.x + r.w - WALL_T, y: r.y, w: WALL_T, h: r.h }; side = "west"; } else { w = { x: r.x, y: r.y, w: WALL_T, h: r.h }; side = "east"; } }
    else if (r.w <= step + 1 && r.h > step) { if (r.y <= b.y) { w = { x: r.x, y: r.y + r.h - WALL_T, w: r.w, h: WALL_T }; side = "north"; } else { w = { x: r.x, y: r.y, w: r.w, h: WALL_T }; side = "south"; } }
    if (!w) continue;
    const wall = w, sd = side;
    add(wall.y + wall.h, (L) => curtainWall(L, parts, wall, sd));
  }
  pl.outline.forEach((v, i) => {
    if (i === 7 || i === 8) return;
    add(Math.trunc(v[1] + 8), (L) => { const foot = at(v[0], v[1]); L.cast(foot, TOWER_W * 0.6 * 0.93, TOWER_H * 0.5); parts.tower(L, foot, 84, TOWER_H, i * 37); });
  });
  // --- Trees past the moat: along its far bank, thicker in the corners, none on the road ---
  const ring = offsetOutline(pl.outline, MOAT_INNER + MOAT_WIDTH + 70), grown = offsetOutline(pl.outline, MOAT_INNER + MOAT_WIDTH + 24);
  let seed = 0;
  const plant = (q: P, pine: boolean, sd: number) => add(Math.trunc(q[1]), (L) => (pine ? parts.pine(L, at(q[0], q[1]), sd) : parts.tree(L, at(q[0], q[1]), sd)));
  for (let i = 0; i < ring.length; i++) {
    const a = ring[i], c = ring[(i + 1) % ring.length], steps = Math.trunc(Math.hypot(c[0] - a[0], c[1] - a[1]) / TREE_SPACING), len = Math.hypot(c[0] - a[0], c[1] - a[1]) || 1;
    for (let k = 0; k < steps; k++) {
      seed++;
      const t = (k + 0.5) / steps, off = (noise(seed) - 0.5) * 120, q: P = [a[0] + (c[0] - a[0]) * t + (-(c[1] - a[1]) / len) * off, a[1] + (c[1] - a[1]) * t + ((c[0] - a[0]) / len) * off];
      if (onRoad(pl, q) || (Math.abs(q[0]) < 130 && q[1] > 960) || q[1] > b.y + b.h + 230 || Math.abs(q[0]) > b.x + b.w + 260 || q[1] < b.y - 230) continue;
      plant(q, seed % 3 === 0, seed);
    }
  }
  for (const corner of [[1250, -900], [-1250, -900], [1300, 900], [-1300, 900], [0, -1020]]) {
    for (let k = 0; k < 5; k++) {
      seed++;
      const q: P = [corner[0] + (noise(seed) - 0.5) * 260, corner[1] + (noise(seed + 99) - 0.5) * 200];
      if (insideCastle(pl, q, MOAT_INNER + MOAT_WIDTH + 24, grown)) continue;
      plant(q, seed % 2 === 0, seed);
    }
  }
  // --- The bridge's rails and posts ---
  const g = pl.gate;
  for (const side of [-1, 1]) {
    const x = side * (BRIDGE_HALF - 3), y0 = g.y + g.h - 2, y1 = g.y + g.h + MOAT_GATE_DEPTH + 8;
    add(Math.trunc(y1), (L) => {
      const fa = at(x, y0), fb = at(x, y1);
      L.beam([fa[0], fa[1] - 34], [fb[0], fb[1] - 34], p.wood, 6, "prop_wood_face");
      L.beam([fa[0], fa[1] - 18], [fb[0], fb[1] - 18], p.wood_dark, 5, "prop_wood_face");
      for (let k = 0; k <= 5; k++) { const f: P = [fa[0] + ((fb[0] - fa[0]) * k) / 5, fa[1] + ((fb[1] - fa[1]) * k) / 5]; L.beam(f, [f[0], f[1] - 40], p.wood_dark, 7, "prop_wood_face"); }
    });
  }
  keep(layout, pl, parts, add, !!opts.hallClosed);
  places(layout, pl, parts, add);
  // The great hall's stations: the dais with the throne, two braziers, the roll lectern (the table is the Kingdom's, drawn by castle_growth.ts).
  const hall = pl.hall;
  add(hall.y + 1, (L) => { const foot = at(0, hall.y + 14); L.cast([foot[0], foot[1] + 26], 96, 70, 0.6); L.castle("throne_long", foot, [114, 129]); });
  for (const bx of [-150, 215]) add(hall.y + 60, (L) => { const s = at(bx, hall.y + 60); L.cast(s, 14, 40, 0.8); L.castle("brazier", s, [18, 58]); });
  const roll = toRect(layout.roll);
  add(roll.y + roll.h, (L) => { const s = at(roll.x + roll.w / 2, roll.y + roll.h / 2 + roll.h * 0.4); L.cast(s, 28, 26, 0.7); L.castle("lectern", s, [39, 68]); });
  const w = toRect(layout.well);
  add(w.y + w.h, (L) => parts.well(L, w));
  const f = toRect(layout.forge);
  add(f.y + f.h, (L) => forge(L, parts, f));
  add(g.y + g.h + 0.01, (L) => openWorldGate(L, parts, layout, pl, !!opts.openWorldOpen));
  return pl;
}

/** One block of the curtain wall: cut stone with its teeth on the outer edge. */
function curtainWall(L: Layer, parts: Parts, w: R, side: string): void {
  const p = pal();
  L.block(w, WALL_H, p.keep_light, p.keep_stone, 1.5);
  const a = at(w.x, w.y), bb = at(w.x + w.w, w.y), d = at(w.x, w.y + w.h);
  if (side === "north") parts.merlons(L, a[0], bb[0], a[1] - WALL_H);
  else if (side === "south") parts.merlons(L, a[0], bb[0], d[1] - WALL_H);
  else {
    const x = side === "west" ? a[0] + 2 : bb[0] - TOOTH_W - 2;
    let k = 0;
    for (let y = a[1] - WALL_H + 4; y < d[1] - WALL_H - 4; y += TOOTH_STEP, k++) L.faceStone({ x, y: y - TOOTH_H * 0.5, w: TOOTH_W, h: TOOTH_H }, p.keep_stone, k);
  }
}

// --- The keep ---
function keep(layout: any, pl: Plan, parts: Parts, add: Add, hallClosed: boolean): void {
  const p = pal(), k = pl.keep, t = pl.keepWall;
  const back: R = { x: k.x, y: k.y - t - 4, w: k.w, h: t + 4 };
  add(back.y + back.h, (L) => {
    L.block(back, BACK_H, p.keep_light, p.keep_stone, 1.75);
    const a = at(back.x, back.y), bb = at(back.x + back.w, back.y), d = at(back.x, back.y + back.h);
    parts.merlons(L, a[0] + 4, bb[0] - 4, a[1] - BACK_H);
    L.rect(d[0], d[1] - WINDOW_SILL + 6, bb[0] - a[0], 5, p.keep_light, 0.6);
    for (const x of WINDOW_X) { const foot = at(x, back.y + back.h); parts.window(L, [foot[0], foot[1] - WINDOW_SILL], 30, 54, true, true); }
  });
  for (const side of layout.keep_sides()) {
    const r = toRect(side), west = r.x <= k.x + 1;
    add(r.y + r.h, (L) => {
      L.block(r, SIDE_H, p.keep_light, p.keep_stone, 1.5);
      const a = at(r.x, r.y), d = at(r.x, r.y + r.h), bb = at(r.x + r.w, r.y);
      const x = west ? a[0] + 2 : bb[0] - 17;
      let n = 0;
      for (let y = a[1] - SIDE_H + 4; y < d[1] - SIDE_H - 4; y += 26, n++) L.faceStone({ x, y: y - 6, w: 15, h: 13 }, p.keep_stone, n);
      parts.window(L, [(d[0] + at(r.x + r.w, r.y + r.h)[0]) / 2, d[1] - 52], 8, 30, false, false);
    });
  }
  const behind = k.y + 260;
  for (const piece of layout.keep_front()) {
    const r = toRect(piece);
    add(behind, (L) => {
      L.block(r, WING_H, p.keep_light, p.keep_stone, 1.5);
      parts.roof(L, { x: r.x, y: r.y - 36, w: r.w, h: r.h + 36 }, WING_H, WING_ROOF, "tile", 8);
      const faceY = at(r.x, r.y + r.h)[1];
      for (const share of [0.32, 0.68]) { const x = at(r.x, 0)[0] + (at(r.x + r.w, 0)[0] - at(r.x, 0)[0]) * share; parts.window(L, [x, faceY - 14], 14, 34, true, true); }
    });
  }
  for (const cx of [k.x + t / 2, k.x + k.w - t / 2]) add(k.y + k.h + 0.01, (L) => { const foot = at(cx, k.y + k.h); L.cast(foot, 50, 78); parts.tower(L, foot, TOWER_W, 150, Math.trunc(cx)); });
  const steps = pl.steps;
  add(behind + 0.01, (L) => {
    const foot = at(steps.x + steps.w / 2, steps.y + steps.h), half = steps.w / 2 - 6, spring = ARCH_SPRING;
    L.cast(foot, half + ARCH_THICK, 70, 0.7);
    if (hallClosed) {
      const door = parts.archPoly(foot, half, spring);
      L.fillTex(door, "prop_wood_face", p.wood, 2);
      L.line([foot[0], foot[1] - spring - half], foot, p.ink, 2.5);
      for (const y of [0.3, 0.62]) L.line([foot[0] - half, foot[1] - spring * y * 1.2], [foot[0] + half, foot[1] - spring * y * 1.2], p.iron, 4);
      L.circle(foot[0] - 9, foot[1] - spring * 0.55, 3, p.grace_dark); L.circle(foot[0] + 9, foot[1] - spring * 0.55, 3, p.grace_dark);
    } else parts.openLeaves(L, foot, half, spring, p.wood);
    parts.gateFrame(L, foot, half, spring, ARCH_THICK, p.keep_light);
    for (const side of [-1, 1]) parts.banner(L, [foot[0] + side * (half + ARCH_THICK + 20), foot[1] - spring - half - 40]);
  });
}

// --- The named places as buildings ---
function timber(L: Layer, r: R, base: number, wall: number): void {
  const p = pal();
  L.block(r, wall, p.wood_light, p.wood, 0, true);
  const [f0, f1] = foots(r), w = f1[0] - f0[0], bays = Math.max(2, Math.trunc(w / 46));
  for (let k = 0; k <= bays; k++) L.rect(f0[0] + (w * k) / bays - 2.5, f0[1] - wall, 5, wall - base, p.wood_dark);
  L.rect(f0[0], f0[1] - wall, w, 4, p.wood_dark); L.rect(f0[0], f0[1] - base - 4, w, 4, p.wood_dark);
  for (const k of [0, bays - 1]) L.line([f0[0] + (w * k) / bays, f0[1] - base - 4], [f0[0] + (w * (k + 1)) / bays, f0[1] - wall + 4], p.wood_dark, 3);
  const face: R = { x: f0[0], y: f0[1] - base, w, h: base };
  L.faceStone(face, p.keep_stone, Math.floor(r.x / 64), 1, 0);
  L.shadeFace(face);
  L.frame(face.x, face.y, face.w, face.h, p.ink, 1.5);
}
function chimney(L: Layer, parts: Parts, base: P, height: number, smoke = true): void {
  const p = pal();
  L.faceStone({ x: base[0] - 11, y: base[1] - height, w: 22, h: height }, p.keep_stone, Math.trunc(base[0]));
  L.rect(base[0] - 14, base[1] - height - 5, 28, 7, p.keep_light); L.frame(base[0] - 14, base[1] - height - 5, 28, 7, p.ink, 1.5);
  if (smoke) parts.smoke(L, [base[0], base[1] - height - 12], 1, base[0] * 0.01);
}

function places(layout: any, pl: Plan, parts: Parts, add: Add): void {
  const p = pal();
  const tav = toRect(layout.tavern);
  add(tav.y + tav.h, (L) => {
    const [f0, f1] = foots(tav), w = f1[0] - f0[0];
    timber(L, tav, TAVERN_BASE, TAVERN_WALL);
    parts.door(L, [f0[0] + w * 0.3, f0[1]], 28, 44);
    parts.window(L, [f0[0] + w * 0.62, f0[1] - 22], 22, 28, true, false);
    parts.window(L, [f0[0] + w * 0.62, f0[1] - 56], 18, 18, true, false);
    parts.window(L, [f0[0] + w * 0.3, f0[1] - 56], 18, 18, true, false);
    chimney(L, parts, [f1[0] - 26, f0[1] - TAVERN_WALL - 20], 44);
    parts.roof(L, tav, TAVERN_WALL, TAVERN_ROOF, "thatch", 12);
    // The hanging dice sign.
    const br: P = [f1[0] + 2, f0[1] - 62];
    L.line(br, [br[0] + 26, br[1] - 2], p.iron, 3); L.line([br[0] + 26, br[1] - 2], [br[0] + 26, br[1] + 6], p.iron, 2);
    const bx = br[0] + 8, by = br[1] + 6;
    L.fillTex(rectP(bx, by, 36, 26), "prop_wood_top", p.wood_light, 1.5);
    for (let k = 0; k < 2; k++) {
      const dx = bx + 5 + k * 15, dy = by + 5 + k * 3;
      L.rect(dx, dy, 13, 13, p.bone); L.frame(dx, dy, 13, 13, p.ink, 1.2); L.circle(dx + 6.5, dy + 6.5, 1.6, p.ink);
      if (k === 1) { L.circle(dx + 3.5, dy + 3.5, 1.3, p.ink); L.circle(dx + 9.5, dy + 9.5, 1.3, p.ink); }
    }
  });
  const cook = toRect(layout.cookhouse);
  add(cook.y + cook.h, (L) => {
    const [f0, f1] = foots(cook), w = f1[0] - f0[0];
    timber(L, cook, TAVERN_BASE, TAVERN_WALL);
    parts.door(L, [f0[0] + w * 0.5, f0[1]], 36, 46);
    for (const s of [0.17, 0.83]) parts.window(L, [f0[0] + w * s, f0[1] - 28], 20, 26, true, false);
    chimney(L, parts, [f0[0] + 30, f0[1] - TAVERN_WALL - 20], 52);
    chimney(L, parts, [f1[0] - 30, f0[1] - TAVERN_WALL - 20], 44, false);
    parts.roof(L, cook, TAVERN_WALL, TAVERN_ROOF, "thatch", 12);
  });
  const clock = toRect(layout.clock_tower);
  add(clock.y + clock.h, (L) => {
    const [f0, f1] = foots(clock), w = f1[0] - f0[0];
    L.block(clock, CLOCK_WING, p.keep_light, p.keep_stone, 1.5);
    parts.door(L, [f0[0] + w * 0.2, f0[1]], 24, 38, true);
    parts.window(L, [f0[0] + w * 0.82, f0[1] - 20], 18, 26, true, true);
    parts.roof(L, clock, CLOCK_WING, 34, "slate", 10);
    const tw = 78, tower: R = { x: clock.x + clock.w / 2 - tw / 2, y: clock.y + 6, w: tw, h: 44 };
    L.block(tower, CLOCK_TOWER_WALL, p.keep_light, p.keep_stone, 1.5);
    const tf = foots(tower), mid = (tf[0][0] + tf[1][0]) / 2, fc: P = [mid, tf[0][1] - CLOCK_TOWER_WALL * 0.62];
    const cg = new Graphics();
    L.add(cg); parts.clock.push({ g: cg, c: fc, r: 24 }); parts.clockFace(cg, fc, 24, 0);
    L.g.circle(fc[0], fc[1], 27).stroke({ color: p.ink, width: 2 });
    parts.window(L, [mid, tf[0][1] - CLOCK_TOWER_WALL * 0.2], 12, 30, false, true);
    parts.window(L, [mid, tf[0][1] - CLOCK_TOWER_WALL + 34], 14, 22, true, true);
    parts.roof(L, tower, CLOCK_TOWER_WALL, CLOCK_TOWER_ROOF, "slate", 8);
  });
  const bar = toRect(layout.barracks);
  add(bar.y + bar.h, (L) => {
    const [f0, f1] = foots(bar), w = f1[0] - f0[0];
    timber(L, bar, BARRACKS_BASE, BARRACKS_WALL);
    parts.door(L, [f0[0] + w * 0.5, f0[1]], 46, 50);
    L.prop("prop_crossed_swords", [f0[0] + w * 0.5, f0[1] - 56], 0xffffff, 1, 1, 1, false);
    for (const s of [0.17, 0.83]) parts.window(L, [f0[0] + w * s, f0[1] - 28], 20, 26, true, false);
    chimney(L, parts, [f0[0] + 24, f0[1] - BARRACKS_WALL - 22], 40, false);
    parts.roof(L, bar, BARRACKS_WALL, BARRACKS_ROOF, "thatch", 12);
    for (const x of [f0[0] + 10, f1[0] - 10]) parts.banner(L, [x, f0[1] - BARRACKS_WALL + 6]);
  });
  const her = toRect(layout.herald_tower);
  add(her.y + her.h, (L) => {
    const foot = at(her.x + her.w / 2, her.y + her.h);
    L.cast(foot, 70, 100);
    parts.tower(L, foot, HERALD_W, HERALD_BODY, Math.trunc(her.x + her.w / 2));
    const y = foot[1] - HERALD_BALCONY, ring: P[] = [[foot[0] - HERALD_W / 2 - 16, y], [foot[0] + HERALD_W / 2 + 16, y], [foot[0] + HERALD_W / 2 + 8, y + 16], [foot[0] - HERALD_W / 2 - 8, y + 16]];
    L.fillTex(ring, "prop_wood_top", p.wood_light, 1.5);
    L.line(ring[3], ring[2], p.wood_dark, 4);
    for (let k = 0; k <= 7; k++) { const x = ring[0][0] + 4 + ((ring[1][0] - 4 - ring[0][0] - 4) * k) / 7; L.line([x, y + 14], [x, y - 20], p.wood_dark, 3); }
    L.line([ring[0][0] + 4, y - 20], [ring[1][0] - 4, y - 20], p.wood, 4);
    parts.door(L, foot, 34, 52);
    const look = DOOR_LOOKS.online;
    parts.doorSign(L, [foot[0], foot[1] - HERALD_BALCONY - 6], look, parts.highlight === "online");
    parts.pennant(L, [foot[0] - HERALD_W / 2 - 10, foot[1] - HERALD_BALCONY - 30], look.board);
    parts.pennant(L, [foot[0] + HERALD_W / 2 + 10, foot[1] - HERALD_BALCONY - 30], look.board);
  });
  const port = toRect(layout.port);
  add(port.y + port.h, (L) => {
    const [f0, f1] = foots(port);
    L.block(port, PORT_WALL, p.keep_light, p.keep_stone, 1.5);
    for (const x of [port.x + 18, port.x + port.w - 18]) L.block({ x: x - 12, y: port.y + port.h - 14, w: 24, h: 14 }, PORT_WALL + 14, p.keep_light, p.keep_stone, 1.5);
    parts.merlons(L, f0[0] + 3, f1[0] - 3, at(port.x, port.y)[1] - PORT_WALL);
    const foot = at(port.x + port.w / 2, port.y + port.h), half = 26, spring = 34;
    L.pl(parts.archPoly(foot, half, spring), p.void_color, 1);
    parts.gateFrame(L, foot, half, spring, 12, p.keep_light);
    parts.openLeaves(L, foot, half, spring, p.wood);
    parts.doorSign(L, [foot[0], foot[1] - PORT_WALL - 26], DOOR_LOOKS.arena, parts.highlight === "arena");
    for (const fx of [port.x - 6, port.x + port.w + 6]) parts.brazier(L, at(fx, port.y + port.h + 2));
  });
  const des = toRect(layout.descent);
  add(des.y + des.h, (L) => {
    const [f0, f1] = foots(des);
    L.block(des, DESCENT_WALL, darken(p.keep_light, 0.08), darken(p.keep_stone, 0.12), 1.75);
    parts.merlons(L, f0[0] + 3, f1[0] - 3, at(des.x, des.y)[1] - DESCENT_WALL);
    for (const x of [des.x + 22, des.x + des.w - 22]) L.block({ x: x - 12, y: des.y + des.h - 16, w: 24, h: 16 }, DESCENT_WALL + 12, p.keep_light, p.keep_stone, 1.5);
    greatGate(L, parts, layout, des);
    for (const x of [-88, 88]) parts.brazier(L, at(layout.great_gate_x + x, des.y + des.h - 2));
  });
}

/** The great gate of the Descent: a dark arch with steps going down, the portcullis shut, the plaque and torches. */
function greatGate(L: Layer, parts: Parts, layout: any, wall: R): void {
  const p = pal(), foot = at(layout.great_gate_x, wall.y + wall.h), half = layout.great_gate_width / 2 - 10, spring = GREAT_GATE_H - half;
  const arch = parts.archPoly(foot, half, spring, 8), frame = arch.map(([x, y]): P => [foot[0] + (x - foot[0]) * 1.14, foot[1] + (y - foot[1]) * 1.08]);
  L.pl(frame, p.keep_light, 2);
  L.pl(arch, p.void_color, 2);
  for (let k = 0; k < 5; k++) { const y = foot[1] - 3 - k * 8, w = half * (0.92 - k * 0.14); L.line([foot[0] - w, y], [foot[0] + w, y], p.keep_stone, 4); }
  parts.portcullis(L, { x: foot[0] - half + 3, y: foot[1] - GREAT_GATE_H + 6, w: half * 2 - 6, h: GREAT_GATE_H - 6 });
  const lit = parts.highlight === "gatekeeper";
  if (lit) L.polyline(frame, p.grace, 3, 1, true);
  const pq = { x: foot[0] - 70, y: foot[1] - GREAT_GATE_H - 38, w: 140, h: 26 };
  L.pl(rectP(pq.x, pq.y, pq.w, pq.h), p.keep_dark, 2);
  L.frame(pq.x + 3, pq.y + 3, pq.w - 6, pq.h - 6, p.grace_dark, 1.5);
  L.text("THE DESCENT", [pq.x + pq.w / 2, pq.y + pq.h / 2 + 6], 16, lit ? p.grace : p.bone);
  for (const side of [-1, 1]) parts.torch(L, [foot[0] + side * (half + 34), foot[1] - GREAT_GATE_H * 0.55], side * 5 + 3);
}

/** The forge: a stone hearth glowing at its mouth, a chimney with smoke, a bellows (the Smithy's yard shows the anvil). */
function forge(L: Layer, parts: Parts, r: R): void {
  const p = pal(), fl = at(r.x, r.y + r.h), fr = at(r.x + r.w, r.y + r.h), mid = (fl[0] + fr[0]) / 2;
  L.block(r, FORGE_H, p.keep_light, p.keep_stone, 1.25);
  parts.roof(L, r, FORGE_H, 34, "slate", 8);
  L.pl([[mid - 28, fl[1] - 6], [mid - 28, fl[1] - 30], [mid - 16, fl[1] - 42], [mid + 16, fl[1] - 42], [mid + 28, fl[1] - 30], [mid + 28, fl[1] - 6]], p.void_color, 2);
  L.circle(mid, fl[1] - 18, 34, 0xe0343c, 0.12);
  L.pl([[mid - 22, fl[1] - 8], [mid - 10, fl[1] - 30], [mid, fl[1] - 22], [mid + 8, fl[1] - 34], [mid + 22, fl[1] - 8]], 0xff8a3d, 1);
  L.poly([[mid - 12, fl[1] - 8], [mid, fl[1] - 24], [mid + 12, fl[1] - 8]], p.grace_pale);
  const cx = fr[0] - 34, top = fl[1] - CHIMNEY_H;
  L.faceStone({ x: cx - 16, y: top, w: 32, h: CHIMNEY_H - FORGE_H + 4 }, p.keep_stone, 3);
  L.rect(cx - 20, top - 6, 40, 8, p.keep_light); L.frame(cx - 20, top - 6, 40, 8, p.ink, 1.5);
  parts.smoke(L, [cx, top - 10], 1.4, 0.3);
  L.pl([[fl[0] - 4, fl[1] - 30], [fl[0] - 30, fl[1] - 22], [fl[0] - 30, fl[1] - 12], [fl[0] - 4, fl[1] - 16]], p.wood_dark, 2);
}

/** The Open World gate in the south wall: two round towers flanking a passage, a lintel with battlements, a portcullis, the big sign over it. */
function openWorldGate(L: Layer, parts: Parts, layout: any, pl: Plan, open: boolean): void {
  const p = pal(), g = pl.gate, lane = pl.lane, foot = at(g.x + g.w / 2, g.y + g.h);
  const lx0 = at(lane.x, 0)[0], lx1 = at(lane.x + lane.w, 0)[0];
  for (const s of [{ x: lx0, w: 10 }, { x: lx1 - 10, w: 10 }]) L.rect(s.x, foot[1] - LINTEL_LOW, s.w, LINTEL_LOW, p.keep_dark);
  const lintel: R = { x: lx0 - 6, y: foot[1] - LINTEL_HIGH, w: lx1 - lx0 + 12, h: LINTEL_HIGH - LINTEL_LOW };
  L.faceStone(lintel, p.keep_light, 5);
  parts.merlons(L, lintel.x + 4, lintel.x + lintel.w - 4, lintel.y);
  const half = (lx1 - lx0) / 2, arch: P[] = [[lx0, foot[1] - LINTEL_LOW]];
  for (let k = 0; k < 9; k++) { const a = Math.PI + (Math.PI * k) / 8; arch.push([foot[0] + Math.cos(a) * half, foot[1] - LINTEL_LOW + 18 + Math.sin(a) * 18]); }
  arch.push([lx1, foot[1] - LINTEL_LOW]);
  L.pl(arch, p.keep_stone, 1.5);
  const gt = foot[1] - LINTEL_LOW + 4, gb = open ? gt + 26 : foot[1];
  parts.portcullis(L, { x: lx0 + 2, y: gt, w: lx1 - lx0 - 4, h: gb - gt });
  for (const x of [(g.x + lane.x) / 2, (lane.x + lane.w + g.x + g.w) / 2]) {
    const tf = at(x, g.y + g.h);
    L.cast(tf, 50, 100);
    parts.tower(L, tf, lane.x - g.x - 8, GATE_TOWER_H, Math.trunc(x));
    parts.banner(L, [tf[0], tf[1] - GATE_TOWER_H * 0.62]);
  }
  for (const side of [-1, 1]) parts.torch(L, [foot[0] + side * (half + 18), foot[1] - LINTEL_LOW * 0.55], side * 9 + 4, OPEN_WORLD_LOOK.flame);
  const lit = parts.highlight === "open_world";
  parts.doorSign(L, [foot[0], lintel.y - 20 - 20 - 4], OPEN_WORLD_LOOK, lit, [236, 40]);
  if (!open) {
    const plank = { x: foot[0] - 62, y: lintel.y + 8, w: 124, h: 24 };
    L.fillTex(rectP(plank.x, plank.y, plank.w, plank.h), "prop_wood_top", p.wood_light, 1.5);
    for (const x of [plank.x + 6, plank.x + plank.w - 6]) L.circle(x, plank.y + plank.h / 2, 2, p.iron);
    L.text("COMING SOON", [plank.x + plank.w / 2, plank.y + plank.h - 7], 15, p.ink);
  }
}
export { lighten };
