// What the game knows of its own score (data/audio/score.json, a port of scripts/game/sound_score.gd): the land of every track and the stings
// of a boss's fall, the tunes people play in the world, how far a tune is heard. View side only.
import raw from "../../../data/audio/score.json";

const D = raw as unknown as { lands: Record<string, string>; tracks: Record<string, { land: string; tonic: number; scale: number[] }> };
/** Braziers a land has (a field boss's sting is the god's theme as far as they are lit). */
export const OMENS = 4;
export const LULLABY = "lullaby";

/** The land a track belongs to ("goblin", ... or "" for the Kingdom's own tracks and unknown ones). */
export const landOf = (track: string): string => D.tracks[track]?.land ?? "";
export const lands = (): string[] => Object.keys(D.lands);
export const trackNames = (): string[] => Object.keys(D.tracks);
/** The sting of a boss's fall in `land`: a god's, a field boss's with `lit` braziers burning after it, or a dungeon or Survive boss's. "" for no land. */
export function sting(land: string, god = false, lit = 0): string {
  if (!land) return "";
  if (god) return `fall_god_${land}`;
  if (lit > 0) return `omen_${land}_${Math.min(lit, OMENS)}`;
  return `fall_${land}`;
}
/** The tune a camp's musician plays in `land` ("" when it has none). */
export const campTune = (land: string): string => (land ? `camp_${land}` : "");
/** How loud a tune played at `distance` pixels is heard (1 beside it, 0 from `rangePx` on). */
export function heard(distance: number, rangePx: number): number {
  return Math.pow(Math.min(1, Math.max(0, 1 - distance / Math.max(rangePx, 1))), 1.5);
}
/** A dungeon or Survive boss's own theme (boss_<unit id>), or the shared boss track when it has none. */
export const bossTrack = (unitId: string, tracks: Set<string> | string[] = trackNames()): string => {
  const t = `boss_${unitId}`;
  return (tracks instanceof Set ? tracks.has(t) : tracks.includes(t)) ? t : "boss";
};
