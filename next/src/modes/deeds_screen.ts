// The deeds board's page (docs/design/shared-castle.md): what the Kingdom's members did lately, newest first, and this week's
// contributions by member. Read only; opened at the board on the square.
import { h } from "../ui/dom";
import type { Screen } from "../ui/stack";
import { ago, type CastleSigns } from "./castle_signs";

const COLS: [keyof CastleSigns["week"][number], string][] = [["renown", "Renown"], ["goods", "Goods"], ["built", "Built (s)"], ["feasts", "Feasts"], ["gold", "Gold"], ["kits", "Kits"], ["steel", "Steel"]];

export function deedsScreen(cs: CastleSigns, now: number, kingdom = ""): Screen {
  const lines = cs.board.slice(0, 14).map((l) => h("div.row", { style: { gap: "12px", justifyContent: "space-between" } }, h("span", null, l.text), h("span.muted", { style: { whiteSpace: "nowrap" } }, ago(now - l.at))));
  const cols = COLS.filter(([k]) => cs.week.some((r) => Number(r[k]) > 0));
  const cell = { padding: "2px 10px", textAlign: "right" } as const;
  const week = cs.week.length && cols.length
    ? h("table", { style: { borderCollapse: "collapse" } },
        h("tr", null, h("th", { style: { textAlign: "left", padding: "2px 10px 2px 0" } }, "This week"), ...cols.map(([, t]) => h("th.muted", { style: cell }, t))),
        ...cs.week.map((r) => h("tr", null, h("td", { style: { padding: "2px 10px 2px 0" } }, r.name || "A friend"), ...cols.map(([k]) => h("td", { style: cell }, Number(r[k] ?? 0).toLocaleString("en-US"))))))
    : h("div.muted", null, "Nobody has added to the Kingdom this week yet.");
  return {
    title: kingdom ? `Deeds of ${kingdom}` : "Deeds of the Kingdom",
    el: h("div.col", { style: { gap: "14px", minWidth: "min(520px, 100%)", maxWidth: "680px" } },
      h("div.col", { style: { gap: "5px", maxHeight: "320px", overflowY: "auto" } }, ...(lines.length ? lines : [h("div.muted", null, "Nothing yet. Work a yard, beat a boss, win a siege: it is written here for everyone.")])),
      week,
      h("div.muted", null, kingdom ? "Everyone in the Kingdom sees this castle." : "Sign in at the Herald to share this castle with friends.")),
    hints: [{ key: "B", label: "Back" }],
  };
}
