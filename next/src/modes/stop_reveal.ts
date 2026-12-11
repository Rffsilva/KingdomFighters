// Progressive reveal of the courtyard (scripts/game/stop_reveal.gd, docs/design/first-hour.md): a new character meets the Helper, the Armory,
// the Trainer, the Wardrobe, the pen, the Gatekeeper and the Survive door first; the other stops show a closed sign until the character has
// earned them. A stop opens when its quest is done or its level is reached, and every stop opens at OPEN_ALL_LEVEL, so an older save sees
// everything. Derived from the character, nothing is saved. The Marshal and the Pit Marshal are parked systems: no rule here.

/** From this level every stop is open. */
export const OPEN_ALL_LEVEL = 5;
interface Rule { quest: string; level: number; hint: string }
const RULES: Record<string, Rule> = {
  blacksmith: { quest: "s_crypt_boss", level: 4, hint: "Clear floor 3 of the Crypt, or reach level 4." },
  weapon_master: { quest: "s_crypt_1", level: 3, hint: "Clear the first floor of the Crypt, or reach level 3." },
  kingdom_bank: { quest: "", level: 3, hint: "Reach level 3." },
  open_world: { quest: "s_crypt_1", level: 3, hint: "Clear the first floor of the Crypt, or reach level 3." },
  timeline: { quest: "s_crypt_1", level: 3, hint: "Clear the first floor of the Crypt, or reach level 3." },
  gambler: { quest: "", level: OPEN_ALL_LEVEL, hint: "Reach level 5." },
  // The story sends a new fighter here right after the throne (quest 13), before level 5: finishing the throne quest opens it.
  online: { quest: "s_throne", level: OPEN_ALL_LEVEL, hint: "Visit the throne, or reach level 5." },
};

/** The slice of a character sheet the rules read. */
export interface RevealSheet { level: number; quests_done: Iterable<unknown> }

/** Whether the stop `id` (a spot id) is open to `sheet`. */
export function isOpen(id: string, sheet: RevealSheet | null | undefined): boolean {
  const rule = RULES[id];
  if (!rule || !sheet) return true;
  if (Number(sheet.level) >= OPEN_ALL_LEVEL) return true;
  if (Number(sheet.level) >= rule.level) return true;
  return rule.quest !== "" && [...sheet.quests_done].map(String).includes(rule.quest);
}
/** The closed sign's line for a stop that is not open, or "". */
export const revealHint = (id: string, sheet: RevealSheet | null | undefined): string => (isOpen(id, sheet) ? "" : RULES[id].hint);
/** "Closed for now. ..." (courtyard.gd `closed_reason`), or "" when the stop is open. */
export function closedReason(id: string, sheet: RevealSheet | null | undefined): string {
  const hint = revealHint(id, sheet);
  return hint ? `Closed for now. ${hint}` : "";
}
/** The ids of the stops closed to `sheet`. */
export const closedIds = (sheet: RevealSheet | null | undefined): string[] => Object.keys(RULES).filter((id) => !isOpen(id, sheet));
