// The Open World's landmarks and gates as vectors (WorldPainter._draw_landmark, _draw_brazier, _draw_boss_flame, _draw_arena_portal, _draw_castle_gate): the Beacon Mast,
// the cave mouth of the crypt, the hoard gate, the region's lashed-stake gate, the outpost's brazier, a beaten boss's flame, the god's portal, the castle's south gate.
// Each draws at its foot (0, 0) into a Pen; its shadow and light go with it.
import { Pen, darken, lighten, mix, type Pt } from "./world_ops";
import type { SetMeta } from "./world_sets";
import { KEEP } from "./world_ops";

export const GATE = { wall: 92, tower: 190, passage: 120, towerW: 70 };

export function drawMast(p: Pen): SetMeta {
  const c = p.c;
  for (const sx of [-1, 1]) p.seg([sx * 26, 0], [sx * 10, -150], c("wood_dark"), 6);
  for (let i = 0; i < 4; i++) {
    const y = -20 - i * 32, w = 24 - i * 4;
    p.seg([-w, y], [w, y - 18], c("wood"), 4); p.seg([w, y], [-w, y - 18], c("wood"), 4);
  }
  p.box(0, -148, 44, 8, 12, c("wood"), c("wood_dark"));
  p.fire(0, -160, 3, 1.2);
  return { shadowR: 44, shadowH: 70 };
}

export function drawCrypt(p: Pen): SetMeta {
  const c = p.c;
  p.poly([[-40, 4], [40, 4], [36, -60], [0, -86], [-36, -60]], p.ink);
  p.poly([[-32, 0], [32, 0], [32, -56], [0, -78], [-32, -56]], p.ink);
  for (let i = 0; i < 7; i++) {
    const x = -26 + i * 8.7, lift = 28 - Math.abs(x) * 0.5;
    p.poly([[x, -52 - Math.sin(i * 1.7) * 6 - lift], [x + 4, -52 - lift], [x + 2, -42 - lift]], c("bone"), false);
  }
  for (const sx of [-60, 60]) { p.seg([sx, -108], [sx, -90], c("bone"), 2); p.circ(sx, -86, 5, c("bone")); }
  p.poly([[-78, -112], [-40, -118], [-60, -92]], c("reeds"), false);
  return { shadowR: 120, shadowH: 40 };
}

export function drawHoard(p: Pen, open: boolean): SetMeta {
  const c = p.c;
  for (const sx of [-1, 1]) { p.box(sx * 74, 0, 44, 130, 20, darken(c("midden"), 0.15), c("midden")); p.ell(sx * 74, -140, 12, 12, c("bone")); }
  if (open) { p.poly([[-50, 0], [50, 0], [40, -110], [-40, -110]], p.ink); p.glow(0, -60, 120, 0.3, c("fire")); }
  else for (let i = 0; i < 5; i++) p.box(-40 + i * 20, 0, 14, 116, 6, c("iron"), lighten(c("iron"), 0.1));
  p.poly([[-96, -128], [96, -128], [80, -150], [-80, -150]], darken(c("gold"), 0.25));
  return { shadowR: 110, shadowH: 50, light: open ? { radius: 160, color: c("fire") } : undefined };
}

export function drawStakeGate(p: Pen): SetMeta {
  const c = p.c;
  // Two pairs of lashed stakes (the picture props are laid by the caller), a beam over them, a smoke flag.
  p.poly([[-90, -112], [90, -124], [90, -106], [-90, -96]], c("wood"));
  p.poly([[-70, -62], [70, -68], [70, -54], [-70, -48]], darken(c("wood"), 0.1));
  p.flag(0, -124, 9, darken(c("smoke"), 0.3));
  return { shadowR: 110, shadowH: 40 };
}

export function drawBrazier(p: Pen, i: number, color: number | null): SetMeta {
  const c = p.c, iron = c("iron");
  p.poly([[-22, -34], [22, -34], [14, -50], [-14, -50]], iron);
  for (const x of [-10, 10]) p.seg([x, -34], [x * 1.6, 0], darken(iron, 0.2), 4);
  p.seg([0, -34], [0, 0], darken(iron, 0.2), 4);
  if (color !== null) {
    for (let k = 0; k < 3; k++) {
      const h = 26 + 8 * Math.sin(p.tick * 0.2 + k * 2 + i), x = (k - 1) * 9;
      p.poly([[x - 7, -48], [x + 7, -48], [x + Math.sin(p.tick * 0.17 + k) * 4, -48 - h]], lighten(color, 0.25 * (k % 2)), false);
    }
    p.circ(0, -60, 70, color, 0.12);
  } else for (let k = 0; k < 3; k++) p.circ((k - 1) * 8, -52, 3, p.ink);
  return { shadowR: 30, shadowH: 50, light: color !== null ? { radius: 280, color } : undefined };
}

/** A beaten boss's flame on an iron dish; the ring on the ground is a floor op (`flameRing`). */
export function drawFlame(p: Pen, b: number, col: number): SetMeta {
  p.poly([[-20, -18], [20, -18], [13, -2], [-13, -2]], p.c("iron"));
  for (let k = 0; k < 4; k++) {
    const h = 34 + 12 * Math.sin(p.tick * 0.21 + k * 1.7 + b), x = (k - 1.5) * 8;
    p.poly([[x - 7, -18], [x + 7, -18], [x + Math.sin(p.tick * 0.15 + k) * 5, -18 - h]], lighten(col, 0.2 * (k % 2)), false);
  }
  p.glow(0, -34, 110, 0.2 + 0.06 * (0.5 + 0.5 * Math.sin(p.tick * 0.09 + b)), col);
  return { shadowR: 22, shadowH: 30, light: { radius: 300, color: col } };
}

export function flameRing(p: Pen, x: number, y: number, b: number, col: number, ready: boolean): void {
  const pulse = 0.5 + 0.5 * Math.sin(p.tick * 0.09 + b);
  p.ops.push({ t: "circ", x, y, r: 46, f: col, fa: ready ? 0.14 : 0.07 });
  p.arc(x, y, 40 + 3 * pulse, 0, Math.PI * 2, col, 3, 0.65, 28);
}

/** The god's portal where the party came in: a ring of light standing on two stone posts. */
export function drawPortal(p: Pen): SetMeta {
  const col = p.c("gold"), pulse = 0.5 + 0.5 * Math.sin(p.tick * 0.07);
  const ring: Pt[] = [];
  for (let k = 0; k < 24; k++) { const a = (Math.PI * 2 * k) / 24; ring.push([Math.cos(a) * 34, -62 + Math.sin(a) * 62]); }
  p.poly(ring, p.ink, false, 0.8);
  p.poly(ring, col, false, 0.18 + 0.12 * pulse);
  const closed: number[] = [];
  for (const [x, y] of [...ring, ring[0]]) closed.push(x, y);
  p.ops.push({ t: "line", p: closed, c: lighten(col, 0.2), w: 4, a: 0.9 });
  for (const side of [-1, 1]) p.box(side * 40, 4, 16, 34, 8, KEEP.stone, KEEP.light);
  p.glow(0, -60, 130, 0.2 + 0.05 * pulse, col);
  return { shadowR: 44, shadowH: 20, light: { radius: 200, color: col } };
}

export function portalRing(p: Pen, x: number, y: number): void {
  const col = p.c("gold"), pulse = 0.5 + 0.5 * Math.sin(p.tick * 0.07);
  p.ops.push({ t: "circ", x, y, r: 54, f: col, fa: 0.16 });
  p.arc(x, y, 50 + 3 * pulse, 0, Math.PI * 2, col, 4, 0.7, 28);
}

/** The castle's south gate: curtain wall, merlons, block lines, towers, the Kingdom's banners, the dark arch with its portcullis and two fires. */
export function drawCastleGate(p: Pen, halfW: number): SetMeta {
  const c = p.c, { wall, tower, passage, towerW } = GATE, stone = KEEP.stone, light = KEEP.light, dark = KEEP.dark;
  for (const side of [-1, 1]) {
    const xa = side * passage, xb = side * (halfW - towerW * 0.5), x0 = Math.min(xa, xb), w = Math.abs(xb - xa), y0 = -wall;
    p.rect(x0, y0, w, wall, stone, 1, true);
    p.rect(x0, y0, w, 10, light);
    for (let mx = x0 + 6; mx < x0 + w - 14; mx += 30) p.rect(mx, y0 - 14, 16, 14, stone, 1, true);
    let row = 0;
    for (let ly = y0 + 22; ly < -4; ly += 20, row++) {
      p.seg([x0, ly], [x0 + w, ly], dark, 1.5, 0.7);
      for (let bx = x0 + 14 + (row % 2) * 20; bx < x0 + w; bx += 40) p.seg([bx, ly], [bx, ly + 20], dark, 1.5, 0.6);
    }
    const tx = side * halfW - towerW * 0.5, ty = -tower;
    p.rect(tx, ty, towerW, tower, darken(light, 0.08), 1, true);
    p.rect(tx, ty, towerW * 0.4, tower, lighten(light, 0.06));
    p.rect(tx - 6, ty - 12, towerW + 12, 18, stone, 1, true);
    p.rect(tx + towerW / 2 - 5, ty + 40, 10, 26, p.ink);
    // The Kingdom's banner hung from the tower.
    const bx = side * (halfW - towerW * 0.5 - 38), by = -wall - 60, bw = 34, bh = 78, sway = Math.sin(p.tick * 0.05 + bx * 0.01) * 2;
    p.seg([bx - bw / 2 - 5, by], [bx + bw / 2 + 5, by], KEEP.iron, 4);
    p.poly([[bx - bw / 2, by], [bx + bw / 2, by], [bx + bw / 2 + sway, by + bh], [bx + sway, by + bh - 12], [bx - bw / 2 + sway, by + bh]], KEEP.banner);
    const mx = bx + sway * 0.5, my = by + bh * 0.4;
    p.poly([[mx, my - 11], [mx + 8, my], [mx, my + 11], [mx - 8, my]], KEEP.grace, false);
  }
  p.rect(-passage, -wall - 16, passage * 2, wall + 16, stone, 1, true);
  p.rect(-passage, -wall - 16, passage * 2, 10, light);
  const arch: Pt[] = [[-passage + 14, 0]];
  for (let k = 0; k < 9; k++) { const a = Math.PI + (Math.PI * k) / 8; arch.push([Math.cos(a) * (passage - 14), -wall * 0.55 + Math.sin(a) * wall * 0.5]); }
  arch.push([passage - 14, 0]);
  p.poly(arch, p.ink, false, 0.92);
  p.line(arch, lighten(light, 0.12), 4);
  for (let i = 0; i < 6; i++) { const x = -passage + 28 + i * ((passage * 2 - 56) / 5); p.seg([x, -wall * 1.05], [x, -wall * 0.55], KEEP.iron, 4); }
  const pulse = 0.5 + 0.5 * Math.sin(p.tick * 0.08);
  p.glow(0, -wall * 0.4, 90, 0.1 + 0.04 * pulse, KEEP.grace);
  for (const side of [-1, 1]) {
    const fx = side * (passage + 26), fy = -wall - 22;
    p.fire(fx, fy, Math.trunc(side * 7) + 9, 0.8);
    p.seg([fx, fy + 2], [fx, fy + 46], KEEP.wood, 5);
  }
  void mix; void c;
  return { shadowR: 0, shadowH: 0 };
}
