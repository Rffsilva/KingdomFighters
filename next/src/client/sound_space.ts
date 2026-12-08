// The space of each place (data/audio/spaces.json, a port of scripts/game/sound_space.gd): what a sound does after it is made, in a crypt,
// a cavern, on a mountain side or an open moor: echoes (the same sound again, later and quieter) and a baked tail (audio/space/<space>_low.ogg
// under blows, <space>_ring.ogg under steel). Pure data in, a plan out; GameAudio plays it. View side only.
import raw from "../../../data/audio/spaces.json";

interface Tail { seconds: number; low_db: number; ring_db: number }
interface Space { taps?: [number, number][]; tail: Tail | null }
interface SpaceData { tail_rms_db: number; source_ref_db: number; carry: Record<string, number>; ring: string[]; spaces: Record<string, Space>; beds: Record<string, string>; regions: Record<string, string>; arena: string; open: string }
const D = raw as unknown as SpaceData;

/** A sound quieter than this (after its carry) wakes no echo and no tail. */
export const MIN_VOLUME = 0.2;
const dbToLinear = (db: number) => Math.pow(10, db / 20);

export const spaceNames = (): string[] => Object.keys(D.spaces);
/** The space an ambience bed's place has ("" for none: the menus and the training grounds are dry). */
export const spaceForBed = (bed: string): string => D.beds[bed] ?? "";
/** The space of an open world region: a god's arena is a hall, a land has its own (or open ground). */
export const spaceForRegion = (region: string, isArena: boolean): string => (isArena ? D.arena : D.regions[region] ?? D.open);
/** Open ground with nothing near (a Survivor run's field). */
export const spaceOpen = (): string => D.open;

/** How much a sound excites a room: the longest start of its name in `carry` decides (0: not at all). */
export function carryOf(sound: string): number {
  let best = "";
  for (const p of Object.keys(D.carry)) if (sound.startsWith(p) && p.length > best.length) best = p;
  return best ? D.carry[best] : 0;
}
/** Whether a sound's tail is the ringing one (steel) and not the room's body. */
export const rings = (sound: string): boolean => D.ring.some((p) => sound.startsWith(p));
/** The name of the tail a sound gets in a space (a file in audio/space/), "" when the space has none. */
export function tailOf(space: string, sound: string): string {
  const sp = D.spaces[space];
  if (!sp || !sp.tail) return "";
  return `${space}_${rings(sound) ? "ring" : "low"}`;
}

export interface SpacePlan { echoes: [number, number][]; tail: string; tailVolume: number }
/** What a sound played at `volume` does in `space`: `echoes` (each [milliseconds later, volume]) and the `tail` to play under it. */
export function plan(space: string, sound: string, volume: number): SpacePlan {
  const out: SpacePlan = { echoes: [], tail: "", tailVolume: 0 };
  const sp = D.spaces[space];
  if (!sp) return out;
  const level = volume * carryOf(sound);
  if (level < MIN_VOLUME) return out;
  for (const [ms, db] of sp.taps ?? []) out.echoes.push([ms, level * dbToLinear(db)]);
  const tail = tailOf(space, sound);
  if (tail && sp.tail) {
    const db = rings(sound) ? sp.tail.ring_db : sp.tail.low_db;
    out.tail = tail;
    out.tailVolume = level * dbToLinear(db + D.source_ref_db - D.tail_rms_db);
  }
  return out;
}
/** Every tail file the spaces name (for the test and the build). */
export function tailFiles(): string[] {
  return Object.entries(D.spaces).flatMap(([n, s]) => (s.tail ? [`${n}_low`, `${n}_ring`] : []));
}
