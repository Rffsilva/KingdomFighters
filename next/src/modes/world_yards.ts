// The Open World's field-boss yards and the six gods' arenas, floor and air (world_painter.gd _draw_yards / _draw_yard_air / _draw_god_*, orc_yards.gd, barrow_painter.gd,
// ember_painter.gd, troll_view.gd, dragonkin_painter.gd). Every mechanic gets a visible cause: the floor says where a blow lands, the air stands over the fighters.
// It reads the controllers (FieldBoss and its kin) and draws; it never writes them. The floor is in ground px (the layer squashes y), the air in screen-plane px.
import * as G from "../gd/runtime";
import { Pen, darken, lighten, mix, unit as U, type Pt } from "./world_ops";
import { FieldBoss } from "../sim/field_boss";
import { OrcBoss } from "../sim/orc_boss";
import { GorthakFight } from "../sim/gorthak_fight";
import { BarrowBoss } from "../sim/barrow_boss";
import { MorwenFight } from "../sim/morwen_fight";
import { DemonBoss } from "../sim/demon_boss";
import { ZulVaharFight } from "../sim/zul_vahar_fight";
import { TrollBoss } from "../sim/troll_boss";
import { UlgrimFight } from "../sim/ulgrim_fight";
import { DragonkinBoss } from "../sim/dragonkin_boss";
import { AurelionFight } from "../sim/aurelion_fight";
import { SkrabbaFight } from "../sim/skrabba_fight";
import { ClauseRules } from "../sim/clause_rules";
import { FighterState } from "../sim/fighter_state";
import type { Op } from "../client/vec_ops";

const Y = 0.8, TAU = Math.PI * 2, UNITS = 100;
const SONG_COLORS = ["flame_red", "flame_green", "song", "gold"], PLUME_COLORS = ["flame_orange", "flame_red", "song", "flame_blue"];
const pulse = (t: number, rate = 0.2) => 0.5 + 0.5 * Math.sin(t * rate);
const clamp = (v: number, a = 0, b = 1) => Math.max(a, Math.min(b, v));
const v = (a: any): Pt => [Number(a.x), Number(a.y)];

/** What the yards draw into this tick. */
export class YardCtx {
  readonly floor: Pen;
  readonly air: Pen;
  constructor(readonly col: (k: string) => number, readonly tick: number, readonly sim: any, readonly runner: any, readonly map: any, readonly px: number, readonly py: number) {
    this.floor = new Pen(col, tick);
    this.air = new Pen(col, tick);
  }
  c = (k: string): number => this.col(k);
  /** A fighter's world px. */
  fp(i: number): Pt { const p = this.sim.fighters[i].pos; return [p.x / UNITS, p.y / UNITS]; }
  /** World px to a screen-plane foot for the air pen. */
  foot(p: Pt): Pt { return [p[0], p[1] * Y]; }
  /** Whether a world point is near the player (the screen sees about 1100 x 620 px; margin m). */
  near(p: Pt, m = 300): boolean { return Math.abs(p[0] - this.px) < 600 + m && Math.abs(p[1] - this.py) < 420 + m; }
  /** Puts the air pen's origin on a world point's screen foot. */
  at(p: Pt): void { this.air.at(p[0], p[1] * Y); }
  /** A shadow under an air piece: a dark ellipse on the floor (the soft cast shadow of Depth.cast, simplified to one blob). */
  shadow(p: Pt, rx: number, alpha = 0.3): void { this.floor.gdisc(p[0] + rx * 0.25, p[1], rx, this.c("ink"), alpha); }
  ring(p: Pt, r: number, fill: number, fa: number, line?: number, la = 1, lw = 3): void { this.floor.gdisc(p[0], p[1], r, fill, fa, line, la, lw); }
  mark(p: Pt, r: number, warn: number, col: number): void { this.ring(p, r, col, 0.12 + 0.4 * clamp(warn), col, 0.9, 3); }
}

export const SCENE_DRAWN = ["dragon_egg", "frost_crystal", "forge_anvil", "skrabba_hand", "war_drum", "orc_catapult", "moss_patch", "troll_boulder", "troll_cauldron", "storm_rod", "wing_pinion"];

/** The yards and arenas of every camp that fights now. */
export function drawYards(x: YardCtx): void {
  const m = x.map, r = x.runner;
  m.camps.forEach((camp: any, k: number) => {
    if (!camp.$has("boss")) return;
    const run = r.camps[k];
    if (!run || run.get("state") !== 1) return;
    const field = run.get("field");
    if (!field) return;
    const center = v(camp.get("center"));
    if (!m.arena && !x.near(center, 900)) return; // a god's arena is one fight: always painted
    const radius = Number(camp.get("radius"));
    yardFloor(x, field, camp, center, radius);
    yardAir(x, field, camp, center, radius);
  });
  patrols(x);
}

function yardFloor(x: YardCtx, f: any, camp: any, center: Pt, radius: number): void {
  if (f instanceof DemonBoss || f instanceof ZulVaharFight) return emberFloor(x, f, radius);
  if (f instanceof SkrabbaFight) return skrabbaFloor(x, f);
  if (f instanceof UlgrimFight) return ulgrimFloor(x, f);
  if (f instanceof BarrowBoss) return barrowFloor(x, f);
  if (f instanceof MorwenFight) return morwenFloor(x, f);
  if (f instanceof GorthakFight) return gorthakFloor(x, f);
  if (f instanceof OrcBoss) return orcFloor(x, f, camp, center, radius);
  if (f instanceof AurelionFight) return aurelionFloor(x, f);
  if (f instanceof DragonkinBoss) return dragonFloor(x, f, center, radius);
  // The goblin yards: the ring, Snaggle's mud, the plates, Gutrot's aim line.
  const c = x.c;
  x.ring(center, radius, 0, 0, c("ink"), 0.35, 4);
  for (const mud of f.mud) x.ring(v(mud.get("pos")), Number(FieldBoss.MUD_RADIUS), darken(c("mud"), 0.3), Math.min(1, mud.get("ticks") / 120) * 0.85);
  for (const p of f.plates) {
    const ps = v(p.get("pos")), ready = p.get("rearm") === 0, col = ready ? c("trap") : c("iron");
    x.ring(ps, 26, darken(col, 0.25), 1, x.c("ink"), 1, 2);
    const kind = String(p.get("kind"));
    if (kind === "spike") for (let j = 0; j < 4; j++) { const a = (j * TAU) / 4 + 0.4; x.floor.gpoly([[ps[0] + Math.cos(a) * 4, ps[1] + Math.sin(a) * 4], [ps[0] + Math.cos(a + 1.5) * 4, ps[1] + Math.sin(a + 1.5) * 4], [ps[0] + Math.cos(a) * 12, ps[1] + Math.sin(a) * 12]], lighten(col, 0.3), 1); }
    else if (kind === "net") { for (let j = 0; j < 3; j++) x.floor.gline([ps[0] - 18 + j * 18, ps[1] - 8], [ps[0] - 18 + j * 18, ps[1] + 8], c("bone"), 1.5); x.floor.gline([ps[0] - 20, ps[1]], [ps[0] + 20, ps[1]], c("bone"), 1.5); }
    else x.floor.garc(ps[0], ps[1], 14 + (ready ? 4 : 0), 0, TAU, c("gold"), 3);
  }
  if (f instanceof TrollBoss) trollBossFloor(x, f);
  if (String(f.id) === "gutrot" && String(f.phase) === "aim") {
    const b = x.fp(f.boss), d = v(f.dir);
    x.floor.gline(b, [b[0] + d[0] * 0.9, b[1] + d[1] * 0.9], c("flame_red"), 34, 0.55);
  }
}

function yardAir(x: YardCtx, f: any, camp: any, center: Pt, radius: number): void {
  if (f instanceof DemonBoss || f instanceof ZulVaharFight) return emberAir(x, f);
  if (f instanceof SkrabbaFight) return skrabbaAir(x, f);
  if (f instanceof UlgrimFight) return ulgrimAir(x, f);
  if (f instanceof TrollBoss) trollBossAir(x, f);
  if (f instanceof BarrowBoss) return barrowAir(x, f);
  if (f instanceof MorwenFight) return morwenAir(x, f);
  if (f instanceof GorthakFight) return gorthakAir(x, f);
  if (f instanceof OrcBoss) return orcAir(x, f);
  if (f instanceof AurelionFight) return aurelionAir(x, f);
  if (f instanceof DragonkinBoss) return dragonAir(x, f);
  const c = x.c, id = String(f.id), P = x.air;
  if (id === "snaggle" && String(f.phase) === "burrowed") {
    const hump = v(f.hump);
    if (!x.near(hump)) return;
    x.at(x.foot(hump));
    P.ell(0, 0, 54, 26, darken(c("mud"), 0.2));
    P.ell(0, -8, 40, 22, lighten(c("mud"), 0.05));
    if (f.timer <= Number(FieldBoss.BELL_TICKS)) P.arc(0, 0, Number(FieldBoss.ERUPT_RADIUS) * (0.5 + (0.5 * (f.timer % 10)) / 10), 0, TAU, c("flame_red"), 3, 0.9, 24);
  } else if (id === "mazka") {
    for (const fire of f.fires) {
      const w = x.fp(fire.get("slot"));
      if (!x.near(w)) continue;
      x.at(x.foot(w));
      if (fire.get("lit")) {
        const col = c("flame_blue");
        for (let j = 0; j < 3; j++) { const h = 34 + 10 * Math.sin(x.tick * 0.22 + j * 2 + fire.get("slot")), px = (j - 1) * 10; P.poly([[px - 8, -10], [px + 8, -10], [px + Math.sin(x.tick * 0.2 + j) * 4, -10 - h]], lighten(col, 0.2 * (j % 2)), false); }
        for (let h = 0; h < Math.trunc(fire.get("hits")); h++) P.circ(-10 + h * 10, 6, 3, c("bone"));
      } else P.ell(0, 0, 16, 7, c("ink"), false, 0.7);
    }
  }
  void camp; void center; void radius;
}

// --- patrols on their rounds carry a lantern ---
function patrols(x: YardCtx): void {
  const c = x.c, P = x.air;
  (x.runner.patrols ?? []).forEach((run: any, k: number) => {
    if (run.get("state") !== 1) return;
    const at = v(run.get("at"));
    if (!x.near(at, 100)) return;
    x.at(x.foot(at));
    const sx = 18, sy = -46 + Math.sin(x.tick * 0.15 + k) * 2;
    if (run.get("hunting")) { P.poly([[sx - 4, sy - 30], [sx + 4, sy - 30], [sx + 2, sy - 14], [sx - 2, sy - 14]], c("flame_red"), false); P.circ(sx, sy - 8, 3, c("flame_red")); }
    else { P.glow(sx, sy, 54, 0.35, c("fire")); P.circ(sx, sy, 5, c("fire")); P.arc(sx, sy, 5, 0, TAU, c("ink"), 1.5, 1, 10); }
  });
}

// --- the Orc lands ---
function orcFloor(x: YardCtx, f: any, camp: any, center: Pt, radius: number): void {
  const c = x.c, id = String(f.id);
  x.ring(center, radius, 0, 0, c("ink"), 0.35, 4);
  if (id === "brakka") {
    for (let k = 0; k < 4; k++) { const p = v(f._ring(f.center, k * 2 + 1, 8, OrcBoss.POST_RING)); x.floor.gdisc(p[0], p[1], 14, c("ink"), 0.6); }
    const at = v(f.banner_at());
    if (String(f.banner) === "up") {
      const pl = pulse(x.tick, 0.08);
      x.ring(at, Number(OrcBoss.RALLY_RADIUS), c("pennant_a"), 0.08 + 0.05 * pl, c("pennant_a"), 0.55, 3);
      if (f.cut > 0) { const share = f.cut / Number(OrcBoss.CUT_TICKS); x.ring(at, Number(OrcBoss.CUT_RADIUS), c("bone"), 0.12 * share, c("bone"), 0.9, 5 * share + 2); }
      else x.ring(at, Number(OrcBoss.CUT_RADIUS), 0, 0, c("bone"), 0.35, 2);
    } else x.ring(at, Number(OrcBoss.CUT_RADIUS), 0, 0, c("ink"), 0.5, 2);
  } else if (id === "urzha") {
    for (const d of f.drums) if (d.get("up")) { const warn = String(f.slam) === "slam"; x.ring(v(d.get("pos")), Number(OrcBoss.SHELTER_PX), c("gold"), warn ? 0.18 : 0.07, c("gold"), warn ? 0.95 : 0.4, 3); }
    if (String(f.slam) === "slam") { const share = 1 - f.slam_ticks / Number(OrcBoss.SLAM_TELEGRAPH); x.ring(center, radius, c("flame_red"), 0.08 + 0.3 * share, c("flame_red"), 0.9, 4); }
  } else if (id === "gorrek") {
    if (f.twin < 0) return;
    const live = String(f.bond) !== "bonded";
    x.floor.gline(v(f._px(f.boss)), v(f._px(f.twin)), c("flame_red"), live ? 3 : 6, live ? 0.45 : 0.95);
  } else if (id === "hakka") {
    const boss = v(f._px(f.boss));
    for (const s of f.escorts) if (x.runner._alive(s)) x.floor.gline(v(f._px(s)), boss, c("gold"), 2, 0.35);
    if (f.rage > 0) { const heat = f.rage / Number(OrcBoss.RAGE_MAX); x.ring(boss, 90 + 60 * heat, c("flame_red"), 0.1 + 0.2 * heat, c("flame_red"), 0.9, 3); }
  }
  void camp;
}

function orcAir(x: YardCtx, f: any): void {
  const c = x.c, id = String(f.id), P = x.air;
  if (id === "brakka") {
    const at = v(f.banner_at());
    if (!x.near(at, 200)) return;
    x.shadow(at, 24); x.at(x.foot(at));
    if (String(f.banner) === "up") {
      const top: Pt = [0, -150], wave = Math.sin(x.tick * 0.1) * 8;
      P.seg([0, 0], top, c("wood_dark"), 7); P.seg([0, 0], top, c("wood"), 3);
      P.poly([[3, -146], [70, -140 + wave], [58, -116], [76, -92 - wave], [3, -88]], c("pennant_a"));
      P.poly([[10, -124], [46, -122 + wave * 0.5], [10, -108]], c("bone"), false);
      P.circ(0, -158, 9, c("bone")); P.circ(-3, -159, 2.2, c("ink")); P.circ(3, -159, 2.2, c("ink"));
    } else { P.seg([-60, 10], [40, -4], c("wood_dark"), 6); P.poly([[-60, 6], [-10, 12], [-20, 26], [-70, 24]], darken(c("pennant_a"), 0.3)); }
  } else if (id === "urzha") {
    for (const d of f.drums) {
      const w = v(d.get("pos"));
      if (!x.near(w, 140)) continue;
      x.shadow(w, 34); x.at(x.foot(w));
      // The drum itself (a war drum picture in the Godot painter): a barrel of hide on a stand, red marks for the hits it has taken.
      drum(P, c, !!d.get("up"));
      if (d.get("up")) for (let h = 0; h < Math.trunc(d.get("hits")); h++) P.circ(-12 + h * 12, -62, 4, c("flame_red"));
    }
    const u = x.foot(v(f._px(f.boss)));
    if (f.stacks > 0 && x.near([u[0], u[1] / Y], 200)) { x.air.at(u[0], u[1]); for (let k = 0; k < Number(OrcBoss.CHANT_MAX); k++) P.circ(-50 + k * 20, -170, 6, k < f.stacks ? c("flame_orange") : c("ink"), k < f.stacks ? 1 : 0.5); }
  } else if (id === "gorrek") {
    if (String(f.bond) !== "bonded") return;
    const other = f.fallen === f.boss ? f.twin : f.boss, s = x.foot(v(f._px(other)));
    const share = f.bond_ticks / Number(OrcBoss.BOND_TICKS);
    x.air.at(s[0], s[1]); P.arc(0, -60, 60, -Math.PI / 2, -Math.PI / 2 + TAU * share, c("flame_red"), 6, 0.95, 32);
    const lie = x.foot(v(f._px(f.fallen))); x.air.at(lie[0], lie[1]); P.arc(0, 0, 40 + 4 * Math.sin(x.tick * 0.3), 0, TAU, c("flame_red"), 3, 0.8, 20);
  } else if (id === "hakka") {
    const u = x.foot(v(f._px(f.boss)));
    if (!x.near([u[0], u[1] / Y], 200)) return;
    x.air.at(u[0], u[1]);
    for (let k = 0; k < Number(OrcBoss.RAGE_MAX); k++) P.circ(-40 + k * 20, -170, 6, k < f.rage ? c("flame_red") : c("ink"), k < f.rage ? 1 : 0.5);
  }
}

function drum(P: Pen, c: (k: string) => number, up: boolean): void {
  P.box(0, -6, 52, up ? 44 : 20, 10, c("wood_dark"), c("hide"));
  P.ell(0, up ? -52 : -28, 28, 9, up ? c("hide") : darken(c("hide"), 0.4));
  if (!up) { P.seg([-14, -30], [10, -22], c("ink"), 3); }
  P.poly([[-26, 0], [-34, 8], [-18, 4]], c("wood_dark"), false); P.poly([[26, 0], [34, 8], [18, 4]], c("wood_dark"), false);
}

function gorthakFloor(x: YardCtx, f: any): void {
  const c = x.c, center = v(f.center), half = Number(x.sim.config.arena_half_width);
  x.ring(center, half, 0, 0, c("ink"), 0.6, 6);
  // The Maw behind him: a great iron gate with a mouth that glows while the window is open.
  const open = f.window / Number(GorthakFight.WINDOW_TICKS), glow = 0.15 + 0.5 * clamp(open * 3);
  x.ring(center, 330, c("ink"), 0.4); x.ring(center, 290, darken(c("rust"), 0.45), 1); x.ring(center, 230, c("flame_red"), glow);
  x.floor.garc(center[0], center[1], 290, 0, TAU, c("flame_red"), 6, 0.4 + 0.5 * open);
  for (let k = 0; k < 14; k++) { const a = (TAU * k) / 14, bx = center[0] + Math.cos(a) * 270, by = center[1] + Math.sin(a) * 270; x.floor.gpoly([[bx - 9, by], [bx + 9, by], [bx, by - (46 + 8 * open) / Y]], c("bone"), 1); }
  for (const fm of f.formations) {
    const kind = String(fm.get("kind")), st = String(fm.get("state"));
    if (kind === "charge" && (st === "aim" || st === "rest")) {
      const share = st === "aim" ? 1 - fm.get("timer") / Number(GorthakFight.LANE_AIM) : 0, d = v(fm.get("dir")).map((q) => q / 1000) as Pt, perp: Pt = [-d[1], d[0]];
      const hf = (Number(GorthakFight.RIDERS) * Number(GorthakFight.RIDER_SPACING)) * 0.5, a = v(fm.get("pos")), b: Pt = [a[0] + d[0] * half * 2, a[1] + d[1] * half * 2];
      x.floor.gpoly([[a[0] - perp[0] * hf, a[1] - perp[1] * hf], [b[0] - perp[0] * hf, b[1] - perp[1] * hf], [b[0] + perp[0] * hf, b[1] + perp[1] * hf], [a[0] + perp[0] * hf, a[1] + perp[1] * hf]], c("flame_red"), 0.08 + 0.3 * share);
    }
  }
  for (const st of f.strikes) { const warn = 1 - st.get("ticks") / 90, col = c("flame_red"); x.ring(v(st.get("pos")), Number(st.get("radius")), col, 0.15 + 0.35 * clamp(warn), col, 0.9, 3); }
  for (const fm of f.formations) {
    const kind = String(fm.get("kind"));
    if (kind === "tide" || kind === "wall") {
      const d = v(fm.get("dir")).map((q) => q / 1000) as Pt, perp: Pt = [-d[1], d[0]], hf = Number(fm.get("size")) * 55, a = v(fm.get("pos"));
      x.floor.gpoly([[a[0] - perp[0] * hf, a[1] - perp[1] * hf], [a[0] + perp[0] * hf, a[1] + perp[1] * hf], [a[0] + perp[0] * hf - d[0] * 40, a[1] + perp[1] * hf - d[1] * 40], [a[0] - perp[0] * hf - d[0] * 40, a[1] - perp[1] * hf - d[1] * 40]], c("iron"), 0.35);
    }
  }
}

function gorthakAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air, center = v(f.center);
  if (x.near(center, 400)) {
    x.at(x.foot(center));
    if (f.rest === 0 && f.window === 0) {
      const pl = pulse(x.tick, 0.1);
      for (let k = 0; k < 10; k++) { const a = (TAU * k) / 10 + x.tick * 0.01; P.ell(Math.cos(a) * 120, Math.sin(a) * 120 * Y - 130, 16, 22, c("iron"), false, 0.35 + 0.2 * pl); }
    } else if (f.window > 0) P.arc(0, -150, 130 + 10 * Math.sin(x.tick * 0.2), 0, TAU, c("flame_red"), 5, 0.5 + 0.4 * (f.window / Number(GorthakFight.WINDOW_TICKS)), 32);
  }
  for (const fm of f.formations) {
    if (String(fm.get("kind")) !== "battery") continue;
    for (const slot of fm.get("members")) if (x.runner._alive(slot)) {
      const w = v(f._px(slot));
      if (!x.near(w, 160)) continue;
      x.shadow(w, 44); x.at(x.foot(w));
      const wind = clamp(1 - fm.get("timer") / Number(GorthakFight.CATAPULT_TELEGRAPH)), pose = Math.max(0, Math.min(3, Math.trunc(wind * 3.99)));
      catapult(P, c, pose);
    }
  }
}

function catapult(P: Pen, c: (k: string) => number, pose: number): void {
  P.box(0, -4, 64, 16, 14, c("wood_dark"), c("wood"));
  for (const sx of [-24, 24]) P.ell(sx, -2, 12, 12, c("wood_dark"));
  const ang = -1.2 + pose * 0.55;
  P.seg([0, -18], [Math.cos(ang) * 60, -18 + Math.sin(ang) * 60], c("wood"), 7);
  P.ell(Math.cos(ang) * 60, -18 + Math.sin(ang) * 60, 11, 9, c("rocks"));
}

// --- the Barrowfields ---
function barrowFloor(x: YardCtx, f: any): void {
  const c = x.c, id = String(f.id);
  if (id === "cartographer") {
    const T = Number(BarrowBoss.TILE_PX), GR = Number(BarrowBoss.GRID);
    for (let yy = 0; yy < GR; yy++) for (let xx = 0; xx < GR; xx++) {
      const tc = v(f.tile_center(new G.V2i(xx, yy))), o: Pt = [tc[0] - T / 2, tc[1] - T / 2];
      const burning = f.ink[yy * GR + xx] === 1, coming = f.warning() && f.next_ink[yy * GR + xx] === 1;
      const quad: Pt[] = [[o[0], o[1]], [o[0] + T, o[1]], [o[0] + T, o[1] + T], [o[0], o[1] + T]];
      x.floor.gpoly(quad, burning ? c("ink_tile") : c("bone"), burning ? 0.9 : 0.16);
      let edge = c("bone"), ea = 0.3;
      if (burning) { edge = c("song"); ea = 0.7; } else if (coming && Math.trunc(x.tick / 4) % 2 === 0) { edge = c("song"); ea = 0.95; x.floor.gpoly(quad, c("ink_tile"), 0.5); }
      x.floor.ops.push({ t: "line", p: [...quad.flat(), quad[0][0], quad[0][1]], c: edge, w: 2, a: ea });
    }
  } else if (id === "choir") {
    f.skulls.forEach((sk: any, k: number) => {
      const s = v(sk), sings = f.song_order[f.song_at] === k, col = c(SONG_COLORS[k]);
      x.ring(s, 34, col, sings ? 0.5 : 0.12);
      if (sings) { const r = 40 + (24 * (x.tick % 40)) / 40; x.floor.garc(s[0], s[1], r, 0, TAU, col, 3, 0.8 - 0.012 * (x.tick % 40)); }
    });
  } else if (id === "knell") {
    for (const g of f.graves) {
      const s = v(g.get("pos")), frac = g.get("ticks") / Number(BarrowBoss.GRAVE_TICKS);
      x.ring(s, 38, c("ink"), 1); x.ring([s[0], s[1] + 2], 30, darken(c("mud"), 0.4), 1);
      x.floor.garc(s[0], s[1], 46, -Math.PI / 2, -Math.PI / 2 + TAU * frac, c("song"), 4, 0.9);
      for (let h = 0; h < Math.trunc(g.get("hits")); h++) x.floor.gdisc(s[0] - 10 + h * 10, s[1] + 24 / Y, 3, c("bone"), 1);
    }
  }
}

function barrowAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air, id = String(f.id);
  if (id === "choir") {
    f.skulls.forEach((sk: any, k: number) => {
      const w = v(sk);
      if (!x.near(w, 200)) return;
      const sings = f.song_order[f.song_at] === k, warn = f.beat <= Number(BarrowBoss.SONG_WARN) && f.song_order[(f.song_at + 1) % 4] === k, col = c(SONG_COLORS[k]);
      x.shadow(w, 20); x.at(x.foot(w));
      P.poly([[-14, 0], [14, 0], [10, -60], [-10, -60]], c("stone"));
      const hy = -74 + (sings ? Math.sin(x.tick * 0.3) * 3 : 0);
      P.ell(0, hy, 15, 15, c("bone"));
      P.circ(-5, hy - 2, 3.5, sings || warn ? col : c("ink")); P.circ(5, hy - 2, 3.5, sings || warn ? col : c("ink"));
      if (sings) { P.ell(0, hy + 8, 7, 5 + 3 * Math.abs(Math.sin(x.tick * 0.4)), c("ink"), false); for (let j = 0; j < 3; j++) P.circ(18 + j * 12, hy - 10 - j * 10 - (x.tick % 30) * 0.4, 3.5, col, 0.9 - j * 0.2); }
    });
  } else if (id === "marrow" && f.plume >= 0) {
    const b = x.fp(f.boss);
    if (!x.near(b, 200)) return;
    x.at(x.foot(b));
    const col = c(PLUME_COLORS[f.plume]), ty = -130;
    P.poly([[0, ty], [18, ty + 10 + Math.sin(x.tick * 0.15) * 3], [6, ty + 38], [-6, ty + 38], [-18, ty + 10]], col);
  }
}

function morwenFloor(x: YardCtx, f: any): void {
  const c = x.c, center = v(f.center), half = Number(x.sim.config.arena_half_width);
  x.floor.garc(center[0], center[1], half, 0, TAU, c("song"), 5, 0.5);
  if (f.phase_no === 1 || f.phase_no === 5) {
    const H = Number(MorwenFight.HOURS);
    for (let k = 0; k < H; k++) { const a = (TAU * k) / H - Math.PI / 2; x.floor.gline([center[0] + Math.cos(a) * half * 0.9, center[1] + Math.sin(a) * half * 0.9], [center[0] + Math.cos(a) * half * 0.97, center[1] + Math.sin(a) * half * 0.97], c("bone"), 5, 0.7); }
    const hands = f.phase_no === 1 ? 1 : 2, STEPS = 64;
    for (let h = 0; h < hands; h++) { const a = (TAU * (f.hand_a + (h * STEPS) / 2)) / STEPS, reach = Number(MorwenFight.HAND_STEP_PX) * Number(MorwenFight.HAND_BLOWS); x.floor.gline(center, [center[0] + Math.cos(a) * reach, center[1] + Math.sin(a) * reach], c("bone"), 14, 0.35); }
  }
  for (const s of f.strikes) {
    const at = v(s.get("pos")), frac = 1 - clamp(s.get("ticks") / 70), r = Number(s.get("radius"));
    x.ring(at, r, c("song"), 0.12 + 0.35 * frac); x.floor.garc(at[0], at[1], r * frac, 0, TAU, c("bone"), 3, 0.9);
  }
}

function morwenAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air, b = x.foot(x.fp(f.boss));
  if (f.rest > 0) {
    x.air.at(b[0], b[1]);
    for (let i = 0; i < 9; i++) P.ell(-70 + i * 17, -10 - (i % 3) * 14, 18, 12, darken(c("bone"), 0.1 * (i % 3)));
    P.ell(0, -60, 28, 26, c("bone"));
  }
  if (f.veiled && f.rest === 0) {
    // The veil of dark with the lanterns' pools of light (a big rect around the player: the sight's margin).
    x.air.at(0, 0);
    P.rect(x.px - 1000, x.py * Y - 700, 2000, 1400, 0x05050f, 0.62);
    for (const l of f.lanterns) {
      const s = x.foot(v(l));
      if (!x.near(v(l), 300)) continue;
      x.air.at(s[0], s[1]);
      for (let i = 0; i < 5; i++) P.circ(0, 0, Number(f.lantern_px) * (1 - i * 0.15), c("fire"), 0.07 + 0.09);
      P.ell(0, -20, 9, 12, c("fire"));
    }
  }
  if (f.phase_no === 2 && f.courtiers() > 0 && f.rest === 0) { x.air.at(b[0], b[1]); P.arc(0, 0, 120, 0, TAU, c("song"), 5, 0.5 + 0.3 * Math.sin(x.tick * 0.2), 28); }
}

// --- the Ember Marches ---
function emberFloor(x: YardCtx, f: any, radius: number): void {
  const c = x.c, center = v(f.center);
  x.floor.garc(center[0], center[1], radius, 0, TAU, c("ink"), 5, 0.5);
  if (f instanceof ZulVaharFight) return zulFloor(x, f);
  const id = String(f.id), bs = x.fp(f.boss);
  if (id === "brimstone") {
    let level = 0;
    if (String(f.tide) === "warn") level = 0.2 + 0.2 * (1 - f.timer / Number(DemonBoss.WARN_TICKS)); else if (String(f.tide) === "flood") level = 0.6;
    if (level > 0) {
      const r = f.radius * 0.97;
      x.ring(center, r, c("water"), level, c("fire"), 0.8, 4);
      for (let k = 0; k < 9; k++) { const a = (TAU * k) / 9 + x.tick * 0.01; x.ring([center[0] + Math.cos(a) * r * (0.35 + 0.1 * (k % 3)), center[1] + Math.sin(a) * r * (0.35 + 0.1 * (k % 3))], 40 + 12 * Math.sin(x.tick * 0.1 + k), c("fire"), level * 0.5); }
    }
    f.islands.forEach((isl: any, k: number) => {
      const dry = f.dry.includes(k), lit = dry && String(f.tide) !== "ebb";
      x.ring(v(isl), Number(DemonBoss.ISLAND_RADIUS), lit ? c("bone") : c("stone"), lit ? 0.55 : 0.3, lit ? c("gold") : c("ink"), lit ? 0.95 : 0.5, lit ? 4 : 2);
    });
  } else if (id === "magistrate" && String(f.verdict) !== "idle") {
    const col = String(f.verdict) === "warn" ? c("flame_orange") : c("flame_red");
    x.ring(center, radius * 0.92, col, 0.05 + 0.1 * pulse(x.tick, 0.3), col, 0.7, 4);
  } else if (id === "axel") {
    const armor = String(f.armor);
    const col = armor === "glow" ? c("fire") : armor === "open" ? c("gold") : c("iron");
    const r = Number(DemonBoss.RING_PX) * (1 + (armor === "glow" ? 0.06 * Math.sin(x.tick * 0.4) : 0));
    x.ring(center, r, col, armor !== "cold" ? 0.1 : 0.04, col, 0.85, 4);
    if (armor === "glow") x.floor.garc(bs[0], bs[1] - 60 / Y, 80, -Math.PI / 2, -Math.PI / 2 + TAU * Math.min(1, f.reforged / Number(DemonBoss.REFORGE_HITS)), c("gold"), 5);
  }
}

function zulFloor(x: YardCtx, f: any): void {
  const c = x.c, center = v(f.center), breath = 1 + 0.02 * Math.sin(x.tick * 0.04), half = Number(x.sim.config.arena_half_width);
  x.ring(center, 360 * breath, c("ink"), 0.4); x.ring(center, 310 * breath, darken(c("stone"), 0.6), 1); x.ring([center[0], center[1] - 8 / Y], 220 * breath, darken(c("stone"), 0.75), 1);
  for (let k = 0; k < 8; k++) { const a = (TAU * k) / 8; x.floor.gline([center[0] + Math.cos(a) * 60, center[1] + Math.sin(a) * 60], [center[0] + Math.cos(a) * 300, center[1] + Math.sin(a) * 300], c("fire"), 3, 0.25 + 0.15 * Math.sin(x.tick * 0.05 + k)); }
  x.ring(center, half, 0, 0, c("ink"), 0.6, 6);
  for (const lane of f.lanes) {
    const warn = 1 - lane.get("ticks") / Number(f.zul.lane_telegraph), hw = Number(lane.get("half")), span = half, lp = v(lane.get("pos")), hz = !!lane.get("horizontal");
    const a: Pt = hz ? [lp[0] - span, lp[1]] : [lp[0], lp[1] - span], b: Pt = hz ? [lp[0] + span, lp[1]] : [lp[0], lp[1] + span], off: Pt = hz ? [0, hw] : [hw, 0];
    x.floor.gpoly([[a[0] - off[0], a[1] - off[1]], [b[0] - off[0], b[1] - off[1]], [b[0] + off[0], b[1] + off[1]], [a[0] + off[0], a[1] + off[1]]], c("flame_red"), 0.12 + 0.4 * clamp(warn));
  }
  if (f.phase_no === 2 || f.phase_no === 5) {
    const count = f.phase_no === 2 ? Number(f.zul.clock_hands) : Number(f.zul.final_hands), armed = f.phase_ticks >= f.zul.hand_grace;
    for (let h = 0; h < count; h++) {
      const tip = v(f.hand_tip(h, count)), w = Number(f.zul.hand_half_px), dx = tip[0] - center[0], dy = tip[1] - center[1], l = Math.hypot(dx, dy) || 1, nrm: Pt = [(-dy / l) * w, (dx / l) * w];
      const quad = (k: number): Pt[] => [[center[0] - nrm[0] * k, center[1] - nrm[1] * k], [tip[0] - nrm[0] * k, tip[1] - nrm[1] * k], [tip[0] + nrm[0] * k, tip[1] + nrm[1] * k], [center[0] + nrm[0] * k, center[1] + nrm[1] * k]];
      x.floor.gpoly(quad(1), armed ? c("flame_orange") : c("smoke"), armed ? 0.55 : 0.12);
      x.floor.gpoly(quad(0.3), c("fire"), armed ? 0.8 : 0.1);
    }
  }
  for (const py of f.pylon_list) { const feeding = py.get("cut") <= 0; x.ring(v(py.get("pos")), Number(f.zul.pylon_cut_px), c("gold"), feeding ? 0.1 : 0.02, feeding ? c("flame_red") : c("smoke"), 0.7, 3); }
}

function emberAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air;
  if (f instanceof ZulVaharFight) {
    const bs = x.foot(v(f.center));
    for (const py of f.pylon_list) {
      const w = v(py.get("pos"));
      if (!x.near(w, 200)) continue;
      const feeding = py.get("cut") <= 0, ps = x.foot(w);
      x.shadow(w, 28); x.at(w);
      P.poly([[-16, 0], [16, 0], [9, -90], [-9, -90]], darken(c("stone"), 0.5));
      P.circ(0, -98, 12, feeding ? c("flame_red") : c("smoke"));
      if (feeding) P.seg([0, -98], [bs[0] - ps[0], bs[1] - 200 - ps[1]], c("flame_red"), 4, 0.5 + 0.2 * Math.sin(x.tick * 0.3));
      else if (py.get("cut") > 0) P.arc(0, -98, 18, -Math.PI / 2, -Math.PI / 2 + (TAU * py.get("cut")) / Number(f.zul.pylon_cut_ticks), c("gold"), 3, 1, 16);
    }
    const marks = (rule: string) => { for (const pl of f.runner.players) { const fs = x.sim.fighters[pl]; if (fs.status !== FighterState.Status.KO) { const s = x.foot(x.fp(pl)); x.air.at(s[0], s[1] - 110); ruleMark(P, c, rule); } } };
    if (String(f.rule) !== "" && String(f.rule_state) !== "idle") marks(String(f.rule));
    if (f.phase_no === 1 || f.phase_no === 3) marks(f.phase_no === 1 ? ClauseRules.DODGE : ClauseRules.HEAL);
    return;
  }
  const id = String(f.id);
  if (id === "cinderwick" && f.marked >= 0) {
    const ws = x.foot(x.fp(f.marked)), bs = x.foot(x.fp(f.boss));
    x.air.at(ws[0], ws[1]);
    P.seg([0, -40], [bs[0] - ws[0], bs[1] - 60 - ws[1]], c("flame_red"), 3, 0.5);
    P.arc(0, -50, 30, 0, TAU, c("flame_red"), 3, 0.9, 20);
    P.arc(0, -50, 38, -Math.PI / 2, -Math.PI / 2 + (TAU * f.paid) / Number(DemonBoss.CONTRACT_HITS), c("gold"), 4, 1, 20);
    P.arc(0, -50, 46, -Math.PI / 2, -Math.PI / 2 + (TAU * f.contract_left) / Number(DemonBoss.CONTRACT_TICKS), c("bone"), 2, 0.8, 20);
  } else if (id === "magistrate" && String(f.verdict) !== "idle") {
    const b = x.foot(x.fp(f.boss));
    x.air.at(b[0], b[1] - 150);
    const lift = String(f.verdict) === "warn" ? 1 - f.timer / Number(DemonBoss.VERDICT_WARN) : 1;
    P.seg([0, 0], [30, 24 - 20 * lift], c("wood_dark"), 6);
    P.rect(18, 10 - 20 * lift, 36, 22, c("iron"));
    x.air.at(b[0] - 30, b[1] - 170); ruleMark(P, c, String(f.rule));
  }
}

/** A little mark for a rule above whoever reads it: legs (still), a fist (no striking), a shield (no defending), a dash (no dodging), a cross (no healing). */
function ruleMark(P: Pen, c: (k: string) => number, rule: string): void {
  const col = c("flame_red"), bone = c("bone");
  P.circ(0, 0, 22, 0x000000, 0.5); P.arc(0, 0, 22, 0, TAU, col, 3, 1, 20);
  if (rule === ClauseRules.STILL) { P.seg([-8, -12], [-8, 12], bone, 4); P.seg([8, -12], [8, 12], bone, 4); }
  else if (rule === ClauseRules.ATTACK) { P.seg([-10, 10], [10, -10], bone, 5); P.seg([-12, -2], [-2, -12], bone, 3); }
  else if (rule === ClauseRules.DEFEND) { P.arc(0, 0, 11, Math.PI * 0.1, Math.PI * 0.9, bone, 4, 1, 8); P.seg([-11, 3], [11, 3], bone, 3); }
  else if (rule === ClauseRules.DODGE) for (let j = 0; j < 3; j++) P.seg([-12 + j * 6, 8], [-4 + j * 6, -8], bone, 3);
  else { P.seg([-8, 0], [8, 0], bone, 4); P.seg([0, -8], [0, 8], bone, 4); }
  P.seg([-16, -16], [16, 16], col, 3);
}

// --- the Troll lands ---
function rock(P: Pen, r: number, tone: number): void {
  P.poly([[-r, 0], [-r * 0.7, -r * 0.8], [-r * 0.1, -r * 1.1], [r * 0.7, -r * 0.85], [r, 0]], tone);
  P.poly([[-r * 0.7, -r * 0.8], [-r * 0.1, -r * 1.1], [r * 0.1, -r * 0.5], [-r * 0.5, -r * 0.4]], lighten(tone, 0.18), false);
}

function trollBossFloor(x: YardCtx, f: any): void {
  const c = x.c, id = String(f.id);
  if (id === "mossback") {
    const boss = x.fp(f.boss);
    for (const patch of f.patches) {
      const s = v(patch.get("pos"));
      x.ring(s, 44, lighten(c("moss"), 0.1), 0.85); x.ring([s[0], s[1] - 3 / Y], 30, lighten(c("moss"), 0.28), 0.9);
      if (f._near_boss(patch.get("pos"), TrollBoss.HEAL_RADIUS)) for (let k = 0; k < 6; k++) { const t = (((x.tick * 0.02 + k / 6) % 1) + 1) % 1; x.floor.gdisc(s[0] + (boss[0] - s[0]) * t, s[1] + (boss[1] - s[1]) * t - 14 / Y, 4, c("firefly"), 0.9 * (1 - Math.abs(t - 0.5) * 1.2)); }
    }
  } else if (id === "boulderchin") {
    for (const t of f.throws) x.mark(v(t.get("pos")), Number(TrollBoss.BOULDER_RADIUS), 1 - t.get("ticks") / Number(TrollBoss.VOLLEY_WARN), c("flame_red"));
    for (const b of f.boulders) if (!b.get("rolling")) x.ring(v(b.get("pos")), Number(TrollBoss.COVER_PX), c("stone"), 0.1, c("stone"), 0.35, 2);
  } else if (id === "greasetooth") {
    const gas = f.gas / Number(TrollBoss.GAS_MAX), col = c("flame_green"), ct = v(f.center);
    x.ring(ct, Number(f.cloud_px), col, 0.1 + 0.14 * gas, col, 0.35 + 0.4 * gas, 3);
    if (x.tick - f.boiled_at < 40) x.ring(ct, (Number(TrollBoss.BOIL_RADIUS) * (x.tick - f.boiled_at)) / 40, 0, 0, col, 0.9, 6);
  } else if (id === "stalagmaw") {
    for (const r of f.rubble) x.ring(v(r.get("pos")), Number(TrollBoss.RUBBLE_RADIUS), darken(c("rocks"), 0.2), Math.min(1, r.get("ticks") / 90) * 0.8);
    for (const k of f.falls) x.mark(v(k.get("pos")), Number(TrollBoss.CAVEIN_RADIUS), 1 - k.get("ticks") / Number(Number(TrollBoss.CAVEIN_WARN) + 30), c("flame_red"));
  }
}

function trollBossAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air, id = String(f.id);
  if (id === "mossback") {
    for (const patch of f.patches) {
      const w = v(patch.get("pos"));
      if (!x.near(w, 120)) continue;
      x.at(x.foot(w));
      for (let k = 0; k < 5; k++) { const sway = Math.sin(x.tick * 0.06 + k * 1.7 + w[0]) * 3; P.poly([[k * 10 - 24, 0], [k * 10 - 16, 0], [k * 10 - 20 + sway, -26 - (k % 3) * 8]], lighten(c("moss"), 0.12 + 0.06 * (k % 2)), false); }
      for (let h = 0; h < Math.trunc(patch.get("hits")); h++) P.seg([-16 + h * 14, -10], [-8 + h * 14, -22], c("bone"), 3);
    }
  } else if (id === "boulderchin") {
    for (const b of f.boulders) {
      const w = v(b.get("pos"));
      if (!x.near(w, 120)) continue;
      x.shadow(w, 46); x.at(x.foot(w));
      const shake = b.get("rolling") ? Math.sin(x.tick * 0.7) * 2 : 0;
      P.ox += shake; rock(P, 46, lighten(c("rocks"), 0.1)); P.ox -= shake;
      for (let h = 0; h < Math.trunc(b.get("hits")); h++) P.seg([-14 + h * 9, -40], [-8 + h * 9, -16], c("ink"), 2);
    }
    const bs = x.foot(x.fp(f.boss)); x.air.at(bs[0], bs[1]);
    for (let k = 0; k < Number(TrollBoss.STOCK); k++) P.circ(-40 + k * 20, -230, 7, k < f.stock ? lighten(c("rocks"), 0.2) : c("ink"), k < f.stock ? 1 : 0.5);
    if (f.stock <= 0) P.arc(0, -120, 70, 0, TAU, c("flame_red"), 3, 0.8, 20);
  } else if (id === "greasetooth") {
    const w = v(f.center);
    if (!x.near(w, 200)) return;
    const gas = f.gas / Number(TrollBoss.GAS_MAX);
    x.shadow(w, 62); x.at(x.foot(w));
    P.ell(0, -34, 58, 24, darken(c("iron"), 0.25));
    P.poly([[-58, -34], [-46, 8], [46, 8], [58, -34]], c("iron"));
    P.ell(0, -36, 50, 19, darken(c("flame_green"), 0.35 - 0.3 * gas), false);
    for (let k = 0; k < 5; k++) { const t = (((x.tick * (0.015 + 0.02 * gas) + k * 0.2) % 1) + 1) % 1; P.circ(Math.sin(k * 2.3) * 30, -36 - t * (40 + 80 * gas), 5 + 4 * t, c("flame_green"), 0.8 * (1 - t)); }
    P.rect(-60, -150, 120, 10, c("ink"), 0.8);
    P.rect(-59, -149, 118 * gas, 8, mix(c("flame_green"), c("flame_red"), gas));
  } else if (id === "stalagmaw") {
    for (const k of f.falls) {
      if (k.get("ticks") > 22) continue;
      const w = v(k.get("pos")), drop = k.get("ticks") * 16;
      x.at(x.foot(w)); P.poly([[-14, -drop - 110], [14, -drop - 110], [0, -drop]], darken(c("bone"), 0.12));
    }
  }
}

const CAVERN: [string, number, number, number, number][] = [["cap", -600, 40, 200, 200], ["column", -760, 120, 260, 42], ["cap", -780, -130, 170, 150], ["column", -450, -130, 230, 36], ["column", 560, -20, 280, 46], ["cap", 700, 100, 190, 180], ["column", 790, -110, 230, 38], ["cap", 460, -160, 160, 140]];

function ulgrimFloor(x: YardCtx, f: any): void {
  const c = x.c, u = f._u(), half = Number(x.sim.config.arena_half_width);
  const moving = (f.phase_no === 2 && f.wall_half < u.arena_start_px) || (f.phase_no === 5 && f.open);
  const rim: Pt[] = [[-half, -half], [half, -half], [half, half], [-half, half]];
  x.floor.ops.push({ t: "line", p: [...rim.flat(), -half, -half], c: moving ? c("flame_red") : c("ink"), w: moving ? 8 : 6, a: moving ? 0.9 : 0.6 });
  if (moving) { const h2 = half - Number(u.crush_px); x.floor.ops.push({ t: "line", p: [-h2, -h2, h2, -h2, h2, h2, -h2, h2, -h2, -h2], c: c("flame_red"), w: 3, a: 0.45 }); }
  // The cavern's mushrooms and crystals stand beside the floor marks: they are drawn as air pieces (below).
  if (f.rest > 0) return;
  const center = v(f.center);
  if (f.phase_no === 1 || f.phase_no === 5) f.slabs.forEach((s: any, i: number) => {
    if (i === 4) return;
    const p = v(s.get("pos")), sh = Number(u.slab_half), st = s.get("state");
    const quad: Pt[] = [[p[0] - sh, p[1] - sh], [p[0] + sh, p[1] - sh], [p[0] + sh, p[1] + sh], [p[0] - sh, p[1] + sh]];
    if (st === 0) { x.floor.gpoly(quad, c("stone"), 0.1); x.floor.ops.push({ t: "line", p: [...quad.flat(), quad[0][0], quad[0][1]], c: c("ink"), w: 2, a: 0.35 }); }
    else if (st === 1) { const warn = 1 - s.get("ticks") / Number(u.heave_warn); x.floor.gpoly(quad, c("flame_orange"), 0.15 + 0.4 * warn); x.floor.ops.push({ t: "line", p: [...quad.flat(), quad[0][0], quad[0][1]], c: c("flame_orange"), w: 4, a: 0.95 }); }
  });
  else if (f.phase_no === 3) slopeFloor(x, f, u, half);
  else if (f.phase_no === 4) {
    for (let q = 0; q < 4; q++) {
      const x0 = q & 1 ? center[0] : -half, x1 = q & 1 ? half : center[0], y0 = q & 2 ? center[1] : -half, y1 = q & 2 ? half : center[1];
      const quad: Pt[] = [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
      if (f.sunk_mask & (1 << q)) { x.floor.gpoly(quad, darken(c("mud"), 0.5), 0.5); x.floor.ops.push({ t: "line", p: [...quad.flat(), x0, y0], c: c("flame_red"), w: 3, a: 0.6 }); }
      if (f.quarter_warn && f.next_mask & (1 << q) && Math.trunc(x.tick / 6) % 2 === 0) x.floor.gpoly(quad, c("flame_orange"), 0.3);
    }
    x.ring(center, Number(u.safe_px), c("bone"), 0.08, c("bone"), 0.6, 3);
  }
  for (const r of f.rocks) x.mark(v(r.get("pos")), Number(u.spray_radius), 1 - r.get("ticks") / Number(u.spray_warn), c("flame_red"));
  for (const st of f.strikes) { const total = String(st.get("kind")) === "quake" ? Number(u.quake_warn) + 30 : Number(u.fall_warn); x.mark(v(st.get("pos")), Number(st.get("radius")), 1 - st.get("ticks") / total, c("flame_red")); }
}

function slopeFloor(x: YardCtx, f: any, u: any, half: number): void {
  const c = x.c, d = v(f.slope_dir), inner = half - Number(u.gutter_px);
  const pts: Pt[] = d[0] !== 0 ? [[d[0] * inner, -half], [d[0] * half, -half], [d[0] * half, half], [d[0] * inner, half]] : [[-half, d[1] * inner], [half, d[1] * inner], [half, d[1] * half], [-half, d[1] * half]];
  x.floor.gpoly(pts, c("flame_red"), 0.22);
  const warn = f.slope_timer <= u.slope_warn && !(f.slope_next.x === f.slope_dir.x && f.slope_next.y === f.slope_dir.y);
  const arrow = (wp: Pt, dir: Pt, col: number, a: number) => {
    const tip: Pt = [wp[0] + dir[0] * 60, wp[1] + dir[1] * 60], tail: Pt = [wp[0] - dir[0] * 60, wp[1] - dir[1] * 60], side: Pt = [-dir[1] * 40, dir[0] * 40];
    x.floor.gline(tail, tip, col, 5, a); x.floor.gline(tip, [wp[0] + dir[0] * 10 + side[0], wp[1] + dir[1] * 10 + side[1]], col, 5, a); x.floor.gline(tip, [wp[0] + dir[0] * 10 - side[0], wp[1] + dir[1] * 10 - side[1]], col, 5, a);
  };
  const t = (x.tick * 0.01) % 1, cc = v(f.center), nd = v(f.slope_next);
  for (let ix = 0; ix < 5; ix++) for (let iy = 0; iy < 5; iy++) {
    const base: Pt = [(ix - 2) * 560 + cc[0] * 0, (iy - 2) * 560];
    arrow([base[0] + d[0] * (t - 0.5) * 300, base[1] + d[1] * (t - 0.5) * 300], d, c("bone"), 0.35);
    if (warn && Math.trunc(x.tick / 8) % 2 === 0) arrow([base[0] + nd[0] * (t - 0.5) * 300 + 120, base[1] + nd[1] * (t - 0.5) * 300 + 120], nd, c("flame_orange"), 0.7);
  }
  for (const r of f.rollers) {
    const lane = Number(u.roll_radius), along = v(r.get("dir")), across: Pt = [-along[1], along[0]], from = v(r.get("pos"));
    x.floor.gpoly([[from[0] - across[0] * lane, from[1] - across[1] * lane], [from[0] + across[0] * lane, from[1] + across[1] * lane], [from[0] + along[0] * 3200 + across[0] * lane, from[1] + along[1] * 3200 + across[1] * lane], [from[0] + along[0] * 3200 - across[0] * lane, from[1] + along[1] * 3200 - across[1] * lane]], c("flame_red"), 0.1 + (r.get("ticks") > 0 ? 0.15 : 0));
  }
}

function ulgrimAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air, u = f._u(), center = v(f.center);
  // The cavern's mushrooms and crystal columns (TrollView._cavern_piece), set against the walls of the arena.
  CAVERN.forEach(([kind, ox, oy, h, w], k) => {
    const wp: Pt = [center[0] + ox, center[1] + oy];
    if (!x.near(wp, h + w)) return;
    x.shadow(wp, w * 0.3); x.at(x.foot(wp));
    if (kind === "cap") {
      const stalk = 0x33333f, cap = 0x332657, ty = -h * (1 + 0.015 * Math.sin(x.tick * 0.03 + k));
      P.poly([[-w * 0.1, 0], [-w * 0.07, ty], [w * 0.07, ty], [w * 0.1, 0]], stalk);
      P.ell(0, ty + 5, w * 0.32, w * 0.1, darken(cap, 0.3), false); P.ell(0, ty, w * 0.5, w * 0.21, cap);
      for (let q = 0; q < 4; q++) P.ell((U(k, q) - 0.5) * w * 0.55, ty - w * 0.06 - U(q, k + 5) * w * 0.07, w * 0.045, w * 0.025, 0x9e99c7, false);
      return;
    }
    const cols = ["flame_orange", "flame_red", "flame_green", "flame_blue", "bone"];
    let col = c(cols[Math.max(0, Math.min(4, f.phase_no - 1))]);
    const power = f.rest === 0 ? 1 : 0.35;
    if (f.phase_no === 5 && f.open) col = 0xffffe6;
    const cyan = 0x338c9e;
    for (let i = 0; i < 3; i++) P.circ(0, -h * 0.55, h * (0.5 - i * 0.12), col, (0.035 + 0.03 * i) * power);
    P.poly([[-w, 0], [-w * 0.8, -h * 0.82], [0, -h], [w * 0.8, -h * 0.82], [w, 0]], darken(cyan, 0.35));
    P.poly([[0, 0], [0, -h], [w * 0.8, -h * 0.82], [w, 0]], darken(cyan, 0.15), false);
    P.poly([[-w * 0.55, -h * 0.2], [-w * 0.45, -h * 0.7], [-w * 0.2, -h * 0.75], [-w * 0.25, -h * 0.2]], lighten(cyan, 0.15), false);
  });
  f.slabs.forEach((s: any, i: number) => {
    if (i === 4 || s.get("state") !== 2) return;
    const wp = v(s.get("pos")), base: Pt = [wp[0], wp[1] + Number(u.slab_half)];
    if (!x.near(base, 200)) return;
    const rise = Math.min(1, (Number(u.rise_ticks) - s.get("ticks")) / 20) * Math.min(1, s.get("ticks") / 20), w = Number(u.slab_half) * 2;
    x.shadow(base, w * 0.5); x.at(x.foot(base));
    P.box(0, 0, w, 110 * rise, w * Y, darken(c("rocks"), 0.1), lighten(c("rocks"), 0.15));
  });
  const fist = (wp: Pt, lift: number, sc = 1) => {
    if (!x.near(wp, 200)) return;
    x.shadow(wp, 40 * sc); x.at(x.foot(wp)); const ty = -lift;
    P.poly([[-34 * sc, ty - 10 * sc], [34 * sc, ty - 10 * sc], [38 * sc, ty - 60 * sc], [-38 * sc, ty - 60 * sc]], darken(c("rocks"), 0.05));
    for (let k = 0; k < 4; k++) P.poly([[(-34 + k * 18) * sc, ty - 4 * sc], [(-18 + k * 18) * sc, ty - 4 * sc], [(-20 + k * 18) * sc, ty + 12 * sc], [(-34 + k * 18) * sc, ty + 12 * sc]], lighten(c("rocks"), 0.12), false);
    P.poly([[-26 * sc, ty - 60 * sc], [26 * sc, ty - 60 * sc], [18 * sc, ty - 150 * sc], [-18 * sc, ty - 150 * sc]], darken(c("rocks"), 0.18));
  };
  for (const st of f.strikes) if (st.get("ticks") <= 26) fist(v(st.get("pos")), st.get("ticks") * 9);
  for (const r of f.rocks) if (r.get("ticks") <= 26) fist(v(r.get("pos")), r.get("ticks") * 9, 0.7);
  if (f.phase_no === 5 && f.open) { const h = x.foot(x.fp(f.boss)); x.air.at(h[0], h[1] - 190); for (let i = 0; i < 4; i++) P.circ(0, 0, 110 - i * 24, 0xfff2b3, 0.1 + 0.1 * i); }
}

// --- Dragonkin ---
function cone(x: YardCtx, from: Pt, dir: Pt, col: number, alpha: number): void {
  const d: Pt = [dir[0] / 1000, dir[1] / 1000], side: Pt = [-d[1], d[0]], n = Number(DragonkinBoss.BREATH_LEN), half = Number(DragonkinBoss.BREATH_BASE), flare = Number(DragonkinBoss.BREATH_FLARE) / 1000;
  const pts: Pt[] = [[from[0] + side[0] * half, from[1] + side[1] * half], [from[0] + d[0] * n + side[0] * (half + n * flare), from[1] + d[1] * n + side[1] * (half + n * flare)], [from[0] + d[0] * n - side[0] * (half + n * flare), from[1] + d[1] * n - side[1] * (half + n * flare)], [from[0] - side[0] * half, from[1] - side[1] * half]];
  x.floor.gpoly(pts, col, alpha);
  x.floor.gline(pts[0], pts[1], col, 2, 0.9); x.floor.gline(pts[3], pts[2], col, 2, 0.9);
}

function dragonFloor(x: YardCtx, f: any, center: Pt, radius: number): void {
  const c = x.c, id = String(f.id);
  x.ring(center, radius, 0, 0, c("ink"), 0.4, 4);
  if (id === "skaldrake") {
    for (const s of f.shadows) {
      const grow = 1 - s.get("ticks") / Number(DragonkinBoss.SHADOW_TICKS), locked = s.get("ticks") <= Number(DragonkinBoss.SHADOW_LOCK), r = Number(DragonkinBoss.SHADOW_RADIUS) * (0.4 + 0.6 * clamp(grow));
      x.ring(v(s.get("pos")), r, c("ink"), 0.35 + 0.3 * grow, locked ? c("flame_red") : c("bone"), 0.9, 3);
      x.ring(v(s.get("pos")), Number(DragonkinBoss.SHADOW_RADIUS), 0, 0, c("ink"), 0.35, 2);
    }
    for (const l of f.landing) { const k = 1 - l.get("ticks") / Number(DragonkinBoss.LAND_TICKS); x.ring(v(l.get("pos")), Number(DragonkinBoss.CRASH_RADIUS) * (0.5 + 0.5 * k), c("ink"), 0.3 + 0.3 * k, c("flame_red"), 0.6 + 0.4 * pulse(x.tick, 0.5), 5); }
  } else if (id === "emberquill") {
    for (const co of f.cones) cone(x, x.fp(f.boss), v(co.get("dir")), c("flame_red"), 0.12 + 0.3 * (1 - co.get("ticks") / Number(DragonkinBoss.BREATH_AIM)));
    for (const fire of f.fires_on) { const fade = Math.min(1, fire.get("ticks") / 120); x.ring(v(fire.get("pos")), Number(DragonkinBoss.FIRE_RADIUS), c("fire_red"), 0.22 * fade, c("fire"), 0.5 * fade, 2); }
  } else if (id === "vael") {
    x.ring(center, radius - 6, c("water"), 0.16, c("bone"), 0.5, 3);
    for (let k = 0; k < 9; k++) {
      const a = (TAU * k) / 9 + 0.3, r0 = 60 + 40 * ((k * 7) % 3), r1 = radius * (0.55 + (0.3 * ((k * 5) % 4)) / 3);
      x.floor.gline([center[0] + Math.cos(a) * r0, center[1] + Math.sin(a) * r0], [center[0] + Math.cos(a + 0.1) * r1, center[1] + Math.sin(a + 0.1) * r1], c("bone"), 2, 0.35);
    }
    for (const h of f.holes) { const fade = Math.min(1, h.get("ticks") / 90); x.ring(v(h.get("pos")), Number(DragonkinBoss.HOLE_RADIUS), c("ink"), 0.7 * fade, c("water"), 0.9 * fade, 4); }
  }
}

function dragonAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air, id = String(f.id);
  if (id === "skaldrake") { if (f.airborne()) skySilhouette(x, v(f.center), 1, String(f.phase) === "land", c("flame_blue"), mix(c("ink"), 0x4a3a8a, 0.7), false); }
  else if (id === "emberquill") {
    for (const fire of f.fires_on) {
      const w = v(fire.get("pos"));
      if (!x.near(w, 80)) continue;
      x.at(x.foot(w)); const fade = Math.min(1, fire.get("ticks") / 120);
      for (let j = 0; j < 3; j++) { const h = (30 + 10 * Math.sin(x.tick * 0.25 + j * 2 + w[0])) * fade; P.poly([[(j - 1) * 18 - 8, 0], [(j - 1) * 18 + 8, 0], [(j - 1) * 18 + Math.sin(x.tick * 0.2 + j) * 4, -h]], mix(c("fire"), c("fire_red"), 0.4 * j), false); }
    }
  } else if (id === "ossuun") { for (const egg of f.eggs) egg0(x, egg, Number(DragonkinBoss.HATCH_TICKS)); }
  else if (id === "vael") for (const pl of f.runner.players) meters(x, f, pl);
}

function meters(x: YardCtx, f: any, pl: number): void {
  const c = x.c, fs = x.sim.fighters[pl];
  if (fs.status === FighterState.Status.KO) return;
  const w = x.fp(pl), cold = (f.frost.$get ? f.frost.$get(pl, 0) : 0) / Number(DragonkinBoss.FROST_MAX), cracked = (f.crack.$get ? f.crack.$get(pl, 0) : 0) / Number(DragonkinBoss.CRACK_MAX);
  if (cold > 0.04) {
    x.floor.garc(w[0], w[1], 46, -Math.PI / 2, -Math.PI / 2 + TAU * cold, lighten(c("water"), 0.3), 5, 0.95);
    if (cold > 0.8 && Math.trunc(x.tick / 5) % 2 === 0) { x.at(x.foot(w)); x.air.ell(0, -34, 22, 30, c("bone"), false, 0.35); }
  }
  if (cracked > 0.04) x.floor.garc(w[0], w[1], 58, -Math.PI / 2, -Math.PI / 2 + TAU * cracked, c("flame_red"), 3, 0.95);
}

function egg0(x: YardCtx, egg: any, span: number): void {
  const c = x.c, P = x.air, w = v(egg.get("pos"));
  if (!x.near(w, 80) || x.sim.fighters[egg.get("slot")].status === FighterState.Status.KO) return;
  const warm = 1 - egg.get("ticks") / span, shake = warm < 0.7 ? 0 : (Math.sin(x.tick * 0.7) * 3 * (warm - 0.7)) / 0.3;
  x.shadow(w, 34); x.at(x.foot(w));
  const cx = shake, cy = -30;
  P.ell(cx, cy, 26, 34, darken(c("bone"), 0.05)); P.ell(cx - 8, cy - 10, 9, 12, lighten(c("bone"), 0.3), false, 0.8);
  for (let j = 0; j < 4; j++) P.circ(cx - 18 + j * 12, cy + 6 + 6 * ((j * 3) % 2), 3 + 3 * warm, mix(c("fire_red"), c("bone"), 0.5));
  if (warm > 0.5) for (let j = 0; j < Math.trunc((warm - 0.5) * 12); j++) { const a = -1.2 + j * 0.45; P.seg([cx + Math.cos(a) * 6, cy + Math.sin(a) * 8], [cx + Math.cos(a + 0.3) * 24, cy + Math.sin(a + 0.3) * 30], c("ink"), 2); }
  if (warm > 0.85 && Math.trunc(x.tick / 6) % 2 === 0) P.ell(cx, cy, 30, 38, c("fire"), false, 0.3);
}

/** A wing in the sky (a field boss up in the air, scale 1; Aurelion crowned, scale 2.1). */
function skySilhouette(x: YardCtx, at: Pt, scale: number, diving: boolean, glow: number, bodyCol: number | null, crowned: boolean): void {
  const c = x.c, P = x.air, s = x.foot(at), sweep = Math.sin(x.tick * 0.015), sx = s[0] + sweep * 220 * scale;
  const height = (diving ? 120 + 40 * pulse(x.tick, 0.4) : 190) * scale, flap = Math.sin(x.tick * 0.12);
  x.air.at(0, 0);
  P.ell(sx, s[1] + 20, 300 * scale, 90 * scale, c("ink"), false, 0.25);
  const dark = bodyCol ?? lighten(c("ink"), 0.08), wing = 260 * scale, body: Pt = [sx, s[1] - height];
  for (const side of [-1, 1]) {
    const tip: Pt = [body[0] + side * wing, body[1] - 50 * flap * scale - 10 * scale];
    P.poly([[body[0], body[1] - 14 * scale], tip, [body[0] + side * wing * 0.55, body[1] + 46 * scale], [body[0], body[1] + 26 * scale]], dark, false);
    if (crowned) for (let tier = 0; tier < 3; tier++) {
      const root: Pt = [body[0] + side * (10 + tier * 18) * scale, body[1] + (-8 + tier * 14) * scale];
      for (let j = 0; j < 5; j++) {
        const t = (j + 1) / 6, tp: Pt = [tip[0], tip[1] + tier * 16 * scale];
        const fe: Pt = [root[0] + (tp[0] - root[0]) * t + side * 4 * j * scale, root[1] + (tp[1] - root[1]) * t + 26 * scale * (1 + 0.2 * tier)];
        P.seg([root[0] + (tip[0] - root[0]) * t, root[1] + (tip[1] - root[1]) * t], fe, mix(c("bone"), c("gold"), tier / 3), 4 * scale, 0.85);
        P.circ(fe[0], fe[1], 2.4 * scale, glow, 0.9);
      }
    } else for (let j = 0; j < 3; j++) { const t = (j + 1) / 4, q: Pt = [body[0] + (tip[0] - body[0]) * t, body[1] + (tip[1] - body[1]) * t]; P.seg(q, [q[0] + side * 10 * scale, q[1] + 52 * scale], glow, 3, 0.5); }
  }
  P.ell(body[0], body[1], 40 * scale, 26 * scale, dark, false);
  P.poly([[body[0] + 20 * scale, body[1] - 8 * scale], [body[0] + 70 * scale, body[1]], [body[0] + 24 * scale, body[1] + 12 * scale]], dark, false);
  P.circ(body[0] + 46 * scale, body[1] - 2 * scale, 4 * scale, glow);
  if (crowned) {
    for (let k = 0; k < 11; k++) { const a = (TAU * k) / 11 + x.tick * 0.004; P.seg([body[0] + Math.cos(a) * 34 * scale, body[1] + Math.sin(a) * 0.7 * 34 * scale], [body[0] + Math.cos(a) * (50 + 10 * (k % 2)) * scale, body[1] + Math.sin(a) * 0.7 * (50 + 10 * (k % 2)) * scale], c("gold"), 3, 0.9); }
    P.circ(body[0], body[1], 12 * scale + 2 * pulse(x.tick, 0.3), c("bone"), 0.95); P.circ(body[0], body[1], 20 * scale, glow, 0.25);
  }
}

function aurelionFloor(x: YardCtx, f: any): void {
  const c = x.c, ag = f.ag, half = Number(x.sim.config.arena_half_width), ct = v(f.center);
  x.ring(ct, half, 0, 0, c("ink"), 0.7, 7); x.ring(ct, half - 24, 0, 0, c("gold"), 0.35, 3); x.ring(ct, 320, c("gold"), 0.05, c("gold"), 0.25, 3); x.ring(ct, 180, 0, 0, c("gold"), 0.2, 2);
  if (f.rest > 0) return;
  for (const s of f.shadows) { const grow = 1 - s.get("ticks") / Number(ag.shadow_ticks), locked = s.get("ticks") <= Number(ag.shadow_lock); x.ring(v(s.get("pos")), Number(ag.shadow_radius) * (0.4 + 0.6 * grow), c("ink"), 0.35 + 0.3 * grow, locked ? c("flame_red") : c("bone"), 0.9, 3); }
  for (const l of f.landing) { const k = 1 - l.get("ticks") / Number(ag.land_ticks); x.ring(v(l.get("pos")), Number(ag.crash_radius) * (0.5 + 0.5 * k), c("ink"), 0.3 + 0.3 * k, c("gold"), 0.6 + 0.4 * pulse(x.tick, 0.5), 6); }
  for (const st of f.strikes) { const kind = String(st.get("kind")), col = kind === "bolt" ? c("flame_blue") : kind === "meteor" ? c("fire") : c("flame_red"), warn = clamp(1 - st.get("ticks") / 70); x.ring(v(st.get("pos")), Number(st.get("radius")), col, 0.12 + 0.3 * warn, col, 0.9, 3); }
  const ph = f.phase_no;
  if (ph === 2) for (const a of f.arcs) { const warn = 1 - a.get("ticks") / Number(ag.arc_telegraph), A = v(a.get("a")), B = v(a.get("b")); x.floor.gline(A, B, c("flame_blue"), 3 + 16 * warn, 0.2 + 0.5 * warn); x.floor.gline(A, B, c("bone"), 2, 0.6 * warn); }
  else if (ph === 3) {
    x.ring(ct, half - Number(ag.rim_px), 0, 0, c("flame_red"), 0.35, 3);
    const gale = f.gust > 0 || f.gust_warn > 0, w = v(f.wind).map((q) => q / 1000) as Pt;
    for (let k = 0; k < 9; k++) {
      const base: Pt = [ct[0] - 1200 + (k % 3) * 1200, ct[1] - 900 + Math.trunc(k / 3) * 900], drift = (((x.tick * (f.gust > 0 ? 14 : 5) + k * 97) % 260) + 260) % 260;
      x.floor.gline([base[0] + w[0] * (drift - 130), base[1] + w[1] * (drift - 130)], [base[0] + w[0] * (drift + 60), base[1] + w[1] * (drift + 60)], c("bone"), gale ? 3 : 2, gale ? 0.5 : 0.22);
    }
  } else if (ph === 4) {
    const warm = f.beam_flip_in > ag.beam_flip_every - ag.beam_flip_warn, d = v(f.beam_vector()).map((q) => q / 1000) as Pt, b: Pt = [ct[0] + d[0] * 1440, ct[1] + d[1] * 1440], wide = Number(ag.beam_half_px) * 2;
    if (warm) x.floor.gline(ct, b, c("bone"), 3, 0.3 + 0.4 * pulse(x.tick, 0.6));
    else { x.floor.gline(ct, b, c("fire"), wide * 1.1, 0.28); x.floor.gline(ct, b, c("gold"), wide * 0.5, 0.85); x.floor.gline(ct, b, c("bone"), wide * 0.18, 0.95); }
  } else if (ph === 5) x.ring(v(f.ring), Number(ag.sun_ring_px), c("gold"), 0.2, c("gold"), 0.95, 5);
}

function aurelionAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air;
  if (f.airborne()) skySilhouette(x, v(f.center), 2.1, f.landing.length > 0, c("gold"), mix(c("bone"), c("gold"), 0.35), true);
  for (const r of f.rod_list) {
    if (x.sim.fighters[r.get("slot")].status === FighterState.Status.KO) continue;
    const w = v(r.get("pos"));
    if (!x.near(w, 120)) continue;
    x.shadow(w, 36); x.at(x.foot(w));
    P.poly([[-14, 0], [14, 0], [7, -96], [-7, -96]], c("iron")); P.poly([[-7, -96], [7, -96], [0, -122]], lighten(c("flame_blue"), 0.2));
    P.circ(0, -126, 9 + 3 * pulse(x.tick, 0.35), c("flame_blue"), 0.6); P.arc(0, -126, 16 + 6 * pulse(x.tick, 0.2), 0, TAU, c("bone"), 2, 0.7, 14);
  }
  for (const pin of f.pinion_list) {
    if (x.sim.fighters[pin.get("slot")].status === FighterState.Status.KO) continue;
    const w = v(pin.get("pos"));
    if (!x.near(w, 140)) continue;
    const lift = 6 * Math.sin(x.tick * 0.06 + w[0]);
    x.shadow(w, 40); x.at(x.foot(w));
    P.poly([[-16, 0], [16, 0], [30, -70 + lift], [0, -150 + lift], [-26, -76 + lift]], lighten(c("gold"), 0.1));
    P.seg([0, 0], [2, -140 + lift], c("bone"), 3, 0.8);
    for (let j = 0; j < 4; j++) P.seg([0, -28 - j * 26 + lift * 0.3], [(j % 2 === 0 ? -18 : 18) + (j - 2) * 2, -44 - j * 26 + lift * 0.3], darken(c("gold"), 0.3), 2, 0.9);
  }
}

// --- the Goblin lands: Skrabba's Great Midden ---
function skrabbaFloor(x: YardCtx, f: any): void {
  const c = x.c, god = f.god, ct = v(f.center), P = x.air;
  // The heap she rises from: a mound of gold, junk and bones under her, breathing slowly.
  const breath = 1 + 0.02 * Math.sin(x.tick * 0.04);
  x.ring(ct, 330 * breath, c("ink"), 0.35); x.ring(ct, 290 * breath, darken(c("midden"), 0.2), 1); x.ring([ct[0], ct[1] - 10 / Y], 220 * breath, c("midden"), 1);
  for (let k = 0; k < 26; k++) {
    const a = (TAU * (k + 0.37 * U(k, 4))) / 26, r = 120 + 170 * U(k, 5), wp: Pt = [ct[0] + Math.cos(a) * r, ct[1] + Math.sin(a) * r];
    if (!x.near(wp, 100)) continue;
    x.at(x.foot(wp));
    switch (k % 4) {
      case 0: P.circ(0, -6, 8 + 4 * U(k, 6), c("gold")); break;
      case 1: P.poly([[-16, 0], [16, 0], [8, -22], [-10, -26]], c("iron")); break;
      case 2: P.seg([-14, -4], [14, -10], c("bone"), 5); break;
      default: P.ell(0, -8, 12, 9, c("rust"));
    }
  }
  x.ring(ct, Number(x.sim.config.arena_half_width), 0, 0, c("ink"), 0.6, 6);
  if (f.phase_no === 2) {
    const lane = Number(god.lane_half_px);
    for (const sx of [-1, 1]) for (const horizontal of [true, false]) {
      const a: Pt = ct, b: Pt = horizontal ? [a[0] + sx * 1400, a[1]] : [a[0], a[1] + sx * 1100], off: Pt = horizontal ? [0, lane] : [lane, 0];
      x.floor.gpoly([[a[0] - off[0], a[1] - off[1]], [b[0] - off[0], b[1] - off[1]], [b[0] + off[0], b[1] + off[1]], [a[0] + off[0], a[1] + off[1]]], c("wood"), 0.55);
    }
  }
  for (const g of f.geysers) { const warn = 1 - g.get("ticks") / Number(god.geyser_telegraph); x.ring(v(g.get("pos")), Number(god.geyser_radius), c("goblin"), 0.18 + 0.4 * warn, c("goblin"), 0.9, 3); }
  for (const st of f.strikes) { const warn = 1 - st.get("ticks") / (Number(god.hand_telegraph) + 40); x.ring(v(st.get("pos")), Number(st.get("radius")), c("flame_red"), 0.15 + 0.35 * clamp(warn), c("flame_red"), 0.9, 3); }
  for (const coin of f.coins) { const w = v(coin); x.floor.gdisc(w[0], w[1] - 6 / Y, 9, c("gold"), 1, c("ink"), 1, 2); }
  if (f.phase_no === 5 && f.rest === 0) { const col = f.singing ? c("gold") : c("smoke"); x.ring(v(f.ring), Number(god.ring_px), col, f.singing ? 0.18 : 0.05, col, f.singing ? 0.9 : 0.3, 4); }
  if (f.singing && f.phase_no === 5) for (let k = 0; k < 6; k++) {
    const t = (((x.tick * 0.012 + k / 6) % 1) + 1) % 1, n: Pt = [ct[0] + Math.sin(t * 7 + k) * 90 + (k - 3) * 40, ct[1] + (-120 - t * 260) / Y * 0 - 0];
    x.at(x.foot(ct)); const nx = Math.sin(t * 7 + k) * 90 + (k - 3) * 40, ny = -120 - t * 260, col = c("gold"), al = 1 - t;
    P.circ(nx, ny, 7, col, al); P.seg([nx + 6, ny], [nx + 6, ny - 22], col, 3, al); P.seg([nx + 6, ny - 22], [nx + 16, ny - 16], col, 3, al);
    void n;
  }
}

function skrabbaAir(x: YardCtx, f: any): void {
  const c = x.c, P = x.air, god = f.god, ct = v(f.center);
  if (f.phase_no === 1) {
    let near = 800;
    for (const cart of f.carts) near = Math.min(near, Math.hypot(cart.get("pos").x - ct[0], cart.get("pos").y - ct[1]));
    const open = clamp(1 - near / 800);
    if (open >= 0.05 && x.near(ct, 200)) {
      x.at(x.foot(ct)); const my = -166;
      P.ell(0, my, 20, 4 + 18 * open, c("ink")); P.ell(0, my + 5 * open, 12, 3 + 8 * open, darken(c("gold"), 0.15), false);
      for (let j = 0; j < 5; j++) { const tx = -14 + j * 7, ty = my - 3 - 9 * open; P.poly([[tx - 2.5, ty], [tx + 2.5, ty], [tx, ty + 6]], c("bone"), false); }
    }
  }
  for (const cart of f.carts) {
    const w = v(cart.get("pos"));
    if (!x.near(w, 100)) continue;
    x.at(x.foot(w));
    P.box(0, 0, 54, 30, 16, c("wood"), c("wood_dark"));
    for (const sx of [-18, 18]) P.ell(sx, -2, 11, 11, c("wood_dark"));
    for (let j = 0; j < 3; j++) P.circ(-12 + j * 12, -36, 6, c("gold"));
  }
  for (const h of f.hand_list) {
    const w = v(h.get("pos")), down = x.sim.fighters[h.get("slot")].status === FighterState.Status.KO;
    if (!x.near(w, 160) || down) continue;
    let raise = 0, aim: Pt = [0, 1];
    for (const st of f.strikes) if (String(st.get("kind")) === String(h.get("kind"))) {
      const span = Number(god.hand_telegraph) + 40;
      raise = Math.max(raise, clamp(1 - st.get("ticks") / span));
      const sa = v(st.get("aim")), dx = sa[0] - w[0], dy = (sa[1] - w[1]) * Y, l = Math.hypot(dx, dy) || 1; aim = [dx / l, dy / l];
    }
    raise = raise * raise * (3 - 2 * raise);
    x.shadow(w, 54 + 26 * raise); x.at(x.foot(w));
    hand(P, c, Math.sin(x.tick * 0.05 + w[0]) * 3, raise, aim, String(h.get("kind")));
  }
  for (const plate of f.plate_list) {
    if (x.sim.fighters[plate.get("slot")].status === FighterState.Status.KO) continue;
    const w = v(plate.get("pos"));
    if (!x.near(w, 100)) continue;
    const lit = plate.get("order") === f.plate_next;
    x.at(x.foot(w));
    P.ell(0, -34, 34, 40, lit ? c("gold") : darken(c("gold"), 0.45));
    if (lit) P.arc(0, -34, 42 + 4 * Math.sin(x.tick * 0.2), 0, TAU, c("bone"), 3, 0.9, 20);
  }
  for (const g of f.geysers) {
    const w = v(g.get("pos")), warn = clamp(1 - g.get("ticks") / Number(god.geyser_telegraph));
    if (!x.near(w, 120) || warn <= 0.35) continue;
    const h = 150 * warn * warn * warn;
    x.at(x.foot(w));
    P.poly([[-18, 0], [18, 0], [10, -h], [-10, -h]], c("goblin"), false, 0.85);
    for (let j = 0; j < 5; j++) P.circ((j - 2) * 14, -h - 8 - 12 * U(j, Math.trunc(g.get("ticks") / 4)), 4 + 2 * U(j, 9), lighten(c("goblin"), 0.2));
  }
  for (const larva of f.larvae) {
    const w = v(larva.get("pos")), blink = larva.get("ticks") < 90 && Math.trunc(x.tick / 5) % 2 === 0;
    if (!x.near(w, 100)) continue;
    x.at(x.foot(w)); P.ell(0, -14, 14, 12, blink ? c("flame_red") : c("goblin"));
  }
  for (const p of f.shiny.keys()) { const w = x.fp(p); if (x.near(w, 100)) { x.at(x.foot(w)); P.arc(0, -50, 34, 0, TAU, c("gold"), 3, 0.8, 20); } }
}

/** One of her giant hands: an arm of packed mud and junk rising from the heap, a palm, four fingers with knuckle rings and a thumb. */
function hand(P: Pen, c: (k: string) => number, bob: number, raise: number, aim: Pt, kind: string): void {
  const lift = 28 + 120 * raise, rx = aim[0] * 46 * raise, ry = aim[1] * 46 * raise, top: Pt = [rx, -lift + ry + bob];
  P.poly([[-34, 6], [34, 6], [top[0] + 22, top[1] + 14], [top[0] - 22, top[1] + 14]], darken(c("midden"), 0.12));
  P.seg([-10, 0], [top[0] - 6, top[1] + 14], c("iron"), 4, 0.7);
  P.circ(top[0] * 0.45 + 10, top[1] * 0.45, 6, c("gold"));
  const spread = kind === "clap" ? 0.34 : 0.26;
  P.ell(top[0], top[1], 40, 30 - 6 * (1 - raise), c("rust"));
  for (let j = 0; j < 4; j++) {
    const a = -1.57 + (j - 1.5) * spread, bx = top[0] + Math.cos(a) * 28, by = top[1] + Math.sin(a) * 20, tx = top[0] + Math.cos(a) * 62, ty = top[1] + Math.sin(a) * 50 - 6;
    P.poly([[bx - 7, by + 4], [bx + 7, by + 4], [tx + 4, ty], [tx - 4, ty]], lighten(c("rust"), 0.06), false);
    P.circ(bx + (tx - bx) * 0.45, by + (ty - by) * 0.45, 4, c("gold")); P.circ(tx, ty, 3, c("iron"));
  }
  P.poly([[top[0] - 30, top[1] + 8], [top[0] - 48, top[1] - 4], [top[0] - 52, top[1] + 8], [top[0] - 34, top[1] + 18]], c("rust"));
}

/** The air and floor art of this tick for every yard near the player. */
export function yardOps(x: YardCtx): { floor: Op[]; air: Op[] } {
  drawYards(x);
  return { floor: x.floor.ops, air: x.air.ops };
}
