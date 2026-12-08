import { h, icon } from "../dom";
import { starChart } from "../star_chart";
import { bar, sec, statRow, tabs, tapToPreview } from "../kit";
import type { MenuStack, Screen } from "../stack";
import type { SkillBookData, SkillNode, SkillView } from "../views/skills";

/** Skill book stand: every Skill job on three tabs (Equipped, Learned, Quests) and a Tree button. */
export function skillBook(stack: MenuStack, data: SkillBookData): Screen {
  let tab = 0;
  let selId = "";
  let say = "";
  const el = h("div");
  const scr: Screen = { title: "Skill book", el, wide: true, onTab: (d) => { tab = (tab + d + 3) % 3; say = ""; render(); el.querySelector<HTMLElement>(".tab.on")?.focus(); },
    // Back from a Skill's tree: the points and numbers there may have changed, and focus goes back to the tree button.
    onShow: () => { render(); scr.focus = tab < 2 ? ".btn.primary" : undefined; },
    hints: [{ key: "A", label: "Choose" }, { key: "LB", label: "Tab" }, { key: "B", label: "Back" }] };
  const TABS_ONLY: Screen["hints"] = [{ key: "LB", label: "Tab" }, { key: "B", label: "Back" }];
  const FULL = scr.hints;
  function render() {
    // The Quests tab's cards only show progress: no "A Choose" there.
    scr.hints = tab === 2 ? TABS_ONLY : FULL;
    scr.refreshHints?.();
    const head = tabs(["Equipped", "Learned", "Quests"], tab, (i) => { tab = i; say = ""; render(); });
    if (tab === 2) {
      const qs = data.quests();
      el.replaceChildren(head, h("div.col", null, ...(qs.length ? qs.map((q) => h("button.row.panel", { "data-f": true, style: { color: "inherit", textAlign: "left" } },
        icon(q.icon), h("div.grow", null, h("div", null, q.name), h("div.small.muted", null, q.text), bar(q.need ? q.have / q.need : 1)), h("span.gold", null, `${q.have}/${q.need}`))) : [h("div.muted", null, "Every Skill quest is done.")])));
      el.querySelector<HTMLElement>("[data-f]")?.focus();
      return;
    }
    const list = tab === 0 ? data.equipped() : data.learned();
    const detail = h("div", { style: { width: "380px" } });
    const show = (s: SkillView) => { selId = s.id; detail.replaceChildren(card(s)); };
    const card = (s: SkillView) => h("div.card", null,
      h("div.head", null, icon(s.icon, "lg"), h("div", null, h("div.name", null, s.name), h("div.sub", null, s.slot))),
      s.purpose ? h("div.purpose", { title: s.purposeText }, h("b", null, s.purpose), h("span.small.muted", null, s.purposeText)) : null,
      h("div.row", null, h("span.muted.small", null, "Level"), h("div.grow", null, bar(s.xp)), h("b", null, s.level + " / 20")),
      starChart(s.chart),
      h("div", null, ...s.rows.map(([key, v]) => statRow({ key, old: v, now: v }))),
      h("div.chips", null, h("span.chip.have", null, s.mana ? `${s.mana} Mana` : s.bars ? `${s.bars} Super bar${s.bars === 1 ? "" : "s"}` : "Super bars"), h("span.chip.have", null, "Cast " + s.cast)),
      s.tree.length ? h("button.btn.primary", { "data-f": true, onclick: () => stack.push(skillTree(s, data)) }, `Open the tree · ${s.points[1] - s.points[0]} point${s.points[1] - s.points[0] === 1 ? "" : "s"} free`) : h("div.state", null, "No tree for this Skill"),
      tab === 1 ? h("div.row", { style: { flexWrap: "wrap" } }, ...data.slotNames.map((n, i) => ({ n, i })).filter(({ i }) => (i === 2) === s.isSuper).map(({ n, i }) => h("button.btn", { "data-f": true, style: { padding: "4px 10px", fontSize: "12px" }, onclick: () => { say = data.equip(s, i) || `${s.name} is now ${n}.`; render(); } }, n))) : null,
      null);
    if (!list.length) { el.replaceChildren(head, ...(say ? [h("div.state", null, say)] : []), h("div.muted", null, "Nothing here yet.")); return; }
    const first = list.find((s) => s.id === selId) ?? list[0];
    show(first);
    // What an equip said stays above the lists: the Skill it was about has moved to the Equipped tab, so the card beside it is another Skill's.
    el.replaceChildren(head, ...(say ? [h("div.state", { style: { marginBottom: "10px" } }, say)] : []), h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
      h("div.col.grow", null, ...list.map((s) => h("button.row.panel", { "data-f": true, style: { color: "inherit", textAlign: "left" }, onfocus: () => show(s), onclick: () => show(s) },
        icon(s.icon), h("div.grow", null, h("div.small.muted", null, s.slot), h("div", null, s.name)), h("span.small.muted", null, "Lv " + s.level)))), detail));
  }
  render();
  return scr;
}

/** A Skill's tree: plain nodes with ranks (a node opens after the one it hangs from), then three capstones (pick one). */
export function skillTree(s: SkillView, data: SkillBookData): Screen {
  const el = h("div");
  const info = h("div.card", { style: { minHeight: "96px" } }, h("div.muted", null, "Focus a node to read it."));
  let say = "";
  let shownId = "";
  function render() {
    const cur = data.equipped().concat(data.learned()).find((x) => x.id === s.id) ?? s;
    s = cur;
    const plain = cur.tree.filter((n) => n.kind === "plain"), caps = cur.tree.filter((n) => n.kind === "capstone");
    const free = cur.points[1] - cur.points[0];
    const show = (n: SkillNode) => { shownId = n.id; info.replaceChildren(h("div.head", null, icon(n.icon), h("div", null, h("div.name", null, n.name), h("div.sub", null, n.kind === "capstone" ? `Capstone · ${n.style || "any style"}${n.default ? " · default" : ""}` : `Node · rank ${n.rank} / ${n.ranks}`))), h("div", null, n.text),
      h("div.chips", null, h("span.chip." + (n.locked ? "need" : "have"), null, n.locked ? "Take the node above first" : n.open ? "1 point" : n.rank >= n.ranks ? "Taken" : "Not open"))); };
    const node = (n: SkillNode) => { const tap = tapToPreview(() => shownId === n.id); return h("button.tile" + (n.rank > 0 ? ".taken" : "") + (n.kind === "capstone" ? ".r-legendary" : ".r-rare"), { "data-f": true, style: { color: "inherit", width: "84px", opacity: n.locked ? 0.45 : 1 }, title: n.name,
      onfocus: () => show(n), onpointerdown: tap.down, onclick: tap.act(() => { say = data.pick(cur, n.id); render(); el.querySelector<HTMLElement>(`[data-id="${n.id}"]`)?.focus(); }), "data-id": n.id,
    }, icon(n.icon), n.ranks > 1 ? h("span.lvl", null, `${n.rank}/${n.ranks}`) : null, n.rank > 0 && n.ranks === 1 ? h("span.corner.up", null, "✓") : null); };
    const wrap = h("div.tree-wrap", null,
      sec("Nodes"), h("div.row.tree-nodes", { style: { flexWrap: "wrap" } }, ...plain.map(node)),
      sec("Capstone, pick one"), h("div.row.tree-caps", null, ...caps.map((n) => h("div.col", { style: { alignItems: "center" } }, node(n), h("span.small.muted", null, n.style || "Any style", n.default ? " · default" : "")))));
    el.replaceChildren(
      h("div.row", null, icon(cur.icon, "lg"), h("div.grow", null, h("div.name", { style: { font: "600 20px Cinzel" } }, cur.name), h("div.small.muted", null, "Points come from using the Skill. Spent points can be taken back free.")), h("div", { style: { width: "220px" } }, h("div.small.muted", null, `${cur.points[0]} / ${cur.points[1]} points · Level ${cur.level}`), bar(cur.points[1] ? cur.points[0] / cur.points[1] : 0))),
      wrap, 
      h("div", { style: { marginTop: "14px" } }, info),
      h("div.row", null, h("button.btn", { "data-f": true, "data-reset": true, "aria-disabled": cur.points[0] ? null : "true", onclick: () => { if (!cur.points[0]) { say = "No points spent."; render(); } else { data.reset(cur); say = "Tree reset: every point is free again."; render(); } el.querySelector<HTMLElement>("[data-reset]")?.focus(); } }, "Reset the tree"), say ? h("span.small.muted", null, say) : null));
    requestAnimationFrame(() => drawLines(wrap, cur.tree));
  }
  render();
  return { title: s.name, el, focus: ".tile:not([style*='0.45'])", help: "skills", hints: [{ key: "A", label: "Take a point" }, { key: "B", label: "Back" }] };
}

/** Lines from each node to the one it hangs from (skill_tree_screen.gd `_draw_lines`): bright once the parent is taken. */
function drawLines(wrap: HTMLElement, tree: SkillNode[]) {
  wrap.querySelector("svg.tree-lines")?.remove();
  const box = wrap.getBoundingClientRect();
  if (!box.width) return;
  const NS = "http://www.w3.org/2000/svg", svg = document.createElementNS(NS, "svg");
  svg.setAttribute("class", "tree-lines"); svg.setAttribute("width", String(box.width)); svg.setAttribute("height", String(box.height));
  const at = (id: string) => { const e = wrap.querySelector<HTMLElement>(`[data-id="${id}"]`); if (!e) return null; const r = e.getBoundingClientRect(); return { x: r.left - box.left + r.width / 2, y: r.top - box.top + r.height / 2, r: r.width / 2 }; };
  for (const n of tree) {
    if (!n.parent) continue;
    const a = at(n.parent), b = at(n.id);
    if (!a || !b) continue;
    const taken = (tree.find((x) => x.id === n.parent)?.rank ?? 0) > 0;
    const line = document.createElementNS(NS, "line");
    for (const [k, v] of Object.entries({ x1: a.x, y1: a.y, x2: b.x, y2: b.y, stroke: taken ? "#e8b84a" : "#8c6a2c", "stroke-width": taken ? 3 : 2, "stroke-opacity": taken ? 0.9 : 0.55 })) line.setAttribute(k, String(v));
    svg.append(line);
  }
  wrap.prepend(svg);
}
