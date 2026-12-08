// The quest log's rules in the new client (docs/design/quests.md, redone 2026-12-08): a short story in order, then optional lists that are
// all open at once (no taking). Progress is read from the character, the chest and the Kingdom; what has no state to read is a counter on
// the sheet (`note_quest`, `bump_quest`). Done quests are ids in `sheet.quests_done`, the tracked one is `sheet.quest_active`.
// The Godot game keeps its own chain (data/quests.json, QuestBook); this file replaces it here.
import * as G from "../gd/runtime";
import { QuestBook } from "../game/quest_book";
import { paidQuests, setPaidQuests } from "./progress_store";
import { readRoster } from "../client/roster";
import { LISTS, STORY, type QuestDef, type QuestList } from "./quest_data";

export type { QuestDef, QuestList };
export interface QuestEnv {
  sheet: any;
  chest: any;
  /** The Kingdom the castle shows (the Online one, else the device's). */
  kingdom?: any;
  /** QuestBook's Context (tutorial progress); built by progress_store.questContext. */
  ctx?: any;
}

const JEWELS = ["Power", "Chance", "Chaos"];
const NO_TRACK = "none";
const ALL: QuestDef[] = [...STORY.quests, ...LISTS.flatMap((l) => l.quests)];
const BY_ID = new Map(ALL.map((x) => [x.id, x]));
const kingdomCfg = () => G.res("res://data/kingdom/kingdom_config.tres");

export const story = (): QuestDef[] => STORY.quests;
export const lists = (): QuestList[] => LISTS;
export const allLists = (): QuestList[] => [STORY, ...LISTS];
export const find = (id: string): QuestDef | null => BY_ID.get(id) ?? null;
export const listOf = (quest: QuestDef): QuestList => allLists().find((l) => l.quests.includes(quest)) ?? STORY;
export const isStory = (quest: QuestDef): boolean => STORY.quests.includes(quest);

/** The quests of these lists pay once per family (the chest is the family's), whichever character finishes them first. */
const FAMILY_LISTS = new Set(["kingdom", "friends"]);
const isFamilyQuest = (quest: QuestDef): boolean => LISTS.some((l) => FAMILY_LISTS.has(l.id) && l.quests.includes(quest));
const familyIds = (): string[] => { const out: string[] = []; for (const l of LISTS) if (FAMILY_LISTS.has(l.id)) for (const x of l.quests) out.push(x.id); return out; };
/** A save from before the paid list: what any character of the family has done was paid at the time. */
function settlePaid(sheet: any): string[] {
  const have = paidQuests();
  if (have) return have;
  const fam = new Set(familyIds()), ids = new Set<string>([...(sheet.quests_done ?? [])].map(String));
  for (const s of readRoster()?.slots ?? []) for (const id of Array.isArray(s?.quests_done) ? s.quests_done : []) ids.add(String(id));
  const paid = [...ids].filter((id) => fam.has(id));
  setPaidQuests(paid);
  return paid;
}
const doneIds = (sheet: any): string[] => { const own = [...(sheet.quests_done ?? [])].map(String); const paid = paidQuests(); return paid ? own.concat(paid) : own; };
export const isDone = (sheet: any, quest: QuestDef): boolean => doneIds(sheet).includes(quest.id);
/** The story's quest in hand, or null when the story is finished. */
export const current = (sheet: any): QuestDef | null => { const d = doneIds(sheet); return STORY.quests.find((x) => !d.includes(x.id)) ?? null; };
/** A quest that counts now: every list quest, and the story's current one. */
export const isOpen = (sheet: any, quest: QuestDef): boolean => !isDone(sheet, quest) && (!isStory(quest) || current(sheet) === quest);
export function listProgress(sheet: any, list: QuestList): [number, number] { const d = doneIds(sheet); return [list.quests.filter((x) => d.includes(x.id)).length, list.quests.length]; }

/** How far a quest's goal is. */
export function value(quest: QuestDef, env: QuestEnv): number {
  const { sheet, kingdom: k } = env;
  switch (quest.goal) {
    case "deep": return Number(sheet.deep_best ?? 0);
    case "kingdom_level": return k ? Number(k.level(kingdomCfg())) : 1;
    case "building": return k ? Number(k.building_level(quest.key ?? "")) : 0;
    case "tree_spent": return k ? Number(k.tree_spent()) : 0;
    case "estate": return k ? [...(k.estate ?? [])].filter((p: any) => p && typeof p.$get === "function" && String(p.$get("id", "")) !== "" && Number(p.$get("level", 0)) > 0).length : 0;
    default: // the kinds the Godot quest book already measures: level, spent, floors, flag, tutorial, skill_level, gear_level, worn_tier, worn_level, world_bosses, world_gods
      return Number(QuestBook.value(sheet, { goal: quest.goal, key: quest.key ?? "", target: quest.target }, env.ctx ?? { chest: env.chest, tutorial: new G.GDDict(), tour: new G.V2i(0, 0) }));
  }
}
export const met = (quest: QuestDef, env: QuestEnv): boolean => value(quest, env) >= quest.target;
/** "2 / 5", or "" for a yes or no quest. */
export function progressText(quest: QuestDef, env: QuestEnv): string {
  if (quest.target <= 1 && !["level", "floors", "spent"].includes(quest.goal)) return "";
  if (quest.key === "survivors_best_seconds") { const m = (s: number) => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`; return `${m(Math.min(value(quest, env), quest.target))} / ${m(quest.target)}`; }
  return `${Math.min(value(quest, env), quest.target)} / ${quest.target}`;
}
export function rewardText(quest: QuestDef): string {
  const bits = [`${quest.gold} gold`];
  (quest.jewels ?? []).forEach((n, i) => { if (n > 0) bits.push(`${n} Jewel${n > 1 ? "s" : ""} of ${JEWELS[i]}`); });
  if (quest.renown) bits.push(`${quest.renown} Renown for the Kingdom`);
  return bits.join(", ");
}

/** Pays a finished quest: gold and jewels into the chest, Renown onto what the character owes its Kingdom (paid on arrival, see payDues). */
function pay(quest: QuestDef, env: QuestEnv): void {
  env.chest.gold = Number(env.chest.gold ?? 0) + quest.gold;
  (quest.jewels ?? []).forEach((n, i) => { env.chest.jewels[i] = Number(env.chest.jewels[i] ?? 0) + n; });
  if (quest.renown) env.sheet.earn_renown(quest.renown);
}

/** Finishes and pays every quest whose goal is met: the story in order (one may finish the next), then the lists. Returns what finished. */
export function refresh(env: QuestEnv): QuestDef[] {
  const out: QuestDef[] = [], sheet = env.sheet;
  const paid = new Set(settlePaid(sheet));
  const finish = (x: QuestDef) => {
    if (!sheet.quests_done.includes(x.id)) sheet.quests_done.push(x.id);
    if (String(sheet.quest_active) === x.id) sheet.quest_active = "";
    if (isFamilyQuest(x)) { if (paid.has(x.id)) return; paid.add(x.id); setPaidQuests([...paid]); }
    pay(x, env); out.push(x);
  };
  for (let cur = current(sheet); cur && met(cur, env); cur = current(sheet)) finish(cur);
  for (const l of LISTS) for (const x of l.quests) if (![...(sheet.quests_done ?? [])].map(String).includes(x.id) && (met(x, env) || (isFamilyQuest(x) && paid.has(x.id)))) finish(x);
  return out;
}

/** The quest on the tracker: the one picked (while it is open), else the story's, else the first open list quest. Null when tracking is off or all is done. */
export function active(sheet: any): QuestDef | null {
  const picked = String(sheet.quest_active ?? "");
  if (picked === NO_TRACK) return null;
  const x = picked ? find(picked) : null;
  if (x && isOpen(sheet, x)) return x;
  return current(sheet) ?? LISTS.flatMap((l) => l.quests).find((y) => !isDone(sheet, y)) ?? null;
}
export function track(sheet: any, quest: QuestDef): boolean { if (!isOpen(sheet, quest)) return false; sheet.quest_active = quest.id; return true; }
export function untrack(sheet: any): void { sheet.quest_active = NO_TRACK; }

/** The tracker's two lines: the title with its place ("Story 3 / 21: Level 2") and the progress with where to go. */
export function trackerLines(env: QuestEnv): [string, string] {
  const sheet = env.sheet, x = active(sheet);
  if (!x) return String(sheet.quest_active ?? "") === NO_TRACK ? ["No quest tracked", ""] : ["Every quest is done", ""];
  const l = listOf(x), [done, total] = listProgress(sheet, l);
  const head = isStory(x) ? `Story ${done + 1} / ${total}: ${x.title}` : `${l.name} (${done} / ${total}): ${x.title}`;
  const p = progressText(x, env);
  return [head, p ? `${p}  -  ${x.hint}` : x.hint];
}

/** The Renown the character earned (fights, quests) goes to its Kingdom: the device's always (local first), and the amount is handed back so the
 * caller can tell the Online Kingdom too. Returns {renown, levels}. Mirrors scripts/game/kingdom_dues.gd pay_local. */
export function payDues(sheet: any, chest: any, at = Math.floor(Date.now() / 1000)): { renown: number; levels: number } {
  const owed = Math.trunc(Number(sheet.renown_owed ?? 0));
  if (owed <= 0) return { renown: 0, levels: 0 };
  const cfg = kingdomCfg();
  const levels = Number(chest.realm.add_renown(owed, cfg) ?? 0);
  try { chest.realm.tally_renown("me", "You", Math.min(owed, Number(cfg.report_cap)), at); } catch { /* the week's table is a nicety */ }
  sheet.renown_owed = 0;
  return { renown: owed, levels };
}
