// The quest log (scripts/game/quest_log.gd, simplified): tabs Active, Available, Done and All; a quest shows what to do, its progress and
// reward and a Track button; the Helper's side quests can be taken here. Opened from the pause menu.
import { QuestBook } from "../game/quest_book";
import { questContext } from "./progress_store";
import { h } from "../ui/dom";
import type { Screen } from "../ui/stack";

const TABS = ["Active", "Available", "Done", "All"];

export function questLogScreen(save: { sheet: any; chest: any }, onChange: () => void, startTab = 0): Screen {
  const sheet = save.sheet, ctx = () => questContext(save.chest);
  const root = h("div.col", { style: { gap: "10px", minWidth: "min(560px, 100%)" } });
  let tab = startTab, focus: any = null;

  const list = (): any[] => {
    const all = [...QuestBook.all()];
    if (tab === 0) return [...QuestBook.taken(sheet)];
    if (tab === 1) { const cur = QuestBook.current(sheet), out: any[] = [...QuestBook.offered(sheet)]; const chain: any[] = [...QuestBook.main_chain()]; const i = cur ? chain.indexOf(cur) : -1; return i >= 0 ? [...chain.slice(i + 1, i + 4), ...out] : out; }
    if (tab === 2) return all.filter((q) => QuestBook.is_done(sheet, q));
    return all;
  };
  const state = (q: any) => QuestBook.is_done(sheet, q) ? "Done" : QuestBook.is_accepted(sheet, q) ? (QuestBook.active(sheet) === q ? "Tracked" : "Taken") : "Not taken";

  const render = () => {
    const rows = list();
    if (!focus || !rows.includes(focus)) focus = rows[0] ?? null;
    const c = ctx();
    // The page is drawn again on every press: the control that was pressed keeps the focus (keys and pad would lose their place).
    const held = typeof document !== "undefined" ? (document.activeElement as HTMLElement | null)?.getAttribute?.("data-k") : null;
    root.replaceChildren(
      h("div.row", { style: { gap: "8px" } }, ...TABS.map((t, i) => h("button.btn", { "data-f": true, "data-k": `tab${i}`, style: i === tab ? { borderColor: "#e8b84a" } : {}, onclick: () => { tab = i; focus = null; render(); } }, t))),
      h("div.row", { style: { gap: "16px", alignItems: "flex-start" } },
        h("div.col", { style: { gap: "4px", width: "300px", maxHeight: "380px", overflowY: "auto" } }, ...(rows.length ? rows.map((q) => h("button.btn", { "data-f": true, "data-k": `q_${String(q.id)}`, style: { textAlign: "left", opacity: QuestBook.is_done(sheet, q) ? "0.6" : "1", borderColor: q === focus ? "#e8b84a" : "" }, onclick: () => { focus = q; render(); } }, `${q.side ? "Side: " : ""}${q.title}`)) : [h("div.muted", null, "Nothing here.")])),
        focus ? h("div.col", { style: { gap: "6px", flex: "1" } },
          h("b", { style: { fontSize: "18px" } }, String(focus.title)),
          h("div.muted", null, `${String(QuestBook.chapter_name(focus.chapter) ?? "")}  -  ${state(focus)}`),
          h("div", null, String(focus.text)),
          h("div", null, "To do: ", String(focus.hint)),
          h("div", null, QuestBook.progress_text(sheet, focus, c) || ""),
          h("div.muted", null, "Reward: ", String(focus.reward_text())),
          !QuestBook.is_done(sheet, focus) && (QuestBook.is_accepted(sheet, focus)
            ? QuestBook.active(sheet) === focus ? h("div.muted", null, "This is the quest on your tracker.") : h("button.btn", { "data-f": true, "data-k": "act", onclick: () => { QuestBook.track(sheet, focus); onChange(); render(); } }, "Track")
            : focus.side ? h("button.btn", { "data-f": true, "data-k": "act", onclick: () => { QuestBook.accept(sheet, focus); onChange(); tab = 0; focus = null; render(); } }, "Take this quest")
              : h("div.muted", null, "It comes after the quests before it. Finish those first."))) : null));
    if (held) (root.querySelector<HTMLElement>(`[data-k="${held}"]`) ?? root.querySelector<HTMLElement>(`[data-k="tab${tab}"]`))?.focus({ preventScroll: true });
  };
  render();
  return { title: "Quests", el: root, focus: `[data-k="tab${startTab}"]`, hints: [{ key: "LB", label: "Last tab" }, { key: "RB", label: "Next tab" }, { key: "A", label: "Choose" }, { key: "B", label: "Back" }],
    onTab: (d) => { tab = (tab + d + TABS.length) % TABS.length; focus = null; render(); root.querySelector<HTMLElement>(`[data-k="tab${tab}"]`)?.focus({ preventScroll: true }); } };
}
