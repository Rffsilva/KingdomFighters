// Keyboard bindings as plain data (scripts/game/input_bindings.gd, controls_page.gd): the defaults, the rebind that swaps a key already
// taken, and the name of a key for a legend. Saved with the settings (SettingsValues.keys: only the actions that differ from the defaults).
import { ACTIONS, type Action } from "./contract";

export const DEFAULT_KEYS: Record<Action, string[]> = {
  normal: ["KeyJ"], unique: ["KeyK"], dodge: ["Space"], special_1: ["KeyQ"], special_2: ["KeyE"], special_3: ["KeyF"], super: ["KeyI"],
  interact: ["KeyP", "Enter"], order: ["KeyR"], map: ["KeyN"], reset: ["Backspace"], step_frame: ["Period"], menu: ["Escape"],
};
/** The actions the Keys page lists, in menu order, with the name shown (the Battles key, "order", is parked with Battles: not listed). */
export const REBINDABLE: { action: Action; label: string }[] = [
  { action: "normal", label: "Combo" }, { action: "unique", label: "Unique" }, { action: "dodge", label: "Dodge" },
  { action: "special_1", label: "Special 1" }, { action: "special_2", label: "Special 2" }, { action: "special_3", label: "Special 3" },
  { action: "super", label: "Super" }, { action: "interact", label: "Interact" }, { action: "map", label: "Map" },
];
/** Keys that cannot be bound: Escape is the menu's. */
export const RESERVED = ["Escape"];

/** Why a key cannot be given to an action, or "": the move keys, the reset key and the frame step are not on the Keys page. */
export const keyFixed = (code: string): string =>
  ["KeyW", "KeyA", "KeyS", "KeyD"].includes(code) ? "how you walk" : code === "Backspace" ? "the Training Room's reset" : code === "Period" ? "the frame step" : RESERVED.includes(code) ? "the menu's" : "";

const NAMES: Record<string, string> = { Space: "Space", Enter: "Enter", Escape: "Esc", Backspace: "Bksp", Period: ".", Comma: ",", Slash: "/", Semicolon: ";", Quote: "'", Minus: "-", Equal: "=", Tab: "Tab", ShiftLeft: "Shift", ShiftRight: "Shift", ControlLeft: "Ctrl", ControlRight: "Ctrl", AltLeft: "Alt", AltRight: "Alt", ArrowUp: "Up", ArrowDown: "Down", ArrowLeft: "Left", ArrowRight: "Right" };
export const keyLabel = (code: string): string => NAMES[code] ?? code.replace(/^Key/, "").replace(/^Digit/, "").replace(/^Numpad/, "Num ");

/** The map with only the valid entries of `saved` (known actions, lists of key codes) over the defaults. */
export function mergeKeys(saved: unknown): Record<Action, string[]> {
  const out = structuredClone(DEFAULT_KEYS);
  if (saved && typeof saved === "object") for (const a of ACTIONS) {
    const v = (saved as any)[a];
    if (Array.isArray(v) && v.length > 0 && v.every((c) => typeof c === "string" && c)) out[a] = v.slice(0, 2);
  }
  return out;
}

/** Binds `code` to `action`. A key another action already uses is swapped: that action takes the key `action` had. Returns the new map and the action swapped (or ""). */
export function rebindKeys(keys: Record<Action, string[]>, action: Action, code: string): { keys: Record<Action, string[]>; swapped: Action | "" } {
  const out = structuredClone(keys);
  const old = out[action][0];
  let swapped: Action | "" = "";
  for (const a of ACTIONS) {
    if (a === action || !out[a].includes(code)) continue;
    if (a === "menu" || a === "reset" || a === "step_frame") continue; // fixed keys are not rebound from the page
    swapped = a;
    out[a] = out[a].map((c) => (c === code ? old : c));
  }
  out[action] = [code];
  return { keys: out, swapped };
}

/** The part of the map that differs from the defaults (what is saved). */
export function keyOverrides(keys: Record<Action, string[]>): Record<string, string[]> {
  const o: Record<string, string[]> = {};
  for (const a of ACTIONS) if (JSON.stringify(keys[a]) !== JSON.stringify(DEFAULT_KEYS[a])) o[a] = keys[a];
  return o;
}
