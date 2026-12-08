import { tileFace } from "../kit";
import { h, icon } from "../dom";
import { compareCard, sec, tapToPreview } from "../kit";
import type { Screen } from "../stack";
import type { GearItem } from "../mock";
import type { ArmoryData } from "../views/armory";

const SLOT_ICON: Record<string, string> = { Weapon: "slots/main_hand", Helm: "slots/helm", Gloves: "slots/gloves", Chest: "slots/chest", Pants: "slots/pants" };

/** Armory: gear only. Three columns: worn slots, the choices (corner badge better / worse / locked), the compare card. */
export function armory(data: ArmoryData): Screen {
  let slot = "Chest";
  let sel: GearItem | undefined;
  let say = "";
  /** The tile a message belongs to: the message goes when the focus moves to another piece. */
  let sayId = "";
  const el = h("div");
  function render() {
    const items = data.items();
    const choices = items.filter((i) => i.slot === slot);
    sel = choices.find((c) => sel && c.id === sel.id) ?? choices.find((c) => !c.worn) ?? choices[0];
    const slotCol = h("div.col", { style: { width: "200px" } }, sec("Worn"),
      ...data.slots.map((s) => {
        const w = items.find((i) => i.worn && i.slot === s);
        return h("button.row.panel" + (s === slot ? ".sel" : ""), { "data-f": true, style: { textAlign: "left", color: "inherit", borderColor: s === slot ? "var(--grace)" : "" }, onclick: () => { slot = s; sel = undefined; say = ""; sayId = ""; render(); } },
          icon(w?.icon ?? SLOT_ICON[s], "sm"), h("div", null, h("div.small.muted", null, s), h("div", null, w?.name ?? "Empty")));
      }),
      h("div.panel.small", null, h("div.muted", null, "Total"), data.totals(), ...data.bonuses().map((b) => h("div", { style: { color: "var(--grace-pale)" } }, b))),
      h("button.btn", { "data-f": true, onclick: () => { const n = data.best(); say = n ? `Wore the best piece in ${n} slot${n === 1 ? "" : "s"}.` : "Nothing better to wear."; sayId = ""; render(); } }, "Equip best"));
    const card = h("div", { style: { width: "340px" } });
    const show = (c: GearItem) => {
      sel = c;
      if (say && !sayId) sayId = c.id;
      if (say && sayId !== c.id) { say = ""; sayId = ""; }
      card.replaceChildren(compareCard(c.card), ...(say ? [h("div.state", null, say)] : []));
    };
    if (sel) show(sel);
    const tiles = h("div.tiles", null, ...choices.map((c) => {
      const tap = tapToPreview(() => sel?.id === c.id);
      return h("button.tile.r-" + c.rarity + (c.worn ? ".worn" : ""), { "data-f": true, title: c.name, style: { color: "inherit" }, onfocus: () => show(c), onpointerdown: tap.down,
        onclick: tap.act(() => {
          if (c.worn) return show(c);
          const why = data.wear(c);
          // A refusal stays on the piece that was refused, with its words; a worn piece moves focus to itself.
          if (why) { say = why; sayId = c.id; show(c); return; }
          say = ""; sayId = ""; render(); el.querySelector<HTMLElement>(".tile.worn")?.focus();
        }) },
        ...tileFace(c.icon, { tier: c.tier, attrs: c.attrs, level: c.level, cut: c.cut }),
        c.verdict ? h("span.corner." + c.verdict, null, c.verdict === "up" ? "▲" : c.verdict === "down" ? "▼" : "🔒") : null);
    }));
    el.replaceChildren(h("div.row", { style: { alignItems: "flex-start", gap: "18px" } }, slotCol, h("div.grow", null, sec(slot), tiles), card));
  }
  render();
  return { title: "Armory", el, wide: true, focus: ".tile:not(.worn)", hints: [{ key: "A", label: "Wear" }, { key: "B", label: "Back" }] };
}
