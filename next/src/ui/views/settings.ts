// The player's settings, saved in the browser (local first): sliders 0 to 1 and switches, read by whatever applies them.
export interface SettingsValues { music: number; effects: number; hints: boolean; autoCombo: boolean; shake: boolean; fullscreen: boolean; bigText: boolean }
export const DEFAULT_SETTINGS: SettingsValues = { music: 0.3, effects: 0.8, hints: true, autoCombo: false, shake: true, fullscreen: false, bigText: false };
export const SETTINGS_KEY = "kf.next.settings.v1";

export class SettingsStore {
  values: SettingsValues;
  /** Called after every change (apply the volumes, big text...). */
  onChange: (v: SettingsValues) => void = () => {};
  constructor(private storage: Storage | null = (() => { try { return localStorage; } catch { return null; } })()) {
    this.values = { ...DEFAULT_SETTINGS };
    try {
      const saved = JSON.parse(this.storage?.getItem(SETTINGS_KEY) ?? "null");
      if (saved && typeof saved === "object") for (const k of Object.keys(DEFAULT_SETTINGS) as (keyof SettingsValues)[]) if (typeof saved[k] === typeof DEFAULT_SETTINGS[k]) (this.values as any)[k] = saved[k];
    } catch { /* unreadable: the defaults */ }
  }
  set<K extends keyof SettingsValues>(k: K, v: SettingsValues[K]): void {
    this.values[k] = typeof v === "number" ? (Math.max(0, Math.min(1, v)) as any) : v;
    try { this.storage?.setItem(SETTINGS_KEY, JSON.stringify(this.values)); } catch { /* private mode */ }
    this.onChange(this.values);
  }
}
