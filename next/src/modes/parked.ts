// Parked systems (core loop review, 2026-12-07; docs/design/core-loop.md): a parked system is hidden, never deleted. Its door leaves the
// title screen, its stops leave the courtyard (or show a closed sign), its classes leave the creator; code, data and saves stay.
// PARKED is the one list: add a system's id to park it, take it off to bring it back. Only Ricardo decides what goes on it.
// Light on purpose (the title screen imports it): no sim, no data.

export interface ParkedSystem {
  title: string;
  /** Mode ids of registry.ts whose doors close. */
  modes?: string[];
  /** Courtyard spot ids that stop working; their NPC and name plate leave the yard. */
  spots?: string[];
  /** One spot that stays as a closed sign (the hint under the feet), so a wall-sized place is not a silent dead end. */
  sign?: { spot: string; text: string };
  /** Class ids the creator no longer offers (a saved fighter of that class keeps playing). */
  classes?: string[];
}

/** Everything that can be parked, by system id. */
export const SYSTEMS: Record<string, ParkedSystem> = {
  open_world: { title: "Open World", modes: ["world"], spots: ["open_world", "timeline"], sign: { spot: "open_world", text: "The road is closed" } },
  battles: { title: "Battles and the realm map", modes: ["battles"], spots: ["marshal", "map"] },
  duel_pit: { title: "Duel Pit", modes: ["duel"], spots: ["duel_pit", "stands"] },
  hybrid_classes: { title: "The six hybrid classes", classes: ["gladiator", "crusader", "druid", "assassin", "scholar", "monk"] },
  extra_trades: { title: "Angler, Merchant, Armourer, Smith", spots: ["work_pond", "work_stall", "work_bench", "work_forge"] },
};

/** The systems parked today (2026-12-08, Ricardo: "complete those", on the review's recommendations; the Open World stays open, his pick
 * of 2026-12-07). Take an id off this list to bring its system back. */
export const PARKED: string[] = ["battles", "duel_pit", "extra_trades"]; // hybrid_classes taken off 2026-12-08 (Ricardo: "I can only choose 4 classes to start now")

const KEY = "kf.parked";
/** The list in force: PARKED, unless this browser previews another one (`?parked=open_world,battles`, `?parked=none`, `?parked=default`). */
export function parkedNow(): string[] {
  try {
    const q = new URLSearchParams(globalThis.location?.search ?? "").get("parked");
    if (q === "default") globalThis.localStorage?.removeItem(KEY);
    else if (q !== null) globalThis.localStorage?.setItem(KEY, q);
    const stored = globalThis.localStorage?.getItem(KEY);
    if (stored != null) return stored === "none" ? [] : stored.split(",").filter((id) => id in SYSTEMS);
  } catch { /* no storage: the list as written */ }
  return PARKED;
}

const all = (pick: (s: ParkedSystem) => string[] | undefined, list = parkedNow()): Set<string> => new Set(list.flatMap((id) => pick(SYSTEMS[id]) ?? []));
export const isModeParked = (id: string, list?: string[]): boolean => all((s) => s.modes, list).has(id);
export const isClassParked = (id: string, list?: string[]): boolean => all((s) => s.classes, list).has(id);
/** A parked courtyard spot (duel marks go with the Duel Pit). */
export const isSpotParked = (id: string, list?: string[]): boolean => all((s) => s.spots, list).has(/^duel\d/.test(id) ? "duel_pit" : id);
/** The closed sign a parked spot shows under the feet, or "" (the spot is simply not there). */
export function parkedSign(id: string, list = parkedNow()): string {
  for (const sys of list) { const s = SYSTEMS[sys]?.sign; if (s?.spot === id) return s.text; }
  return "";
}
