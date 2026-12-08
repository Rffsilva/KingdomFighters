// What a grown stop adds beside itself (CourtyardPainter._draw_growth, _draw_trade_sign, the banner pole and the lamp). The old painter gives
// levels to two stops only: the Gatekeeper's Walls and the Marshal's Barracks (parked with Battles, so it stays unseen). Look 2 (castle
// levels 4-7): a stone plinth either side, a banner on the right and the stop's trade sign on it; look 3 (8-10): a second banner, a lamp and
// a gilded plinth. The Kingdom's levels come from `setGrowthLevels` (Courtyard.setGrowth); the layer is redrawn only when they change.
import { Graphics } from "pixi.js";
import type { AssetStore } from "./assets";
import { Layer, at, darken, pal, toRect, type P, type R } from "./courtyard_kit";
import { stageOf } from "./castle_growth";
import { Parts } from "./courtyard_parts";
import { isSpotParked } from "../modes/parked";

/** Castle building id to the layout rect of the stop that grows with it. */
const GROWTH_STOPS: Record<string, string> = { walls: "gatekeeper", barracks: "marshal" };
const GAP = 22, PLINTH_W = 30, PLINTH_D = 16;

let levels: Record<string, number> = {};
let live: { redraw: () => void } | null = null;

/** The courtyard hands the Kingdom's building levels over; a built scene redraws what changed. */
export function setGrowthLevels(next: Record<string, number>): void {
  if (JSON.stringify(next) === JSON.stringify(levels)) return;
  levels = next; live?.redraw();
}
export const growthLook = (id: string): number => stageOf(Number(levels[id] ?? 0));

const rectP = (x: number, y: number, w: number, h: number): P[] => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];

/** A banner pole (CourtyardPainter._draw_dressing banner_pole) standing on `foot` (courtyard px). */
export function bannerPole(L: Layer, parts: Parts, foot: P): void {
  const p = pal(), s = at(foot[0], foot[1]);
  L.cast(s, 14, 108, 0.7);
  L.beam(s, [s[0], s[1] - 108], p.wood_dark, 5, "prop_wood_face");
  L.circle(s[0], s[1] - 110, 4, p.grace);
  parts.banner(L, [s[0], s[1] - 100]);
}

/** A street lamp (_draw_lamp) at screen point `s`. */
export function lampPost(L: Layer, s: P): void {
  const p = pal(), H = 86;
  L.cast(s, 12, H, 0.7);
  L.pl(rectP(s[0] - 6, s[1] - 6, 12, 6), p.keep_stone, 2);
  L.beam([s[0], s[1] - 4], [s[0], s[1] - H], p.iron, 4, "prop_wood_face");
  L.line([s[0], s[1] - H], [s[0] + 10, s[1] - H], p.iron, 3);
  const lx = s[0] + 10, ly = s[1] - H + 20;
  L.circle(lx, ly - 6, 22, p.grace, 0.12);
  L.circle(lx, ly - 6, 5, p.grace_pale);
  L.prop("prop_lantern", [lx, ly], 0xffffff, 1, 1, 1, false);
}

/** The small sign of a stop's trade on its plinth, at screen point `q` (_draw_trade_sign). */
export function tradeSign(L: Layer, id: string, q: P): void {
  const p = pal();
  const o = (dx: number, dy: number): P => [q[0] + dx, q[1] + dy];
  switch (id) {
    case "forge": case "barracks":
      L.pl([o(-9, 0), o(-6, -6), o(6, -6), o(9, 0)], darken(p.iron, 0.2), 1.2);
      L.pl([o(-13, -6), o(-13, -10), o(9, -10), o(12, -6)], p.iron, 1.2);
      break;
    case "vault":
      for (let k = 0; k < 3; k++) for (let j = 0; j < 2 + (k % 2); j++) { L.circle(q[0] - 8 + k * 8, q[1] - 3 - j * 4, 4, p.grace); L.g.circle(q[0] - 8 + k * 8, q[1] - 3 - j * 4, 4).stroke({ color: p.ink, width: 1 }); }
      break;
    case "training_yard":
      L.line(q, o(0, -12), p.wood_dark, 3); L.circle(q[0], q[1] - 17, 8, p.bone); L.circle(q[0], q[1] - 17, 5, p.banner); L.circle(q[0], q[1] - 17, 2, p.bone);
      break;
    case "school_of_arms": case "walls":
      L.line(o(-8, 0), o(8, -18), p.bone, 2.5); L.line(o(8, 0), o(-8, -18), p.bone, 2.5);
      L.line(o(-10, -4), o(-4, -6), p.grace, 2.5); L.line(o(10, -4), o(4, -6), p.grace, 2.5);
      break;
    case "library":
      [p.banner, p.wood, 0x5a7ab8].forEach((c, k) => { const w = 20 - k * 3; L.pl(rectP(q[0] - w / 2, q[1] - 5 * (k + 1), w, 5), c, 1); });
      break;
    case "dice_table":
      for (let k = 0; k < 2; k++) { const d: P = [q[0] - 8 + k * 14, q[1] - 2 - k * 2]; L.pl(rectP(d[0] - 6, d[1] - 12, 12, 12), p.bone, 1.2); L.circle(d[0] - 2, d[1] - 8, 1.3, p.ink); L.circle(d[0] + 2, d[1] - 4, 1.3, p.ink); }
      break;
  }
}

/** One grown stop's pieces on `L` (the stop's footprint `r`, courtyard px). */
export function drawGrowth(L: Layer, parts: Parts, id: string, r: R, look: number): void {
  if (look <= 1) return;
  const p = pal();
  const plinths: R[] = [{ x: r.x - GAP - PLINTH_W, y: r.y + r.h - 14, w: PLINTH_W, h: PLINTH_D }, { x: r.x + r.w + GAP, y: r.y + r.h - 14, w: PLINTH_W, h: PLINTH_D }];
  plinths.forEach((pl) => L.block(pl, look === 2 ? 10 : 14, look >= 3 ? darken(p.grace, 0.25) : p.keep_light, p.keep_stone, 0.5));
  const rise = look === 2 ? 10 : 14, right = plinths[1];
  tradeSign(L, id, (() => { const a = at(right.x + right.w / 2, right.y + 8); return [a[0], a[1] - rise] as P; })());
  bannerPole(L, parts, [right.x + right.w + 8, r.y + r.h]);
  if (look >= 3) {
    const left = plinths[0];
    bannerPole(L, parts, [left.x - 8, r.y + r.h]);
    lampPost(L, at(left.x + left.w / 2, r.y + r.h - 2));
    const a = at(left.x + left.w / 2, left.y + 8);
    tradeSign(L, id, [a[0], a[1] - 14]);
  }
}

/** The growth layers of the scene: one node per growth stop sorted at its own foot, redrawn when the levels change. */
export function growthProps(layout: any, parts: Parts, assets: AssetStore): { y: number; node: Layer["root"] }[] {
  const out: { y: number; node: Layer["root"] }[] = [];
  const slots: { Ls: Layer; redo: () => void }[] = [];
  for (const [id, spot] of Object.entries(GROWTH_STOPS)) {
    if (isSpotParked(spot)) continue;
    const r = toRect(layout[spot]);
    const holder = new Layer(assets);
    const redo = () => {
      holder.root.removeChildren().forEach((c) => c.destroy({ children: true }));
      holder.g = new Graphics(); holder.root.addChild(holder.g);
      drawGrowth(holder, parts, id, r, growthLook(id));
    };
    redo();
    slots.push({ Ls: holder, redo });
    out.push({ y: r.y + r.h + 6, node: holder.root });
  }
  live = { redraw: () => slots.forEach((s) => s.redo()) };
  return out;
}
