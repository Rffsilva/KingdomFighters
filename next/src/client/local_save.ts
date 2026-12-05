// The browser's own save for the courtyard, the dungeons and the menus: one `Game` (src/ui/views/game.ts): the character (CharacterSheet),
// the account chest (gold, jewels, the Armory's pieces) and the Kingdom, in localStorage (`kf.menus.save.v1`, written by `game.save()`).
// Local first: the game pays XP, gold and loot here; the server only stores, later. Every mode and every menu share this one save.
import { Game } from "../ui/views/game";

export type Save = Game;

/** A new character: the archetype's fixed kit, the body Skills and starting stats, at `level` (1 to 30). */
export function newGame(archetype: string, level = 1, name = "Hero"): Game {
  const g = Game.fresh(archetype, name);
  g.sheet.level = Math.max(1, Math.min(30, level));
  return g;
}

/** The sheet of `newGame` (kept for callers that only need the character). */
export function newSheet(archetype: string, level = 1, name = "Hero"): any {
  return newGame(archetype, level, name).sheet;
}

export function loadSave(): Game | null {
  return Game.load();
}

export function writeSave(g: Game): void {
  g.save();
}

/** The saved game, or a new one made for `archetype` and `level`. */
export function saveOrNew(archetype: string, level: number): Game {
  return Game.load() ?? newGame(archetype, level);
}
