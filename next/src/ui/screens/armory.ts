import { h, icon } from "../dom";
import { compareCard, sec, tabs } from "../kit";
import type { Screen } from "../stack";
import { gear, GearItem } from "../mock";

const SLOTS = ["Weapon", "Helm", "Chest", "Gloves"];
const SLOT_ICON: Record<string, string> = { Weapon: "weapons_staff", Helm: "slots_helm", Chest: "slots_chest", Gloves: "slots_gloves" };

/** Armory: gear only. Three columns: worn slots, the choices (corner badge better / worse / locked), the compare card. */
export function armory(items: GearItem[] = gear): Screen {
  let slot = "Chest";
  let sel: GearItem | undefined;
  const el = h("div");
  const worn = () => items.filter((i) => i.worn);

  function render() {
    const choices = items.filter((i) => i.slot === slot);
    sel = choices.find((c) => c === sel) ?? choices.find((c) => !c.worn) ?? choices[0];
    const slotCol = h("div.col", { style: { width: "190px" } }, sec("Worn"),
      ...SLOTS.map((s) => {
        const w = worn().find((i) => i.slot === s);
        return h("button.row.panel" + (s === slot ? ".sel" : ""), { "data-f": true, style: { textAlign: "left", color: "inherit", borderColor: s === slot ? "var(--grace)" : "" }, onclick: () => { slot = s; sel = undefined; render(); } },
          icon(w?.icon ?? SLOT_ICON[s], "sm"), h("div", null, h("div.small.muted", null, s), h("div", null, w?.name ?? "Empty")));
      }),
      h("div.panel.small", null, h("div.muted", null, "Total"), "Defense 52 · Barrier 34 · Weight 8 / 30"));
    const tiles = h("div.tiles", null, ...choices.map((c) =>
      h("button.tile.r-" + c.rarity + (c.worn ? ".worn" : ""), { "data-f": true, title: c.name, style: { color: "inherit" },
        onfocus: () => { sel = c; card.replaceChildren(compareCard(c.card)); }, onclick: () => { sel = c; card.replaceChildren(compareCard(c.card)); } },
        icon(c.icon), h("span.lvl", null, "+" + c.level),
        c.verdict ? h("span.corner." + c.verdict, null, c.verdict === "up" ? "▲" : c.verdict === "down" ? "▼" : "🔒") : null)));
    const card = h("div", { style: { width: "330px" } }, sel ? compareCard(sel.card) : null);
    el.replaceChildren(h("div.row", { style: { alignItems: "flex-start", gap: "18px" } }, slotCol, h("div.grow", null, sec(slot), tiles), card));
  }
  render();
  return { title: "Armory", el, wide: true, focus: ".tile:not(.worn)", hints: [{ key: "A", label: "Wear" }, { key: "B", label: "Back" }] };
}
