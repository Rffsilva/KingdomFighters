// The page's sound as plain calls, for any module that has no Shell in hand (a menu, a mode, a view): SoundPlayer.sfx / music / fall / tune of
// the Godot game. Every call is safe before the first press (the browser keeps sound locked until then): it only notes what was asked for.
import { noteAudio, pageAudio } from "./audio";
import { SettingsStore, type SettingsValues } from "../ui/views/settings";

/** The Settings sliders as the audio's four buses (Master, Music, Effects, Ambience). */
export const volumesOf = (v: Pick<SettingsValues, "master" | "music" | "effects" | "ambience">) => ({ master: v.master, music: v.music, sfx: v.effects, ambience: v.ambience });

export function sfx(name: string, volume = 1, pitch = 1, delayMs = 0): void { pageAudio().play(name, undefined, volume, pitch, delayMs); }
/** A sound at a place in the world (px). */
export function sfxAt(name: string, at: [number, number], volume = 1): void { pageAudio().play(name, at, volume); }
/** A boss's fall: the music is cut, the sting plays alone, the track comes back after it. */
export function fall(sting: string): void { void pageAudio().playFall(sting); }
export function tune(name: string, volume: number): void { pageAudio().playTune(name, volume); }
export function duckMusic(seconds: number): void { pageAudio().duckMusic(seconds); }
export { noteAudio };

/** The first press of a page that has no Shell (the title, the menus, Online): unlock sound, load the bank and play the page's track. */
export function menuAudio(track: string): void {
  const a = pageAudio();
  try { a.setVolumes(volumesOf(new SettingsStore().values)); } catch { /* the defaults */ }
  void a.loadBank().catch(() => {});
  void a.playMusic(track).catch(() => {});
  const unlock = () => { a.unlock(); void a.playMusic(track).catch(() => {}); };
  addEventListener("keydown", unlock, { once: true });
  addEventListener("pointerdown", unlock, { once: true });
  document.addEventListener("visibilitychange", () => a.setHidden(document.hidden));
}
