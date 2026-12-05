import { h, icon } from "../dom";
import { bar, compareCard, gold, sec, statRow } from "../kit";
import type { Screen } from "../stack";
import { jewels, moves, stats, wares } from "../mock";

/** Trainer: stat points, plus and minus, one row per stat. */
export function trainer(): Screen {
  let free = 3;
  const v = Object.fromEntries(stats.map((s) => [s.k, s.v]));
  const el = h("div.col");
  function render() {
    el.replaceChildren(h("div.row", null, h("b", null, "Points to spend"), h("span.big", { style: { fontSize: "28px" } }, free)),
      ...stats.map((s) => h("div.setrow", null, h("span.k", null, s.k), h("div.grow", null, bar(v[s.k] / 60)), h("b", { style: { width: "34px", textAlign: "right" } }, v[s.k]),
        h("button.btn", { "data-f": true, disabled: free ? null : true, style: { padding: "4px 14px" }, onclick: () => { v[s.k]++; free--; render(); el.querySelectorAll<HTMLElement>("button")[stats.indexOf(s)]?.focus(); } }, "+"))));
  }
  render();
  return { title: "Trainer", el, hints: [{ key: "A", label: "Add a point" }, { key: "B", label: "Back" }] };
}

/** Weapon Master: a picker per attack button. One pick each, free to change. */
export function weaponMaster(): Screen {
  const el = h("div.col", null, ...moves.map((m) => {
    const row = h("div.row", { style: { flexWrap: "wrap" } });
    const draw = () => row.replaceChildren(...m.picks.map((p) => h("button.panel.col" + (p.cur ? ".sel" : ""), { "data-f": true, style: { color: "inherit", textAlign: "left", width: "200px", borderColor: p.cur ? "var(--grace)" : "" }, onclick: () => { m.picks.forEach((q) => (q.cur = q === p)); draw(); row.querySelector<HTMLElement>(".sel")?.focus(); } },
      h("b", null, p.name, p.cur ? " ✓" : ""), h("span.small.muted", null, p.note))));
    draw();
    return h("div.col", null, h("div.row", null, icon(m.icon, "sm"), sec(m.slot)), row);
  }));
  return { title: "Weapon Master", el, hints: [{ key: "A", label: "Pick" }, { key: "B", label: "Back" }] };
}

/** Celestial Blacksmith: the piece now → at the next level, one big chance, the jewel pouch. */
export function blacksmith(): Screen {
  const el = h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
    h("div.grow", null, compareCard({ icon: "armor_acolyte_chest", name: "Acolyte Vestments", sub: "rare · chest · +4 → +5",
      rows: [{ key: "Defense", old: 42, now: 46 }, { key: "Barrier", old: 30, now: 33 }, { key: "Weight", old: 6, now: 6, lowerBetter: true }], reqs: [{ label: "Gold", have: 8420, need: 1200 }], state: { text: "Upgrade to +5", kind: "good" } }),
      h("div", { style: { marginTop: "12px" } }, h("button.btn.primary", { "data-f": true, style: { width: "100%" } }, "Upgrade · 1,200 g"))),
    h("div.col", { style: { width: "300px" } }, h("div.panel", { style: { textAlign: "center" } }, h("div.muted.small", null, "Chance"), h("div.big", null, "78%")),
      sec("Jewel pouch"), ...jewels.map((j) => h("button.row.panel", { "data-f": true, disabled: j.n ? null : true, style: { color: "inherit" } }, h("b.grow", null, j.name), h("span", null, "x" + j.n)))));
  return { title: "Celestial Blacksmith", el, wide: true, hints: [{ key: "A", label: "Upgrade" }, { key: "B", label: "Back" }] };
}

/** Gambler: prizes as tiles with price; Bank: gold in, gold out. */
export function gambler(): Screen {
  const el = h("div.col", null, h("div.row", null, sec("Today's prizes"), h("span.grow"), gold(8420)),
    h("div.row", { style: { flexWrap: "wrap" } }, ...wares.map((w) => h("button.panel.col", { "data-f": true, style: { color: "inherit", width: "190px", alignItems: "center" } }, icon(w.icon, "lg"), h("div", null, w.name), gold(w.price)))));
  return { title: "Gambler", el, hints: [{ key: "A", label: "Buy" }, { key: "B", label: "Back" }] };
}
export function bank(): Screen {
  const el = h("div.col", null, h("div.row", null, h("div.panel.grow", { style: { textAlign: "center" } }, h("div.muted.small", null, "In your pocket"), h("div.big", null, "8,420")),
    h("div.panel.grow", { style: { textAlign: "center" } }, h("div.muted.small", null, "In the bank"), h("div.big", null, "12,000"))),
    h("div.row", null, h("button.btn.grow", { "data-f": true }, "Put in 1,000"), h("button.btn.grow", { "data-f": true }, "Take out 1,000")));
  return { title: "Kingdom Bank", el, hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}
