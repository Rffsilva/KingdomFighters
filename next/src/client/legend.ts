// One source of truth for the names of buttons shown to the player (scripts/game/gamepads.gd): Xbox names by default
// (A B X Y LB RB LT RT), PlayStation's (Cross Circle Square Triangle L1 R1 L2 R2) when the id of the pad last used says so.
// The HUD, hints, tutorial text, tips and every menu footer take their glyphs from here.

/** Words of a pad's id (lowercase) that mean a PlayStation pad: Sony's vendor id in both byte orders, and the names. */
const PLAYSTATION_WORDS = ["054c", "4c05", "sony", "playstation", "dualshock", "dualsense", "ps4", "ps5"];
export const isPlaystationId = (id: string): boolean => { const s = id.toLowerCase(); return PLAYSTATION_WORDS.some((w) => s.includes(w)); };

/** Xbox name to PlayStation name (the d-pad and Start keep a name of their own). */
const PS: Record<string, string> = { A: "Cross", B: "Circle", X: "Square", Y: "Triangle", LB: "L1", RB: "R1", LT: "L2", RT: "R2", Start: "Options", Back: "Share" };
export const padGlyph = (xbox: string, playstation: boolean): string => (playstation ? PS[xbox] ?? xbox : xbox);

/** The Xbox name of each action's pad button. */
export const PAD_NAME: Record<string, string> = { interact: "A", dodge: "B", normal: "X", unique: "Y", special_1: "LB", special_2: "RB", special_3: "LT", super: "RT", map: "Back", menu: "Start", order: "R3" };

let playstation = false;
/** Called with the id of the pad that was just used. */
export function notePad(id: string | undefined): void { playstation = isPlaystationId(id ?? ""); }
export const usingPlaystation = (): boolean => playstation;
/** The glyph of an Xbox-named button for the pad in the player's hands. */
export const glyph = (xbox: string): string => padGlyph(xbox, playstation);
