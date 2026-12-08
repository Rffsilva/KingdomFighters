// What the vault carries besides the roster (scripts/game/vault_sync.gd `_settings`): the combat options as `auto_flags` and the tutorial,
// tour and tips progress as `progress`. The new client's own copies are `kf.next.settings.v1` (its four automatic-attack switches) and
// progress_store.ts. The server keeps only these fields (server/src/vault.ts cleanSettings).
import { store } from "../client/roster";
import { autoMask, SETTINGS_KEY } from "../ui/views/settings";
import { exportProgress, importProgress } from "../modes/progress_store";

export type SettingsDoc = { auto_flags: number; progress?: Record<string, string[]> };

/** This device's combat options and progress, in the vault's shape. */
export function exportSettings(): SettingsDoc {
  let v: any = {};
  try { v = JSON.parse(store()?.getItem(SETTINGS_KEY) ?? "{}") ?? {}; } catch { /* unreadable: the defaults */ }
  const doc: SettingsDoc = { auto_flags: autoMask({ autoCombo: !!v.autoCombo, autoUnique: !!v.autoUnique, autoSpecials: !!v.autoSpecials, autoSupers: !!v.autoSupers } as any) };
  let progress: Record<string, string[]> = {};
  try { progress = exportProgress(); } catch { /* the game data is not loaded: no progress this time */ }
  if (Object.keys(progress).length) doc.progress = progress;
  return doc;
}

/** The account's copy comes in: the combat options are the account's, the progress joins this device's. True when this device changed. */
export function importSettings(d: any): boolean {
  if (!d || typeof d !== "object" || Object.keys(d).length === 0) return false;
  let changed = false;
  if (typeof d.auto_flags === "number") {
    let v: any = {};
    try { v = JSON.parse(store()?.getItem(SETTINGS_KEY) ?? "{}") ?? {}; } catch { /* unreadable */ }
    const m = d.auto_flags & 15, next = { autoCombo: !!(m & 1), autoUnique: !!(m & 2), autoSpecials: !!(m & 4), autoSupers: !!(m & 8) };
    if (Object.entries(next).some(([k, on]) => !!v[k] !== on)) {
      try { store()?.setItem(SETTINGS_KEY, JSON.stringify({ ...v, ...next })); changed = true; } catch { /* private mode */ }
    }
  }
  try { if (importProgress(d.progress)) changed = true; } catch { /* the game data is not loaded */ }
  return changed;
}
