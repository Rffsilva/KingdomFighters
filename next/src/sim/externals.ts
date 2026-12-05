// Hand-written: the few classes the sim calls that live outside scripts/sim (the game's logic classes), registered
// where the generated code looks them up (G.ext). Keep each one a faithful port of the GDScript it names.
import * as G from '../gd/runtime';

// scripts/game/character_sheet.gd: armor_weight, weapon_weight, fit_armor (the rest of CharacterSheet is the menus' side).
const armor_weight = (pieces: any[]): number => {
  let total = 0;
  for (const piece of pieces) if (piece) total += piece.weight;
  return total;
};
G.setExternal('CharacterSheet', {
  armor_weight,
  weapon_weight: (s: any): number => (s.weapon != null ? s.weapon.weight : 0),
  fit_armor: (pieces: any[], capacity: number): any[] => {
    const out = pieces.slice();
    for (let k = 0; k < out.length; k++) {
      if (armor_weight(out) <= capacity) break;
      out[k] = null;
    }
    return out;
  },
});
