// The Duel Pit's rival page: who you face and at what level; and which preset you fight as. Applies with Restart.
import { h } from "../dom";
import { sec } from "../kit";
import type { Screen } from "../stack";
import type { DuelMode } from "../../modes/duel_pit";
import type { CharacterSource } from "./training";

export function duelOptions(duel: DuelMode, presets: { name: string; stats: any }[], characters: CharacterSource | null, onApply: () => void): Screen {
  const el = h("div.col");
  const render = () => {
    const names = duel.rivalNames;
    const cycle = (label: string, value: string, move: (d: number) => void) => h("button.setrow", { "data-f": true, onclick: () => { move(1); render(); },
      onkeydown: (e: KeyboardEvent) => { if (e.key === "ArrowLeft") { e.stopPropagation(); move(-1); render(); } else if (e.key === "ArrowRight") { e.stopPropagation(); move(1); render(); } } },
      h("span.k", null, label), h("span.v", { style: { color: "var(--grace-pale)" } }, "‹ " + value + " ›"));
    const max = duel.maxLevel();
    const saved = characters?.list() ?? [];
    el.replaceChildren(
      sec("Rival"),
      cycle("Rival", names[duel.rivalIndex], (d) => (duel.rivalIndex = (duel.rivalIndex + d + names.length) % names.length)),
      cycle("Level", String(duel.rivalLevel), (d) => (duel.rivalLevel = Math.max(1, Math.min(max, duel.rivalLevel + d)))),
      sec("You fight as"),
      ...saved.map((c) => h("button.setrow", { "data-f": true, onclick: () => { duel.playerStats = c.sheet.fighter_stats(presets[0].stats); onApply(); } }, h("span.k", null, c.name), h("span.v", null, "Level " + (c.sheet.level ?? "")))),
      ...presets.map((p) => h("button.setrow", { "data-f": true, onclick: () => { duel.playerStats = p.stats; onApply(); } }, h("span.k", null, p.name), h("span.v", null, `Lv ${p.stats.level}`))),
      h("p.pad-hint", { style: { opacity: "0.7" } }, "Choosing who you fight as starts a new duel. The rival changes with Restart."),
    );
    el.querySelector<HTMLElement>("[data-f]")?.focus();
  };
  render();
  return { title: "Duel Pit", el, wide: true, hints: [{ key: "A", label: "Change" }, { key: "B", label: "Back" }] };
}
