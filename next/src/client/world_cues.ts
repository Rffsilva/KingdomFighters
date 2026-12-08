// The warnings of the Open World's boss mechanics, heard before they land: a port of scripts/game/world_cues.gd. The runner's events
// (plus `strike_warn` from the god fights) turn into sounds the view plays; the sim only reports. Each row is event type -> [sound, volume, pitch].
// Warnings not near the player are quieter (`falloff`).

/** Farther than this many pixels from the player a warning is at its quietest (a fifth of its volume). */
export const HEARING_PX = 1400;
export const MIN_SHARE = 0.2;
export type CueRow = [string, number, number];

/** The field bosses' and the lands' mechanics. */
export const EVENTS: Record<string, CueRow> = {
  burrow_start: ["cue_earth", 1.0, 1.0],
  burrow_bell: ["cue_bell", 0.9, 1.0],
  burrow_erupt: ["strike_thorns", 0.9, 0.7],
  plate: ["cue_plate", 0.9, 1.0],
  charge_aim: ["cue_timber", 1.0, 1.0],
  charge_end: ["ground_fissure", 0.8, 0.7],
  jam: ["cue_timber", 0.7, 0.8],
  fire_out: ["cue_snuff", 0.9, 1.0],
  fires_out: ["cue_snuff", 1.0, 0.75],
  fire_relit: ["cue_flame", 0.7, 1.1],
  song_warn: ["cue_song_melee", 0.9, 1.0],
  wrong_note: ["cue_song_wrong", 0.7, 1.0],
  grave_dug: ["cue_grave_open", 0.9, 1.0],
  grave_filled: ["cue_grave_filled", 0.8, 1.0],
  grave_bell: ["cue_grave_rise", 1.0, 1.0],
  riposte: ["cue_plume_riposte", 1.0, 1.0],
  ink_warn: ["cue_ink_light", 0.9, 1.0],
  ink_flip: ["cue_ink_burn", 0.8, 1.0],
  hour: ["cue_morwen_clock", 0.7, 1.0],
  court_raised: ["cue_morwen_court", 0.9, 1.0],
  bones_turn: ["deflect", 0.5, 0.75],
  rain: ["cue_morwen_weep", 0.6, 1.0],
  chant_slam_start: ["cue_drum", 1.0, 1.0],
  chant_beat: ["cue_drum", 0.5, 1.15],
  bond_start: ["cue_breath", 0.8, 0.9],
  contract_named: ["cue_gavel", 0.9, 1.0],
  tide_warn: ["cue_flame", 1.0, 0.9],
  verdict_read: ["cue_gavel", 1.0, 0.85],
  anvil_rings: ["cue_bell", 0.9, 1.5],
  drake_rise: ["cue_breath", 1.0, 0.75],
  shadows: ["cue_earth", 0.8, 1.2],
  breath_aim: ["cue_breath", 1.0, 1.0],
  egg_hatch: ["cue_earth", 0.6, 1.4],
  cavein_warn: ["cue_earth", 1.0, 0.9],
  vent: ["cue_flame", 0.6, 0.8],
  boulder_land: ["ground_fissure", 0.7, 0.8],
};
/** Events whose sound is picked by one of their fields (the Choir's `next` indexes the four songs). */
export const VARIANTS: Record<string, [string, string[]]> = { song_warn: ["next", ["cue_song_melee", "cue_song_ranged", "cue_song_magic", "cue_song_holy"]] };
/** A god whose phases each have a cue of their own (`phase_start`, in place of the shared fight jingle). */
export const PHASE_CUES: Record<string, string[]> = { morwen: ["cue_morwen_clock", "cue_morwen_court", "cue_morwen_veil", "cue_morwen_weep", "cue_morwen_crown"] };
export const PHASE_VOLUME = 1.0;
/** A god's telegraphed blows by kind (`strike_warn`): the longer the blow, the longer the wind-up. */
export const STRIKES: Record<string, CueRow> = {
  slam: ["windup_l", 1.0, 0.85],
  sweep: ["windup_m", 1.0, 0.8],
  clap: ["windup_m", 1.0, 1.15],
  hunt: ["windup_s", 0.9, 0.9],
  hand: ["windup_m", 0.9, 0.9],
  rain: ["windup_s", 0.7, 0.8],
  pike: ["windup_s", 0.8, 1.0],
  boulder: ["cue_timber", 0.9, 1.1],
  quake: ["cue_earth", 1.0, 1.0],
  fall: ["cue_earth", 0.9, 1.3],
  bolt: ["windup_s", 0.9, 1.3],
  meteor: ["cue_flame", 0.9, 0.8],
};

export interface Cue { sound: string; volume: number; pitch: number }
/** 1 beside the listener, fading to MIN_SHARE at HEARING_PX pixels away. */
export const falloff = (dx: number, dy: number): number => 1 + (MIN_SHARE - 1) * Math.min(1, Math.max(0, Math.hypot(dx, dy) / HEARING_PX));
/** The cue for one runner event (its type, its fields and optional position in px), or null when it has none. */
export function cue(e: { type: string; kind?: string; pos?: { x: number; y: number } | null; [k: string]: any }, listener: [number, number] = [0, 0]): Cue | null {
  const entry = e.type === "strike_warn" ? STRIKES[String(e.kind)] : EVENTS[e.type];
  if (!entry) return null;
  let sound = entry[0];
  const v = VARIANTS[e.type];
  if (v) { const at = Number(e[v[0]] ?? 0); if (at >= 0 && at < v[1].length) sound = v[1][at]; }
  const share = e.pos ? falloff(e.pos.x - listener[0], e.pos.y - listener[1]) : 1;
  return { sound, volume: entry[1] * share, pitch: entry[2] };
}
/** The cue a field boss's yard gives as it wakes: the Hollow Choir sings its first song, so it is announced like the ones after it. */
export function wokeCue(fieldId: string, song: number): Cue | null {
  if (fieldId !== "choir") return null;
  const entry = EVENTS.song_warn;
  return { sound: VARIANTS.song_warn[1][song], volume: entry[1], pitch: entry[2] };
}
/** The cue of god `godId`'s phase `phase` (from 1), or null when the god keeps the shared fight jingle. */
export function phaseCue(godId: string, phase: number): Cue | null {
  const cues = PHASE_CUES[godId] ?? [];
  return phase < 1 || phase > cues.length ? null : { sound: cues[phase - 1], volume: PHASE_VOLUME, pitch: 1 };
}
