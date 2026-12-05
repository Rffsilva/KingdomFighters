// The art-side data every view module reads: the effect looks (art/style/effects.tres), the rig (art/human/rig.tres) and the sound map
// (data/audio/sound_map.tres), as the raw JSON `tools/export_data.gd` wrote. boot.ts installs it once; nothing in the sim reads it.
import type { LooksData, RigData } from "./icons";
import type { SoundData } from "./sound_director";

export interface ViewData {
  looks: LooksData & SoundData["looks"] & { reach_shapes: Record<string, string>; status_types: Record<string, string>; super_stages: Record<string, string> };
  rig: RigData & Record<string, any>;
  soundMap: SoundData["map"];
}
let installed: ViewData | null = null;

export function installViewData(res: Record<string, any>): void {
  const looks = res["art/style/effects.tres"], rig = res["art/human/rig.tres"], soundMap = res["data/audio/sound_map.tres"];
  installed = looks && rig && soundMap ? { looks, rig, soundMap } : null;
}
export const viewData = (): ViewData | null => installed;
export const soundData = (): SoundData | null => (installed ? { map: installed.soundMap, looks: installed.looks } : null);
