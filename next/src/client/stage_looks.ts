// Hand-made Skill stages (scripts/game/stages/<look>_stage.gd): the Supers of the four pure classes shown to new players (Barbarian, Wizard,
// Ranger, Cleric: 5 each) draw their own picture here instead of only their kind's painter. Each follows the old stage's headline: a before (the
// gather through its startup), a peak (its active frames) and an after (what is left on the floor), in the Skill's colors and rung. The old stages are
// 150 to 450 lines each with a depth kit (stage_solids.gd); these are the faithful smaller versions: the same pieces, fewer flourishes.
// View only; `Ctx` is skill_stages.ts's.
import type { Graphics } from "pixi.js";
import { STYLE, Y_SCALE } from "./style";
import { elementColors } from "./palette";
import { TAU, arcRing, arcScreen, bolt, chip, clamp, crackStar, darken, facet, flame, floorCrack, floorWash, ground, hash, inked, lerp, lighten, mix, rock, rune, spike, star4, wedge } from "./gfx";
import type { Ctx } from "./skill_stages";

type Paint = (c: Ctx) => void;
const ease = (t: number): number => 1 - Math.pow(1 - clamp(t, 0, 1), 3);
const HEAD = 95, CHEST = 47;
/** The fade of a phase: the after is dimmer. */
const fadeOf = (c: Ctx): number => (c.ph === "after" ? c.al * 0.55 : c.al);
/** How far the stage has run, 0..1 (before 0..0.4, peak 0.4..1, after 1). */
const run = (c: Ctx): number => (c.ph === "before" ? 0.4 * c.b : c.ph === "peak" ? 0.4 + 0.6 * c.p : 1);
/** The point `d` px along the aim from the caster's feet (effect space). */
const alongAim = (c: Ctx, d: number): [number, number] => [c.cx + Math.cos(c.ang) * d, c.cy + Math.sin(c.ang) * d * Y_SCALE];
const reachOf = (c: Ctx): number => clamp(c.R, 120, 340);
const inkLine = (g: Graphics, x0: number, y0: number, x1: number, y1: number, col: number, w: number, al: number): void => {
  g.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: STYLE.ink, width: w + 3, alpha: 0.6 * al, cap: "round" });
  g.moveTo(x0, y0).lineTo(x1, y1).stroke({ color: col, width: w, alpha: al, cap: "round" });
};
/** A feather wing: a fan of long inked polygons from the shoulder, `side` -1 left, 1 right. */
function wing(g: Graphics, x: number, y: number, side: number, size: number, open: number, col: readonly [number, number], al: number, flap: number): void {
  const n = 6;
  for (let k = 0; k < n; k++) {
    const u = k / (n - 1), ang = -Math.PI / 2 + side * (0.25 + (0.5 + 0.5 * flap) * open * (0.4 + 0.9 * u)) + (side < 0 ? 0 : 0), len = size * (0.55 + 0.5 * (1 - Math.abs(u - 0.35)));
    const dx = Math.cos(ang) * side * 0 + Math.sin(ang + Math.PI / 2) * side * 0;
    void dx;
    const ex = x + Math.cos(ang - (side < 0 ? Math.PI : 0)) * len * side * -1 * -1, ey = y + Math.sin(ang) * len;
    const wd = size * 0.09;
    inked(g, [x, y, ex - wd * side, ey + wd, ex, ey, ex + wd * side, ey + wd], k % 2 ? lighten(col[1], 0.25) : col[1], al, 1.4);
  }
}

// ======================================================================= BARBARIAN =======================================================================

/** Raging Bull: a furrow torn behind the charger, a bull's head leads it in the air (horns, red eyes, nose ring, steam), hoof dust bursts behind. */
const raging_bull: Paint = (c) => {
  const { f, a, col } = { f: c.f, a: c.a, col: c.c }, fade = fadeOf(c), L = Math.min(c.R, 260) + 40;
  const hx = c.ph === "peak" ? c.cx : c.ph === "after" ? c.fx : c.cx, hy = c.ph === "peak" ? c.cy : c.ph === "after" ? c.fy : c.cy;
  if (c.ph === "before") {
    arcRing(f, c.cx, c.cy, 50 * (1.4 - 0.4 * c.b), col[0], 0.8 * c.b * c.al, 3);
    for (let k = 0; k < c.n(5); k++) { const [px, py] = ground(c.cx, c.cy, -c.ux * 18 + (hash(k, 3) - 0.5) * 40, -c.uy * 18 + 14); facet(a, px, py - 6 * c.b, 3 + 3 * hash(k, 4), STYLE.bone, 0.6 * c.b); }
  } else {
    const back = L * (c.ph === "peak" ? Math.min(1, 0.3 + c.p) : 1) * 0.55;
    inkLine(f, hx - c.ux * back, hy - c.uy * back, hx, hy, mix(STYLE.ink, col[0], 0.35), 16, 0.7 * fade);
    for (let k = 0; k < c.n(7); k++) { const u = (k + 1) / 8, [px, py] = ground(hx, hy, -c.ux * back * u + (hash(k, 7) - 0.5) * 16, -c.uy * back * u); facet(a, px, py - 8 * (1 - u), 6 * (1 - u * 0.5), mix(STYLE.stoneLight, STYLE.bone, 0.3), 0.55 * fade * (1 - u * 0.6)); }
  }
  if (c.ph === "after") return;
  // The head, in profile along the aim.
  const grow = ease(c.ph === "before" ? c.b : 1), sz = Math.min(130, c.R * 0.5 + 60) * (0.5 + 0.5 * grow), lx = hx + c.ux * 46, ly = hy + c.uy * 46 - 62, sx = c.ux >= 0 ? 1 : -1;
  floorWash(f, lx, ly + 62, sz * 0.4, STYLE.ink, 0.35 * fade);
  const hide = mix(STYLE.stoneDark, col[0], 0.4);
  inked(a, [lx - sx * sz * 0.35, ly - sz * 0.28, lx + sx * sz * 0.22, ly - sz * 0.3, lx + sx * sz * 0.5, ly + sz * 0.02, lx + sx * sz * 0.42, ly + sz * 0.26, lx - sx * sz * 0.1, ly + sz * 0.34, lx - sx * sz * 0.38, ly + sz * 0.12], hide, fade, 2);
  for (const s of [-1, 1]) { // horns sweeping out and up
    const bx = lx - sx * sz * 0.22, by = ly - sz * 0.24 + s * sz * 0.06;
    inked(a, [bx, by - 4, bx - sx * sz * 0.34, by - sz * 0.1 * (s + 2), bx - sx * sz * 0.5, by - sz * 0.42, bx - sx * sz * 0.3, by - sz * 0.18, bx, by + 4], STYLE.bone, fade, 1.6);
  }
  facet(a, lx + sx * sz * 0.1, ly - sz * 0.08, 3.2, 0xff3b30, fade);
  a.circle(lx + sx * sz * 0.47, ly + sz * 0.2, sz * 0.07).stroke({ color: STYLE.grace, width: 2.5, alpha: fade });
  const puff = (c.tk / 10) % 1;
  facet(a, lx + sx * (sz * 0.52 + sz * 0.2 * puff), ly + sz * 0.14, sz * 0.06 * (1 - puff) + 2, STYLE.bone, 0.6 * fade * (1 - puff));
};

/** Tectonic Slam: the weapon driven into the floor (a crater and cracks at the feet), then three cracks fan out with plates tilting up between them; the cracks stay. */
const tectonic_slam: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), k = run(c), L = reachOf(c);
  const cr = c.ph === "before" ? c.b : 1;
  floorWash(f, c.cx, c.cy, 34 * cr, STYLE.ink, 0.5 * fade);
  crackStar(f, c.cx, c.cy, 46 * cr, c.seed, col, fade * 0.8, c.n(5));
  if (c.ph === "before") { arcRing(f, c.cx, c.cy, 60 * (1.3 - 0.3 * c.b), col[0], 0.7 * c.b, 3); return; }
  const grow = c.ph === "after" ? 1 : ease(c.p);
  for (let j = -1; j <= 1; j++) {
    const an = c.ang + j * 0.42, mid: number[] = [], w: number[] = [];
    for (let i = 0; i <= 9; i++) { const u = (i / 9) * grow, jag = (hash(i + j * 5 + c.seed, 15) - 0.5) * 20; mid.push(c.cx + Math.cos(an) * L * u - Math.sin(an) * jag, c.cy + (Math.sin(an) * L * u + Math.cos(an) * jag) * Y_SCALE); w.push(7 * (1 - i / 9) + 1); }
    floorCrack(f, mid, w, c.seed + j * 7, col, fade);
    f.poly(mid, false).stroke({ color: 0xff5a2a, width: 2, alpha: 0.7 * fade * (c.ph === "peak" ? 1 : 0.3) });
  }
  if (c.ph === "peak") for (let j = 0; j < c.n(6); j++) { // plates tilting up between the cracks
    const an = c.ang + (j % 2 ? 0.21 : -0.21), u = (0.25 + 0.14 * j) * grow, [px, py] = ground(c.cx, c.cy, Math.cos(an) * L * u, Math.sin(an) * L * u), lift = 18 * Math.sin(Math.min(1, c.p * 2) * Math.PI * 0.5);
    inked(a, [px - 14, py, px - 8, py - lift, px + 10, py - lift * 0.8, px + 15, py], mix(STYLE.stoneLight, col[0], 0.3), fade, 1.8);
  }
  void k; void lerp;
};

/** Unbreakable: riveted iron plates slide in and close round the body (back plates behind it, front plates before it), a clang rings off an anvil ring on the floor, sparks fly; an iron rim stays. */
const unbreakable: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), close = c.ph === "before" ? ease(c.b) : 1, iron = mix(STYLE.iron, col[0], 0.2), x = c.cx, y = c.cy;
  const rIn = 74 * (1 - close) + 22, rim = c.ph === "after" ? 1 - c.q : 1;
  arcRing(f, x, y, 40, STYLE.ink, 0.6 * fade, 7); arcRing(f, x, y, 40, STYLE.iron, fade * rim, 3.5); arcRing(f, x, y, 52 + 10 * (c.ph === "peak" ? c.p : 0), col[1], 0.6 * fade * (c.ph === "peak" ? 1 - c.p : 0.3), 2);
  const plate = (px: number, py: number, w: number, h: number, shade: number) => {
    inked(a, [px - w, py - h, px + w, py - h, px + w * 0.85, py + h, px - w * 0.85, py + h], darken(iron, shade), fade, 2);
    for (const [rx, ry] of [[-0.6, -0.6], [0.6, -0.6], [-0.6, 0.6], [0.6, 0.6]]) facet(a, px + rx * w, py + ry * h, 1.8, lighten(iron, 0.4), fade);
  };
  for (let k = 0; k < 4; k++) { // two back plates and two front plates sliding in from the sides
    const side = k % 2 ? 1 : -1, front = k >= 2;
    if (front !== (c.ph === "before" || c.ph === "peak" || c.ph === "after")) continue;
    void front;
  }
  for (const [side, dz, shade] of [[-1, -6, 0.35], [1, -6, 0.35]] as [number, number, number][]) plate(x + side * rIn * 0.9, y - CHEST + dz, 11, 30, shade); // back
  for (const [side, dz, shade] of [[-1, 6, 0.1], [1, 6, 0.1]] as [number, number, number][]) plate(x + side * rIn * 0.5, y - CHEST + dz, 13, 32, shade); // front
  if (c.ph === "peak" && c.p < 0.5) for (let k = 0; k < c.n(8); k++) { const an = TAU * hash(k, 21 + Math.floor(c.tk / 3)), d = 20 + 30 * c.p; star4(a, x + Math.cos(an) * d, y - CHEST + Math.sin(an) * d * 0.7, 5 * (1 - c.p * 2), 0.2, an, STYLE.flash, 0.9, 0); }
};

/** Headsman: a giant executioner's axe is raised over the caster through the wind-up and falls forward like a guillotine onto a chopping line; a cleft and a blood pool stay. */
const headsman: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), x = c.cx, y = c.cy, sx = c.ux >= 0 ? 1 : -1;
  const raise = c.ph === "before" ? ease(c.b) : 1, drop = c.ph === "peak" ? ease(c.p * 1.6) : c.ph === "after" ? 1 : 0;
  const hand: [number, number] = [x, y - CHEST], tilt = lerp(-0.1, 1.5, drop), len = 150 * raise, tx = hand[0] + Math.sin(tilt) * len * sx, ty = hand[1] - Math.cos(tilt) * len * (1 - 0.15 * drop) * 1;
  if (c.ph !== "after") {
    inkLine(a, hand[0], hand[1], tx, ty, STYLE.bone, 6, fade);
    const nx = Math.cos(tilt) * sx, ny = Math.sin(tilt), hw = 46 * raise, hh = 38 * raise;
    inked(a, [tx - ny * hh * 0.2, ty + nx * hh * 0.2, tx + nx * hw - ny * hh, ty + ny * hw + nx * hh, tx + nx * hw * 1.1 + ny * hh, ty + ny * hw * 1.1 - nx * hh, tx + ny * hh * 0.2, ty - nx * hh * 0.2], darken(STYLE.iron, 0.1), fade, 2.5);
    a.poly([tx + nx * hw - ny * hh, ty + ny * hw + nx * hh, tx + nx * hw * 1.1 + ny * hh, ty + ny * hw * 1.1 - nx * hh]).stroke({ color: lighten(STYLE.iron, 0.5), width: 2, alpha: fade });
  }
  const bx = c.fx, by = c.fy, line = reachOf(c) * 0.5;
  if (c.ph === "before") arcRing(f, bx, by, 24 * c.b + 12, col[0], 0.5 * c.b, 2);
  f.moveTo(x, y).lineTo(x + c.ux * line, y + c.uy * line).stroke({ color: STYLE.ink, width: 4, alpha: 0.35 * c.al * raise });
  if (c.ph !== "before") {
    const cleft = c.ph === "after" ? 1 : drop, mid: number[] = [], w: number[] = [];
    for (let i = 0; i <= 6; i++) { const u = (i / 6) * cleft; mid.push(x + c.ux * line * u, y + c.uy * line * u); w.push(6 * (1 - Math.abs(i - 3) / 4) + 1.5); }
    floorCrack(f, mid, w, c.seed, col, fade);
    f.ellipse(x + c.ux * line * 0.5, y + c.uy * line * 0.5 + 4, 30 * cleft, 12 * cleft).fill({ color: 0x5c0f14, alpha: 0.55 * fade });
  }
};

/** Ragnarok Cleave: a giant crescent of force is raised over the caster, then rolls ahead upright with the shot, splitting the floor into a glowing rift behind it; a long scar stays. */
const ragnarok_cleave: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), L = reachOf(c), x = c.cx, y = c.cy;
  const roll = c.ph === "before" ? 0 : c.ph === "peak" ? ease(c.p) : 1, px = x + c.ux * L * roll, py = y + c.uy * L * roll;
  const rise = c.ph === "before" ? ease(c.b) : 1, R = 90 * (0.4 + 0.6 * rise), cy = py - HEAD - 20 * (1 - roll) - R * 0.1, cx = px;
  if (c.ph !== "after") {
    const out: number[] = [], inn: number[] = [];
    for (let k = 0; k <= 14; k++) { const an = Math.PI * (1.12 + 0.76 * (k / 14)) * 1, w = 20 * Math.sin(Math.PI * (k / 14)) + 3; out.push(cx + Math.cos(an) * R * 1.25 * (c.ux >= 0 ? 1 : -1) * 0 + Math.cos(an) * R * 1.25, cy - Math.sin(an) * R * 0.9 * -1); inn.unshift(cx + Math.cos(an) * (R * 1.25 - w), cy + Math.sin(an) * (R * 0.9 - w * 0.7)); }
    // The crescent: an upright arc facing the way it rolls.
    const pts: number[] = [], pin: number[] = [];
    for (let k = 0; k <= 14; k++) { const u = k / 14, an = -Math.PI * 0.5 + (u - 0.5) * 2.2, thick = 18 * Math.sin(Math.PI * u) + 2, rr = R; pts.push(cx + Math.cos(an) * rr * 0.55, cy + Math.sin(an) * rr); pin.unshift(cx + Math.cos(an) * (rr * 0.55 - thick * (c.ux >= 0 ? 1 : -1) * 0.8), cy + Math.sin(an) * (rr - thick)); }
    void out; void inn;
    inked(a, [...pts, ...pin], mix(col[0], 0xffffff, 0.2), fade, 2.5);
    a.poly(pts, false).stroke({ color: col[1], width: 3, alpha: fade });
  }
  if (roll > 0) { // the rift: a glowing crack from the caster to the head
    const mid: number[] = [], w: number[] = [];
    for (let i = 0; i <= 10; i++) { const u = (i / 10) * roll, jag = (hash(i + c.seed, 15) - 0.5) * 16; mid.push(x + c.ux * L * u - Math.sin(c.ang) * jag, y + (Math.sin(c.ang) * L * u + c.ux * jag) * Y_SCALE); w.push(8 * (1 - i / 14) + 1.5); }
    floorCrack(f, mid, w, c.seed, col, fade);
    f.poly(mid, false).stroke({ color: col[1], width: 3, alpha: 0.8 * fade * (c.ph === "peak" ? 1 : 0.4) });
  }
  if (c.ph === "before") arcRing(f, x, y, 60 * (1.3 - 0.3 * c.b), col[0], 0.6 * c.b, 3);
};

// ========================================================================= WIZARD ========================================================================

/** Fire Carpet: a carpet of fire unrolls behind the dash along the floor, its border woven, flames standing along it; the burnt carpet stays. */
const fire_carpet: Paint = (c) => {
  const { f, a } = c, fire = elementColors("fire"), fade = fadeOf(c), L = reachOf(c), W = 26, k = c.ph === "before" ? 0.1 * c.b : c.ph === "peak" ? 0.1 + 0.9 * ease(c.p) : 1;
  const x0 = c.cx, y0 = c.cy, x1 = x0 + c.ux * L * k, y1 = y0 + c.uy * L * k, nx = -Math.sin(c.ang) * W, ny = Math.cos(c.ang) * W * Y_SCALE;
  const burnt = c.ph === "after" ? c.q : 0;
  f.poly([x0 - nx, y0 - ny, x1 - nx, y1 - ny, x1 + nx, y1 + ny, x0 + nx, y0 + ny]).fill({ color: mix(fire[0], 0x3a1408, burnt), alpha: 0.5 * fade });
  for (const s of [-1, 1]) { f.moveTo(x0 + nx * s, y0 + ny * s).lineTo(x1 + nx * s, y1 + ny * s).stroke({ color: STYLE.ink, width: 4, alpha: 0.7 * fade }); f.moveTo(x0 + nx * s, y0 + ny * s).lineTo(x1 + nx * s, y1 + ny * s).stroke({ color: fire[1], width: 2, alpha: 0.9 * fade * (1 - burnt) }); }
  const stripes = Math.floor((L * k) / 22);
  for (let i = 1; i < stripes; i++) { const u = i / stripes; f.moveTo(x0 + (x1 - x0) * u - nx, y0 + (y1 - y0) * u - ny).lineTo(x0 + (x1 - x0) * u + nx, y0 + (y1 - y0) * u + ny).stroke({ color: fire[1], width: 1.5, alpha: 0.45 * fade * (1 - burnt) }); }
  if (c.ph !== "after") for (let i = 0; i < c.n(10); i++) { const u = ((i + 0.5) / 10) * k, s = i % 2 ? 0.55 : -0.55; flame(a, x0 + (x1 - x0) * (u / Math.max(k, 0.01)) + nx * s, y0 + (y1 - y0) * (u / Math.max(k, 0.01)) + ny * s, 20 + 6 * hash(i, 3), fire, 0.9 * fade, i, c.tk / 60); }
  if (c.ph === "before") arcRing(f, x0, y0, 40 * (1.3 - 0.3 * c.b), fire[1], 0.6 * c.b, 3);
  else { // a rolled front turning under the caster's feet
    a.ellipse(x1, y1 - 3, 9, 7).fill({ color: mix(fire[0], 0x401808, 0.4), alpha: 0.9 * fade }); a.ellipse(x1, y1 - 3, 9, 7).stroke({ color: STYLE.ink, width: 1.5, alpha: 0.8 * fade });
  }
};

/** A summoning gate: a circle (or an open book) opens on the floor ahead; emblems rise out of it, leap toward the foes in the peak, the gate closes in the after. */
function summon(c: Ctx, gate: "book" | "circle", beasts: number, size: number): void {
  const { f, a } = c, col = c.c, fade = fadeOf(c), open = c.ph === "before" ? ease(c.b) : c.ph === "after" ? 1 - c.q : 1;
  const [gx, gy] = alongAim(c, Math.min(80, c.R * 0.4)), R = 56 * size * open;
  if (gate === "circle") { rune(f, gx, gy, R, col, 0.9 * fade, c.tk); }
  else { // an open book on the floor, its pages fanned
    floorWash(f, gx, gy, R, col[0], 0.2 * fade);
    for (const s of [-1, 1]) inked(f, [gx, gy, gx + s * R * 0.9, gy - R * 0.25, gx + s * R, gy + R * 0.2, gx + s * R * 0.1, gy + R * 0.3], lighten(col[1], 0.5), 0.9 * fade * open, 2);
    f.moveTo(gx, gy).lineTo(gx, gy + R * 0.3).stroke({ color: STYLE.ink, width: 2, alpha: 0.8 * fade });
  }
  const leap = c.ph === "peak" ? ease(c.p) : c.ph === "after" ? 1 : 0, [tx, ty] = alongAim(c, reachOf(c));
  for (let k = 0; k < beasts; k++) {
    const off = (k - (beasts - 1) / 2) * 34 * size, rise = ease(c.ph === "before" ? c.b : 1), bx = lerp(gx + off, tx + off * 0.5, leap * 0.8), by = lerp(gy, ty, leap * 0.8), lift = 36 * size * rise + 40 * Math.sin(leap * Math.PI) * size;
    if (c.ph === "after" && c.q > 0.5) continue;
    a.ellipse(bx, by, 16 * size, 6 * size).fill({ color: STYLE.ink, alpha: 0.3 * fade });
    if (gate === "book") { // an owl: round body, two wings, big eyes
      const wx = 22 * size, flap = Math.sin(c.tk * 0.4 + k) * 6;
      for (const s of [-1, 1]) inked(a, [bx, by - lift, bx + s * wx, by - lift - 8 + flap, bx + s * wx * 1.1, by - lift + 14, bx + s * 6, by - lift + 16], mix(STYLE.stoneLight, col[0], 0.4), fade, 1.8);
      a.ellipse(bx, by - lift, 11 * size, 15 * size).fill({ color: mix(STYLE.bone, col[0], 0.3), alpha: fade }).stroke({ color: STYLE.ink, width: 1.8, alpha: 0.8 * fade });
      for (const s of [-1, 1]) { facet(a, bx + s * 4.5 * size, by - lift - 4 * size, 3.2 * size, 0xffd23f, fade); facet(a, bx + s * 4.5 * size, by - lift - 4 * size, 1.4 * size, STYLE.ink, fade); }
    } else { // a dragon: a long neck and head, two great wings, tail
      const s = c.ux >= 0 ? 1 : -1, d = 44 * size;
      for (const w of [-1, 1]) inked(a, [bx, by - lift, bx - s * d * 0.5, by - lift - d * (0.8 + 0.2 * Math.sin(c.tk * 0.15)) * w * w, bx - s * d * 1.1, by - lift - d * 0.2 * w, bx - s * d * 0.4, by - lift + 4], mix(darken(col[0], 0.3), STYLE.stone, 0.3), fade, 2);
      inked(a, [bx - s * d * 0.7, by - lift + 10, bx, by - lift - 6, bx + s * d * 0.5, by - lift - d * 0.7, bx + s * d * 0.95, by - lift - d * 0.72, bx + s * d * 0.8, by - lift - d * 0.5, bx + s * d * 0.3, by - lift + 4], mix(col[0], STYLE.bone, 0.25), fade, 2.2);
      facet(a, bx + s * d * 0.78, by - lift - d * 0.62, 3, col[1], fade);
      if (c.ph === "peak" && leap > 0.4) for (let i = 0; i < c.n(4); i++) flame(a, bx + s * (d * 1.1 + i * 20), by - lift - d * 0.5 + i * 6, 18 + i * 3, elementColors("fire"), 0.8 * fade, i, c.tk / 60);
    }
  }
}
const owl_parliament: Paint = (c) => summon(c, "book", 2, 1);
const apocalypse_dragon: Paint = (c) => summon(c, "circle", 1, 1.6);

/** Blizzard: a snow cloud gathers high over the field, its shadow on the floor under it, snow drives down at a slant onto the floor; drifts lie where it falls. */
const blizzard: Paint = (c) => {
  const { f, a } = c, col = elementColors("ice"), fade = fadeOf(c), R = Math.min(c.R, 240), gather = c.ph === "before" ? ease(c.b) : 1;
  floorWash(f, c.fx, c.fy, R * gather, 0x2a3a50, 0.35 * fade * (c.ph === "after" ? 0.4 : 1));
  arcRing(f, c.fx, c.fy, R * gather, col[0], 0.5 * fade, 2.5);
  if (c.ph !== "after") {
    for (let k = 0; k < c.n(7); k++) { const an = (TAU * k) / 7 + c.tk * 0.004, d = R * 0.5 * hash(k, 3) * gather; a.ellipse(c.fx + Math.cos(an) * d, c.fy - 210 + Math.sin(an) * d * 0.3, 54 + 22 * hash(k, 5), 24 + 8 * hash(k, 7)).fill({ color: k % 2 ? 0xcfd9e6 : 0xaab9cc, alpha: 0.75 * fade * gather }); }
    if (c.ph === "peak") for (let k = 0; k < c.n(40); k++) { const u = (c.tk * 0.03 + hash(k, 11)) % 1, sx = c.fx + (hash(k, 13) - 0.5) * 2 * R, sy = c.fy + (hash(k, 15) - 0.5) * R * Y_SCALE; a.moveTo(sx - 30 * (1 - u), sy - 200 * (1 - u)).lineTo(sx - 30 * (1 - u) + 6, sy - 200 * (1 - u) + 12).stroke({ color: 0xffffff, width: 2, alpha: 0.8 * fade * Math.min(1, u * 4) }); }
  }
  if (c.ph !== "before") for (let k = 0; k < c.n(9); k++) { const an = TAU * hash(k, 17), d = R * 0.8 * hash(k, 19); f.ellipse(c.fx + Math.cos(an) * d, c.fy + Math.sin(an) * d * Y_SCALE, 18 + 10 * hash(k, 21), 7).fill({ color: 0xf0f6ff, alpha: 0.7 * fade * (c.ph === "peak" ? c.p : 1) }); }
};

/** Hyper Beam: both hands charge an orb each, light spiralling into them, then a beam as wide as a house runs from the chest down the line, its track lit on the floor. */
const hyperbeam: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), L = reachOf(c) + 60, chest: [number, number] = [c.cx, c.cy - CHEST];
  if (c.ph === "before") {
    for (const s of [-1, 1]) { const ox = chest[0] + s * 24, oy = chest[1] + 4; facet(a, ox, oy, 5 + 11 * c.b, col[1], 0.5 + 0.5 * c.b); facet(a, ox, oy, 2 + 5 * c.b, 0xffffff, 0.9);
      for (let k = 0; k < c.n(6); k++) { const an = c.tk * 0.2 * s + (TAU * k) / 6, d = 46 * (1 - c.b) + 8; a.moveTo(ox + Math.cos(an) * d, oy + Math.sin(an) * d * 0.6).lineTo(ox + Math.cos(an) * d * 0.7, oy + Math.sin(an) * d * 0.42).stroke({ color: col[0], width: 2, alpha: 0.8 * c.b }); } }
    return;
  }
  const grow = c.ph === "peak" ? Math.min(1, c.p * 5) : 1, fall = c.ph === "after" ? c.q : 0, w = 44 * (1 - fall) * (c.ph === "peak" ? 1 - 0.3 * c.p : 1);
  const ex = chest[0] + c.ux * L * grow, ey = chest[1] + c.uy * L * grow, nx = -Math.sin(c.ang), ny = Math.cos(c.ang) * 0.3;
  if (c.ph === "after") { f.moveTo(c.cx, c.cy).lineTo(c.cx + c.ux * L, c.cy + c.uy * L).stroke({ color: STYLE.ink, width: 10, alpha: 0.4 * fade }); return; }
  f.moveTo(c.cx, c.cy).lineTo(c.cx + c.ux * L * grow, c.cy + c.uy * L * grow).stroke({ color: col[0], width: w * 0.9, alpha: 0.4 * fade });
  for (const [k, colr, al] of [[1, col[0], 0.55], [0.62, col[1], 0.85], [0.28, 0xffffff, 1]] as [number, number, number][]) a.poly([chest[0] + nx * w * k * 0.5, chest[1] + ny * w * k * 0.5, ex + nx * w * k * 0.35, ey + ny * w * k * 0.35, ex - nx * w * k * 0.35, ey - ny * w * k * 0.35, chest[0] - nx * w * k * 0.5, chest[1] - ny * w * k * 0.5]).fill({ color: colr, alpha: al * fade });
  facet(a, ex, ey, 20, col[1], 0.8 * fade);
  for (let k = 0; k < c.n(8); k++) { const u = hash(k, 3 + Math.floor(c.tk / 2)), bx = chest[0] + c.ux * L * grow * u, by = chest[1] + c.uy * L * grow * u; bolt(a, bx, by, bx + (hash(k, 5) - 0.5) * 50, by + (hash(k, 7) - 0.5) * 40, col[1], 1.6, 0.8 * fade, k); }
};

// ========================================================================= RANGER ========================================================================

const shaft = (g: Graphics, x: number, y: number, h: number, col: number, al: number): void => {
  inkLine(g, x, y, x + 2, y - h, STYLE.bone, 2, al); g.poly([x - 2.5, y - h * 0.15, x + 2.5, y - h * 0.15, x, y + 2]).fill({ color: col, alpha: al });
  g.poly([x - 2.5, y - h, x + 4.5, y - h - 3, x + 2, y - h + 8]).fill({ color: lighten(col, 0.3), alpha: al * 0.9 });
};

/** Storm of Arrows: a high arc of arrows hangs over the zone, the arrows fall one by one with their shadows tightening below and stand in the floor where they land. */
const storm_of_arrows: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), R = Math.min(c.R, 230), n = c.n(c.rung >= 5 ? 30 : 18);
  const tgt = c.ph === "before" ? c.b : 1;
  arcRing(f, c.fx, c.fy, R * (1.15 - 0.15 * tgt), col[0], 0.7 * tgt * fade, 2.5); floorWash(f, c.fx, c.fy, R, col[0], 0.12 * tgt * fade);
  if (c.ph === "before") { for (let k = 0; k < c.n(8); k++) { const u = (c.tk / 20 + hash(k, 3)) % 1; inkLine(a, c.cx, c.cy - CHEST, lerp(c.cx, c.fx, u), lerp(c.cy - CHEST, c.fy - 260, u), col[1], 1.4, 0.7 * c.b); } return; }
  for (let k = 0; k < n; k++) {
    const an = TAU * hash(k, 31), d = R * Math.sqrt(hash(k, 33)), lx = c.fx + Math.cos(an) * d, ly = c.fy + Math.sin(an) * d * Y_SCALE;
    const u = c.ph === "after" ? 1 : clamp(c.p * 1.4 - hash(k, 35) * 0.4, 0, 1), fall = u < 1 ? (1 - u) * (1 - u) : 0;
    if (u > 0 && u < 1) { arcRing(f, lx, ly, 10 + 14 * (1 - u), STYLE.ink, 0.35 * fade, 2); shaft(a, lx - 8 * fall, ly - 240 * fall, 32, col[1], fade); }
    else if (u >= 1) shaft(f, lx, ly, 34, col[1], fade * (c.ph === "after" ? 1 - c.q : 1));
  }
};

/** Hunter's Verdict: five tally strokes hang over the prey, one a hit, the fifth struck across; the shots go down the line and the tally drops. */
const hunters_verdict: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), [tx, ty] = alongAim(c, Math.min(reachOf(c), 220)), shown = c.ph === "before" ? Math.floor(c.b * 4.99) : 5;
  f.moveTo(c.cx, c.cy).lineTo(tx, ty).stroke({ color: STYLE.ink, width: 3, alpha: 0.35 * fade });
  arcRing(f, tx, ty, 34, col[0], 0.6 * fade, 2.5);
  const drop = c.ph === "after" ? c.q * 80 : 0, top = ty - 135 + drop;
  for (let k = 0; k < 4; k++) { if (k >= shown) break; inkLine(a, tx - 22 + k * 12, top, tx - 22 + k * 12, top + 38, STYLE.bone, 4, fade); }
  if (shown >= 4 && (c.ph !== "before" || c.b > 0.95)) inkLine(a, tx - 30, top + 30, tx + 26, top + 6, 0xd91f1a, 5, fade * (c.ph === "before" ? 1 : 1));
  if (c.ph === "peak") for (let k = 0; k < c.n(5); k++) { const u = clamp(c.p * 5 - k, 0, 1); if (u > 0 && u < 1) wedge(a, lerp(c.cx, tx, u - 0.1), lerp(c.cy - CHEST, ty - 40, u - 0.1), lerp(c.cx, tx, u), lerp(c.cy - CHEST, ty - 40, u), 4, col[1], 0.9 * fade, 1); if (u >= 1) facet(f, tx + (k - 2) * 7, ty + 4, 2.4, col[1], 0.8 * fade); }
};

/** Wolf Pack Volley: a howling wolf's head rises over the hunter and each seeking arrow runs as a wolf with a spirit trail, leaving paw prints. */
const wolf_pack_volley: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), s = c.ux >= 0 ? 1 : -1;
  if (c.ph !== "after") {
    const rise = c.ph === "before" ? ease(c.b) : 1, hx = c.cx, hy = c.cy - HEAD - 18 * rise, sz = 34 * (0.5 + 0.5 * rise);
    inked(a, [hx - sz * 0.5, hy + sz * 0.4, hx - sz * 0.55, hy - sz * 0.5, hx - sz * 0.2, hy - sz * 0.2, hx + sz * 0.1, hy - sz * 0.6, hx + sz * 0.3, hy - sz * 0.15, hx + sz * 0.5 * s, hy - sz * 0.55, hx + sz * 0.9 * s, hy - sz * 0.35, hx + sz * 0.45 * s, hy + sz * 0.05, hx + sz * 0.2, hy + sz * 0.45], mix(STYLE.stoneLight, col[0], 0.5), 0.95 * fade, 2);
    facet(a, hx + sz * 0.15 * s, hy - sz * 0.15, 2.5, 0xffd23f, fade);
  }
  const L = reachOf(c);
  for (let k = 0; k < c.n(5); k++) {
    const lane = (k - 2) * 16, u = c.ph === "peak" ? clamp(c.p * 1.2 - k * 0.05, 0, 1) : c.ph === "after" ? 1 : 0, [bx, by] = ground(c.cx, c.cy, c.ux * L * u - Math.sin(c.ang) * lane, Math.sin(c.ang) * L * u + Math.cos(c.ang) * lane);
    if (u > 0 && c.ph === "peak") { // a wolf: body, head, legs in a stride, spirit trail
      const bob = Math.sin(c.tk * 0.5 + k) * 2;
      wedge(a, bx - c.ux * 60, by - 22 - c.uy * 60, bx, by - 22, 8, col[0], 0.5 * fade, 0);
      inked(a, [bx - 12 * s, by - 20 + bob, bx + 8 * s, by - 24 + bob, bx + 16 * s, by - 28 + bob, bx + 20 * s, by - 22 + bob, bx + 8 * s, by - 14 + bob, bx - 12 * s, by - 14 + bob], mix(STYLE.stoneLight, col[1], 0.45), fade, 1.6);
      for (const l of [-1, 1]) a.moveTo(bx + l * 7, by - 14 + bob).lineTo(bx + l * 7 + Math.sin(c.tk * 0.5 + l) * 6, by - 2).stroke({ color: STYLE.ink, width: 2.5, alpha: fade });
    }
    if (c.ph !== "before") for (let j = 0; j < c.n(4); j++) { const pu = ((j + 1) / 5) * u, [px, py] = ground(c.cx, c.cy, c.ux * L * pu - Math.sin(c.ang) * lane, Math.sin(c.ang) * L * pu + Math.cos(c.ang) * lane); facet(f, px, py, 2.6, col[1], 0.5 * fade * (c.ph === "after" ? 1 - c.q : 1)); }
  }
};

/** Vanishing Assault: a puff of smoke where the hunter vanishes, each stab draws one side of a triangle round the prey, three daggers stand in the floor at its corners. */
const vanishing_assault: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), [tx, ty] = alongAim(c, Math.min(reachOf(c), 200)), R = 46;
  if (c.ph !== "after" || c.q < 0.5) for (let k = 0; k < c.n(10); k++) { const an = TAU * hash(k, 41), d = (14 + 28 * hash(k, 43)) * (c.ph === "before" ? 0.4 + 0.6 * c.b : 1), u = (c.tk / 30 + hash(k, 45)) % 1; facet(a, c.cx + Math.cos(an) * d, c.cy - 30 + Math.sin(an) * d * 0.6 - u * 20, 8 + 8 * hash(k, 47), mix(0x5a5a66, col[0], 0.2), 0.5 * fade * (1 - u) * (c.ph === "before" ? c.b : 1)); }
  const corner = (k: number): [number, number] => ground(tx, ty, Math.cos(-Math.PI / 2 + (TAU * k) / 3) * R, Math.sin(-Math.PI / 2 + (TAU * k) / 3) * R);
  const sides = c.ph === "before" ? 0 : c.ph === "peak" ? clamp(c.p * 3, 0, 3) : 3;
  for (let k = 0; k < 3; k++) { const u = clamp(sides - k, 0, 1); if (u <= 0) continue; const [x0, y0] = corner(k), [x1, y1] = corner((k + 1) % 3); f.moveTo(x0, y0).lineTo(lerp(x0, x1, u), lerp(y0, y1, u)).stroke({ color: STYLE.ink, width: 6, alpha: 0.6 * fade }); f.moveTo(x0, y0).lineTo(lerp(x0, x1, u), lerp(y0, y1, u)).stroke({ color: col[1], width: 3, alpha: fade }); }
  if (c.ph !== "before") for (let k = 0; k < 3; k++) { const [x, y] = corner(k); if (sides >= k + 0.2) { inked(a, [x - 3, y - 2, x, y - 26, x + 3, y - 2], lighten(STYLE.iron, 0.3), fade, 1.4); a.moveTo(x - 6, y - 2).lineTo(x + 6, y - 2).stroke({ color: STYLE.ink, width: 3, alpha: fade }); } }
  if (c.ph === "before") arcRing(f, tx, ty, R * (1.4 - 0.4 * c.b), col[0], 0.4 * c.b, 2);
};

/** Perfect Kill: a great eye opens over the hunter, a bullseye rings the prey's floor with a sight line across the arena; the shot is a line of light; a scar and a pierced bullseye stay. */
const perfect_kill: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), L = reachOf(c) + 40, [tx, ty] = alongAim(c, Math.min(reachOf(c), 240));
  const open = c.ph === "before" ? ease(c.b) : c.ph === "peak" ? 1 : 1 - 0.7 * c.q, ex = c.cx, ey = c.cy - HEAD - 26;
  if (c.ph !== "after" || c.q < 0.8) { // the eye
    const h = 14 * open + 2;
    a.poly([ex - 24, ey, ex, ey - h, ex + 24, ey, ex, ey + h]).fill({ color: lighten(col[1], 0.6), alpha: 0.95 * fade }).stroke({ color: STYLE.ink, width: 2, alpha: 0.85 * fade });
    facet(a, ex + c.ux * 5, ey, h * 0.6, col[0], fade); facet(a, ex + c.ux * 5, ey, h * 0.28, STYLE.ink, fade);
  }
  f.moveTo(c.cx, c.cy).lineTo(c.cx + c.ux * L, c.cy + c.uy * L).stroke({ color: col[0], width: 1.5, alpha: (c.ph === "before" ? c.b : 1) * 0.5 * fade });
  for (let k = 3; k >= 1; k--) arcRing(f, tx, ty, 12 * k * (c.ph === "before" ? 1.5 - 0.5 * c.b : 1), k % 2 ? STYLE.bone : 0xd91f1a, 0.8 * fade * (c.ph === "before" ? c.b : 1), 3);
  if (c.ph === "peak") { const u = clamp(c.p * 3, 0, 1); wedge(a, lerp(c.cx, tx, Math.max(0, u - 0.3)), lerp(c.cy - CHEST, ty - 40, Math.max(0, u - 0.3)), lerp(c.cx, tx, u), lerp(c.cy - CHEST, ty - 40, u), 7, 0xffffff, fade, 0); a.moveTo(c.cx, c.cy - CHEST).lineTo(lerp(c.cx, tx, u), lerp(c.cy - CHEST, ty - 40, u)).stroke({ color: col[1], width: 3, alpha: 0.9 * fade }); }
  if (c.ph === "after") { f.moveTo(c.cx, c.cy).lineTo(tx, ty).stroke({ color: STYLE.ink, width: 4, alpha: 0.4 * fade }); shaft(f, tx, ty, 30, col[1], fade); }
};

// ========================================================================= CLERIC ========================================================================

/** Hammer of Dawn: its shadow spreads on the floor under the foe while it hangs high winding up; it drops onto its shadow and slams, shock rings run out; a crater with rays stays. */
const hammer_of_dawn: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), R = Math.min(c.R, 150), x = c.fx, y = c.fy;
  const drop = c.ph === "peak" ? Math.pow(clamp(c.p * 2.5, 0, 1), 2) : c.ph === "after" ? 1 : 0, wind = c.ph === "before" ? ease(c.b) : 1, h = 330 * (1 - drop);
  floorWash(f, x, y, R * (0.35 + 0.5 * (c.ph === "before" ? c.b : 1)) * (0.5 + 0.5 * drop), STYLE.ink, 0.5 * fade); arcRing(f, x, y, R * 0.6, col[0], 0.5 * fade * wind, 2.5);
  if (c.ph !== "after") {
    const sz = 60 * (0.5 + 0.5 * wind), tilt = c.ph === "before" ? -0.5 * wind : -0.5 + 0.5 * Math.min(1, drop * 2), hy = y - h - 30;
    a.rect(0, 0, 0, 0);
    inkLine(a, x - Math.sin(tilt) * sz, hy + sz * 1.1, x + Math.sin(tilt) * sz * 0.2, hy - 10, STYLE.bone, 7, fade);
    inked(a, [x - sz * 0.6 + tilt * 30, hy - sz * 0.45, x + sz * 0.6 + tilt * 30, hy - sz * 0.45, x + sz * 0.7 + tilt * 30, hy + sz * 0.3, x - sz * 0.7 + tilt * 30, hy + sz * 0.3], mix(col[0], 0xffffff, 0.45), fade, 3);
    a.moveTo(x - sz * 0.6 + tilt * 30, hy - sz * 0.4).lineTo(x + sz * 0.6 + tilt * 30, hy - sz * 0.4).stroke({ color: col[1], width: 3, alpha: fade });
    a.moveTo(x, hy - sz).lineTo(x, y).stroke({ color: col[1], width: 2, alpha: 0.2 * fade * (1 - drop) });
  }
  if (c.ph === "before") return;
  const k = c.ph === "peak" ? c.p : 1;
  for (let i = 0; i < 3; i++) { const rr = R * clamp(k * 1.6 - i * 0.25, 0, 1); if (rr > 2) { arcRing(f, x, y, rr, STYLE.ink, 0.6 * fade * (1 - rr / R * 0.5), 7); arcRing(f, x, y, rr, col[1], fade * (1 - rr / R * 0.6), 3); } }
  crackStar(f, x, y, R * 0.8, c.seed, col, fade, c.n(6));
  if (c.ph === "after") for (let i = 0; i < c.n(10); i++) { const an = (TAU * i) / 10; f.moveTo(x, y).lineTo(x + Math.cos(an) * R * 0.9, y + Math.sin(an) * R * 0.9 * Y_SCALE).stroke({ color: col[1], width: 2, alpha: 0.35 * fade }); }
  if (c.ph === "peak") for (let i = 0; i < c.n(8); i++) { const an = TAU * hash(i, 61), out = R * 0.5 * c.p; chip(a, x + Math.cos(an) * out, y + Math.sin(an) * out * Y_SCALE - 20 * Math.sin(c.p * Math.PI), 3.5, an + c.tk * 0.1, col[1], fade); }
};

/** Angelic Descent: wings unfurl on the caster's back and a pool of light marks the landing; it flies there trailing afterimages and comes down in a column of light; feathers lie round the landing. */
const angelic_descent: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), ang = elementColors("holy"), R = Math.min(c.R, 130);
  const [lx, ly] = alongAim(c, Math.min(reachOf(c), 200)), open = c.ph === "before" ? ease(c.b) : c.ph === "peak" ? 1 - 0.3 * c.p : 0.4 * (1 - c.q);
  floorWash(f, lx, ly, R * 0.6 * (c.ph === "before" ? c.b : 1), ang[0], 0.4 * fade); arcRing(f, lx, ly, R * 0.6, ang[1], 0.6 * fade * (c.ph === "before" ? c.b : 1), 2);
  const fly = c.ph === "peak" ? ease(c.p * 1.5) : c.ph === "after" ? 1 : 0, bx = lerp(c.cx, lx, fly), by = lerp(c.cy, ly, fly) - 36 * Math.sin(fly * Math.PI) * 2;
  if (c.ph !== "after") {
    for (let g = 0; g < c.n(3) && c.ph === "peak"; g++) { const u = Math.max(0, fly - 0.08 * (g + 1)); facet(a, lerp(c.cx, lx, u), lerp(c.cy, ly, u) - CHEST - 36 * Math.sin(u * Math.PI) * 2, 10, ang[1], 0.3 * fade * (1 - g * 0.3)); }
    const flap = Math.sin(c.tk * 0.3);
    for (const s of [-1, 1]) for (let k = 0; k < 6; k++) { const u = k / 5, ay = -0.25 + 0.5 * u + flap * 0.15 * open, len = 62 * open * (0.7 + 0.5 * (1 - Math.abs(u - 0.4))); inked(a, [bx + s * 6, by - CHEST + 4 - 8 * u, bx + s * (6 + len * Math.cos(ay)), by - CHEST - 26 * (1 - u) + len * Math.sin(ay) * 0.7, bx + s * (6 + len * Math.cos(ay) * 0.9), by - CHEST - 18 * (1 - u) + len * Math.sin(ay) * 0.9 + 8, bx + s * 4, by - CHEST + 8], k % 2 ? 0xffffff : lighten(ang[1], 0.4), 0.92 * fade, 1.2); }
  }
  if (c.ph === "peak" && c.p > 0.6) { const u = (c.p - 0.6) / 0.4; a.moveTo(lx, ly).lineTo(lx, ly - 320).stroke({ color: ang[0], width: 56 * Math.sin(u * Math.PI), alpha: 0.4 * fade }); a.moveTo(lx, ly).lineTo(lx, ly - 320).stroke({ color: 0xffffff, width: 18 * Math.sin(u * Math.PI), alpha: 0.9 * fade }); arcRing(f, lx, ly, R * u, ang[1], 0.8 * fade * (1 - u), 4); }
  if (c.ph === "after") for (let k = 0; k < c.n(9); k++) { const an = TAU * hash(k, 71), d = R * 0.7 * hash(k, 73); inked(f, [lx + Math.cos(an) * d - 4, ly + Math.sin(an) * d * Y_SCALE, lx + Math.cos(an) * d, ly + Math.sin(an) * d * Y_SCALE - 3, lx + Math.cos(an) * d + 4, ly + Math.sin(an) * d * Y_SCALE + 1], 0xffffff, 0.8 * fade, 1); }
  void col;
};

/** Judgment Day: a sigil burns on the floor where each column falls and a pair of scales hangs in the sky over it; the column drives down onto its foot, pulsing with each hit; a scorched sigil stays. */
const judgment_day: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), R = Math.min(c.R, 150) * 0.55, x = c.fx, y = c.fy;
  const burn = c.ph === "before" ? ease(c.b) : 1;
  rune(f, x, y, R * burn, col, (c.ph === "after" ? 0.6 * (1 - c.q) : 1) * fade, c.tk);
  if (c.ph === "after") { crackStar(f, x, y, R, c.seed, col, 0.6 * fade, 4); return; }
  const hy = y - 215, tilt = Math.sin(c.tk * 0.05) * 6 * burn, sw = 40 * burn; // the scales
  inkLine(a, x, hy, x, hy + 40, STYLE.grace, 4, fade * burn); inkLine(a, x - sw, hy + tilt, x + sw, hy - tilt, STYLE.grace, 3.5, fade * burn);
  for (const s of [-1, 1]) { const px = x + s * sw, py = hy + tilt * s * -1 + 28; inkLine(a, px, hy + tilt * s * -1, px, py, STYLE.graceDark, 1.5, fade * burn); a.ellipse(px, py, 15, 5).fill({ color: STYLE.gracePale, alpha: fade * burn }).stroke({ color: STYLE.ink, width: 1.8, alpha: 0.85 * fade }); }
  if (c.ph === "peak") { const drop = clamp(c.p * 3, 0, 1), w = (30 + 14 * Math.sin(c.tk * 0.7)) * Math.min(1, c.p * 4 + 0.2); a.moveTo(x, y - 380 * (1 - drop)).lineTo(x, y).stroke({ color: col[0], width: w * 1.5, alpha: 0.4 * fade }); a.moveTo(x, y - 380 * (1 - drop)).lineTo(x, y).stroke({ color: col[1], width: w * 0.55, alpha: 0.9 * fade }); a.moveTo(x, y - 380 * (1 - drop)).lineTo(x, y).stroke({ color: 0xffffff, width: w * 0.2, alpha: fade }); arcRing(f, x, y, R * (0.6 + 0.6 * (c.tk % 12) / 12), col[1], 0.6 * fade * (1 - (c.tk % 12) / 12), 3); }
};

/** Sanctuary: the circle is drawn round the caster on the floor, its rim running round like a pen; a dome of ribs stands up out of it, ripples run out through its life, it sinks back in the after. */
const sanctuary: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), R = Math.min(c.R, 170), x = c.cx, y = c.cy, draw = c.ph === "before" ? c.b : 1, sink = c.ph === "after" ? 1 - c.q : 1;
  floorWash(f, x, y, R * draw, col[0], 0.22 * fade); arcRing(f, x, y, R, STYLE.ink, 0.6 * fade * draw, 7);
  arcRing(f, x, y, R, col[1], 0.9 * fade, 3.5, -Math.PI / 2, -Math.PI / 2 + TAU * draw);
  if (c.ph === "before") { const pa = -Math.PI / 2 + TAU * draw; facet(a, x + Math.cos(pa) * R, y + Math.sin(pa) * R * Y_SCALE, 4, 0xffffff, 0.9); return; }
  const rise = (c.ph === "peak" ? ease(c.p * 2) : 1) * sink;
  for (let k = 0; k < 8; k++) { // ribs: arcs from the rim to the apex
    const an = (TAU * k) / 8, [ex, ey] = ground(x, y, Math.cos(an) * R * 0.95, Math.sin(an) * R * 0.95), apx = x, apy = y - R * 0.95 * rise, pts: number[] = [];
    for (let i = 0; i <= 10; i++) { const u = i / 10; pts.push(lerp(ex, apx, u * u * 0.9 + u * 0.1 * 0), lerp(ey, apy, Math.sin(u * Math.PI * 0.5)) - Math.sin(u * Math.PI) * R * 0.1 * rise); }
    a.poly(pts, false).stroke({ color: STYLE.ink, width: 6.5, alpha: 0.5 * fade }); a.poly(pts, false).stroke({ color: lighten(col[1], 0.3), width: 3.5, alpha: 0.9 * fade });
  }
  arcRing(a, x, y - 0, R * 0.55, col[1], 0.0, 1);
  const rp = (c.tk % 36) / 36; arcRing(f, x, y, R * rp, col[1], 0.55 * fade * (1 - rp), 3); arcRing(f, x, y, R * ((rp + 0.5) % 1), col[0], 0.3 * fade, 2);
  facet(a, x, y - R * 0.95 * rise, 5 + 2 * Math.sin(c.tk * 0.2), 0xffffff, 0.9 * fade);
};

/** Divine Resurrection: a wide column of light falls on the caster and an ankh rises up it on spreading wings; the heal runs out as a pale ring. */
const divine_resurrection: Paint = (c) => {
  const { f, a } = c, col = c.c, fade = fadeOf(c), R = Math.min(c.R, 170), x = c.cx, y = c.cy, open = c.ph === "before" ? ease(c.b) : c.ph === "peak" ? 1 : 1 - c.q;
  floorWash(f, x, y, 60 * open + 16, col[0], 0.4 * fade); arcRing(f, x, y, 44 * open + 8, col[1], 0.8 * fade, 3);
  a.moveTo(x, y).lineTo(x, y - 360).stroke({ color: col[0], width: 70 * open, alpha: 0.3 * fade }); a.moveTo(x, y).lineTo(x, y - 360).stroke({ color: 0xffffff, width: 26 * open, alpha: 0.6 * fade });
  const ay = y - 70 - 150 * (c.ph === "before" ? ease(c.b) : 1) * 0.5 - 22 * Math.sin(c.tk * 0.06);
  const sp = (c.ph === "before" ? c.b : 1) * 54;
  for (const s of [-1, 1]) for (let k = 0; k < 4; k++) inked(a, [x + s * 5, ay + 4 * k, x + s * (sp * (0.5 + 0.2 * k)), ay - 12 + 5 * k - 10 * Math.sin(c.tk * 0.2), x + s * (sp * (0.45 + 0.2 * k)), ay + 4 + 5 * k], k % 2 ? 0xffffff : lighten(col[1], 0.5), 0.9 * fade * open, 1.2);
  const loop = (x0: number, y0: number, w: number, h: number) => a.ellipse(x0, y0, w, h);
  loop(x, ay - 22, 11, 14).stroke({ color: STYLE.ink, width: 8, alpha: 0.5 * fade * open }); loop(x, ay - 22, 11, 14).stroke({ color: STYLE.grace, width: 5, alpha: fade * open });
  a.moveTo(x, ay - 8).lineTo(x, ay + 30).stroke({ color: STYLE.ink, width: 9, alpha: 0.5 * fade * open }); a.moveTo(x, ay - 8).lineTo(x, ay + 30).stroke({ color: STYLE.grace, width: 5, alpha: fade * open });
  a.moveTo(x - 18, ay + 4).lineTo(x + 18, ay + 4).stroke({ color: STYLE.ink, width: 9, alpha: 0.5 * fade * open }); a.moveTo(x - 18, ay + 4).lineTo(x + 18, ay + 4).stroke({ color: STYLE.grace, width: 5, alpha: fade * open });
  if (c.ph !== "before") { const k = c.ph === "peak" ? c.p : 1; arcRing(f, x, y, R * ease(k), STYLE.gracePale, 0.8 * fade * (1 - k * 0.6), 4); }
  void spike; void rock; void arcScreen; void wing;
};

/** The hand-made stages by Skill id; a Skill (or a follow-up that starts with its id) found here draws these instead of its kind's painter. */
export const OWN_STAGES: Record<string, Paint> = {
  raging_bull, tectonic_slam, unbreakable, headsman, ragnarok_cleave,
  fire_carpet, owl_parliament, apocalypse_dragon, blizzard, hyperbeam,
  storm_of_arrows, hunters_verdict, wolf_pack_volley, vanishing_assault, perfect_kill,
  hammer_of_dawn, angelic_descent, judgment_day, sanctuary, divine_resurrection,
};
const ORDER = Object.keys(OWN_STAGES).sort((x, y) => y.length - x.length);

/** The hand-made painter of a Skill id, or undefined (a follow-up such as `hunters_verdict_kick` uses its Skill's). */
export function ownStage(aid: string): Paint | undefined {
  if (OWN_STAGES[aid]) return OWN_STAGES[aid];
  for (const k of ORDER) if (aid.startsWith(k + "_")) return OWN_STAGES[k];
  return undefined;
}
