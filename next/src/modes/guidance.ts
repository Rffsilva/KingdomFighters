// Guidance in the courtyard (scripts/game/quest_guide.gd, tips.gd, docs/design/guidance.md): where the tracked quest wants the player to go
// (a guide arrow on the screen's edge toward that stop), and the one-line tips told once each, never with the Hints switch off.
import { QuestBook } from "../game/quest_book";
import { notifyWritten } from "../client/roster";
import { Y_SCALE } from "../client/style";

export const PEN = "pen";
const GOAL_SPOTS: Record<string, string> = {
  level: "gatekeeper", spent: "trainer", floors: "gatekeeper", tutorial: "helper", tour: "helper", skill_level: "book", armory: "gatekeeper", bank: "kingdom_bank",
  geared: "armory", gear_level: "blacksmith", worn_tier: "armory", worn_level: "blacksmith", worn_gems: "armory", worn_full: "armory", world_bosses: "open_world", world_gods: "open_world",
};
const FLAG_SPOTS: Record<string, string> = {
  met_helper: "helper", visit_armory: "armory", skill_tree_set: "book", visit_bank: "kingdom_bank", visit_blacksmith: "blacksmith", visit_pen: PEN, upgrade_failed: "blacksmith",
  upgrades_done: "blacksmith", survivors_best_seconds: "arena", world_outings: "open_world", world_chests: "open_world", world_camps_cleared: "open_world", world_bounties: "open_world",
};
const NAMES: Record<string, string> = {
  helper: "the Helper", weapon_master: "the Weapon Master", timeline: "the Timeline Manager", gambler: "the Gambler", open_world: "the Open World gate", armory: "the Armory",
  kingdom_bank: "the Kingdom Bank", blacksmith: "the Celestial Blacksmith", trainer: "the Trainer", gatekeeper: "the Gatekeeper", arena: "the Warden at the sally port",
  duel_pit: "the Pit Marshal at the tiltyard", online: "the Herald's tower", wardrobe: "the Wardrobe", book: "the Skill book", combat_master: "the Combat Master", pen: "the training pen",
};

/** The stop of one quest ("" when it has none). */
export function spotOf(quest: any): string {
  if (!quest) return "";
  return String(quest.goal) === "flag" ? FLAG_SPOTS[String(quest.key)] ?? "" : GOAL_SPOTS[String(quest.goal)] ?? "";
}
/** The stop to walk to now: the Skill book after a new Skill, else the tracked quest's stop. */
export function spotFor(sheet: any): string {
  if (!sheet) return "";
  if (Number(sheet.quest_flags?.get?.("book_new") ?? 0) > 0) return "book";
  try { return spotOf(QuestBook.active(sheet)); } catch { return ""; }
}
export const nextText = (spot: string): string => (spot ? `Next: ${NAMES[spot] ?? spot}` : "");

/** The arrow's angle (radians, 0 = right, screen axes: the ground's y is squashed by the camera) from `from` to `to`, both in px of the ground plane. */
export function arrowAngle(from: { x: number; y: number }, to: { x: number; y: number }): number {
  return Math.atan2((to.y - from.y) * Y_SCALE, to.x - from.x);
}

const TIPS: Record<string, string> = {
  tree_point: "A point waits for the Great Tree. Walk into the keep and press Interact at the tree.",
  level_waiting: "You have levels waiting. Walk to the Trainer to spend them.",
  better_piece: "The Armory may hold a better piece than one you wear. Open it and press Equip best.",
  first_feast: "A feast waits on the long table. Press Interact there to eat a serving: your next run pays a little more, once.",
  first_work: "A work yard. Press Interact to work: when the ring closes on the bright band, press again for a clean stroke. Walk away to stop.",
  throne_door: "The keep's great hall is open: the throne, the castle table, the roll and the Great Tree.",
  skill_book: "A Skill quest taught you a Skill. The Skill book (the lectern) shows every quest and what comes next.",
};
const KEY = "kf.next.tips.v1";
const store = (): Storage | null => { try { return localStorage; } catch { return null; } };
const shown = (): string[] => { try { const t = JSON.parse(store()?.getItem(KEY) ?? "[]"); return Array.isArray(t) ? t.map(String) : []; } catch { return []; } };
/** The line of tip `id` the first time it is asked for with Hints on, then "" (it is marked shown at once). */
export function takeTip(id: string, hintsOn: boolean): string {
  if (!hintsOn || !TIPS[id]) return "";
  const s = shown();
  if (s.includes(id)) return "";
  s.push(id);
  try { store()?.setItem(KEY, JSON.stringify(s)); } catch { /* private mode */ }
  notifyWritten();
  return TIPS[id];
}
/** Whether tip `id` was already told (marked shown). */
export const tipShown = (id: string): boolean => shown().includes(id);
/** The tip a courtyard moment calls for, in order of weight ("" for none). A tip already told is skipped, so a heavier one that is told once
 *  (levels waiting) does not hide the lighter ones for as long as it stays true. */
export function courtyardTip(c: { freeLevels: number; treePoints: number; spot: string }, told: (id: string) => boolean = tipShown): string {
  const want: string[] = [];
  if (c.freeLevels > 0) want.push("level_waiting");
  if (c.spot === "feast") want.push("first_feast");
  if (c.spot.startsWith("work_") || c.spot === "hearth") want.push("first_work");
  if (c.spot === "throne") want.push("throne_door");
  if (c.treePoints > 0) want.push("tree_point");
  return want.find((id) => !told(id)) ?? "";
}

/** The two DOM notes of the page: the guide arrow (top middle, under the quest note) and the tip (bottom middle). Nothing without a document. */
export class GuideOverlay {
  private arrow: HTMLElement | null = null;
  private tip: HTMLElement | null = null;
  private tipUntil = 0;
  private make(css: string): HTMLElement {
    const el = document.createElement("div");
    el.style.cssText = "position:fixed;pointer-events:none;z-index:5;display:none;" + css;
    document.body.appendChild(el);
    return el;
  }
  /** `angle` null hides the arrow (no stop to go to, or standing on it). */
  update(on: boolean, angle: number | null, text: string): void {
    if (typeof document === "undefined") return;
    this.arrow ??= this.make("left:50%;top:70px;transform:translateX(-50%);font:600 15px Cinzel,serif;color:#f6e3a8;text-shadow:0 1px 3px #000;display:none;align-items:center;gap:8px");
    const show = on && angle !== null && !!text;
    this.arrow.style.display = show ? "flex" : "none";
    if (show) this.arrow.replaceChildren(Object.assign(document.createElement("span"), { textContent: "➤", style: `display:inline-block;font-size:26px;transform:rotate(${angle}rad)` }), Object.assign(document.createElement("span"), { textContent: text }));
  }
  say(line: string, on: boolean): void {
    if (typeof document === "undefined") return;
    // On a phone the bottom belongs to the thumbs and the top middle to the guide arrow and the toasts: the tip goes under the quest note at the left.
    const coarse = typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches;
    this.tip ??= this.make((coarse ? "left:14px;top:92px;max-width:38vw;" : "left:50%;bottom:150px;max-width:70vw;transform:translateX(-50%);") + "padding:8px 16px;background:rgba(20,14,18,0.88);border:2px solid #8c6a2c;border-radius:6px;font:400 15px Inter,sans-serif;color:#ecdfc4");
    if (line && on) { this.tip.replaceChildren(Object.assign(document.createElement("b"), { textContent: "Tip  ", style: "color:#e8b84a" }), line); this.tip.style.display = "block"; this.tipUntil = performance.now() + 6000; }
    else if (!on || performance.now() > this.tipUntil) this.tip.style.display = "none";
  }
  hide(): void { if (this.arrow) this.arrow.style.display = "none"; if (this.tip) this.tip.style.display = "none"; }
}
