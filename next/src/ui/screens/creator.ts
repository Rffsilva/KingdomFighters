import { h, icon } from "../dom";
import { sec } from "../kit";
import type { Screen } from "../stack";
import type { CreatorData } from "../views/creator";

/** Character creator: name the family, pick a class and a look. Picture tiles, the class's real kit on the card. */
export function creator(data: CreatorData, done: () => void = () => {}): Screen {
  const sel = { cls: data.classes.find((c) => c.id === "cleric")?.id ?? data.classes[0].id, sex: 0, hair: 0, skin: 3, name: "Ashgrove" };
  const el = h("div");
  let say = "";
  function render() {
    const c = data.classes.find((x) => x.id === sel.cls)!;
    const chip = (on: boolean) => ".btn" + (on ? ".primary" : "");
    el.replaceChildren(h("div.row", { style: { alignItems: "flex-start", gap: "20px" } },
      h("div.col.grow", null,
        sec("Family name"), h("input", { value: sel.name, "data-f": true, maxlength: "24", "aria-label": "Family name", oninput: (e: Event) => { sel.name = (e.target as HTMLInputElement).value; }, style: { font: "600 18px Cinzel", padding: "10px", background: "var(--stone)", color: "var(--bone)", border: "1px solid var(--grace-dark)", borderRadius: "6px" } }),
        sec("Class"), h("div.row", { style: { flexWrap: "wrap" } }, ...data.classes.map((k) => h("button" + chip(k.id === sel.cls), { "data-f": true, "data-c": k.id, style: { fontSize: "13px", padding: "8px 12px" }, onclick: () => { sel.cls = k.id; render(); el.querySelector<HTMLElement>(`[data-c="${k.id}"]`)?.focus(); } }, k.name))),
        sec("Body"), h("div.row", null, ...data.sexes.map((x, i) => h("button" + chip(i === sel.sex), { "data-f": true, onclick: () => { sel.sex = i; sel.hair = 0; render(); } }, x))),
        sec("Hair"), h("div.row", { style: { flexWrap: "wrap" } }, ...data.hairs(sel.sex).map((x, i) => h("button" + chip(i === sel.hair), { "data-f": true, style: { fontSize: "13px", padding: "6px 10px" }, onclick: () => { sel.hair = i; render(); } }, x))),
        sec("Skin"), h("div.row", null, ...data.skins.map((col, i) => h("button.tile", { "data-f": true, style: { width: "44px", background: col, outline: i === sel.skin ? "3px solid var(--grace)" : "" }, onclick: () => { sel.skin = i; render(); } })))),
      h("div.card", { style: { width: "280px", alignItems: "center", minHeight: "340px" } }, icon(c.icon, "lg"), h("div.name", null, c.name), h("div.small.muted", null, `Level 1 · ${c.weapon}`), h("div.small", { style: { textAlign: "center" } }, c.text),
        h("div.chips", null, ...c.skills.map((s) => h("span.chip.have", null, s))), h("div.small.muted", null, c.stats),
        h("button.btn.primary", { "data-f": true, style: { marginTop: "12px" }, onclick: () => { say = data.create(sel.name, sel.cls, sel); if (say) render(); else done(); } }, "Begin"),
        say ? h("div.state.bad", null, say) : null)));
  }
  render();
  return { title: "New family", el, wide: true, keepOnOutsideClick: true, focus: "[data-c].primary", hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}
