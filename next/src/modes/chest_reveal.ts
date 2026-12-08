// The loot summary (chest_reveal.gd): the warning at the exit gate when the Armory is nearly full, then what the run brought as a tile per piece
// (rarity rim, tier diamonds, attribute stones, +level, cut mark) with the name of the focused one, jewels as tiles, the goods of the cart, the pieces
// sold because the Armory was full. Built from plain data so the mode only reads a save.
import * as G from "../gd/runtime";
import { h, icon } from "../ui/dom";
import { tileFace } from "../ui/kit";
import type { Screen } from "../ui/stack";
import { cutName, iconOf, rarityOf } from "../ui/views/armory";
import { GearInstance } from "../sim/gear_instance";
import type { Save } from "../client/local_save";

const RARITY_NAMES = ["Normal", "Uncommon", "Rare", "Unique"];
const JEWEL_NAMES = ["Jewel of Power", "Jewel of Chance", "Jewel of Chaos", "Jewel of Upgrade", "Jewel of Shuffle"];
const JEWEL_ICON = ["power", "chance", "chaos", "upgrade", "shuffle"];
const GOOD_ICON: Record<string, string> = { food: "castle/food", timber: "castle/timber", stone: "castle/stone", oath: "castle/oath" };

export interface RevealPiece { name: string; icon: string; tier: number; rarity: string; rarityName: string; level: number; attrs: number; cut: string; /** gold it was sold for when the Armory was full (0 when kept) */ sold: number; worn: boolean }
export interface Reveal { pieces: RevealPiece[]; jewels: { name: string; icon: string; n: number }[]; goods: { good: string; n: number }[]; soldGold: number }

/** The pieces of a rolled chest as tiles' data. Call after `chest.receive` and before the better ones are worn (the Armory's list says which were kept). */
export function revealOf(save: Save, loot: any, config: any): Reveal {
  const gear: any[] = [...(loot.gear ?? [])];
  const pieces: RevealPiece[] = gear.map((p) => {
    const inst = p.to_instance ? p.to_instance() : p;
    const kept = save.chest.pieces.includes(p);
    const sold = kept ? 0 : Number(config.sale_value(Number(p.tier?.() ?? inst.tier ?? 1), Number(p.rarity ?? 0)));
    const rarity = rarityOf(p.unique_id ? p : p);
    return { name: String(p.display_name?.() ?? inst.display_name), icon: iconOf(inst instanceof Object ? inst : p), tier: Number(inst.tier ?? 0), rarity, rarityName: RARITY_NAMES[Math.max(0, Math.min(3, Number(p.rarity ?? 0)))], level: Number(p.gear_level ?? 0), attrs: (p.attributes ?? []).length, cut: cutName(p), sold, worn: false };
  });
  const jewels = (loot.jewels ?? []).map((n: any, k: number) => ({ name: JEWEL_NAMES[k], icon: `loot/jewel_${JEWEL_ICON[k]}`, n: Number(n) })).filter((j: any) => j.n > 0);
  const goods = Object.keys(GOOD_ICON).map((g) => ({ good: g, n: Number(loot.cart?.$get ? loot.cart.$get(g, 0) : loot.cart?.[g] ?? 0) })).filter((x) => x.n > 0);
  return { pieces, jewels, goods, soldGold: pieces.reduce((a, p) => a + p.sold, 0) };
}

/** Marks the pieces whose result line says they were put on at once (`gearLines`). */
export function markWorn(r: Reveal, lines: string[], worn: string): void { lines.forEach((n, i) => { if (n.endsWith(worn) && r.pieces[i]) r.pieces[i].worn = true; }); }

/** The loot tiles with the focused piece's name and words under them. */
export function lootTiles(r: Reveal): HTMLElement {
  const line = h("div.rv-line", null, "");
  const text = (p: RevealPiece) => `${p.name} (tier ${p.tier}, ${p.rarityName}${p.level ? `, +${p.level}` : ""})${p.cut ? ` · ${p.cut}` : ""}  ${p.sold ? `Sold for ${p.sold.toLocaleString("en-US")} gold: the Armory was full.` : p.worn ? "Put on at once." : "In the Armory."}`;
  const tiles = h("div.tiles.rv-tiles", null,
    ...r.pieces.map((p) => h("button.tile.r-" + p.rarity + (p.sold ? ".sold" : "") + (p.worn ? ".worn" : ""), { "data-f": true, title: p.name, "aria-label": text(p), onfocus: () => { line.textContent = text(p); } }, ...tileFace(p.icon, { tier: p.tier, attrs: p.attrs, level: p.level, cut: p.cut }))),
    ...r.jewels.map((j) => h("button.tile", { "data-f": true, title: `${j.name} x${j.n}`, onfocus: () => { line.textContent = `${j.name} x${j.n}`; } }, icon(j.icon), h("span.lvl", null, "x" + j.n))));
  return h("div.rv", null, tiles, line,
    r.goods.length ? h("div.row", { style: { gap: "14px" } }, ...r.goods.map((g) => h("span.row", { style: { gap: "4px" } }, icon(GOOD_ICON[g.good], "sm"), h("b", null, "+" + g.n.toLocaleString("en-US"))))) : null,
    r.soldGold ? h("div.state", null, `${r.pieces.filter((p) => p.sold).length} piece${r.pieces.filter((p) => p.sold).length === 1 ? "" : "s"} sold for ${r.soldGold.toLocaleString("en-US")} gold: the Armory was full.`) : null);
}

/** The warning at the exit gate when the Armory is nearly full: leave anyway or make room first. Returns whether it was shown. */
export function armoryWarning(menu: { push(s: Screen): void; closeAll(): void }, save: Save, config: any, leave: () => void, stay: () => void): boolean {
  if (!save.chest.is_nearly_full(config)) return false;
  const free = Number(save.chest.free_slots(config));
  menu.push({ title: "The exit gate", modal: true, focus: ".go", hints: [{ key: "A", label: "Choose" }],
    el: h("div.col", null,
      h("div.row", null, icon("slots/chest", "lg"), h("div", null, h("div.name", { style: { font: "600 18px Cinzel" } }, `Your Armory has ${free} free place${free === 1 ? "" : "s"} left.`),
        h("div.muted", null, "A piece that does not fit when you leave is sold for gold on the spot. Move pieces to the Kingdom Bank to keep everything."))),
      h("div.row", null, h("button.btn.primary.go", { "data-f": true, onclick: () => { menu.closeAll(); leave(); } }, "Open the chest anyway"), h("button.btn", { "data-f": true, onclick: () => { menu.closeAll(); stay(); } }, "Not yet"))) });
  return true;
}
void G; void GearInstance;
