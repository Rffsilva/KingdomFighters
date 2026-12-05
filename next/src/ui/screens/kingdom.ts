import { h, icon } from "../dom";
import { bar, gold, sec, tabs } from "../kit";
import type { Screen } from "../stack";
import type { BuildingView, CastleData } from "../views/castle";

const mins = (s: number) => (s <= 0 ? "at once" : s >= 3600 ? `${Math.floor(s / 3600)} h ${Math.round((s % 3600) / 60)} min` : s >= 60 ? `${Math.round(s / 60)} min` : `${s} s`);

/** The castle: stock on top, buildings as tiles (picture first), the order card, the build queue. Every member builds. */
export function castle(data: CastleData): Screen {
  let tab = 0, sel = "farm", say = "";
  const el = h("div");
  const scr: Screen = { title: "Castle", el, wide: true, onTab: (d) => { tab = (tab + d + 2) % 2; render(); }, hints: [{ key: "A", label: "Order" }, { key: "LB", label: "Tab" }, { key: "B", label: "Back" }] };
  function render() {
    const stock = data.stock();
    const res = h("div.res.panel", null, gold(stock.gold), h("span", null, "🌾 ", stock.food), h("span", null, "🪵 ", stock.timber), h("span", null, "🪨 ", stock.stone), h("span.small.muted", null, `Kingdom level ${data.level()}`));
    const head = tabs(["Buildings", "Queue"], tab, (i) => { tab = i; render(); });
    if (tab === 1) {
      const q = data.queue();
      el.replaceChildren(res, head, h("div.col", null, ...(q.length ? q.map((o) => h("div.panel.col", null, h("div.row", null, h("b.grow", null, o.name), o.who ? h("span.small.muted", null, "ordered by " + o.who) : null, h("span", null, mins(o.left) + " left"), h("button.btn", { "data-f": true, style: { padding: "2px 10px" }, onclick: () => { say = data.cancel(o.index) || "Order called off."; render(); } }, "Cancel")), bar(1 - o.left / o.total))) : [h("div.muted", null, "Nothing is being built.")]),
        h("div.muted.small", null, "Anyone can add an order. Admins can cancel and refund."), say ? h("div.state", null, say) : null));
      el.querySelector<HTMLElement>("[data-f]")?.focus();
      return;
    }
    const detail = h("div", { style: { width: "330px" } });
    const buildings = data.buildings();
    const show = (b: BuildingView) => {
      sel = b.id;
      const can = b.problem === "";
      detail.replaceChildren(h("div.card", null,
        h("div.head", null, icon(b.icon, "lg"), h("div", null, h("div.name", null, b.name), h("div.sub", null, `Level ${b.level} → ${Math.min(b.level + 1, b.max)} of ${b.max}`))),
        h("div.small.muted", null, b.note),
        h("div.chips", null, ...(["gold", "timber", "stone"] as const).filter((k) => b.cost[k] > 0).map((k) => h("span.chip." + (stock[k] >= b.cost[k] ? "have" : "need"), null, k, " ", h("span.n", null, b.cost[k])))),
        h("div.small", null, "Build time ", h("b", null, mins(b.secs))),
        h("button.btn.primary", { "data-f": true, disabled: can ? null : true, onclick: () => { say = data.order(b.id) || `${b.name} is ordered.`; render(); } }, can ? "Order the upgrade" : b.problem),
        say ? h("div.state", null, say) : null));
    };
    show(buildings.find((b) => b.id === sel) ?? buildings[0]);
    el.replaceChildren(res, head, h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
      h("div.grow", null, sec("Buildings"), h("div.tiles", { style: { gridTemplateColumns: "repeat(auto-fill,minmax(92px,1fr))" } }, ...buildings.map((b) =>
        h("button.tile" + (b.level ? ".r-rare" : ""), { "data-f": true, style: { color: "inherit" }, title: b.name, onfocus: () => show(b), onclick: () => show(b) }, icon(b.icon, "lg"), h("span.lvl", null, b.level ? "Lv " + b.level : "new"))))), detail));
  }
  render();
  return scr;
}
