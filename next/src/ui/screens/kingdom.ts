import { h, icon } from "../dom";
import { bar, gold, sec, tabs } from "../kit";
import type { Screen } from "../stack";
import type { BuildingView, CastleData } from "../views/castle";
import type { EstateView, RollView, ThroneView, TreeView } from "../views/keep";
import { estateTab, mins, rollTab, throneTab, treeTab } from "./keep";

/** The keep's pages (views/keep.ts); a station of the great hall opens the castle screen at its own tab. */
export interface KeepData { throne: ThroneView; tree: TreeView; estate: EstateView; roll: RollView }
export const CASTLE_TABS = ["Throne", "Buildings", "Queue", "Estate", "Tree", "Roll"] as const;
export type CastleTab = (typeof CASTLE_TABS)[number];

const num = (v: number): string => Number(v).toLocaleString("en-US");

/** The castle: stock on top, buildings as tiles (picture first), the order card, the build queue. Every member builds. */
export function castle(data: CastleData, keep?: KeepData, start: CastleTab = "Buildings"): Screen {
  const names = keep ? CASTLE_TABS.filter((t) => t !== "Tree" || keep.tree.open) : (["Buildings", "Queue"] as CastleTab[]);
  let tab = Math.max(0, names.indexOf(start)), sel = "farm", say = "";
  const estate = { plot: 0, pick: "mill" };
  const el = h("div");
  const scr: Screen = { title: "Castle", el, wide: true, focus: ".tabs ~ * [data-f]", onTab: (d) => { tab = (tab + d + names.length) % names.length; say = ""; render(true); }, hints: [{ key: "A", label: "Order" }, { key: "LB", label: "Last tab" }, { key: "RB", label: "Next tab" }, { key: "B", label: "Back" }] };
  /** Draws the page again and puts the focus back on the control that had it (a key or pad press must not throw the player to the first one). */
  function render(fresh = false) {
    const a = document.activeElement as HTMLElement | null;
    const idx = !fresh && a && el.contains(a) && !a.closest(".tabs") ? Array.from(el.querySelectorAll<HTMLElement>("[data-f]")).indexOf(a) : -1;
    const wasMain = !!a?.classList?.contains("primary");
    draw();
    if (idx < 0) {
      // A page picked from the tabs hands the focus to its own first control (the estate's current plot).
      const own = names[tab] === "Estate" ? el.querySelector<HTMLElement>(`[data-plot="${estate.plot}"]`) : null;
      if (["Throne", "Estate", "Tree", "Roll", "Queue"].includes(names[tab])) (own ?? el.querySelector<HTMLElement>(".tabs ~ * [data-f]"))?.focus({ preventScroll: true });
      return;
    }
    // The order button stays the one under the finger (the Estate's list of outbuildings goes away after a build, which shifts the others).
    const main = wasMain ? el.querySelector<HTMLElement>(".btn.primary:not([disabled])") : null;
    if (main) { main.focus({ preventScroll: true }); return; }
    // The order button went dead (the last level this Kingdom level allows): the focus goes to the building's own tile, not to the last one in the walk.
    const own = names[tab] === "Buildings" ? el.querySelector<HTMLElement>(`[data-building="${sel}"]`) : names[tab] === "Estate" ? el.querySelector<HTMLElement>(`[data-plot="${estate.plot}"]`) : null;
    if (own && wasMain) { own.focus({ preventScroll: true }); return; }
    const all = Array.from(el.querySelectorAll<HTMLElement>("[data-f]"));
    const live = all.filter((b) => !b.hasAttribute("disabled"));
    const same = all[idx];
    (same && !same.hasAttribute("disabled") ? same : live[Math.min(idx, live.length - 1)])?.focus({ preventScroll: true });
  }
  /** What A does on the page shown (the footer follows the page). */
  const A_LABEL: Record<string, string> = { Throne: "Give", Buildings: "Order", Queue: "Cancel", Estate: "Build", Tree: "Take a point", Roll: "Swear" };
  function draw() {
    // An empty queue has nothing to cancel: on that page A is the Steward's Order.
    const aLabel = names[tab] === "Queue" && !data.queue().length ? "Order" : A_LABEL[names[tab]] ?? "Choose";
    scr.hints = [{ key: "A", label: aLabel }, { key: "LB", label: "Last tab" }, { key: "RB", label: "Next tab" }, { key: "B", label: "Back" }];
    scr.refreshHints?.();
    const stock = data.stock();
    const res = h("div.res.panel", null, gold(stock.gold), h("span", null, icon("castle/food"), num(stock.food)), h("span", null, icon("castle/timber"), num(stock.timber)), h("span", null, icon("castle/stone"), num(stock.stone)), h("span.small.muted", null, `Kingdom level ${data.level()}`));
    const head = tabs([...names], tab, (i) => { tab = i; say = ""; render(true); });
    const name = names[tab];
    // The Steward's one line and button on the pages that order (Buildings, Queue).
    const st = ["Buildings", "Queue"].includes(name) ? data.steward() : null;
    const steward = st ? h("div.row.steward", null, icon("castle/keep", "sm"), h("span.grow", null, h("b", null, "Steward: "), st.line), st.button ? h("button.btn", { "data-f": true, "data-steward": true, onclick: () => { say = data.order(st.id) || "Ordered."; render(); } }, st.button) : null) : "";
    if (keep && ["Throne", "Estate", "Tree", "Roll"].includes(name)) {
      const set = (t: string) => { say = t; }, body = name === "Throne" ? throneTab(keep.throne, set, render) : name === "Estate" ? estateTab(keep.estate, estate, set, render) : name === "Tree" ? treeTab(keep.tree, set, render) : rollTab(keep.roll, set, render);
      el.replaceChildren(res, head, body, say ? h("div.state", null, say) : "");
      return;
    }
    if (name === "Queue") {
      const q = data.queue();
      el.replaceChildren(res, head, steward, h("div.col", null, ...(q.length ? q.map((o) => h("div.panel.col", null, h("div.row", null, h("b.grow", null, o.name), o.who ? h("span.small.muted", null, "ordered by " + o.who) : null, h("span", null, o.left > 0 ? mins(o.left) + " left" : "done"), h("button.btn", { "data-f": true, style: { padding: "2px 10px" }, onclick: () => { say = data.cancel(o.index) || "Order called off."; render(); } }, "Cancel")), bar(Math.min(1, Math.max(0, 1 - o.left / o.total))))) : [h("div.muted", null, "Nothing is being built.")]),
        h("div.muted.small", null, "Anyone can add an order. Admins can cancel and refund."), say ? h("div.state", null, say) : null));
      return;
    }
    const detail = h("div", { style: { width: "330px" } });
    const buildings = data.buildings();
    const show = (b: BuildingView) => {
      sel = b.id;
      const can = b.problem === "";
      detail.replaceChildren(h("div.card", null,
        h("div.head", null, icon(b.icon, "lg"), h("div", null, h("div.name", null, b.name), h("div.sub", null, `Level ${b.level}${b.target - 1 > b.level ? ` (ordered to ${b.target - 1})` : ""} → ${b.target} of ${b.max}`))),
        h("div.small.muted", null, b.note),
        h("div.chips", null, ...(["gold", "timber", "stone"] as const).filter((k) => b.cost[k] > 0).map((k) => h("span.chip." + (stock[k] >= b.cost[k] ? "have" : "need"), null, k, " ", h("span.n", null, num(b.cost[k]))))),
        h("div.small", null, "Build time ", h("b", null, mins(b.secs))),
        h("button.btn.primary", { "data-f": true, disabled: can ? null : true, onclick: () => { say = data.order(b.id) || `${b.name} is ordered.`; render(); } }, can ? "Order the upgrade" : b.problem),
        say ? h("div.state", null, say) : null));
    };
    show(buildings.find((b) => b.id === sel) ?? buildings[0]);
    el.replaceChildren(res, head, steward, h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
      h("div.grow", null, sec("Buildings"), h("div.tiles", { style: { gridTemplateColumns: "repeat(auto-fill,minmax(92px,1fr))" } }, ...buildings.map((b) =>
        h("button.tile" + (b.level ? ".r-rare" : ""), { "data-f": true, "data-building": b.id, style: { color: "inherit" }, title: b.name, onfocus: () => show(b), onclick: () => show(b) }, icon(b.icon, "lg"), h("span.lvl", null, b.level ? "Lv " + b.level : "new"))))), detail));
  }
  render();
  return scr;
}
