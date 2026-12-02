# Trinity stats: calibration (no diminishing returns, 2026-12-02)

Made by `tools/trinity_calibration.gd` (`godot --headless --path . --script res://tools/trinity_calibration.gd`): for every level 30 preset and every level 1 archetype starter, the **Combo's first hit** and the **strongest Skill's hit** (`CombatSim.hit_damage_milli`, before armor, in damage points, boosted Skill rules as in the game). Design: [roles-and-stats.md](../design/roles-and-stats.md). Numbers **Proposed**.

## The numbers picked

| Knob | Value | Where |
|---|---|---|
| Effective points | raw points (no diminishing returns) | `StatRules.effective_milli` |
| Pure action rate (one school) | **34** tenths of a percent a point (+3.4% a point) | `school_damage_tenths_per_point` |
| Hybrid action rate (two stats added) | **25** tenths of a percent a point (+2.5% a point) | `hybrid_damage_tenths_per_point` |
| Hybrid base | **126**% | `hybrid_base_percent` |
| Precision amplifier, Strength poise, Intelligence cooldown cut | unchanged (15 / 1 / 3) | `StatRules` |

A hybrid action is a hybrid weapon's own moves (a weapon with two types) or a Skill with two nonzero requirements. Pure: x(1 + 0.034 p). Hybrid: x1.26 (1 + 0.025 (A + B)). At 60 points in all hybrid is x3.15 and pure x3.04 (hybrid ahead), at 100 pure x4.4 and hybrid x4.41, at 120 pure x5.08 and hybrid x5.04 (pure ahead). They cross at about 104 points.

**The spec's units.** (Ricardo cut the pure rate from 40 to 34 on 2026-12-02, which re-solved the hybrid base from 143 to 126; the text below is from the 40 / 143 round.) The spec gave 40 and 25 as 0.40% and 0.25% a point and a hybrid base of 112 (pure 120 points x1.48). The rule's field has always been tenths of a percent *per point in the build's units* (47 was +4.7% a point, which is what makes damage grow about 6 times from level 1 to 30), so 40 and 25 are used as written, +4% and +2.5% a point. At that scale a 112 base would make a hybrid weaker than a pure build from 10 points on, so the base is 143, which gives the spec's intended shape (hybrid ahead below about 100 points, behind above). If the spec really meant 0.40% a point, damage would grow 1.5 times over the whole game and every enemy level would outgrow the player.

## What was regenerated

- `tools/gen_gear_tiers.py` keeps the old model (diminishing returns, per-weapon weights) frozen as the *reference* it solves the tiers from, and solves each weapon's base damage to the new pure or hybrid formula (a weapon with two types is hybrid); `FAMILY_FIT` trims were re-solved per family against the table's reference (the level 30 numbers of main before this change).
- Skills: each strongest Skill's own damage (or damage percent) was re-solved the same way (`boulder_toss`, `magic_missile`, `skirmish_throw`, `chains_of_penance`, `reaping_hook`, `reaping_gale`, `falling_star`, `wraith_thrust`, `time_warp`, `war_stomp`, `arcane_nova`, `divine_resurrection`, `morning_star_crush`, `heartwood_slam`, `absolute_zero`, `thunderclap_palm`, `knifepoint_rush`, `oak_bash`, `arrow_eclipse` and a few level 1 ones). The hybrid Skills that had been grown by one stat were the furthest off (`time_warp` +54%, `absolute_zero` +90%, `thunderclap_palm` +67%); a Melee Skill of a hybrid weapon (`heartwood_slam`, `morning_star_crush`, `oak_bash`) lost its weapon's hybrid base and went up.

## Before and after

"Before" is main just before this change (the reference); damage points (x1), boosted, before armor. "Outside" = the Combo or the Skill more than 10% off.

| Level | Preset | Combo before | Combo after | % | Strongest Skill | Skill before | Skill after | % | |
|---|---|---|---|---|---|---|---|---|---|
| L30 | Barbarian Hammer | 100.6 | 99.1 | -1% | boulder_toss | 424.5 | 449.1 | +6% |  |
| L30 | Wizard Wand | 98.1 | 98.0 | +0% | magic_missile | 261.5 | 261.2 | +0% |  |
| L30 | Ranger Knives | 73.4 | 81.4 | +11% | skirmish_throw | 244.8 | 248.7 | +2% | outside |
| L30 | Cleric Lash | 75.6 | 78.3 | +4% | chains_of_penance | 412.5 | 409.4 | -1% |  |
| L30 | Gladiator Halberd | 133.4 | 130.4 | -2% | reaping_hook | 333.6 | 326.0 | -2% |  |
| L30 | Crusader Morning Star | 92.4 | 91.7 | -1% | falling_star | 219.4 | 229.3 | +5% |  |
| L30 | Druid Spear | 102.9 | 104.0 | +1% | boulder_toss | 330.8 | 309.1 | -7% |  |
| L30 | Assassin Spellblade | 44.1 | 47.6 | +8% | wraith_thrust | 578.4 | 594.6 | +3% |  |
| L30 | Scholar Codex | 54.7 | 55.4 | +1% | time_warp | 1304.9 | 1334.0 | +2% |  |
| L30 | Monk Scythe | 84.4 | 79.7 | -6% | reaping_gale | 478.5 | 478.2 | +0% |  |
| L30 | Barbarian Maul | 119.9 | 119.8 | +0% | war_stomp | 220.9 | 220.6 | +0% |  |
| L30 | Wizard Staff | 68.8 | 71.2 | +3% | arcane_nova | 876.6 | 872.2 | -1% |  |
| L30 | Ranger Bow | 65.3 | 72.3 | +11% | skirmish_throw | 224.4 | 203.5 | -9% | outside |
| L30 | Cleric Sceptre | 89.4 | 92.6 | +4% | divine_resurrection | 3489.1 | 3488.8 | +0% |  |
| L30 | Gladiator Axe | 94.1 | 93.2 | -1% | reaping_hook | 262.8 | 271.9 | +3% |  |
| L30 | Crusader Flail | 104.7 | 101.8 | -3% | morning_star_crush | 940.1 | 944.0 | +0% |  |
| L30 | Druid Cudgel | 133.3 | 131.7 | -1% | heartwood_slam | 702.1 | 700.4 | +0% |  |
| L30 | Assassin Kris | 76.3 | 72.5 | -5% | absolute_zero | 228.3 | 221.4 | -3% |  |
| L30 | Scholar Scroll | 67.4 | 69.3 | +3% | time_warp | 1386.5 | 1351.3 | -3% |  |
| L30 | Monk Wraps | 74.6 | 70.8 | -5% | thunderclap_palm | 1052.9 | 1061.8 | +1% |  |
| L1 | Assassin | 6.9 | 7.3 | +5% | knifepoint_rush | 31.5 | 30.4 | -3% |  |
| L1 | Barbarian | 10.3 | 10.8 | +5% | stone_fling | 44.9 | 42.1 | -6% |  |
| L1 | Cleric | 10.3 | 9.6 | -6% | iron_body | 38.5 | 42.1 | +9% |  |
| L1 | Crusader | 10.3 | 10.1 | -2% | ember_censer | 34.2 | 33.1 | -3% |  |
| L1 | Druid | 12.6 | 11.6 | -8% | oak_bash | 59.9 | 60.6 | +1% |  |
| L1 | Gladiator | 17.2 | 16.0 | -7% | iron_body | 40.1 | 38.7 | -3% |  |
| L1 | Monk | 13.7 | 13.1 | -4% | temple_bell | 45.8 | 44.3 | -3% |  |
| L1 | Ranger | 9.1 | 8.5 | -7% | spirit_cannon | 22.6 | 21.3 | -6% |  |
| L1 | Scholar | 9.1 | 8.7 | -4% | ink_bolt | 71.3 | 68.9 | -3% |  |
| L1 | Wizard | 16.7 | 15.7 | -6% | arcane_bolt | 48.1 | 45.1 | -6% |  |

outside 2 of 30.

## Rows still outside, and why

- **Ranger Knives and Bow Combo (+11% both)**: the whole-point base ladder (each tier at least a point above the one below, tier 1 fixed by the level 1 starter) cannot go lower. At the 34 rate the other four rows that ran hot at 40 (Wizard Staff +19%, Cleric Lash +19%, Cleric Sceptre +10%) are now within +4%. The Bow's Skill (`skirmish_throw`) is -9% for the same reason (its base sits on the floor).
- The level 1 Skill rows are not in the spec's target; all are within 10%.

## Rerun

`godot --headless --path . --script res://tools/trinity_calibration.gd` prints one line per preset. To change a rate: edit `scripts/sim/stat_rules.gd`, run `python3 tools/gen_gear_tiers.py` (it reads the rates), run the tool again.
