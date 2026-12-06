// What the browser remembers of the tutorial and the Kingdom tour (the Godot game keeps both in user://tutorial.cfg): the lessons finished (their
// index in the course) and the tour stops visited. The quest tracker reads it through QuestBook's Context (goals "tutorial" and "tour").
import * as G from "../gd/runtime";
import { Context } from "../game/context";

const KEY = "kf.next.progress.v1";
interface Progress { lessons: number[]; tour: string[] }
const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

export function readProgress(): Progress {
  try { const d = JSON.parse(store()?.getItem(KEY) ?? "null"); return { lessons: d?.lessons ?? [], tour: d?.tour ?? [] }; } catch { return { lessons: [], tour: [] }; }
}
function write(p: Progress): void { try { store()?.setItem(KEY, JSON.stringify(p)); } catch { /* private mode */ } }

export function markLesson(index: number): void { const p = readProgress(); if (!p.lessons.includes(index)) { p.lessons.push(index); write(p); } }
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
