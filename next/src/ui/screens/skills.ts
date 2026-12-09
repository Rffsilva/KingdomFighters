import { h, icon } from "../dom";
import { starChart } from "../star_chart";
import { bar, sec, statRow, tabs, tapToPreview } from "../kit";
import type { MenuStack, Screen } from "../stack";
import type { ChoiceView, SkillBookData, SkillNode, SkillView } from "../views/skills";
import { pageAudio } from "../../client/audio";
import { skillTile } from "../skill_pic";
import "../review_a.css";

/** A Skill's picture: recolored with its element and marked (skill_pic.ts), the flat glyph before the view data is there. */
const pic = (s: SkillView, big = false) => (s.pic ? skillTile(s.pic, big, s.name) : icon(s.icon, big ? "lg" : ""));

/** Skill book stand: every Skill job on three tabs (Equipped, Learned, Quests) and a Tree button. */
export function skillBook(stack: MenuStack, data: SkillBookData): Screen {
  let tab = 0;
  let selId = "";
  let say = "";
  /** The slot whose choices the Equipped tab shows (skill_stand.gd `picked`). */
  let pickSlot = 0;
  const el = h("div");
  const scr: Screen = { title: "Skill book", el, wide: true, onTab: (d) => { tab = (tab + d + 3) % 3; say = ""; render(); el.querySelector<HTMLElement>(".tab.on")?.focus(); },
    // Back from a Skill's tree: the points and numbers there may have changed, and focus goes back to the tree button.
    onShow: () => { render(); scr.focus = tab < 2 ? ".btn.primary" : undefined; },
    hints: [{ key: "A", label: "Choose" }, { key: "LB", label: "Tab" }, { key: "B", label: "Back" }] };
  const TABS_ONLY: Screen["hints"] = [{ key: "LB", label: "Tab" }, { key: "B", label: "Back" }];
  const FULL = scr.hints;
  const SCHOOLS = ["Neutral", "Melee", "Magic", "Holy", "Ranged"];
  /** The Skill card: icon, purpose, level, star chart, numbers, Mana and cast, and the tree button (or the slot buttons on the Learned tab). */
  function skillCard(s: SkillView) {
    return h("div.card", null,
      h("div.head", null, pic(s, true), h("div", null, h("div.name", null, s.name), h("div.sub", null, `${s.slot} · ${s.school}`))),
      s.text ? h("div.skill-text", null, s.text) : null,
      s.purpose ? h("div.purpose", { title: s.purposeText }, h("b", null, s.purpose), h("span.small.muted", null, s.purposeText)) : null,
      h("div.row", null, h("span.muted.small", null, "Level"), h("div.grow", null, bar(s.xp)), h("b", null, s.level + " / 20")),
      starChart(s.chart),
      h("div", null, ...s.rows.map(([key, v]) => statRow({ key, old: v, now: v }))),
      h("div.chips", null, h("span.chip.have", null, s.mana ? `${s.mana} Mana` : s.bars ? `${s.bars} Super bar${s.bars === 1 ? "" : "s"}` : "Super bars"), h("span.chip.have", null, "Cast " + s.cast)),
      h("div.card-foot", null,
        s.tree.length ? h("button.btn.primary", { "data-f": true, onclick: () => stack.push(skillTree(s, data)) }, `Open the tree · ${s.points[1] - s.points[0]} point${s.points[1] - s.points[0] === 1 ? "" : "s"} free`) : h("div.state", null, "No tree for this Skill"),
  tab === 1 ? h("div.row", { style: { flexWrap: "wrap" } }, ...data.slotNames.map((n, i) => ({ n, i })).filter(({ i }) => (i === 2) === s.isSuper).map(({ n, i }) => h("button.btn", { "data-f": true, style: { padding: "4px 10px", fontSize: "13px" }, onclick: () => { say = data.equip(s, i) || `${s.name} is now ${n}.`; render(); } }, n))) : null));
  }
  /** The Equipped tab (skill_stand.gd): the four slots as tiles, the picked slot's learned Skills below as a grid (locked ones dimmed, "Empty" clears the slot), the card of what has focus beside them. */
  function equippedTab(head: HTMLElement) {
    const slots = data.slots(), cur = slots.find((x) => x.slot === pickSlot) ?? slots[0];
    const detail = h("div", { style: { width: "380px" } });
    const choices = data.choices(cur.slot);
    const showCard = (sk: SkillView | null, line = "") => detail.replaceChildren(sk ? skillCard(sk) : h("div.card", null, h("div.name", null, "Empty"), h("div.muted", null, line || "Nothing is worn here.")));
    const slotTile = (x: (typeof slots)[number]) => h("div.col", { style: { alignItems: "center", gap: "2px" } },
      h("button.tile" + (x.slot === pickSlot ? ".worn" : ""), { "data-f": true, "data-s": "slot" + x.slot, "data-slot": x.slot, title: `${x.name}: ${x.skill?.name ?? "Empty"}`, style: { width: "72px", color: "inherit", borderColor: x.slot === pickSlot ? "var(--grace)" : undefined },
        onfocus: () => showCard(x.skill), onclick: () => { pickSlot = x.slot; say = ""; render(); el.querySelector<HTMLElement>(`[data-s="slot${x.slot}"]`)?.focus(); } }, x.skill ? pic(x.skill) : h("span.muted.small", null, "Empty")),
      h("span.small.muted", { style: { textAlign: "center" } }, x.name));
    const put = (sk: SkillView | null) => () => {
      say = data.put(cur.slot, sk);
      if (say) pageAudio().play("ui_error"); else say = sk ? `${sk.name} is in ${cur.name}.` : `${cur.name} is empty.`;
      render();
      el.querySelector<HTMLElement>(`[data-s="slot${cur.slot}"]`)?.focus();
    };
    const tile = (c: ChoiceView | null) => {
      const tap = tapToPreview(() => false);
      return h("button.tile" + (c?.worn ? ".worn" : ""), { "data-f": true, "data-c": c ? c.skill.id : "none", title: c ? `${c.skill.name}${c.why ? " (" + c.why + ")" : ""}` : "Empty", style: { color: "inherit", opacity: c?.why ? 0.5 : 1 },
        onfocus: () => showCard(c ? c.skill : null, "Pressing this empties the slot."), onpointerdown: tap.down, onclick: tap.act(put(c ? c.skill : null)) },
        c ? pic(c.skill) : h("span.muted.small", null, "Empty"), c && c.why ? h("span.corner", null, "🔒") : null, c?.elsewhere ? h("span.lvl", { title: `Worn in ${c.elsewhere}` }, "↔") : null);
    };
    const focusLine = (c: ChoiceView | undefined) => c ? (c.why || (c.elsewhere ? `Worn in ${c.elsewhere}: A swaps it here.` : "")) : "";
    showCard(cur.skill);
    el.replaceChildren(head, ...(say ? [h("div.state", { style: { marginBottom: "10px" } }, say)] : []),
      h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
        h("div.col.grow", null,
          h("div.row.slots", { style: { gap: "8px", flexWrap: "wrap" } }, ...slots.map(slotTile)),
          sec(`${cur.name}: your ${cur.isSuper ? "Supers" : "Specials"}`),
          choices.length ? null : h("div.muted", null, `No ${cur.isSuper ? "Super" : "Special"} learned yet: see the Quests tab.`),
          h("div.tiles", null, tile(null), ...choices.map(tile)),
          h("div.small.muted.focusline", { style: { minHeight: "18px", marginTop: "6px" } }, focusLine(choices.find((c) => c.worn)))),
        detail));
    // The line under the grid follows the tile in focus.
    el.querySelectorAll<HTMLElement>(".tiles .tile").forEach((t, i) => t.addEventListener("focus", () => { const fl = el.querySelector(".focusline"); if (fl) fl.textContent = focusLine(i === 0 ? undefined : choices[i - 1]); }));
    el.querySelector<HTMLElement>(`[data-s="slot${cur.slot}"]`)?.focus();
  }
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
    if (tab === 0) { equippedTab(head); return; }
    const list = data.learned();
    const detail = h("div", { style: { width: "380px" } });
    const show = (s: SkillView) => { selId = s.id; detail.replaceChildren(card(s)); };
    const card = skillCard;
    if (!list.length) { el.replaceChildren(head, ...(say ? [h("div.state", null, say)] : []), h("div.muted", null, "Nothing here yet.")); return; }
    const first = list.find((s) => s.id === selId) ?? list[0];
    show(first);
    // What an equip said stays above the lists: the Skill it was about has moved to the Equipped tab, so the card beside it is another Skill's.
    el.replaceChildren(head, ...(say ? [h("div.state", { style: { marginBottom: "10px" } }, say)] : []), h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
      h("div.col.grow.learned", null, ...SCHOOLS.flatMap((school) => {
        const mine = list.filter((s) => s.school === school);
        if (!mine.length) return [];
        return [h("h3.school-head", { "data-school": school }, `${school} (${mine.length})`), ...mine.map((s) => h("button.row.panel", { "data-f": true, "data-skill": s.id, style: { color: "inherit", textAlign: "left" }, onfocus: () => show(s), onclick: () => show(s) },
          pic(s), h("div.grow", null, h("div.small.muted", null, s.slot), h("div", null, s.name)), h("span.small.muted", null, "Lv " + s.level)))];
      })), detail));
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
      h("div.row", null, pic(cur, true), h("div.grow", null, h("div.name", { style: { font: "600 20px Cinzel" } }, cur.name), h("div.small.muted", null, "Points come from using the Skill. Spent points can be taken back free.")), h("div", { style: { width: "220px" } }, h("div.small.muted", null, `${cur.points[0]} / ${cur.points[1]} points · Level ${cur.level}`), bar(cur.points[1] ? cur.points[0] / cur.points[1] : 0))),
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
