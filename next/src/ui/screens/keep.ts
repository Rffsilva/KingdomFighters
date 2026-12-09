// The keep's pages as tabs of the castle screen: Throne, Estate, Great Tree, Roll. Pictures first, few words, every control data-f.
import { passiveSeal } from "../seal";
import { h, icon } from "../dom";
import { bar, gold, sec } from "../kit";
import type { EstateView, RollView, ThroneView, TreeView } from "../views/keep";

/** A build time or time left as words. Whole minutes are rounded first, so 7190 s is "2 h", never "1 h 60 min". */
export function mins(s: number): string {
  if (!(s > 0)) return "at once";
  if (s < 60) return `${Math.floor(s)} s`;
  const m = Math.round(s / 60);
  return m < 60 ? `${m} min` : m % 60 ? `${Math.floor(m / 60)} h ${m % 60} min` : `${m / 60} h`;
}
const num = (v: number): string => Number(v).toLocaleString("en-US");

const BRANCH_COLORS: Record<string, string> = { mana: "#6ab0ff", stamina: "#7ed07a", timing: "#f2d060", health: "#e08a7a", grace: "#e8b84a" };

export function throneTab(d: ThroneView, say: (s: string) => void, again: () => void): HTMLElement {
  const r = d.reward;
  return h("div.col", null,
    h("div.row", null, h("div.big", { style: { fontSize: "26px" } }, d.name), h("span.grow"), h("span.chip.have", null, `Kingdom level ${d.level}`)),
    bar(d.need > 0 ? d.progress / d.need : 1),
    h("div.muted.small", null, d.need > 0 ? `Renown ${num(d.progress)} of ${num(d.need)} to level ${d.level + 1}` : "The Kingdom stands at its highest level."),
    h("div.row", null, h("span", null, icon("castle/food"), num(d.goods.food)), h("span", null, icon("castle/timber"), num(d.goods.timber)), h("span", null, icon("castle/stone"), num(d.goods.stone)), h("span.grow"), h("span", null, "Treasury "), gold(d.treasury)),
    r.level ? h("div.card", null, h("div.name", null, `Kingdom level ${r.level}: a jewel waits for you`), h("div.row", null, ...r.kinds.map((k) => h("button.btn", { "data-f": true, onclick: () => { say(d.claim(k.kind) || `A ${k.name} for level ${r.level}.`); again(); } }, k.name)))) : null,
    h("div.row", null, h("span.muted.small", null, "You carry "), gold(d.purse), h("span.grow"), ...d.gifts.map((n) => h("button.btn", { "data-f": true, disabled: d.purse >= n ? null : true, onclick: () => { say(d.give(n) || `${n.toLocaleString("en-US")} gold went to the treasury.`); again(); } }, `Give ${n.toLocaleString("en-US")}`))),
    d.gifts.length && d.purse < Math.min(...d.gifts) ? h("div.muted.small", null, `You need ${Math.min(...d.gifts).toLocaleString("en-US")} gold to give. Dungeons and chests pay it.`) : "",
    sec("The ledger"),
    h("div.row.filters", { style: { gap: "6px", flexWrap: "wrap" } }, ...FILTERS.map(([k, name]) => h("button.btn" + (ledgerFilter === k ? ".on" : ""), { "data-f": true, "data-filter": k, style: { padding: "3px 12px", fontSize: "13px" }, onclick: () => { ledgerFilter = k; again(); } }, name))),
    h("div.col", { style: { maxHeight: "170px", overflowY: "auto", gap: "2px" } }, ...(() => { const shown = d.ledger.filter((_, i) => ledgerFilter === "all" || d.ledgerKinds[i] === ledgerFilter); return shown.length ? shown.map((l) => h("div.small", null, l)) : [h("div.muted.small", null, d.ledger.length ? "Nothing of this kind." : "The ledger is empty.")]; })()));
}

/** The ledger's filter (kept while the page redraws). */
let ledgerFilter = "all";
const FILTERS: [string, string][] = [["all", "All"], ["gift", "Gifts"], ["spend", "Spent"], ["order", "Orders"], ["income", "Income"]];

export function treeTab(d: TreeView, say: (s: string) => void, again: () => void): HTMLElement {
  const info = h("div.small.muted", null, `Every Kingdom level earns ${d.perLevel} points. A passive opens when the one above has ${d.gate} ranks. Nothing here makes you stronger.`);
  // Each branch is a chain: seals joined by a line in the branch's color, the next opens when the one before has its ranks.
  const rows = d.branches.map((b) => h("div.tree-branch", null,
    h("b.tree-name", { style: { color: BRANCH_COLORS[b.color] ?? "#e8b84a" }, title: b.mode }, b.name),
    h("div.tree-chain", { style: `--c:${BRANCH_COLORS[b.color] ?? "#e8b84a"}` }, ...b.passives.map((p, i) => h("button.tree-node" + (p.status === "locked" ? ".locked" : ""), { "data-f": true, "data-p": p.id, "aria-disabled": p.status === "max" ? "true" : null, title: `${p.name}: ${p.text}, ${p.per} a rank. ${p.need}`,
      onfocus: () => { info.textContent = `${p.name}: ${p.text.toLowerCase()}, ${p.per} a rank. Rank ${p.rank} of ${p.max}. ${p.need}`; },
      onclick: () => { say(d.buy(p.id)); again(); } },
      i > 0 ? h("i.tree-link" + (b.passives[i - 1].rank >= d.gate ? ".open" : "")) : null,
      passiveSeal({ id: p.id, color: BRANCH_COLORS[b.color] ?? "#e8b84a", rank: p.rank, max: p.max, value: p.value ?? "", locked: p.status === "locked", canBuy: p.status === "" }),
      h("span.small.tree-label", null, p.name))))));
  return h("div.col", null,
    h("div.row", null, h("div.big", null, `🍃 ${Math.max(0, d.points)} waiting`), h("span.muted.small", null, `${d.total} earned, ${d.spent} spent`), h("span.grow"),
      h("button.btn", { "data-f": true, disabled: d.points > 0 ? null : true, onclick: () => { say(d.recommend()); again(); } }, "Recommended"),
      h("button.btn", { "data-f": true, disabled: d.spent > 0 ? null : true, onclick: () => { say(d.refund()); again(); } }, "Refund all")),
    ...rows, info);
}

export function estateTab(d: EstateView, st: { plot: number; pick: string }, say: (s: string) => void, again: () => void): HTMLElement {
  // The building picked for an empty plot is one that is still free (the first pick, the Mill, may already stand on another plot).
  if (d.outbuildings.find((o) => o.id === st.pick)?.taken) st.pick = d.outbuildings.find((o) => !o.taken)?.id ?? st.pick;
  const plots = d.plots, det = d.detail(st.plot, st.pick), here = plots[st.plot];
  const cost = det.cost;
  return h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
    h("div.grow", null, sec(`Estate (Keep ${d.keep})`),
      h("div.tiles", { style: { gridTemplateColumns: "repeat(3,minmax(92px,1fr))" } }, ...plots.map((p) => h("button.tile" + (p.id ? ".r-rare" : ""), { "data-f": true, "data-plot": p.index, title: `Plot ${p.index + 1}`, style: { color: "inherit", opacity: p.opensAt ? "0.5" : "1" },
        onclick: () => { st.plot = p.index; again(); }, onfocus: () => { if (st.plot !== p.index) { st.plot = p.index; again(); } } },
        p.id ? icon(p.icon, "lg") : h("span.big", null, p.opensAt ? "🔒" : "+"), h("span.lvl", null, p.opensAt ? `Keep ${p.opensAt}` : p.id ? `Lv ${p.level}${p.building ? " …" : ""}` : "empty")))),
      !here.id && !here.opensAt ? h("div.tiles", { style: { gridTemplateColumns: "repeat(4,minmax(70px,1fr))", marginTop: "10px" } }, ...d.outbuildings.map((o) => h("button.tile" + (o.id === st.pick ? ".worn" : ""), { "data-f": true, disabled: o.taken ? true : null, title: `${o.name}: ${o.effect}`, style: { color: "inherit" }, onclick: () => { st.pick = o.id; again(); } }, icon(o.icon, "lg")))) : null),
    h("div", { style: { width: "310px" } }, h("div.card", null, h("div.name", null, det.title),
      det.now ? h("div.small", null, "Now: ", det.now) : null, det.next ? h("div.small", null, "Next: ", det.next) : null,
      cost ? h("div.chips", null, ...(["gold", "timber", "stone"] as const).filter((k) => cost[k] > 0).map((k) => h("span.chip", null, k, " ", h("span.n", null, num(cost[k]))))) : null,
      cost ? h("div.small", null, "Build time ", h("b", null, mins(det.secs))) : null,
      det.problem ? h("div.state.bad", null, det.problem) : null,
      det.action ? h("button.btn.primary", { "data-f": true, disabled: det.problem ? true : null, onclick: () => { say(d.build(st.plot, here.id || st.pick) || "Ordered."); again(); } }, det.action) : null,
      det.canClear ? h("button.btn", { "data-f": true, onclick: () => { say(d.clear(st.plot) || "The plot is cleared."); again(); } }, "Clear") : null)));
}

export function rollTab(d: RollView, say: (s: string) => void, again: () => void): HTMLElement {
  return h("div.col", null, h("div.muted.small", null, `Sworn in: ${d.count} of ${d.limit}. Level ${d.minLevel} or more. They lead the side lanes in a siege.`),
    h("div.row", { style: { flexWrap: "wrap" } }, ...(d.rows.length ? d.rows.map((r) => h("button.panel.col" + (r.sworn ? ".sel" : ""), { "data-f": true, "data-name": r.name, title: r.line, style: { color: "inherit", width: "170px", alignItems: "center", borderColor: r.sworn ? "var(--grace)" : "", opacity: r.canSwear ? "1" : "0.55" }, onclick: () => { say(d.toggle(r.name)); again(); } },
      icon(`archetypes/${r.archetype}`, "lg"), h("b", null, r.name, r.sworn ? " ⚔" : ""), h("span.small.muted", null, `Level ${r.level}`), h("span.small", null, r.line))) : [h("div.muted", null, "No fighters yet.")])));
}
