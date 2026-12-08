# Bug batch 4, bundle S (rules: Skills, trees, gear, quests)

1. A stat Skill quest now says the number it really asks for ("Reach 3 Strength" where the counter reads 3/3, not "Reach 6 Strength" or "Reach 24 Intelligence"); 30 quest lines fixed in all classes. A test now compares every stat quest's text with its counter.
2. "Equip best" no longer swaps a piece for one with less Defense or Barrier than the worn one (a Wizard lost Barrier 294 for 93 by taking a higher-tier plate of another class). The green "better" arrow and the loot summary arrow follow the same rule. Rule chosen: a replacement must have at least the worn piece's Defense and at least its Barrier; bare slots take anything; the "can wear" checks (stats, weight) are unchanged.
3. The five Cleric Super "Thrift" nodes read "10%% less of the gauge" on screen; now "10% less".
4. Monk node texts that promised more than the node gives: Louder Bell and Hotter Ember said "12% harder", Warmer Smoke said "15% more"; the nodes give 10%. Texts now say 10%.
5. Monk Incense Trail's "Warmer Smoke" ("the steps mend more") raised the embers' damage, not the mend (the Skill has no damage of its own). It now raises the heal by 10% a rank, as its text says.

Files: scripts/game/gear_best.gd, scripts/game/gear_chest.gd, tools/gen_skill_quests.gd (text uses the base requirement), data/skill_quests.json (30 text lines patched by hand: see For others), tools/data/skill_trees/cleric_supers.json, tools/data/skill_trees/monk.json, data/skill_trees.json (regenerated, only these lines changed), tests/test_skill_quests.gd, tests/test_cut_menus.gd, tests/test_skill_upgrades.gd, next/src/game/gear_best.ts (regenerated), goldens next/test/golden/{gear,quests,survivor}.json.gz re-recorded.

## Checks run
test_skill_quests, test_cut_menus, test_skill_upgrades (all passed); `sh next/tools/gen_game.sh` (0 errors); tsc --noEmit clean; vitest test/game 38/38 after re-recording the three goldens. Before re-recording: gear (57 calls), survivor cleric and monk hands, quests differed, all from the text and rule changes above.

## Needs Ricardo
- None needing a decision. (Equip best: if you would rather rank by a single "defense of the class's own kind" number, say so; I kept the simple per-slot rule.)

## For others
- `tools/gen_skill_quests.gd` does not reproduce the committed `data/skill_quests.json` (about 260 lines differ even before my change: different Skills in the ladders). I patched only the 30 stat-quest text lines in the data and fixed the generator's text, so the next regeneration also shows true numbers, but someone should decide which side is current.

## Not checked
- Cooldown wording "N seconds longer" on Gladiator Long Pin, Scholar Sealed Tight, Wizard Deep Freeze and Event Horizon (fx sets a floor of 8 s; the text says 2 s longer, true only if the Skill's base is 6 s).
- Casting every Special and Super in a sim scene to see that each emits a hit, heal, buff, control, projectile or movement: not done. What was checked instead: every tree fx key is read by the code (445 keys, none unread), all gear attribute effects and all 46 set-bonus rules are read by scripts/sim, and set-bonus texts match their numbers.
- Numbers in tree texts that come from status or buff data (durations, "60% longer") were not matched one by one.
