# Set bonuses of nine classes and the 38 uniques by play style   Status: Go from Ricardo 2026-12-04 ("finish all that is ongoing. I trust your judgment")   Size: L, 4 children

Gear review steps 4 and 5 (design: https://claude.ai/artifact/VTaHibYpjXUMYaSffp8Kya). Numbers are **Proposed**. Built on cuts (PR #1112; skill `create-gear-cut`; the Cleric's six bonuses in `tools/data/cuts.json`, `GearCuts`, `tests/test_cuts.gd` are the pattern). A release follows tonight: build what is listed, keep every rule small, and when a rule cannot be built cleanly on what the sim has, build the nearest plain rule and say so in the report.

## Step 4: set bonuses (2 pieces = a plain number, 4 pieces = one small rule)
| Cut | 2 pieces | 4 pieces |
|---|---|---|
| barbarian wall | +10% threat | each enemy attacking you cuts the damage you take by 3%, up to 15% |
| barbarian reaver | +8% Melee damage | your hits on Bleeding enemies heal you for 3% of the damage |
| barbarian quake | control lasts 15% longer | your ground Skills leave cracked ground for 3 s that slows |
| ranger hunter | +8% damage to your Marked target | a Marked enemy that dies gives back 15 Mana and passes its Mark to the nearest enemy |
| ranger volley | +8% Ranged damage | every third shot Skill fires one more shot at half damage |
| ranger trapper | traps and zones last 15% longer | enemies in your traps take 10% more damage from everyone |
| wizard fire | +8% Spell damage | a Burning enemy that dies spreads Burning to enemies near it |
| wizard frost_force | Slows and Roots last 15% longer | hitting a Slowed or Rooted enemy gives you Barrier worth 5% of your Health, once every 4 s |
| wizard summoner | summons have 15% more Health | one more familiar can be out at once |
| druid beast | +10% threat | while shaped you regain 1% Health a second |
| druid grove | zones last 15% longer | enemies you Root take 10% more damage from everyone |
| druid wild | +6% Melee and Spell damage | a Melee hit makes your next Spell hit 15% harder, and a Spell the next Melee hit |
| crusader templar | +10% threat | a Block gives allies near you 5% less damage taken for 4 s |
| crusader chaplain | heals cost 10% less Mana | healing an ally heals you for a quarter of it |
| crusader zeal | +6% Melee and Incantation damage | a Melee hit makes your next heal 15% stronger, and a heal the next Melee hit |
| gladiator champion | +10% threat | an enemy you Challenge or taunt deals 10% less damage to you |
| gladiator skirmisher | +8% Ranged damage | a thrown hit on a Marked enemy gives back a dodge's Stamina, once every 8 s |
| gladiator showman | +6% Melee and Ranged damage | a Melee hit on an enemy you hit with a throw in the last 4 s deals 15% more |
| assassin blade | +8% damage to your Marked target | your first hit on a new target deals 20% more |
| assassin shadow | Slows last 15% longer | enemies you Slow deal 8% less damage |
| assassin phantom | Shades deal 15% more damage | Shades stay 2 s longer |
| scholar sage | +8% Spell damage | enemies standing in your glyphs take 10% more Spell damage |
| scholar cantor | heals cost 10% less Mana | a heal leaves a 3 s mend worth 20% of it |
| scholar illuminator | familiars have 15% more Health | a familiar's heal also burns the nearest enemy for half of it |
| monk reaper | +8% damage to your Marked target | a scythe arc that hits 3 or more enemies gives back 10 Mana |
| monk abbot | heals cost 10% less Mana | allies you heal take 5% less damage for 4 s |
| monk wheel | +6% damage and healing | the Mark of Life heals 20% more |

Where there is no hook for a summon's Health, the 2 piece bonus raises the Summons line by 15% instead (say so in the bonus text). Every value lives in `tools/data/cuts.json` (`bonus_two`, `bonus_four`: rule id, values, text), written by `tools/gen_cuts.py`; rule ids are class-prefixed (`barbarian_wall_guard`); reuse the Cleric's ids where the rule is the same (`heal_mana_discount`, the control line). Sim code for a class's rules goes in that class's rules file (`scripts/sim/<class>_rules.gd` where one exists, else a new `scripts/sim/cut_rules_<class>.gd`) with one-line hooks in `combat_sim.gd`; integer math; same rule for every fighter; new state on `FighterState` copyable by `StateUtil`, class-prefixed, added to the checksum. Bonus text shows on the Character panel and the cut card through the existing view (no menu work). One test file a class: `tests/test_cut_sets_<class>.gd`, a check for each of its six bonuses (on and off at 1 / 2 / 4 pieces).

## Step 5: uniques (cut for all 38; effect per the Change column)
Cuts go in through `tools/gen_boss_uniques.py` (`data/loot/uniques.tres`), as the Cleric's five did; a weapon unique carries no cut (skip it). "Keep" = effect untouched, text checked for stale words (stagger, parry, Stamina, invulnerable frames, Ultimate, "pushed or staggered" in the generator).
- barbarian: Ribcage of the Bone King wall keep; Skullbanner Helm wall keep; Throk's Bloodmaul reaver keep; Boulderchin's Rockhide Greaves quake **rework**: a control Skill that hits gives you Rockhide for 4 s, 20% less damage taken.
- ranger: Cinder Quill Gloves hunter **rework**: hits on your Marked target set it alight, no chance roll; Helm of Bombardment volley keep; Hakka's Feast Plate volley keep; Wyrmwing Mantle trapper **rework**: the longer Dodge stays, and you drop a snare where you took off.
- wizard: Cinderwick's Ledger fire keep; Ashen Step Boots fire keep, the text loses "invulnerable frames"; Hexmaster's Focus frost_force keep; Choirmaster's Mantle summoner **rework**: each familiar out makes your Specials hit harder.
- druid: Mossback Bark Greaves beast keep; Forgelord's Hammer beast **rework**: a hit you take loses half the Heat, not all; Cartographer's Inked Vestments grove keep; Sky-Father's Crown wild keep.
- crusader: Aegis of the Grave Knight templar keep; Siegebreaker Greaves templar keep **plus** rammed enemies turn on you (threat); Knell's Tolling Gauntlets chaplain **rework** to Passing Bell: healing an ally under 30% Health slows the enemies near them; Magistrate's Ashen Helm zeal keep.
- gladiator: Warden's Chainhook champion keep **plus** the hooked enemy turns on you; Cleaver-Twin's Gauntlets champion keep; Marrow's Plume skirmisher keep; Crown of Nails showman keep; Axel's Reforged Greaves showman **rework**: a hit you take loses half the stacks, a throw keeps them alive.
- assassin: Bogrot Gauntlets blade keep; Greasetooth's Slick Apron blade **rework**: no chance roll, the first enemy to hit you in melee slips and your next hit on it deals 20% more, rests 6 s; Bracers of the Ice Troll shadow keep; Veil of the Hollow Queen phantom **rework**: a Shade you have out takes the hit for you and fades.
- scholar: Gloves of the Grasping Dead sage keep; Stalagmaw's Cave-In Greaves sage keep; Wyrm-Priest's Venom Vestment cantor **rework**: a heal also lifts one status from the ally and gives back some Mana, with a rest; Bonecaller's Skullmask illuminator keep.
- monk: Drakeheel Greaves reaper keep; Stormcaller's Wraps reaper keep; Red Maw Gauntlets reaper keep, the text loses "gives no counter"; Ulgrim's Cairn Gauntlets abbot **rework**: each heal you give stacks a stone on that ally, each stone cutting the damage they take; Gloves of the Ash Contract wheel keep **plus** the mend also goes to the weakest ally near you.

A unique that is a weapon in the data keeps its effect and gets no cut. Tests: `tests/test_unique_cuts.gd` (every armor unique has a cut of its class; each reworked effect).

## Breakdown
| Bundle | Model | Output |
|---|---|---|
| S1 | Sonnet | set bonuses: barbarian, ranger, wizard |
| S2 | Sonnet | set bonuses: druid, crusader, gladiator |
| S3 | Sonnet | set bonuses: assassin, scholar, monk |
| U | Sonnet | step 5, all of it |
Parent: merges, `equipment-and-loot.md`, status, to-do, tests_for_changes, PR, merge.
