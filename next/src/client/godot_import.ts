// Takes over the characters of the Godot browser build, once. That build keeps `user://characters.json` and `user://account.json` in the
// browser's IndexedDB (Emscripten's file system: database `/userfs`, object store `FILE_DATA`, one record per file whose `contents` is the
// file's bytes). Same origin only: a Godot build served from another address leaves nothing here to read, and nothing happens.
// This only ever READS the Godot files; it never writes or deletes them.
import * as G from "../gd/runtime";
import { AccountChest } from "../sim/account_chest";
import { AccountStore } from "../game/account_store";
import { CharacterSheet } from "../game/character_sheet";
import { SLOTS, emptyDoc, readRoster, slotInfos, store, writeRoster, type RosterDoc } from "./roster";

export const DONE_KEY = "kf.next.godot_import.v1";
/** project.godot: config/name, no custom user dir. */
export const USER_DIR = "/userfs/godot/app_userdata/Kingdom Fighters";
export const CHARACTERS_KEY = `${USER_DIR}/characters.json`;
export const ACCOUNT_KEY = `${USER_DIR}/account.json`;

export interface GodotFiles { characters?: string; account?: string }

/** A FILE_DATA record's text: `contents` is a Uint8Array (or a plain array of bytes) of UTF-8. Null when it holds none. */
export function recordText(rec: any): string | null {
  const c = rec?.contents;
  if (!c || typeof c.length !== "number") return null;
  return new TextDecoder().decode(c instanceof Uint8Array ? c : Uint8Array.from(c));
}

/** The two Godot files' text turned into this client's roster document, or null when there is no usable character.
 *  Characters the game no longer reads (an old stats version) are left out, as the Godot roster does. */
export function parseGodotSave(files: GodotFiles): RosterDoc | null {
  let parsed: any;
  try { parsed = files.characters ? JSON.parse(files.characters) : null; } catch { return null; }
  const saved: any[] = Array.isArray(parsed?.slots) ? parsed.slots : [];
  const doc = emptyDoc();
  for (let i = 0; i < Math.min(saved.length, SLOTS); i++) {
    const d = saved[i];
    if (!d || typeof d !== "object" || Array.isArray(d)) continue;
    try {
      const entry = G.fromPlain(d);
      if (!CharacterSheet.is_current(entry)) continue;
      doc.slots[i] = G.toPlain(CharacterSheet.from_dict(entry).to_dict(true));
    } catch (e) { console.warn("a Godot character could not be read", e); }
  }
  if (!doc.slots.some(Boolean)) return null;
  doc.active = doc.slots.findIndex(Boolean);
  try {
    if (files.account) {
      const chest = new AccountChest();
      AccountStore.from_dict(G.fromPlain(JSON.parse(files.account)), chest);
      doc.chest = G.toPlain(AccountStore.to_dict(chest));
    }
  } catch (e) { console.warn("the Godot chest could not be read", e); }
  return doc;
}

/** Reads the Godot files from IndexedDB without creating anything; null when the database or the files are not there. */
export async function readGodotFiles(factory: IDBFactory | undefined = (globalThis as any).indexedDB): Promise<GodotFiles | null> {
  if (!factory) return null;
  const db = await new Promise<IDBDatabase | null>((resolve) => {
    let req: IDBOpenDBRequest;
    try { req = factory.open("/userfs"); } catch { resolve(null); return; }
    req.onupgradeneeded = () => { try { req.transaction?.abort(); } catch { /* none */ } }; // it did not exist: do not make it
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => resolve(null);
    req.onblocked = () => resolve(null);
  });
  if (!db) return null;
  try {
    if (!db.objectStoreNames.contains("FILE_DATA")) return null;
    const tx = db.transaction("FILE_DATA", "readonly");
    const os = tx.objectStore("FILE_DATA");
    const get = (k: string) => new Promise<string | null>((resolve) => {
      const r = os.get(k);
      r.onsuccess = () => resolve(recordText(r.result));
      r.onerror = () => resolve(null);
    });
    const characters = await get(CHARACTERS_KEY);
    if (!characters) return null;
    return { characters, account: (await get(ACCOUNT_KEY)) ?? undefined };
  } catch { return null; } finally { db.close(); }
}

/** Whether a Godot save is waiting to be taken over: the roster is empty, it was not done before, and Godot's files exist. */
export async function godotSaveWaiting(factory?: IDBFactory): Promise<GodotFiles | null> {
  const s = store();
  if (!s || s.getItem(DONE_KEY)) return null;
  if (slotInfos(readRoster()).some(Boolean)) { s.setItem(DONE_KEY, "had-characters"); return null; } // never over a character
  return readGodotFiles(factory);
}

/** On a first run with an empty roster: loads the Godot characters and chest into the roster, once. Needs the game data (boot it first). */
export function importGodotSave(files: GodotFiles): boolean {
  const s = store();
  if (!s || s.getItem(DONE_KEY)) return false;
  const doc = parseGodotSave(files);
  // Nothing usable in the Godot files (empty, or an old version): remember it, so the title page stops loading the game data on every visit.
  if (!doc) { s.setItem(DONE_KEY, "nothing-usable"); return false; }
  const have = readRoster();
  if (have && slotInfos(have).some(Boolean)) return false;
  if (!doc.chest && have?.chest) doc.chest = have.chest; // gold and gear the browser already holds stay
  writeRoster(doc);
  s.setItem(DONE_KEY, String(Date.now()));
  return true;
}
