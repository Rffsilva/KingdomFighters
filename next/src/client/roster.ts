// The browser save's roster, in plain JSON and light on purpose (the title screen reads it without the sim): up to SLOTS characters
// (the same shape as Godot's characters.json `{"slots":[...]}`, empty slots null), the shared account chest and which slot is active.
// local_save.ts turns a slot into a CharacterSheet; vault_sync.ts keeps the whole thing in step with the game server.
export const SLOTS = 5; // CharacterRoster.SLOTS
export const SAVE_KEY = "kf.next.save.v2";
export const BROKEN_KEY = "kf.next.save.v2.broken"; // the text of a roster that could not be read, kept once before a write replaces it
export const OLD_SAVE_KEY = "kf.next.save.v1"; // one character and the chest; moved into slot 0 once

export interface RosterDoc {
  /** SLOTS entries: a CharacterSheet as plain JSON (to_dict), or null. */
  slots: (Record<string, any> | null)[];
  /** The account chest as plain JSON (AccountStore.to_dict), or null before the first save. */
  chest: Record<string, any> | null;
  /** The slot the game plays. It may point at an empty slot: a new character is about to be made there. */
  active: number;
}

export const store = (): Storage | null => { try { return localStorage; } catch { return null; } };

const isObj = (v: unknown): v is Record<string, any> => !!v && typeof v === "object" && !Array.isArray(v);
const filled = (e: unknown): boolean => isObj(e) && String(e.name ?? "").trim() !== "" && !!e.archetype;

export const emptyDoc = (): RosterDoc => ({ slots: Array(SLOTS).fill(null), chest: null, active: 0 });

/** The stored roster; the one-character save of before is moved into slot 0 (silently, once). Null when nothing is saved. */
export function readRoster(): RosterDoc | null {
  const s = store(); if (!s) return null;
  try {
    const raw = s.getItem(SAVE_KEY);
    if (raw) {
      const d = JSON.parse(raw);
      const doc = emptyDoc();
      const saved = Array.isArray(d?.slots) ? d.slots : [];
      for (let i = 0; i < SLOTS; i++) doc.slots[i] = isObj(saved[i]) ? saved[i] : null;
      doc.chest = isObj(d?.chest) ? d.chest : null;
      doc.active = Number.isInteger(d?.active) && d.active >= 0 && d.active < SLOTS ? d.active : 0;
      return doc;
    }
    const old = s.getItem(OLD_SAVE_KEY);
    if (!old) return null;
    const d = JSON.parse(old);
    const doc = emptyDoc();
    if (isObj(d?.sheet)) doc.slots[0] = d.sheet;
    if (isObj(d?.chest)) doc.chest = d.chest;
    s.setItem(SAVE_KEY, JSON.stringify(doc));
    s.removeItem(OLD_SAVE_KEY);
    return doc;
  } catch (e) {
    console.warn("the saved game could not be read", e);
    // Keep the unreadable text before the next write replaces it (once: a copy already kept is not overwritten).
    try { const raw = s.getItem(SAVE_KEY); if (raw && s.getItem(BROKEN_KEY) === null) s.setItem(BROKEN_KEY, raw); } catch { /* no room */ }
    return null;
  }
}

const hooks: (() => void)[] = [];
/** Called after every write of the roster (the vault sync pushes it to the server). */
export function onRosterWritten(f: () => void): () => void { hooks.push(f); return () => { const i = hooks.indexOf(f); if (i >= 0) hooks.splice(i, 1); }; }

/** Something the account keeps besides the roster changed (settings, tutorial progress, tips): the vault sync sends it too. */
export function notifyWritten(): void { for (const f of hooks) { try { f(); } catch { /* a hook must not stop a save */ } } }

let warned = false;
/** The browser would not take the save (storage full, or blocked in a private window): a plain bar says so once, so nobody plays on thinking the fighter is kept. */
export function warnNotSaved(): void {
  if (warned || typeof document === "undefined") return;
  warned = true;
  const show = () => {
    const bar = document.createElement("div");
    bar.setAttribute("role", "alert");
    bar.textContent = "This browser cannot save your game (its storage is full or blocked). Your progress is kept only until you close this page. Tap to hide this.";
    bar.style.cssText = "position:fixed;left:50%;bottom:calc(10px + env(safe-area-inset-bottom));transform:translateX(-50%);max-width:min(560px,94vw);z-index:90;padding:10px 16px;"
      + "background:var(--void,#120f16);border:1px solid var(--grace,#e8b84a);border-radius:8px;color:var(--grace-pale,#f6e3a8);font:600 15px/1.35 'Noto Sans','Segoe UI',system-ui,sans-serif;text-align:center;cursor:pointer";
    bar.addEventListener("click", () => bar.remove());
    document.body.appendChild(bar);
  };
  if (document.body) show(); else addEventListener("DOMContentLoaded", show, { once: true });
}

export function writeRoster(doc: RosterDoc, notify = true): void {
  const s = store();
  if (!s) { warnNotSaved(); return; }
  try { s.setItem(SAVE_KEY, JSON.stringify(doc)); } catch (e) { console.warn("could not save", e); warnNotSaved(); return; }
  if (notify) for (const f of hooks) { try { f(); } catch { /* a hook must not stop a save */ } }
}

export interface SlotInfo { slot: number; name: string; classId: string; level: number }
/** The slots as the title screen lists them (null for an empty one). */
export function slotInfos(doc: RosterDoc | null = readRoster()): (SlotInfo | null)[] {
  return Array.from({ length: SLOTS }, (_, i) => {
    const e = doc?.slots[i];
    if (!filled(e)) return null;
    return { slot: i, name: String(e!.name), classId: String(e!.archetype).replace(/^res:\/\/data\/archetypes\/|\.tres$/g, ""), level: Number(e!.level ?? 1) };
  });
}
export const activeSlot = (): number => readRoster()?.active ?? 0;
export const firstEmptySlot = (doc: RosterDoc | null = readRoster()): number => slotInfos(doc).findIndex((s) => !s);

/** Makes `slot` the one the game plays (an empty slot is fine: the creator fills it). */
export function selectSlot(slot: number): void {
  if (!(slot >= 0 && slot < SLOTS)) return;
  const doc = readRoster() ?? emptyDoc();
  if (doc.active === slot) return;
  doc.active = slot;
  writeRoster(doc, false); // the choice stays on this device
}

/** Deletes the character in `slot`; the active slot moves to a character that is left. The chest stays. */
export function deleteSlot(slot: number): void {
  const doc = readRoster(); if (!doc || !(slot >= 0 && slot < SLOTS)) return;
  doc.slots[slot] = null;
  if (doc.active === slot) { const next = slotInfos(doc).find((s) => s); doc.active = next ? next.slot : slot; }
  writeRoster(doc);
}
