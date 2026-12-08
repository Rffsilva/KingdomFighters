// The phone's touch preferences (scripts/game/view_settings.gd touch_opacity / touch_haptics / touch_left_handed, display_settings.gd): how see-through the
// thumb buttons are, whether a button buzzes when it goes down, and the left-handed layout (stick on the right, buttons on the left). Kept in the
// browser under their own key; the settings page (src/ui/screens/settings.ts, its touch block) edits them, the touch controls and the HUD read them.
export interface TouchPrefs { opacity: number; haptics: boolean; leftHanded: boolean; /** "Show every gauge" (view_settings.gd all_gauges): the Barrier, poise and Delayed damage slots show even while empty. */ allGauges: boolean }
export const TOUCH_OPACITY_MIN = 0.25;
export const HAPTIC_MS = 12;
export const TOUCH_PREFS_KEY = "kf.next.touch.v1";
export const TOUCH_PREFS_EVENT = "kf-touch-prefs";
const DEFAULTS: TouchPrefs = { opacity: 1, haptics: true, leftHanded: false, allGauges: false };
let cache: TouchPrefs | null = null;

export function readTouchPrefs(): TouchPrefs {
  if (cache) return cache;
  const p = { ...DEFAULTS };
  try {
    const d = JSON.parse(globalThis.localStorage?.getItem(TOUCH_PREFS_KEY) ?? "null");
    if (typeof d?.opacity === "number" && Number.isFinite(d.opacity)) p.opacity = Math.max(TOUCH_OPACITY_MIN, Math.min(1, d.opacity));
    if (typeof d?.haptics === "boolean") p.haptics = d.haptics;
    if (typeof d?.leftHanded === "boolean") p.leftHanded = d.leftHanded;
    if (typeof d?.allGauges === "boolean") p.allGauges = d.allGauges;
  } catch { /* unreadable: the defaults */ }
  return (cache = p);
}
export function setTouchPref<K extends keyof TouchPrefs>(k: K, v: TouchPrefs[K]): void {
  const p = readTouchPrefs();
  p[k] = (k === "opacity" ? Math.max(TOUCH_OPACITY_MIN, Math.min(1, v as number)) : v) as TouchPrefs[K];
  try { globalThis.localStorage?.setItem(TOUCH_PREFS_KEY, JSON.stringify(p)); } catch { /* private mode */ }
  if (typeof window !== "undefined") window.dispatchEvent(new Event(TOUCH_PREFS_EVENT));
}
/** A short buzz when a button goes down, on phones that can vibrate and with the switch on. */
export function buzz(): void {
  try { if (readTouchPrefs().haptics) navigator.vibrate?.(HAPTIC_MS); } catch { /* no vibration */ }
}
