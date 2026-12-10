// The browser's own save for the courtyard and the dungeons: local first (the game pays XP, gold and loot here; the server only stores,
// later). A roster of up to five characters (CharacterSheet) plus the account's chest (gold and gear) in localStorage as plain JSON
// (roster.ts); loadSave and writeSave work on the active slot. vault_sync.ts keeps the roster on the game server when signed in.
import * as G from "../gd/runtime";
import { AccountChest } from "../sim/account_chest";
import { AccountStore } from "../game/account_store";
import { CharacterSheet } from "../game/character_sheet";

import { SAVE_KEY, SLOTS, emptyDoc, readRoster, writeRoster, type RosterDoc } from "./roster";
import { VaultMerge } from "../game/vault_merge";
import { startVaultSync } from "../online/vault_sync";

export { SAVE_KEY, SLOTS };

export interface Save {
  sheet: any; // CharacterSheet
  chest: any; // AccountChest
  /** The slot this character was read from: it is saved back there, even when another tab has made another slot the active one since. */
  slot?: number;
}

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

/** Reads a saved dictionary with `read`. One field the game cannot read (a list that is a number, a hand-edited or half-written save) used to make the
 *  whole character or chest unreadable: the courtyard then started a new Hero in its slot and the old one was gone. Now that field is left out and the
 *  rest is kept (every field that still reads is put back). `fixed` names fields that stay in whatever happens. */
function readLeniently(d: any, read: (x: any) => any, fixed: string[] = []): any {
  try { return read(d); } catch (first) {
    if (!d || typeof d !== "object") throw first;
    const keep: Record<string, any> = { ...d };
    const dropped: string[] = [];
    let found: any = null;
    for (const k of Object.keys(d)) {
      if (fixed.includes(k)) continue;
      delete keep[k]; dropped.push(k);
      try { found = read(keep); break; } catch { /* still unreadable: leave the next field out too */ }
    }
    if (!found) throw first;
    for (const k of [...dropped].reverse()) {
      keep[k] = d[k];
      try { found = read(keep); } catch { delete keep[k]; }
    }
    return found;
  }
}

/** A character read back from its saved dictionary, with a level and a name that make sense. */
export function sheetOfDict(d: any): any {
  const sheet = readLeniently(d, (x) => CharacterSheet.from_dict(G.fromPlain(x)), ["name", "archetype"]);
  const level = Math.trunc(Number(sheet.level));
  sheet.level = Number.isFinite(level) ? Math.max(1, Math.min(30, level)) : 1;
  if (typeof sheet.name !== "string" || sheet.name.trim() === "" || sheet.name === "<null>") sheet.name = "Hero";
  return sheet;
}

const chestOfDict = (d: any): any => readLeniently(d, (x) => { const chest = new AccountChest(); if (x) AccountStore.from_dict(G.fromPlain(x), chest); return chest; }, ["gold"]);

/** The active character and the account's chest, or null when the active slot is empty. */
export function loadSave(): Save | null {
  startVaultSync(); // once, in a browser with a stored sign-in; the game data is loaded by now
  const doc = readRoster();
  const slot = doc?.slots[doc.active];
  if (!doc || !slot) return null;
  try {
    return { sheet: sheetOfDict(slot), chest: chestOfDict(doc.chest), slot: doc.active };
  } catch (e) {
    console.warn("the saved game could not be read", e);
    return null;
  }
}

/** Saves into the active slot (the roster's other characters stay). A character that changed gets a new `saved_at`, like CharacterRoster.save. */
export function writeSave(s: Save): void {
  startVaultSync();
  try {
    const doc = readRoster() ?? emptyDoc();
    const at = s.slot !== undefined && s.slot >= 0 && s.slot < SLOTS ? s.slot : doc.active;
    const old = doc.slots[at];
    s.sheet.saved_at = VaultMerge.stamp_for(G.fromPlain(old ?? {}), VaultMerge.fingerprint(s.sheet.to_dict(true)), VaultMerge.fingerprint);
    doc.slots[at] = G.toPlain(s.sheet.to_dict(true));
    const chest = G.toPlain(AccountStore.to_dict(s.chest));
    chest.saved_at = VaultMerge.stamp_for(G.fromPlain(doc.chest ?? {}), VaultMerge.chest_fingerprint(G.fromPlain(chest)), VaultMerge.chest_fingerprint);
    doc.chest = chest;
    writeRoster(doc);
  } catch (e) {
    console.warn("could not save", e);
  }
}

/** The saved game, or a new one made for `archetype` and `level`. */
export function saveOrNew(archetype: string, level: number): Save {
  return loadSave() ?? { sheet: newSheet(archetype, level), chest: new AccountChest() };
}

/** Every slot's character (null for an empty slot) and the chest: what the Characters page and the sync read. */
export function loadRoster(): { slots: (any | null)[]; chest: any; active: number } {
  const doc: RosterDoc = readRoster() ?? emptyDoc();
  return { slots: doc.slots.map((d) => { try { return d ? sheetOfDict(d) : null; } catch { return null; } }), chest: chestOfDict(doc.chest), active: doc.active };
}

/** Puts a new character into `slot` (and makes it the active one); the chest stays. */
export function startCharacter(slot: number, archetype: string, name: string, level = 1): Save {
  const doc = readRoster() ?? emptyDoc();
  doc.active = slot;
  doc.slots[slot] = null;
  writeRoster(doc, false);
  const s: Save = { sheet: newSheet(archetype, level, name), chest: chestOfDict(doc.chest), slot };
  writeSave(s);
  return s;
}
