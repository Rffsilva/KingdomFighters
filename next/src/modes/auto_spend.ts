// Auto-spend (the sheet's `auto_spend` switch, characters_screen.gd `_auto_spend`): the stat points a fighter owes go on the recommended build.
import { RecommendedBuild } from "../game/recommended_build";
import { CharacterSheet } from "../game/character_sheet";
import { AccountVault } from "../game/account_vault";

/** The stat points `owed` placed on top of `stats` by the archetype's recommended weights. */
export function recommendedSpread(sheet: any, stats: number[], owed: number): number[] {
  return [...RecommendedBuild.spread(stats, owed, RecommendedBuild.weights(sheet.archetype))].map(Number);
}

/** The points a fighter owes go on the recommended build (and count as picked). Returns how many were spent; 0 when there is nothing to spend. */
export function autoSpendOwed(sheet: any, rules: any = AccountVault.rules()): number {
  const owed = Number(sheet.stat_points_owed(rules));
  if (owed <= 0) return 0;
  const add = recommendedSpread(sheet, [...sheet.stats].map(Number), owed);
  for (let k = 0; k < add.length; k++) sheet.stats[k] += add[k];
  sheet.picked_level = -1;
  return owed;
}

/** After a level was gained: spends the new points when the switch is on. Returns how many (0 with the switch off). */
export function autoSpendOnLevel(sheet: any, levels: number): number {
  return levels > 0 && sheet.auto_spend ? autoSpendOwed(sheet) : 0;
}

export const pointsAt = (level: number, rules: any): number => Number(CharacterSheet.points_at(level, rules));

/** The build's name for the Auto-spend line ("Crusader"; "balanced" when the fighter has no class). */
export function archetypeName(sheet: any): string {
  const a = RecommendedBuild.ARCHETYPES.find(sheet.archetype);
  return a ? String(a.display_name) : "balanced";
}
