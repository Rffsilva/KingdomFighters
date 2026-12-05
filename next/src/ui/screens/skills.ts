import { h, icon } from "../dom";
import { bar, compareCard, sec, statRow, tabs } from "../kit";
import type { MenuStack, Screen } from "../stack";
import { quests, Skill, skills } from "../mock";

/** Skill book stand: every Skill job on two tabs (Equipped, Quests) and a Tree button. */
export function skillBook(stack: MenuStack): Screen {
  let tab = 0;
  let sel = skills[0];
  const el = h("div");
  const scr: Screen = { title: "Skill book", el, wide: true, onTab: (d) => { tab = (tab + d + 2) % 2; render(); },
    hints: [{ key: "A", label: "Choose" }, { key: "LB", label: "Tab" }, { key: "B", label: "Back" }] };
  function render() {
    const head = tabs(["Equipped", "Quests"], tab, (i) => { tab = i; render(); });
    if (tab === 1) {
      el.replaceChildren(head, h("div.col", null, ...quests.map((q) => h("button.row.panel", { "data-f": true, style: { color: "inherit", textAlign: "left" } },
        icon(q.icon), h("div.grow", null, h("div", null, q.name), h("div.small.muted", null, q.text), bar(q.have / q.need)), h("span.gold", null, `${q.have}/${q.need}`)))));
      return;
    }
    const detail = h("div", { style: { width: "360px" } });
    const show = (s: Skill) => { sel = s; detail.replaceChildren(card(s)); };
    const card = (s: Skill) => h("div.card", null,
      h("div.head", null, icon(s.icon, "lg"), h("div", null, h("div.name", null, s.name), h("div.sub", null, `${s.slot} · ${s.purpose}`))),
      h("div.row", null, h("span.muted.small", null, "Level"), h("div.grow", null, bar(s.level / 20)), h("b", null, s.level + " / 20")),
      h("div", null, ...s.rows.map(([key, v]) => statRow({ key, old: v, now: v }))),
      h("div.chips", null, h("span.chip.have", null, s.mana ? `${s.mana} Mana` : "Super bars"), h("span.chip.have", null, "Cast " + s.cast)),
      s.tree.length ? h("button.btn.primary", { "data-f": true, onclick: () => stack.push(skillTree(s)) }, "Open the tree") : h("div.state", null, "No tree yet at this level"));
    show(sel);
    el.replaceChildren(head, h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
      h("div.col.grow", null, ...skills.map((s) => h("button.row.panel", { "data-f": true, style: { color: "inherit", textAlign: "left" }, onfocus: () => show(s), onclick: () => show(s) },
        icon(s.icon), h("div.grow", null, h("div.small.muted", null, s.slot), h("div", null, s.name)), h("span.small.muted", null, "Lv " + s.level)))), detail));
  }
  render();
  return scr;
}

/** A Skill's tree: 4 plain nodes along a path, then three capstones (pick one). */
export function skillTree(s: Skill): Screen {
  const spent = () => s.tree.filter((n) => n.taken).reduce((a, n) => a + n.cost, 0);
  const el = h("div");
  const info = h("div.card", { style: { minHeight: "88px" } }, h("div.muted", null, "Focus a node to read it."));
  function render() {
    const plain = s.tree.filter((n) => n.kind === "plain"), caps = s.tree.filter((n) => n.kind === "capstone");
    const show = (n: typeof s.tree[number]) => info.replaceChildren(h("div.head", null, icon(n.icon), h("div", null, h("div.name", null, n.name), h("div.sub", null, n.kind === "capstone" ? `Capstone · ${n.style}${n.default ? " · default" : ""}` : "Node"))), h("div", null, n.text), h("div.chips", null, h("span.chip." + (spent() + (n.taken ? 0 : n.cost) <= s.budget[1] ? "have" : "need"), null, `${n.cost} ${n.cost === 1 ? "point" : "points"}`)));
    const node = (n: typeof s.tree[number]) => h("button.tile" + (n.taken ? ".taken" : "") + (n.kind === "capstone" ? ".r-legendary" : ".r-rare"), { "data-f": true, style: { color: "inherit", width: "84px" }, title: n.name,
      onfocus: () => show(n), onclick: () => { if (n.kind === "capstone") caps.forEach((c) => (c.taken = c === n)); else n.taken = !n.taken; render(); },
    }, icon(n.icon), n.taken ? h("span.corner.up", null, "✓") : null);
    el.replaceChildren(
      h("div.row", null, icon(s.icon, "lg"), h("div.grow", null, h("div.name", { style: { font: "600 20px Cinzel" } }, s.name), h("div.small.muted", null, "One budget of points. Change it any time, free.")), h("div", { style: { width: "220px" } }, h("div.small.muted", null, `${spent()} / ${s.budget[1]} points`), bar(spent() / s.budget[1]))),
      sec("The path"), h("div.row", null, ...plain.flatMap((n, i) => [i ? h("span.muted", null, "—") : null, node(n)])),
      sec("Capstone, pick one"), h("div.row", null, ...caps.map((n) => h("div.col", { style: { alignItems: "center" } }, node(n), h("span.small.muted", null, n.style)))),
      h("div", { style: { marginTop: "14px" } }, info));
  }
  render();
  return { title: s.name, el, focus: ".tile", hints: [{ key: "A", label: "Take / drop" }, { key: "B", label: "Back" }] };
}
