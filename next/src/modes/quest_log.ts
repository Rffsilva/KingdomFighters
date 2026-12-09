// The quest log (docs/design/quests.md, redone 2026-12-08): one tab for the story and one per list, each with its count; a quest shows what
// to do, where, its progress and reward, and a Track button. Nothing is taken: every list quest counts from the start. Opened from the pause
// menu and from the Helper.
import * as Q from "./quests";
import { h, icon } from "../ui/dom";
import "../ui/review_b.css";
import type { Screen } from "../ui/stack";

export function questLogScreen(save: { sheet: any; chest: any }, onChange: () => void, startTab = 0, env: () => Q.QuestEnv = () => ({ sheet: save.sheet, chest: save.chest, kingdom: save.chest.realm })): Screen {
  const sheet = save.sheet, tabs = Q.allLists();
  const root = h("div.col", { style: { gap: "10px", minWidth: "min(620px, 100%)" } });
  let tab = Math.min(Math.max(startTab, 0), tabs.length - 1), focus: Q.QuestDef | null = null;

  // Pictures over text: the quest's stop emblem (old quest_icons.gd: floors show the dungeon's emblem), reward chips with coin / Renown / jewel, a thin bar.
  const SPOT_EMBLEM: Record<string, string> = { helper: "tutorial", pen: "training", online: "online", duel_pit: "versus", book: "info", armory: "stop_armory", kingdom_bank: "stop_kingdom_bank", blacksmith: "stop_blacksmith", trainer: "stop_trainer", gatekeeper: "stop_gatekeeper", arena: "stop_arena", open_world: "stop_open_world", throne: "kingdom", table: "kingdom", feast: "kingdom", tree: "kingdom", work_farm: "kingdom", timeline: "great_clock", map: "kingdom" };
  const DUNGEONS = ["crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost"];
  const emblem = (q: Q.QuestDef) => icon("menu/" + (q.goal === "floors" && DUNGEONS.includes(q.key ?? "") ? `dungeon_${q.key}` : SPOT_EMBLEM[q.spot] ?? "kingdom"));
  const rewards = (q: Q.QuestDef) => {
    const chip = (ic: string, n: string, title: string) => h("span.rc", { title }, icon(ic), n);
    const out: HTMLElement[] = [];
    if (q.gold > 0) out.push(chip("loot/gold_coin", String(q.gold), `${q.gold} gold`));
    (q.jewels ?? []).forEach((n, i) => { const k = ["power", "chance", "chaos"][i]; if (n > 0) out.push(chip(`loot/jewel_${k}`, `x${n}`, `${n} Jewel${n > 1 ? "s" : ""} of ${k[0].toUpperCase()}${k.slice(1)}`)); });
    if (q.renown) out.push(chip("menu/kingdom", String(q.renown), `${q.renown} Renown for the Kingdom`));
    return h("div.qrew", null, ...out);
  };
  const bar = (q: Q.QuestDef, e: Q.QuestEnv) => { const t = Q.progressText(q, e); if (!t) return null; const v = Math.min(Q.value(q, e), q.target); return h("div", { style: { display: "flex", flexDirection: "column", gap: "2px" } }, h("span.qprog", null, t), h("div.qbar", null, h("i", { style: { width: `${Math.round(100 * v / q.target)}%` } }))); };
  const state = (q: Q.QuestDef): string => Q.isDone(sheet, q) ? "Done" : Q.active(sheet) === q ? "On your tracker" : Q.isOpen(sheet, q) ? "Open" : "Later in the story";

  const render = () => {
    const list = tabs[tab], rows = list.quests, e = env();
    // A list opens on its first quest still to do.
    if (!focus || !rows.includes(focus)) focus = rows.find((q) => !Q.isDone(sheet, q)) ?? rows[0] ?? null;
    // The page is drawn again on every press: the control that was pressed keeps the focus (keys and pad would lose their place).
    const held = typeof document !== "undefined" ? (document.activeElement as HTMLElement | null)?.getAttribute?.("data-k") : null;
    const f = focus;
    root.replaceChildren(
      h("div.row.tabrow", { style: { gap: "6px", flexWrap: "wrap" } }, ...tabs.map((t, i) => { const [d, n] = Q.listProgress(sheet, t); return h("button.btn", { "data-f": true, "data-k": `tab${i}`, style: { ...(i === tab ? { borderColor: "#e8b84a" } : {}), opacity: d >= n ? "0.6" : "1" }, onclick: () => { tab = i; focus = null; render(); } }, `${t.name} ${d}/${n}`); })),
      h("div.muted.small", null, list.blurb),
      h("div.row.panes", { style: { gap: "16px", alignItems: "flex-start", flexWrap: "wrap" } },
        h("div.col", { style: { gap: "4px", width: "300px", maxHeight: "360px", overflowY: "auto" } }, ...rows.map((q) => { const done = Q.isDone(sheet, q); return h("button.btn.qrow" + (done ? ".done" : "") + (q === f ? ".sel" : ""), { "data-f": true, "data-k": `q_${q.id}`, title: q.title, onclick: () => { focus = q; render(); } }, done ? h("span.tick", null, "✓") : null, emblem(q), h("span.qt", null, h("span.qn", null, q.title), done ? null : bar(q, e))); })),
        f ? h("div.col", { style: { gap: "6px", flex: "1", minWidth: "220px" } },
          h("div.qcard-head", null, emblem(f), h("b", { style: { fontSize: "18px" } }, f.title)),
          h("div.muted", null, state(f)),
          // The button sits under the title: on a phone held sideways the lower part of the page is below the fold.
          Q.isOpen(sheet, f) ? (Q.active(sheet) === f
            ? h("button.btn", { "data-f": true, "data-k": "act", onclick: () => { Q.untrack(sheet); onChange(); render(); } }, "Stop tracking")
            : h("button.btn", { "data-f": true, "data-k": "act", onclick: () => { Q.track(sheet, f); onChange(); render(); } }, "Track")) : null,
          h("div", null, f.text),
          h("div", null, "Where: ", f.hint),
          Q.isDone(sheet, f) ? null : bar(f, e),
          rewards(f)) : null));
    if (held) (root.querySelector<HTMLElement>(`[data-k="${held}"]`) ?? root.querySelector<HTMLElement>(`[data-k="tab${tab}"]`))?.focus({ preventScroll: true });
  };
  render();
  return { title: "Quests", el: root, hints: [{ key: "LB", label: "Last list" }, { key: "RB", label: "Next list" }, { key: "A", label: "Choose" }, { key: "B", label: "Back" }],
    onTab: (d) => { tab = (tab + d + tabs.length) % tabs.length; focus = null; render(); root.querySelector<HTMLElement>(`[data-k="tab${tab}"]`)?.focus({ preventScroll: true }); } };
}
