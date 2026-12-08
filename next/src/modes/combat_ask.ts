// The Combat options, asked once (scripts/game/combat_ask_card.gd, auto_settings.gd `asked`): after the first run a card offers the three presets
// with a line each, and says the Trainer or Settings change it any time. A pick sets the setting and marks the card as asked; closing it keeps
// Manual and also marks it, so it never comes back. Browser automation (Hal, tests) is not asked unless the address says `ask=1`.
import { h, icon } from "../ui/dom";
import type { Screen } from "../ui/stack";
import { AUTO_PRESETS, type SettingsStore } from "../ui/views/settings";

const KEY = "kf.next.combat_asked.v1";
const store = (): Storage | null => { try { return localStorage; } catch { return null; } };
export const combatAsked = (): boolean => store()?.getItem(KEY) === "1";
export const markCombatAsked = (): void => { try { store()?.setItem(KEY, "1"); } catch { /* private mode */ } };

const EMBLEMS: Record<string, string> = { Manual: "menu/auto_manual", Survivor: "menu/auto_survivor", Fully: "menu/auto_fully" };
const LINES: Record<string, string> = {
  Manual: "You press every attack yourself.",
  Survivor: "The game swings Combo, Unique and Specials. The Super stays yours.",
  Fully: "The game fires every attack; you move, defend and dash.",
};

/** Whether the card is due after a run: once per account, and not for a browser that is driven by a script (unless `ask=1`). */
export function combatAskDue(afterRun: boolean, level: number, quests: Iterable<unknown>): boolean {
  if (combatAsked()) return false;
  try { if (navigator.webdriver && !new URLSearchParams(location.search).has("ask")) return false; } catch { /* no navigator */ }
  return afterRun || [...quests].map(String).includes("s_crypt_1") || level >= 2;
}

export function askCombatCard(settings: SettingsStore, done: () => void): Screen {
  const pick = (mask: number) => { if (mask >= 0) settings.setMask(mask); markCombatAsked(); done(); };
  const el = h("div.col", { "data-combat-ask": true },
    ...AUTO_PRESETS.map((p) => h("button.btn", { "data-f": true, "data-preset": p.name, style: { display: "flex", alignItems: "center", gap: "12px", textAlign: "left", minHeight: "52px" }, onclick: () => pick(p.mask) },
      icon(EMBLEMS[p.name], "lg"), h("span", null, h("b", null, p.name + ":  "), LINES[p.name]))),
    h("div.muted", null, "Change it any time at the Trainer or in Settings."));
  // Back, Start or the backdrop close the card keeping Manual, and mark it asked.
  return { title: "How do you want to fight?", el, hints: [{ key: "A", label: "Pick" }, { key: "B", label: "Keep Manual" }], onBack: () => { markCombatAsked(); done(); } };
}
