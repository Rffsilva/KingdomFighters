// The quest log (docs/design/quests.md, redone 2026-12-08): one tab for the story and one per list, each with its count; a quest shows what
// to do, where, its progress and reward, and a Track button. Nothing is taken: every list quest counts from the start. Opened from the pause
// menu and from the Helper.
import * as Q from "./quests";
import { h } from "../ui/dom";
import type { Screen } from "../ui/stack";

export function questLogScreen(save: { sheet: any; chest: any }, onChange: () => void, startTab = 0, env: () => Q.QuestEnv = () => ({ sheet: save.sheet, chest: save.chest, kingdom: save.chest.realm })): Screen {
  const sheet = save.sheet, tabs = Q.allLists();
  const root = h("div.col", { style: { gap: "10px", minWidth: "min(620px, 100%)" } });
  let tab = Math.min(Math.max(startTab, 0), tabs.length - 1), focus: Q.QuestDef | null = null;

  const mark = (q: Q.QuestDef): string => Q.isDone(sheet, q) ? "✓ " : Q.active(sheet) === q ? "► " : Q.isOpen(sheet, q) ? "" : "… ";
  const state = (q: Q.QuestDef): string => Q.isDone(sheet, q) ? "Done" : Q.active(sheet) === q ? "On your tracker" : Q.isOpen(sheet, q) ? "Open" : "Later in the story";

  const render = () => {
    const list = tabs[tab], rows = list.quests, e = env();
    // A list opens on its first quest still to do.
    if (!focus || !rows.includes(focus)) focus = rows.find((q) => !Q.isDone(sheet, q)) ?? rows[0] ?? null;
    // The page is drawn again on every press: the control that was pressed keeps the focus (keys and pad would lose their place).
    const held = typeof document !== "undefined" ? (document.activeElement as HTMLElement | null)?.getAttribute?.("data-k") : null;
    const f = focus;
    root.replaceChildren(
      h("div.row", { style: { gap: "6px", flexWrap: "wrap" } }, ...tabs.map((t, i) => { const [d, n] = Q.listProgress(sheet, t); return h("button.btn", { "data-f": true, "data-k": `tab${i}`, style: { ...(i === tab ? { borderColor: "#e8b84a" } : {}), opacity: d >= n ? "0.6" : "1" }, onclick: () => { tab = i; focus = null; render(); } }, `${t.name} ${d}/${n}`); })),
      h("div.muted.small", null, list.blurb),
      h("div.row", { style: { gap: "16px", alignItems: "flex-start", flexWrap: "wrap" } },
        h("div.col", { style: { gap: "4px", width: "280px", maxHeight: "360px", overflowY: "auto" } }, ...rows.map((q) => h("button.btn", { "data-f": true, "data-k": `q_${q.id}`, style: { textAlign: "left", opacity: Q.isDone(sheet, q) ? "0.6" : "1", borderColor: q === f ? "#e8b84a" : "" }, onclick: () => { focus = q; render(); } }, `${mark(q)}${q.title}`))),
        f ? h("div.col", { style: { gap: "6px", flex: "1", minWidth: "220px" } },
          h("b", { style: { fontSize: "18px" } }, f.title),
          h("div.muted", null, state(f)),
          // The button sits under the title: on a phone held sideways the lower part of the page is below the fold.
          Q.isOpen(sheet, f) ? (Q.active(sheet) === f
            ? h("button.btn", { "data-f": true, "data-k": "act", onclick: () => { Q.untrack(sheet); onChange(); render(); } }, "Stop tracking")
            : h("button.btn", { "data-f": true, "data-k": "act", onclick: () => { Q.track(sheet, f); onChange(); render(); } }, "Track")) : null,
          h("div", null, f.text),
          h("div", null, "Where: ", f.hint),
          h("div", null, Q.isDone(sheet, f) ? "" : Q.progressText(f, e)),
          h("div.muted", null, "Reward: ", Q.rewardText(f))) : null));
    if (held) (root.querySelector<HTMLElement>(`[data-k="${held}"]`) ?? root.querySelector<HTMLElement>(`[data-k="tab${tab}"]`))?.focus({ preventScroll: true });
  };
  render();
  return { title: "Quests", el: root, hints: [{ key: "LB", label: "Last list" }, { key: "RB", label: "Next list" }, { key: "A", label: "Choose" }, { key: "B", label: "Back" }],
    onTab: (d) => { tab = (tab + d + tabs.length) % tabs.length; focus = null; render(); root.querySelector<HTMLElement>(`[data-k="tab${tab}"]`)?.focus({ preventScroll: true }); } };
}
