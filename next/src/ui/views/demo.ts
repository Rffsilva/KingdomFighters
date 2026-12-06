// A lived-in save for the dev gallery and the tests: a fresh character of a class, a few pieces of every slot in the Armory
// (some of them beyond what it can wear yet), jewels, gold, a Kingdom with a treasury and a queue, some Skill XP.
import * as G from "../../gd/runtime";
import { Game } from "./game";
import { SkillUpgrades } from "../../game/skill_upgrades";
import { CharacterSheet } from "../../game/character_sheet";

export function demoGame(archetype = "cleric", seed = 7): Game {
  const g = Game.fresh(archetype, "Ashgrove");
  g.persist = false;
  const s = g.sheet;
  g.clock = () => 1800000000;
  // Level 14 with its points spent evenly on the class's stats, some Skill XP on what it knows.
  s.level = 14;
  const rec: number[] = g.archetype.recommended_stats?.length ? g.archetype.recommended_stats : [1, 1, 1, 1, 0, 0];
  const owed = s.stat_points_owed(g.rules);
  const total = rec.reduce((a: number, b: number) => a + b, 0) || 1;
  for (let i = 0; i < rec.length; i++) s.stats[i] += Math.floor((owed * rec[i]) / total);
  for (const sk of [...s.specials, ...s.supers]) s.add_skill_xp(sk.data_path(), SkillUpgrades.xp_at(3 + ((seed + sk.startup) % 8)));
  // Armory: every fourth piece of the catalog that is this class's armor type or any weapon of its family, rarities mixed.
  const cat = g.catalog;
  let n = 0;
  for (const a of cat.armor) if (a && n < 14 && (a.armor_type === s.armor[0]?.armor_type) && !s.armor.includes(a)) { g.addToArmory(a, (n + seed) % 3); n++; }
  let w = 0;
  for (const a of cat.weapons) if (a && w < 6 && a.school === s.weapons[0]?.school && a !== s.weapons[0]) { g.addToArmory(a, w % 3); w++; }
  g.chest.gold = 8420;
  g.chest.jewels = [3, 1, 0, 2, 0];
  const k = g.kingdom;
  k.add_renown(4200, g.kingdomConfig);
  k.give(g.who, 12000, g.clock(), g.kingdomConfig);
  for (const [id, lvl] of [["keep", 5], ["farm", 3], ["lumber_camp", 3], ["quarry", 2], ["storehouse", 6], ["barracks", 4], ["walls", 4]] as const) k.buildings.set(id, lvl);
  k.settle(g.clock(), g.castleConfig);
  k.add_goods(g.who, G.dict([["timber", 5000], ["stone", 4000], ["food", 300]]), g.clock(), g.castleConfig);
  k.order_castle(g.who, "barracks", g.clock(), g.kingdomConfig, g.castleConfig);
  return g;
}
export { CharacterSheet };
