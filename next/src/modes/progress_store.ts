// What the browser remembers of the tutorial and the Kingdom tour (the Godot game keeps both in user://tutorial.cfg): the lessons finished (their
// index in the course) and the tour stops visited. The quest tracker reads it through QuestBook's Context (goals "tutorial" and "tour").
import * as G from "../gd/runtime";
import { notifyWritten } from "../client/roster";
import { Context } from "../game/context";

const KEY = "kf.next.progress.v1";
interface Progress { lessons: number[]; tour: string[]; paid: string[] | null }
const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

export function readProgress(): Progress {
  try {
    // A stored value of another shape (an old or hand-edited save) counts as empty: `lessons` and `tour` are always arrays here.
    const d = JSON.parse(store()?.getItem(KEY) ?? "null");
    return { lessons: Array.isArray(d?.lessons) ? d.lessons.filter((n: unknown) => Number.isInteger(n)) : [], tour: Array.isArray(d?.tour) ? d.tour.map(String) : [], paid: Array.isArray(d?.paid) ? d.paid.map(String) : null };
  } catch { return { lessons: [], tour: [], paid: null }; }
}
function write(p: Progress, notify = true): void { try { store()?.setItem(KEY, JSON.stringify(p)); } catch { /* private mode */ } if (notify) notifyWritten(); }

export function markLesson(index: number): void { const p = readProgress(); if (!p.lessons.includes(index)) { p.lessons.push(index); write(p); } }
/** The Kingdom and Friends quests the family has been paid for (any character), or null in a save from before the list existed. */
export const paidQuests = (): string[] | null => readProgress().paid;
export function setPaidQuests(ids: string[]): void { const p = readProgress(); p.paid = [...new Set(ids)]; write(p); }
export function markTour(id: string): void { const p = readProgress(); if (!p.tour.includes(id)) { p.tour.push(id); write(p); } }

/** The courtyard's spot (or place) -> the tour stop it finishes. */
const STOP_OF: Record<string, string> = { gatekeeper: "dungeon", kingdom_bank: "bank", pit: "pen", marshal: "marshal" };
export const tourStopOf = (spot: string): string => STOP_OF[spot] ?? spot;

/** QuestBook's Context for this browser: the chest plus tutorial and tour progress. */
export function questContext(chest: any): any {
  const ctx = new Context();
  ctx.chest = chest;
  const p = readProgress(), course = G.res("res://data/tutorial/course.tres");
  for (let level = 0; level < 3; level++) {
    const idx: number[] = [...course.indices_of(level)];
    ctx.tutorial.set(level, new G.V2i(idx.filter((i) => p.lessons.includes(i)).length, idx.length));
  }
  const tour = G.res("res://data/tutorial/kingdom_tour.tres"), done = new G.GDDict();
  for (const id of p.tour) done.set(id, true);
  ctx.tour = tour.first_steps_progress(done);
  return ctx;
}

// ---- what the account keeps (scripts/game/progress_sync.gd): lessons by name (the file name without its number), tour stops, tips ----
export const TIPS_KEY = "kf.next.tips.v1";
const readTips = (): string[] => { try { const t = JSON.parse(store()?.getItem(TIPS_KEY) ?? "[]"); return Array.isArray(t) ? t.map(String) : []; } catch { return []; } };
const strip = (key: string): string => key.replace(/^\d+_/, "");
/** The names of the course's lessons in order ("move", "attacks"...). */
const lessonNames = (): string[] => [...G.res("res://data/tutorial/course.tres").lessons].map((l: any) => strip(String(l.resource_path).split("/").pop()!.replace(/\.tres$/, "")));

/** The progress as the vault carries it: {lessons, tour_done, tips}, only what is not empty. Needs the game data. */
export function exportProgress(): Record<string, string[]> {
  const p = readProgress(), names = lessonNames(), out: Record<string, string[]> = {};
  const lessons = p.lessons.map((i) => names[i]).filter((n): n is string => !!n);
  if (lessons.length) out.lessons = lessons;
  if (p.tour.length) out.tour_done = [...p.tour];
  const tips = readTips();
  if (tips.length) out.tips = tips;
  return out;
}
/** The account's progress joins this device's (lessons, tour stops and tips are only ever added). True when something was new. */
export function importProgress(d: any): boolean {
  if (!d || typeof d !== "object") return false;
  const p = readProgress(), names = lessonNames();
  let grew = false;
  for (const n of Array.isArray(d.lessons) ? d.lessons : []) { const i = names.indexOf(strip(String(n))); if (i >= 0 && !p.lessons.includes(i)) { p.lessons.push(i); grew = true; } }
  for (const t of Array.isArray(d.tour_done) ? d.tour_done : []) if (!p.tour.includes(String(t))) { p.tour.push(String(t)); grew = true; }
  const tips = readTips();
  for (const t of Array.isArray(d.tips) ? d.tips : []) if (!tips.includes(String(t))) { tips.push(String(t)); grew = true; if (store()) try { store()!.setItem(TIPS_KEY, JSON.stringify(tips)); } catch { /* private mode */ } }
  if (grew) write(p, false);
  return grew;
}
