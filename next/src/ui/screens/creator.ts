import { h, icon } from "../dom";
import { sec } from "../kit";
import type { Screen } from "../stack";
import { looks } from "../mock";

/** Character creator: name the family, pick a class and a look. Picture tiles, live preview slot. */
export function creator(): Screen {
  const sel = { cls: "Cleric", hair: "Short", skin: looks.skin[1] };
  const el = h("div");
  function render() {
    el.replaceChildren(h("div.row", { style: { alignItems: "flex-start", gap: "20px" } },
      h("div.col.grow", null,
        sec("Family name"), h("input", { value: "Ashgrove", style: { font: "600 18px Cinzel", padding: "10px", background: "var(--stone)", color: "var(--bone)", border: "1px solid var(--grace-dark)", borderRadius: "6px" } }),
        sec("Class"), h("div.row", { style: { flexWrap: "wrap" } }, ...looks.classes.map((c) => h("button.btn" + (c === sel.cls ? ".primary" : ""), { "data-f": true, style: { fontSize: "13px", padding: "8px 12px" }, onclick: () => { sel.cls = c; render(); el.querySelector<HTMLElement>(".btn.primary")?.focus(); } }, c))),
        sec("Hair"), h("div.row", null, ...looks.hair.map((x) => h("button.btn" + (x === sel.hair ? ".primary" : ""), { "data-f": true, onclick: () => { sel.hair = x; render(); el.querySelector<HTMLElement>(".btn.primary:not([style*='font-size'])")?.focus(); } }, x))),
        sec("Skin"), h("div.row", null, ...looks.skin.map((c) => h("button.tile", { "data-f": true, style: { width: "52px", background: c, outline: c === sel.skin ? "3px solid var(--grace)" : "" }, onclick: () => { sel.skin = c; render(); } })))),
      h("div.card", { style: { width: "260px", alignItems: "center", minHeight: "320px", justifyContent: "center" } }, icon("archetypes_assassin", "lg"), h("div.name", null, sel.cls), h("div.small.muted", null, `Level 1 · ${sel.hair} hair`), h("button.btn.primary", { "data-f": true, style: { marginTop: "16px" } }, "Begin"))));
  }
  render();
  return { title: "New family", el, hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}
