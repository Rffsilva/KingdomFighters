// The Kingdom tour's real world: its data (data/tutorial/kingdom_tour.tres), the stops this browser finished (progress_store.ts, the same
// ones the quest "Walk the Kingdom" counts) and the first-run offer (made once per device).
import * as G from "../gd/runtime";
import { notifyWritten } from "../client/roster";
import { isSpotParked } from "./parked";
import { markTour, readProgress } from "./progress_store";
import type { Stop, TourEnv } from "./tour_flow";

const OFFERED = "kf.next.tour.offered.v1", WELCOMED = "kf.next.tour.welcomed.v1";
const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

export function tourEnv(sheet: () => any): TourEnv {
  const tour = G.res("res://data/tutorial/kingdom_tour.tres");
  const stops: Stop[] = [...tour.stops].map((s: any) => ({ id: String(s.id), spot: String(s.spot), title: String(s.title), intro: String(s.intro), instruction: String(s.instruction), hint: String(s.hint), first_step: Number(s.first_step) }));
  const T = tour.constructor as any;
  const text = Object.fromEntries(["WELCOME_TITLE", "WELCOME", "WELCOME_GO", "WELCOME_SKIP", "FINISH_TITLE", "FINISH", "FINISH_GO", "FIRST_STEPS", "FIRST_STEPS_LAST", "SKIPPED"].map((k) => [k, String(T[k])])) as any;
  return {
    stops, text,
    done: () => new Set(readProgress().tour),
    markDone: (id) => markTour(id),
    sheet,
    parked: (spot) => isSpotParked(spot) || (spot === "marshal"),
    offered: () => store()?.getItem(OFFERED) === "1",
    welcomed: () => store()?.getItem(WELCOMED) === "1",
    markWelcomed: () => { try { store()?.setItem(WELCOMED, "1"); } catch { /* private mode */ } },
    markOffered: () => { try { store()?.setItem(OFFERED, "1"); } catch { /* private mode */ } notifyWritten(); },
  };
}
