import { h, icon } from "../dom";
import { bar, gold, sec, tabs } from "../kit";
import type { Screen } from "../stack";
import { buildings, queue, stock } from "../mock";

const mins = (s: number) => (s >= 3600 ? `${Math.floor(s / 3600)} h ${Math.round((s % 3600) / 60)} min` : `${Math.round(s / 60)} min`);

/** The castle: stock on top, buildings as tiles (picture first), the order card, the build queue. Every member builds. */
export function castle(): Screen {
  let tab = 0, sel = buildings[1];
  const el = h("div");
  const scr: Screen = { title: "Castle", el, wide: true, onTab: (d) => { tab = (tab + d + 2) % 2; render(); }, hints: [{ key: "A", label: "Order" }, { key: "LB", label: "Tab" }, { key: "B", label: "Back" }] };
  const res = h("div.res.panel", null, gold(stock.gold), h("span", null, "🌾 ", stock.food), h("span", null, "🪵 ", stock.timber), h("span", null, "🪨 ", stock.stone));
  function render() {
    const head = tabs(["Buildings", "Queue"], tab, (i) => { tab = i; render(); });
    if (tab === 1) {
      el.replaceChildren(res, head, h("div.col", null, ...queue.map((q) => h("div.panel.col", null, h("div.row", null, h("b.grow", null, q.name), h("span.small.muted", null, "started by " + q.who), h("span", null, mins(q.left) + " left")), bar(1 - q.left / q.total))), h("div.muted.small", null, "Anyone can add an order. Admins can cancel and refund.")));
      return;
    }
    const detail = h("div", { style: { width: "320px" } });
    const show = (b: typeof buildings[number]) => {
      sel = b;
      const can = stock.gold >= b.cost.gold && stock.timber >= b.cost.timber && stock.stone >= b.cost.stone;
      detail.replaceChildren(h("div.card", null,
        h("div.head", null, icon(b.icon, "lg"), h("div", null, h("div.name", null, b.name), h("div.sub", null, `Level ${b.level} → ${b.level + 1} of ${b.max}`))),
        h("div.small.muted", null, b.note),
        h("div.chips", null, ...Object.entries(b.cost).map(([k, v]) => h("span.chip." + ((stock as any)[k] >= v ? "have" : "need"), null, k, " ", h("span.n", null, v)))),
        h("div.small", null, "Build time ", h("b", null, mins(b.secs))),
        h("button.btn.primary", { "data-f": true, disabled: can ? null : true }, can ? "Order the upgrade" : "Not enough in the treasury")));
    };
    show(sel);
    el.replaceChildren(res, head, h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
      h("div.grow", null, sec("Buildings"), h("div.tiles", { style: { gridTemplateColumns: "repeat(auto-fill,minmax(92px,1fr))" } }, ...buildings.map((b) =>
        h("button.tile" + (b.level ? ".r-rare" : ""), { "data-f": true, style: { color: "inherit" }, title: b.name, onfocus: () => show(b), onclick: () => show(b) }, icon(b.icon, "lg"), h("span.lvl", null, b.level ? "Lv " + b.level : "new"))))), detail));
  }
  render();
  return scr;
}
