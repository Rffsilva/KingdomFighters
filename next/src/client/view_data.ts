// The art-side data every view module reads: the effect looks (art/style/effects.tres), the rig (art/human/rig.tres) and the sound map
// (data/audio/sound_map.tres), as the raw JSON `tools/export_data.gd` wrote. boot.ts installs it once; nothing in the sim reads it.
import type { LooksData, RigData } from "./icons";
import type { SoundData } from "./sound_director";

export interface ViewData {
  looks: LooksData & SoundData["looks"] & { reach_shapes: Record<string, string>; status_types: Record<string, string>; super_stages: Record<string, string> };
  rig: RigData & Record<string, any>;
  soundMap: SoundData["map"];
  /** art/style/races.tres: each race's looks (hunch, skitter, arm carriage, scales). */
  races: any[];
  /** data/boss_builds.json: stances, builds, race fighter frames. */
  builds: any | null;
}
let installed: ViewData | null = null;
/** art/style/kingdom.tres as exported (colors as {"$color": "#rrggbbaa"}): the courtyard painter's palette. */
let styleRaw: any = null;
export const kingdomStyle = (): any => styleRaw;

export function installViewData(res: Record<string, any>, text?: Record<string, string>): void {
  styleRaw = res["art/style/kingdom.tres"] ?? null;
  const looks = res["art/style/effects.tres"], rig = res["art/human/rig.tres"], soundMap = res["data/audio/sound_map.tres"];
  const races = res["art/style/races.tres"]?.looks ?? [];
  const raw = text?.["res://data/boss_builds.json"];
  installed = looks && rig && soundMap ? { looks, rig, soundMap, races, builds: raw ? JSON.parse(raw) : null } : null;
}
export const viewData = (): ViewData | null => installed;
export const soundData = (): SoundData | null => (installed ? { map: installed.soundMap, looks: installed.looks } : null);
