import { notifyWritten } from "../../client/roster";
import { keyOverrides, mergeKeys } from "../../client/keymap";
// The player's settings, saved in the browser (local first): sliders 0 to 1 and switches, read by whatever applies them.
export interface SettingsValues { master: number; music: number; effects: number; ambience: number; hints: boolean; /** Reduced effects (view_settings.gd): no shake, punch or dim on hits, lighter hit looks. */ reducedFx: boolean; autoCombo: boolean; autoUnique: boolean; autoSpecials: boolean; autoSupers: boolean; shake: boolean; fullscreen: boolean; bigText: boolean;
  /** Keyboard rebinds: only the actions whose keys differ from the defaults (client/keymap.ts). */
  keys: Record<string, string[]> }
export const DEFAULT_SETTINGS: SettingsValues = { master: 0.5, music: 0.3, effects: 0.8, ambience: 0.6, hints: true, autoCombo: false, autoUnique: false, autoSpecials: false, autoSupers: false, shake: true, reducedFx: false, fullscreen: false, bigText: false, keys: {} };
/** Combat options (docs/design/combat-options.md): the AutoFlags mask of the attack kinds the game fires for you. Defend and Dodge are never automated. */
export const autoMask = (v: SettingsValues): number => (v.autoCombo ? 1 : 0) | (v.autoUnique ? 2 : 0) | (v.autoSpecials ? 4 : 0) | (v.autoSupers ? 8 : 0);
/** The presets of docs/design/combat-options.md; "Custom" is any other mix. */
export const AUTO_PRESETS: { name: string; mask: number }[] = [{ name: "Manual", mask: 0 }, { name: "Survivor", mask: 7 }, { name: "Fully", mask: 15 }];
export const presetName = (mask: number): string => AUTO_PRESETS.find((p) => p.mask === mask)?.name ?? "Custom";
export const SETTINGS_KEY = "kf.next.settings.v1";

export class SettingsStore {
  values: SettingsValues;
  /** Called after every change (apply the volumes, big text...). */
  onChange: (v: SettingsValues) => void = () => {};
  constructor(private storage: Storage | null = (() => { try { return localStorage; } catch { return null; } })()) {
    this.values = { ...DEFAULT_SETTINGS };
    try {
      const saved = JSON.parse(this.storage?.getItem(SETTINGS_KEY) ?? "null");
      if (saved && typeof saved === "object") for (const k of Object.keys(DEFAULT_SETTINGS) as (keyof SettingsValues)[]) if (typeof saved[k] === typeof DEFAULT_SETTINGS[k]) (this.values as any)[k] = typeof saved[k] === "number" ? (Number.isFinite(saved[k]) ? Math.max(0, Math.min(1, saved[k])) : DEFAULT_SETTINGS[k]) : saved[k];
      this.values.keys = keyOverrides(mergeKeys(this.values.keys));
    } catch { /* unreadable: the defaults */ }
  }
  /** A preset's mask to the four checkboxes. */
  setMask(mask: number): void {
    Object.assign(this.values, { autoCombo: !!(mask & 1), autoUnique: !!(mask & 2), autoSpecials: !!(mask & 4), autoSupers: !!(mask & 8) });
    try { this.storage?.setItem(SETTINGS_KEY, JSON.stringify(this.values)); } catch { /* private mode */ }
    notifyWritten();
    this.onChange(this.values);
  }
  set<K extends keyof SettingsValues>(k: K, v: SettingsValues[K]): void {
    if (k === "keys") v = keyOverrides(mergeKeys(v)) as SettingsValues[K];
    this.values[k] = typeof v === "number" ? (Math.max(0, Math.min(1, v)) as any) : v;
    try { this.storage?.setItem(SETTINGS_KEY, JSON.stringify(this.values)); } catch { /* private mode */ }
    notifyWritten();
    this.onChange(this.values);
  }
}
