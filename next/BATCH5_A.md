# Bug batch 5, bundle A: Skills and gear rules

Found by casting every Special and Super of all ten classes at dummies and an ally in the generated sim, baking every tree node
and capstone against its parent (a node whose bake is identical is dead), and wearing every cut at 1, 2 and 4 pieces. Tests:
`next/test/game/batch5_a.test.ts` and `tests/test_batch5_a.gd`. Rule changes go through `scripts/sim` and `scripts/game`, then
`npm run sim:gen`, `npm run game:gen`, `npm run data`; goldens re-recorded: `skills_051`, `baked_029`, `baked_031`, `baked_069`.

## Fixed

1. Assassinate did no damage to any enemy closer than 160 px: the dash passed through the enemy and the blade swung after it, into empty air. The blade is now out while the dash runs, so it cuts the enemy on the way (same damage, same total time). `data/specials/assassinate.tres`, `tools/skill_pools/assassin.py`.
2. Final Contract (Super) did the same for every enemy closer than 200 px, so the contract was never set on it. Same fix. `data/supers/final_contract.tres`, `tools/skill_pools/assassin.py`.
3. Bell Vault ("slicing through everyone in the way") only cut enemies 160 px or more ahead; the ones it vaulted over were not hit. The slice is now out for the whole vault. `data/specials/scythe_vault.tres`, `tools/skill_pools/monk.py`.
4. Migration (Stampede capstone, "the herd runs two more times without you") ran the herd again from where the charge ended, so the enemies it had just trampled were behind it and the two reruns hit almost nothing. The reruns now set off from where the first herd set off. `scripts/sim/combat_sim.gd`, `scripts/sim/action_data.gd`, `scripts/game/skill_upgrades.gd`.
5. Long Trail on Lightwing Dash ("the trail lasts 25% longer a rank") changed nothing; it now lengthens the trail like every other trail Skill's node. `tools/data/skill_trees_hand.json`, `data/skill_trees.json`.
6. Armor attributes (Vitality, Mana Font, Wellspring, Regrowth, Fleetfoot, Menace's armor share and the like) still worked on a piece worn short of its stat requirement (after a stat reset), although defense, Barrier, Health and the cuts give nothing then. Attributes now follow the same rule. `scripts/sim/fighter_stats.gd`.
7. The Shepherd, Chaplain, Cantor and Abbot 2-piece bonus ("Specials that heal cost 10% less Mana") ignored a Special whose healing sits in its second part, its trail tile or the zone it leaves (Iron March, Bell Vault and the like). It looks into those parts now. `scripts/sim/combat_sim.gd`.
8. Five Skill cards promised "cheaper costs" or "cheaper Skills" that no buff gives (Blessed Armor, Nightfall Execution, Lightning Dash, Whirling Reap; the cost key was left over from the Stamina days and the generator ignores it). The words are gone. `data/specials/blessed_armor.tres`, `data/supers/nightfall_execution.tres`, `data/specials/lightning_dash.tres`, `data/specials/whirling_reap.tres`, `tools/skill_pools/crusader.py`.
9. Thousand Needles ("eight times"), Prism Lance ("four times") and Hunter's Verdict ("Five fast shots") promised hit counts the projectile cannot land: it flies on through a normal-sized enemy after two or three hits. The cards say "again and again", "more than once" and "a burst of fast shots". `data/specials/thousand_needles.tres`, `data/specials/prism_lance.tres`, `data/supers/hunters_verdict.tres`, `tools/skill_pools/ranger.py`, `tools/skill_pools/wizard.py`.

## For others (not fixed: needs a design call or is outside the bundle)

- Damage nodes that round to nothing: Skills with a base damage of 1 to 5 get `_pct(damage, 10)` equal to the old number, so a rank costs a point and adds nothing. 11 nodes change nothing at rank 1 (Shadow Clones Power, Consecrate Power, Burning Ground Hard, Ember Motes Hot, Frost Circle Bite, Flame Stride Hot (trail damage), Gravity Well Heavy, Black Hole Deep, Fire Carpet Hot, Owl Parliament Keen, Blizzard Cold) and 16 more change nothing at rank 2 (Shadow Cat, Viper Nest, Lightwing Dash Power, Wolf Companion, Thorn Carpet, Swarm of Wasps, Thousand Prayers, Page Wisp, Warding Word Sharp and Kind, Margin Notes, Familiar Tome, Burning Familiar, Owl Parliament Court, Bullet Hell, Spirit Owl). The fix is a finer damage unit (a percent field the sim multiplies in for Magic and Holy Skills), which moves every golden: left for a design call.
- Bell Vault's "Loud" node ("the bell's light mends 15% more a rank") changes nothing: the heal lives in the zone tile (`heal_pulse` 4, an integer), the Skill's own heal is 0. Same rounding family.
- Arena Quake (Gladiator Super) has four plain nodes where every other Super has three.
- Hunter's Verdict as a whole does a small fraction of the damage of the other 1-bar Supers (about 400 against 5000 on five dummies; two hits of the five land); the card is fixed, the balance is not.
- About 90 capstones act only through taunts, guards, Shades, statuses or weapon hits that a dummy cannot show (Barbarian, Assassin, Cleric Supers, Crusader, Druid, Gladiator and Monk trees); their fx keys are all read by the sim and change the baked Skill, but they were not played against a monster.

## Not checked

- Every cut's rule was proven at 1, 2 and 4 pieces for its numbers (30 cuts, no mismatch with `tools/data/cuts.json`), but only the Barbarian, Wizard, Ranger, Gladiator, Crusader and Druid rule files were read against their card text; the Scholar, Monk and Assassin rules were read lightly.
- The twelve attributes were read in the sim (all consumers found, Surge, Menace and Haste units checked), not run one by one through a fight.
- Skills of the parked six hybrids were cast at level 30 on the class preset's weapon only, not on every weapon of the family.
