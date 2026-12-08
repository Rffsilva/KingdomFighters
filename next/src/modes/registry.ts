import { isClassParked, isModeParked } from "./parked";
import { readRoster } from "../client/roster";
import * as G from "../gd/runtime";

// The list of modes the launcher shows. A mode thread adds ONE entry here when its entry page exists; `ready: false` shows the tile greyed
// out ("Soon") so the whole game is visible from the start. `href` is relative to the site root (the page the mode starts from).
export interface ModeEntry {
  id: string;
  title: string;
  /** One line under the title. */
  blurb: string;
  href: string;
  ready: boolean;
  /** Where it sits in the grid (lower first). */
  order: number;
  /** A developer's page: listed only with `?dev=1`. */
  dev?: boolean;
}

export const MODES: ModeEntry[] = [
  { id: "tutorial", title: "Tutorial", blurb: "Move, fight, dodge, cast and block: short lessons for a first fight.", href: "tutorial.html", ready: true, order: 5 },
  { id: "courtyard", title: "Kingdom", blurb: "The castle courtyard: quests, shops, the keep.", href: "kingdom.html", ready: true, order: 10 },
  { id: "hub", title: "Castle menus", blurb: "Armory, Skill book, Castle, Trainer, Blacksmith, Bank, Gambler.", href: "hub.html", ready: true, order: 15, dev: true },
  { id: "training", title: "Training Room", blurb: "Spar with a dummy or the AI. Any race, unit and level.", href: "training.html", ready: true, order: 20 },
  { id: "duel", title: "Duel Pit", blurb: "Best of three against an AI rival.", href: "training.html?mode=duel", ready: true, order: 30 },
  { id: "wave", title: "Wave Fight", blurb: "Hold out against waves of trolls.", href: "play.html", ready: true, order: 40, dev: true },
  { id: "dungeon", title: "Dungeons", blurb: "Six dungeons of three floors and the Deep, from the Gatekeeper.", href: "kingdom.html?at=gatekeeper", ready: true, order: 50 },
  { id: "world", title: "Open World", blurb: "Lands, field bosses and gods.", href: "world.html", ready: true, order: 60 },
  { id: "survivor", title: "Survivor", blurb: "Hordes, cards and soul shards.", href: "survivor.html", ready: true, order: 70 },
  { id: "battles", title: "Battles", blurb: "Sieges with the Kingdom's army.", href: "battles.html", ready: true, order: 80 },
  { id: "online", title: "Online", blurb: "Your Kingdom with your friends.", href: "online.html", ready: true, order: 90 },
];

/** The doors a player sees: no parked system (parked.ts), no developer page unless asked for. */
export const openModes = (dev = false): ModeEntry[] => MODES.filter((m) => !isModeParked(m.id) && (dev || !m.dev)).sort((a, b) => a.order - b.order);
/** The classes the creator offers (a parked class is hidden from new families only). */
export const openClasses = () => CLASSES.filter((c) => !isClassParked(c.id));

/** The ten classes and the preset each starts with in the Training Room, Duel Pit and Wave Fight. */
/** `icon`: the archetype's icon, as the game picks it (its own art/icons/archetypes file, else its icon weapon or first weapon). */
export const CLASSES: { id: string; title: string; preset: string; icon: string }[] = [
  { id: "barbarian", title: "Barbarian", preset: "barbarian_war_hammer", icon: "art/icons/weapons/stonehead_hammer.png" },
  { id: "gladiator", title: "Gladiator", preset: "gladiator_colosseum_halberd", icon: "art/icons/weapons/colosseum_halberd.png" },
  { id: "crusader", title: "Crusader", preset: "crusader_dawnbreaker", icon: "art/icons/weapons/dawnbreaker.png" },
  { id: "druid", title: "Druid", preset: "druid_thornroot_cudgel", icon: "art/icons/weapons/elderthorn_spear.png" },
  { id: "wizard", title: "Wizard", preset: "wizard_staff", icon: "art/icons/weapons/wand.png" },
  { id: "scholar", title: "Scholar", preset: "scholar_litany_scroll", icon: "art/icons/weapons/codex_of_ages.png" },
  { id: "cleric", title: "Cleric", preset: "cleric_penitent_lash", icon: "art/icons/weapons/penitent_lash.png" },
  { id: "monk", title: "Monk", preset: "monk_dawnfist_wraps", icon: "art/icons/weapons/windreaper.png" },
  { id: "ranger", title: "Ranger", preset: "ranger_kestrel_knives", icon: "art/icons/weapons/poacher_shortbow.png" },
  { id: "assassin", title: "Assassin", preset: "assassin_rimeblood_kris", icon: "art/icons/archetypes/assassin.png" },
];

const KEY = "kf.fighter";
export interface Fighter { name: string; classId: string }
/** The saved character's class and name, read straight from the shared save (no data needed). */
export function savedFighter(): { name: string; classId: string; level: number } | null {
  try {
    const d = readRoster(); // the active character of the browser save (client/roster.ts, light: no sim)
    const sh = d?.slots[d.active]; if (!sh?.archetype) return null;
    return { name: String(sh.name ?? ""), classId: String(sh.archetype).replace(/^res:\/\/data\/archetypes\/|\.tres$/g, ""), level: Number(sh.level ?? 1) };
  } catch { return null; }
}
export const loadFighter = (): Fighter | null => { try { return JSON.parse(localStorage.getItem(KEY) ?? "null"); } catch { return null; } };
export const saveFighter = (f: Fighter): void => { try { localStorage.setItem(KEY, JSON.stringify(f)); } catch { /* storage full or blocked: the page still plays */ } };
/** The preset id a mode should start from: ?class=, else the launcher's pick, else the Barbarian's. */
export function startPreset(query: URLSearchParams): string {
  const q = query.get("class");
  if (q) { // a class id, or a preset id as is; an unknown one (a mistyped or old link) plays the saved fighter instead of an error page
    const known = CLASSES.find((c) => c.id === q)?.preset ?? (dataExists(`res://data/presets/${q}.tres`) ? q : "");
    if (known) return known;
  }
  const f = savedFighter() ?? loadFighter();
  return CLASSES.find((c) => c.id === f?.classId)?.preset ?? "barbarian_war_hammer";
}

/** Whether the game data holds this resource (an address may name one that does not exist). */
export function dataExists(path: string): boolean { try { return G.res(path) != null; } catch { return false; } }
/** A whole number from the page's address, or undefined when it is missing or not a number; kept inside min..max when given. */
export function intParam(query: URLSearchParams, key: string, min = -Infinity, max = Infinity): number | undefined {
  const raw = query.get(key);
  if (raw === null || raw.trim() === "") return undefined;
  const n = Number(raw);
  if (!Number.isFinite(n)) return undefined;
  return Math.max(min, Math.min(max, Math.trunc(n)));
}
