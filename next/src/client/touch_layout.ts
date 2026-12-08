// The phone layout: one set of thumb buttons shared by the touch controls (the hit zones) and the HUD (the skill icons drawn in them),
// so nothing overlaps. Combo is the big button in the bottom right corner, the other buttons sit on two arcs around it, within the
// right thumb's reach; the left thumb has the floating stick. Everything is worked out from the screen size, in CSS px.
import type { Action } from "./contract";

export interface TouchSpot { x: number; y: number; size: number }

export const isCoarse = (): boolean =>
  typeof matchMedia !== "undefined" && (matchMedia("(pointer: coarse)").matches || new URLSearchParams(location.search).has("touch"));

/** [action, ring (0 = Combo itself, 1 = inner arc, 2 = outer arc), angle in degrees from pointing left... counter-clockwise from east], size in thumb units. */
const SPOTS: [Action, number, number, number][] = [
  ["normal", 0, 0, 1.45],
  ["dodge", 1, 192, 1.0], ["unique", 1, 152, 1.0], ["special_1", 1, 112, 1.0],
  ["special_2", 2, 178, 1.0], ["special_3", 2, 146, 1.0], ["super", 2, 114, 1.0],
  ["interact", 2, 84, 0.8],
];

/** Where each button goes on a screen of w x h CSS px; `inset` is the safe-area margin (right, bottom, and left for the left-handed layout).
 *  `mirrored` is the left-handed layout (Settings, Touch): the buttons in the bottom left corner, the stick on the right. */
export function touchLayout(w: number, h: number, inset: { right: number; bottom: number; left?: number } = { right: 0, bottom: 0 }, mirrored = false): Partial<Record<Action, TouchSpot>> {
  const u = Math.max(46, Math.min(66, Math.min(w, h) * 0.17));
  const m = 14;
  const cx = mirrored ? m + (inset.left ?? 0) + 0.73 * u : w - m - inset.right - 0.73 * u, cy = h - m - inset.bottom - 0.73 * u;
  const out: Partial<Record<Action, TouchSpot>> = {};
  for (const [a, ring, deg, k] of SPOTS) {
    const r = ring === 0 ? 0 : ring === 1 ? 1.9 * u : 3.2 * u;
    const t = (deg * Math.PI) / 180;
    out[a] = { x: cx + (mirrored ? -1 : 1) * r * Math.cos(t), y: cy - r * Math.sin(t), size: k * u };
  }
  return out;
}

/** The one live object `safeInsets` hands out: a holder keeps seeing the newest numbers (the HUD reads them every frame). */
const insets = { right: 0, bottom: 0, left: 0 };
let watching = false;
function measureInsets(): void {
  const p = document.createElement("div");
  p.style.cssText = "position:fixed;visibility:hidden;pointer-events:none;padding-right:env(safe-area-inset-right);padding-bottom:env(safe-area-inset-bottom);padding-left:env(safe-area-inset-left)";
  document.body.appendChild(p);
  const cs = getComputedStyle(p);
  insets.right = parseFloat(cs.paddingRight) || 0; insets.bottom = parseFloat(cs.paddingBottom) || 0; insets.left = parseFloat(cs.paddingLeft) || 0;
  p.remove();
}

/** The safe-area insets in px, read through a probe element. The notch changes sides when the phone is turned over and the bars change with the
 *  orientation, so the numbers are measured again at every resize and turn: the object is the same one each time and always current. */
export function safeInsets(): { right: number; bottom: number; left: number } {
  if (typeof document === "undefined" || !document.body) return { right: 0, bottom: 0, left: 0 };
  measureInsets();
  if (!watching) { watching = true; addEventListener("resize", measureInsets); addEventListener("orientationchange", () => setTimeout(measureInsets, 100)); }
  return insets;
}

/** True while a scene's HUD is showing: the touch buttons appear only then (never over a loading screen or a menu). */
export const touchLive = { on: false, combat: true };
export const TOUCH_LIVE_EVENT = "kf-touch-live";
