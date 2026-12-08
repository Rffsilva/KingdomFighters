// A passive of the Great Tree as a seal (passive_piece.gd): a round seal in its branch's color with the passive's glyph drawn from shapes, five pips for
// its ranks and, once it has a rank, the number it gives. Dim while locked. SVG: no art file.
import "./m1.css";
const NS = "http://www.w3.org/2000/svg";
/** The glyph each passive wears (PassivePiece.GLYPHS). */
export const GLYPHS: Record<string, string> = {
  delver_rare: "star", delver_jewel: "jewel", delver_gold: "coin", delver_potion: "cart", delver_sand: "hourglass", delver_study: "scroll",
  wanderer_camp: "tent", wanderer_renown: "crown", wanderer_unique: "sword", wanderer_cart: "cart", wanderer_boss_jewel: "jewel",
  survivor_coins: "coin", survivor_lump: "coin", survivor_rarity: "star", survivor_quest: "scroll", survivor_chest: "clock",
  warlord_gold: "sword", warlord_food: "loaf", warlord_repair: "wall", warlord_spoils: "cart", warlord_fallen: "cross",
  artisan_success: "anvil", artisan_insure: "wall", artisan_gamble: "dice", artisan_price: "coin", artisan_salvage: "anvil", artisan_vault: "wall",
};
/** Each glyph as SVG path data in a 30 x 30 box centred on (15, 15). */
const PATHS: Record<string, string> = {
  star: "M15 3 L18 11.5 L27 12 L20 18 L22.5 27 L15 22 L7.5 27 L10 18 L3 12 L12 11.5 Z",
  jewel: "M8 6 H22 L27 13 L15 27 L3 13 Z M3 13 H27 M12 6 L10 13 L15 27 L20 13 L18 6",
  coin: "M15 4 A11 11 0 1 1 14.99 4 Z M15 9 V21 M11.5 12 Q15 8.5 18.5 12 M11.5 18 Q15 21.5 18.5 18",
  cart: "M3 8 H8 L11 20 H24 L26 11 H9 M12 25 A2 2 0 1 1 11.99 25 M22 25 A2 2 0 1 1 21.99 25",
  hourglass: "M7 4 H23 M7 26 H23 M9 4 Q9 14 15 15 Q21 14 21 4 M9 26 Q9 16 15 15 Q21 16 21 26",
  scroll: "M8 5 H21 Q24 5 24 8 V25 H11 Q8 25 8 22 Z M11 11 H20 M11 15 H20 M11 19 H18",
  tent: "M3 25 L15 5 L27 25 Z M15 25 L15 14 M10 25 L15 17 L20 25",
  crown: "M4 22 L6 9 L11 15 L15 6 L19 15 L24 9 L26 22 Z M4 25 H26",
  sword: "M24 4 L26 6 L13 19 L11 17 Z M9 17 L13 21 M7 23 L5 25 M10 20 L6 24",
  loaf: "M5 20 Q4 11 15 10 Q26 11 25 20 Z M10 14 L12 18 M15 13 L17 18 M20 14 L22 18",
  wall: "M4 25 V9 H8 V12 H11 V9 H15 V12 H19 V9 H22 V12 H26 V25 Z M12 25 V19 Q15 15 18 19 V25",
  cross: "M13 4 H17 V13 H26 V17 H17 V27 H13 V17 H4 V13 H13 Z",
  anvil: "M4 9 H24 Q24 14 18 15 L20 21 H23 V25 H7 V21 H10 L12 15 Q8 14 4 11 Z",
  dice: "M5 5 H25 V25 H5 Z M10 10 H11 M19 10 H20 M15 15 H16 M10 20 H11 M19 20 H20",
  clock: "M15 3 A12 12 0 1 1 14.99 3 Z M15 8 V15 L20 18",
};
const el = (tag: string, a: Record<string, string | number>, ...kids: Element[]) => { const e = document.createElementNS(NS, tag); for (const [k, v] of Object.entries(a)) e.setAttribute(k, String(v)); for (const k of kids) e.append(k); return e; };

export interface SealInfo { id: string; color: string; rank: number; max: number; value: string; locked: boolean; canBuy: boolean }
/** The seal as an SVG (78 x 78). */
export function passiveSeal(p: SealInfo): SVGElement {
  const dim = p.locked ? 0.35 : 1;
  const g = el("svg", { viewBox: "0 0 78 78", class: "seal", width: 78, height: 78, "aria-hidden": "true" },
    el("circle", { cx: 39, cy: 33, r: 29, fill: "#221d27", "fill-opacity": 0.85 }),
    el("circle", { cx: 39, cy: 33, r: 27, fill: "none", stroke: p.color, "stroke-opacity": dim * (p.rank > 0 ? 1 : 0.7), "stroke-width": p.rank > 0 ? 3.5 : 2 }),
    el("circle", { cx: 39, cy: 33, r: 23, fill: p.color, "fill-opacity": dim * 0.28 }),
    el("g", { transform: "translate(24 18)", opacity: dim }, el("path", { d: PATHS[GLYPHS[p.id] ?? "star"], fill: "none", stroke: "#ecdfc4", "stroke-width": 1.8, "stroke-linejoin": "round", "stroke-linecap": "round" })));
  const w = 12, x0 = 39 - (p.max * w) / 2;
  for (let k = 0; k < p.max; k++) g.append(el("rect", { x: x0 + k * w + 1, y: 67, width: w - 3, height: 6, fill: k < p.rank ? p.color : "#ecdfc4", "fill-opacity": k < p.rank ? 1 : 0.2 }));
  if (p.value) {
    const wt = p.value.length * 7.4 + 6;
    g.append(el("rect", { x: 78 - wt, y: 0, width: wt, height: 16, fill: "#1a1418", "fill-opacity": 0.85 }));
    const t = el("text", { x: 75, y: 13, "text-anchor": "end", "font-size": 13, fill: "#f6e3a8", "font-family": "system-ui" }); t.textContent = p.value; g.append(t);
  }
  if (p.canBuy) g.append(el("circle", { cx: 9, cy: 9, r: 5, fill: "#f6e3a8" }));
  return g as unknown as SVGElement;
}
