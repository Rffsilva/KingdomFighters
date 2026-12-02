# Trinity stats: calibration (no diminishing returns, 2026-12-02)

Made by `tools/trinity_calibration.gd` (`godot --headless --path . --script res://tools/trinity_calibration.gd`): for every level 30 preset and every level 1 archetype starter, the **Combo's first hit** and the **strongest Skill's hit** (`CombatSim.hit_damage_milli`, before armor, in damage points, boosted Skill rules as in the game). Design: [roles-and-stats.md](../design/roles-and-stats.md). Numbers **Proposed**.

## The numbers picked

| Knob | Value | Where |
|---|---|---|
| Effective points | raw points (no diminishing returns) | `StatRules.effective_milli` |
| Pure action rate (one school) | **40** tenths of a percent a point (+4% a point) | `school_damage_tenths_per_point` |
| Hybrid action rate (two stats added) | **25** tenths of a percent a point (+2.5% a point) | `hybrid_damage_tenths_per_point` |
| Hybrid base | **143**% | `hybrid_base_percent` |
| Precision amplifier, Strength poise, Intelligence cooldown cut | unchanged (15 / 1 / 3) | `StatRules` |

A hybrid action is a hybrid weapon's own moves (a weapon with two types) or a Skill with two nonzero requirements. Pure: x(1 + 0.04 p). Hybrid: x1.43 (1 + 0.025 (A + B)). At 60 points in all hybrid is x3.575 and pure x3.4 (hybrid ahead), at 100 both are x5.0, at 120 pure x5.8 and hybrid x5.72 (pure ahead).

**The spec's units.** The spec gave 40 and 25 as 0.40% and 0.25% a point and a hybrid base of 112 (pure 120 points x1.48). The rule's field has always been tenths of a percent *per point in the build's units* (47 was +4.7% a point, which is what makes damage grow about 6 times from level 1 to 30), so 40 and 25 are used as written, +4% and +2.5% a point. At that scale a 112 base would make a hybrid weaker than a pure build from 10 points on, so the base is 143, which gives the spec's intended shape (hybrid ahead below about 100 points, behind above). If the spec really meant 0.40% a point, damage would grow 1.5 times over the whole game and every enemy level would outgrow the player.

## What was regenerated

- `tools/gen_gear_tiers.py` keeps the old model (diminishing returns, per-weapon weights) frozen as the *reference* it solves the tiers from, and solves each weapon's base damage to the new pure or hybrid formula (a weapon with two types is hybrid); `FAMILY_FIT` trims were re-solved per family against the table's reference (the level 30 numbers of main before this change).
- Skills: each strongest Skill's own damage (or damage percent) was re-solved the same way (`boulder_toss`, `magic_missile`, `skirmish_throw`, `chains_of_penance`, `reaping_hook`, `reaping_gale`, `falling_star`, `wraith_thrust`, `time_warp`, `war_stomp`, `arcane_nova`, `divine_resurrection`, `morning_star_crush`, `heartwood_slam`, `absolute_zero`, `thunderclap_palm`, `knifepoint_rush`, `oak_bash`, `arrow_eclipse` and a few level 1 ones). The hybrid Skills that had been grown by one stat were the furthest off (`time_warp` +54%, `absolute_zero` +90%, `thunderclap_palm` +67%); a Melee Skill of a hybrid weapon (`heartwood_slam`, `morning_star_crush`, `oak_bash`) lost its weapon's hybrid base and went up.

## Before and after

"Before" is main just before this change (the reference); damage points (x1), boosted, before armor. "Outside" = the Combo or the Skill more than 10% off.

| Level | Preset | Combo before | Combo after | % | Strongest Skill | Skill before | Skill after | % | |
|---|---|---|---|---|---|---|---|---|---|
| L30 | Barbarian Hammer | 100.6 | 99.5 | -1% | boulder_toss | 424.5 | 461.9 | +9% |  |
| L30 | Wizard Wand | 98.1 | 105.0 | +7% | magic_missile | 261.5 | 262.5 | +0% |  |
| L30 | Ranger Knives | 73.4 | 93.7 | +28% | skirmish_throw | 244.8 | 260.4 | +6% | outside |
| L30 | Cleric Lash | 75.6 | 90.2 | +19% | chains_of_penance | 412.5 | 410.0 | -1% | outside |
| L30 | Gladiator Halberd | 133.4 | 131.5 | -1% | reaping_hook | 333.6 | 328.9 | -1% |  |
| L30 | Crusader Morning Star | 92.4 | 89.2 | -3% | falling_star | 219.4 | 223.1 | +2% |  |
| L30 | Druid Spear | 102.9 | 102.2 | -1% | boulder_toss | 330.8 | 314.6 | -5% |  |
| L30 | Assassin Spellblade | 44.1 | 45.0 | +2% | wraith_thrust | 578.4 | 584.8 | +1% |  |
| L30 | Scholar Codex | 54.7 | 55.1 | +1% | time_warp | 1304.9 | 1356.7 | +4% |  |
| L30 | Monk Scythe | 84.4 | 81.4 | -4% | reaping_gale | 478.5 | 474.8 | -1% |  |
| L30 | Barbarian Maul | 119.9 | 123.1 | +3% | war_stomp | 220.9 | 217.2 | -2% |  |
| L30 | Wizard Staff | 68.8 | 82.0 | +19% | arcane_nova | 876.6 | 881.5 | +1% | outside |
| L30 | Ranger Bow | 65.3 | 83.3 | +28% | skirmish_throw | 224.4 | 234.3 | +4% | outside |
| L30 | Cleric Sceptre | 89.4 | 98.4 | +10% | divine_resurrection | 3489.1 | 3505.5 | +0% | outside |
| L30 | Gladiator Axe | 94.1 | 97.0 | +3% | reaping_hook | 262.8 | 286.5 | +9% |  |
| L30 | Crusader Flail | 104.7 | 108.3 | +3% | morning_star_crush | 940.1 | 943.0 | +0% |  |
| L30 | Druid Cudgel | 133.3 | 133.7 | +0% | heartwood_slam | 702.1 | 701.5 | -0% |  |
| L30 | Assassin Kris | 76.3 | 73.1 | -4% | absolute_zero | 228.3 | 228.5 | +0% |  |
| L30 | Scholar Scroll | 67.4 | 70.8 | +5% | time_warp | 1386.5 | 1376.4 | -1% |  |
| L30 | Monk Wraps | 74.6 | 71.4 | -4% | thunderclap_palm | 1052.9 | 1048.9 | -0% |  |
| L1 | Assassin | 6.9 | 6.6 | -4% | knifepoint_rush | 31.5 | 30.9 | -2% |  |
| L1 | Barbarian | 10.3 | 9.9 | -3% | stone_fling | 44.9 | 43.4 | -3% |  |
| L1 | Cleric | 10.3 | 9.9 | -3% | iron_body | 38.5 | 40.3 | +5% |  |
| L1 | Crusader | 10.3 | 9.9 | -4% | ember_censer | 34.2 | 33.6 | -2% |  |
| L1 | Druid | 12.6 | 13.2 | +5% | oak_bash | 59.9 | 61.6 | +3% |  |
| L1 | Gladiator | 17.2 | 16.5 | -4% | iron_body (was arena_rush) | 40.1 | 36.5 | -9% |  |
| L1 | Monk | 13.7 | 13.2 | -4% | temple_bell | 45.8 | 45.0 | -2% |  |
| L1 | Ranger | 9.1 | 8.8 | -3% | spirit_cannon | 22.6 | 21.9 | -3% |  |
| L1 | Scholar | 9.1 | 8.2 | -10% | ink_bolt | 71.3 | 70.0 | -2% |  |
| L1 | Wizard | 16.7 | 14.9 | -11% | arcane_bolt | 48.1 | 46.5 | -3% | outside |

outside 6 of 30.

## Rows still outside, and why

- **Ranger Knives and Bow Combo (+28%)**, **Wizard Staff (+19%)**, **Cleric Lash (+19%)**, **Cleric Sceptre (+10%)**: the whole-point base ladder (each tier at least a point above the one below, tier 1 fixed by the level 1 starter) cannot go lower. At 180 raw points a pure stat grows damage x8.2 where the old, diminished points gave x6.9, so the ladder's floor sits about a fifth above the reference. A pure rate near 34 would close all of them; the spec's 40 was kept. The Lash is an off hand weapon built on its own ladder.
- **Level 1 Wizard Combo (-11%)**: the Wand's tier 1 base cannot rise without lifting the level 30 Wand, which sits on the same ladder plateau.
- The level 1 Skill rows are not in the spec's target; all are within 10% anyway.

## Rerun

`godot --headless --path . --script res://tools/trinity_calibration.gd` prints one line per preset. To change a rate: edit `scripts/sim/stat_rules.gd`, run `python3 tools/gen_gear_tiers.py` (it reads the rates), run the tool again.
