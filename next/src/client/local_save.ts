// The browser's own save for the courtyard and the dungeons: local first (the game pays XP, gold and loot here; the server only stores,
// later). One character (CharacterSheet) plus the account's chest (gold and gear) in localStorage as plain JSON.
import * as G from "../gd/runtime";
import { AccountChest } from "../sim/account_chest";
import { AccountStore } from "../game/account_store";
import { CharacterSheet } from "../game/character_sheet";

export const SAVE_KEY = "kf.next.save.v1";

export interface Save {
  sheet: any; // CharacterSheet
  chest: any; // AccountChest
}

const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

/** A new character: the archetype's fixed kit and starting stats, at `level` (1 to 30). */
export function newSheet(archetype: string, level = 1, name = "Hero"): any {
  const a = G.res(`res://data/archetypes/${archetype}.tres`);
  const sheet = new CharacterSheet();
  sheet.name = name;
  sheet.start_as(a);
  sheet.start_fixed_kit(a);
  sheet.level = Math.max(1, Math.min(30, level));
  return sheet;
}

export function loadSave(): Save | null {
  const raw = store()?.getItem(SAVE_KEY);
  if (!raw) return null;
  try {
    const d = JSON.parse(raw);
    const sheet = CharacterSheet.from_dict(G.fromPlain(d.sheet));
    const chest = new AccountChest();
    if (d.chest) AccountStore.from_dict(G.fromPlain(d.chest), chest);
    return { sheet, chest };
  } catch (e) {
    console.warn("the saved game could not be read", e);
    return null;
  }
}

export function writeSave(s: Save): void {
  try {
    store()?.setItem(SAVE_KEY, JSON.stringify({ sheet: G.toPlain(s.sheet.to_dict(true)), chest: G.toPlain(AccountStore.to_dict(s.chest)) }));
  } catch (e) {
    console.warn("could not save", e);
  }
}

/** The saved game, or a new one made for `archetype` and `level`. */
export function saveOrNew(archetype: string, level: number): Save {
  return loadSave() ?? { sheet: newSheet(archetype, level), chest: new AccountChest() };
}
