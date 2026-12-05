// Hand-written parts the generated game logic (next/src/game/*.ts, from scripts/game/*.gd) reaches outside itself for:
// file reads (data/skill_trees.json, data/skill_swaps.json), Color, the character roster's slot count, the sprite rig's
// skin count, and the view-side icon helpers (never used by the logic itself, so they throw).
// Call `installGameExternals(readText)` once, after the data resolver (src/gd/data.ts installData) is installed.
import * as G from '../gd/runtime';
import { GAME_CLASSES } from './_registry';
import { RandomNumberGenerator } from './rng';

/** Reads a game file by its res:// path (null when there is none): `fs` in tests and on the server, `fetch` in the browser. */
export type ReadText = (resPath: string) => string | null;

/** Skin tones of art/human/rig.tres (Appearance.from_dict clamps the picked skin to this count). */
export const RIG_SKIN_TONES = 10;
/** CharacterRoster.SLOTS: characters an account holds. */
export const ROSTER_SLOTS = 5;

export function installGameExternals(readText: ReadText): void {
  // The sim reaches the game classes by name (G.ext('CharacterSheet'), G.ext('SkillUpgrades')).
  for (const [name, cls] of Object.entries(GAME_CLASSES)) G.setExternal(name, cls);
  G.setExternal('Color', G.Color);
  G.setExternal('RandomNumberGenerator', { new: () => new RandomNumberGenerator() });
  G.setExternal('OK', 0);
  G.setExternal('CharacterRoster', { SLOTS: ROSTER_SLOTS });
  G.setExternal('FileAccess', {
    file_exists: (p: string) => readText(p) !== null,
    get_file_as_string: (p: string) => readText(p) ?? '',
  });
  // View classes the layout asks one question of: the Marshal is on for everyone (ENABLED_FOR_ALL), the dev tools are off.
  G.setExternal('Marshal', { available: () => true });
  G.setExternal('DevTools', { enabled: () => false });
  // Folders for saves: the web client and the server keep their own storage.
  G.setExternal('DirAccess', { make_dir_recursive_absolute: () => 0 });
  G.setExternal('ProjectSettings', { globalize_path: (p: string) => p });
  const view = (name: string) => new Proxy({}, { get: (_t, fn) => () => { throw new Error(`${name}.${String(fn)} is view-side, not part of the logic port`); } });
  G.setExternal('ItemIcons', view('ItemIcons'));
  G.setExternal('SkillIcons', view('SkillIcons'));
  G.setFixedResource('res://art/human/rig.tres', { skin_tones: new Array(RIG_SKIN_TONES).fill(new G.Color()) });
}
