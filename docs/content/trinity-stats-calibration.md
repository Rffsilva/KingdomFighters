# Trinity step 2 (stats): calibration

Made by `tools/trinity_calibration.gd` (`godot --headless --path . --script res://tools/trinity_calibration.gd`): for every level 30 preset and every level 1 archetype starter, the **Combo's first hit** and the **strongest Skill's hit** (`CombatSim.hit_damage_milli`, before armor, in damage points, boosted Skill rules as in the game), **today** (before the rework, main at `06c3307c8`) against **after**. Design: [roles-and-stats.md](../design/roles-and-stats.md). Numbers **Proposed**.

## The numbers picked

| Knob | Value | Where |
|---|---|---|
| School damage per effective point | **47** tenths of a percent (+4.7% a point) | `StatRules.school_damage_tenths_per_point` |
| Precision amplifier | 15 hundredths of a percent (+0.15% a point), on every damage and every Skill heal | `amplifier_hundredths_per_point` |
| Strength poise | +1% max poise and poise damage a point | `poise_percent_per_point` |
| Intelligence cooldown cut | 3 tenths of a percent a point, stored only (step 3 applies it) | `cooldown_cut_tenths_per_point` |
| Spell power ladder, tier 1 / 2 / 3 / 4 | Staff and Sceptre 1 / 2 / 3 / 4, Tome 1 / 3 / 6 / 8, Scroll 1 / 3 / 5 / 8 | `tools/gen_gear_tiers.py` `spell_powers`, solved on a 10 damage Skill |
| Spell power of the Catalyst and the Seal (off hands) | 1 / 2 / 3 / 5 | `OFF_HAND_SPELL_POWER` |

**Why 47.** Before the rework a pure archetype's weapon grew its damage 4.65% per effective point (the weapon scaling weights were solved so that damage grows 5.9 times from level 1 to 30 like a soldier's Health), so one school rate of 4.7% gives the same growth, and the Neutral Skills and the Spells (which grew the same way) keep their numbers. The weapons' base damage (`tools/gen_gear_tiers.py`, `school_bases`) is solved so a weapon deals what the old model dealt at the points a character of its tier typically has (6, 50, 105, 160 points in all), with the old Strength Combo bonus (+0.5% a point) folded in, a hybrid weapon (one stat only now, so its second stat no longer counts) getting a higher base, and a per archetype trim (`ARCHETYPE_FIT`) for the presets' Combo hits.

## Today and after

Damage points (x1), boosted. "Outside" = a Combo or Skill more than 10% off today.

| Level | Preset or starter | Combo today | Combo after | Combo | Strongest Skill | Skill today | Skill after | Skill | |
|---|---|---|---|---|---|---|---|---|---|
| L30 | Barbarian Hammer | 101.5 | 113.2 | +12% | boulder_toss | 388.0 | 424.5 | +9% | outside |
| L30 | Wizard Wand | 99.9 | 98.1 | -2% | magic_missile | 268.9 | 310.6 | +16% | outside |
| L30 | Ranger Knives | 63.3 | 81.6 | +29% | skirmish_throw | 237.2 | 285.6 | +20% | outside |
| L30 | Cleric Lash | 67.4 | 75.6 | +12% | chains_of_penance | 505.4 | 498.4 | -1% | outside |
| L30 | Gladiator Halberd | 143.0 | 133.4 | -7% | reaping_hook | 313.9 | 413.6 | +32% | outside |
| L30 | Crusader Morning Star | 92.6 | 83.1 | -10% | falling_star | 204.4 | 242.5 | +19% | outside |
| L30 | Druid Spear | 113.2 | 102.9 | -9% | boulder_toss | 301.4 | 330.8 | +10% |  |
| L30 | Assassin Spellblade | 41.1 | 44.1 | +7% | wraith_thrust | 547.7 | 578.4 | +6% |  |
| L30 | Scholar Codex | 59.8 | 54.7 | -9% | time_warp | 1326.4 | 956.9 | -28% | outside |
| L30 | Monk Scythe | 80.1 | 84.4 | +5% | reaping_gale | 455.3 | 478.5 | +5% |  |
| L30 | Barbarian Maul | 115.8 | 101.0 | -13% | war_stomp | 213.0 | 220.9 | +4% | outside |
| L30 | Wizard Staff | 67.0 | 68.8 | +3% | arcane_nova | 892.9 | 876.6 | -2% |  |
| L30 | Ranger Bow | 54.1 | 65.3 | +21% | skirmish_throw | 210.5 | 265.2 | +26% | outside |
| L30 | Cleric Sceptre | 89.3 | 89.4 | +0% | divine_resurrection | 3720.5 | 3489.1 | -6% |  |
| L30 | Gladiator Axe | 86.0 | 94.1 | +9% | reaping_hook | 147.5 | 172.9 | +17% | outside |
| L30 | Crusader Flail | 100.8 | 104.7 | +4% | morning_star_crush | 541.6 | 589.0 | +9% |  |
| L30 | Druid Cudgel | 129.2 | 133.3 | +3% | heartwood_slam | 700.3 | 1011.5 | +44% | outside |
| L30 | Assassin Kris | 72.0 | 76.3 | +6% | absolute_zero | 220.1 | 132.2 | -40% | outside |
| L30 | Scholar Scroll | 64.0 | 67.4 | +5% | time_warp | 1420.5 | 1023.6 | -28% | outside |
| L30 | Monk Wraps | 74.8 | 74.6 | -0% | thunderclap_palm | 1142.4 | 799.7 | -30% | outside |
| L30 | Assassin Twin Kris | 86.6 | 83.9 | -3% | absolute_zero | 239.3 | 132.2 | -45% | outside |
| L1 | Assassin | 7.1 | 6.9 | -3% | shadow_cat | 14.8 | 14.3 | -3% |  |
| L1 | Barbarian | 10.6 | 10.3 | -3% | stone_fling | 44.5 | 44.9 | +1% |  |
| L1 | Cleric | 10.0 | 10.3 | +2% | holy_spark | 37.7 | 41.7 | +11% | outside |
| L1 | Crusader | 10.8 | 10.3 | -5% | ember_censer | 35.4 | 34.2 | -3% |  |
| L1 | Druid | 13.2 | 12.6 | -5% | oak_bash | 59.0 | 59.9 | +1% |  |
| L1 | Gladiator | 17.2 | 17.2 | +0% | arena_rush | 42.3 | 40.1 | -5% |  |
| L1 | Monk | 13.0 | 13.7 | +6% | temple_bell | 47.2 | 45.8 | -3% |  |
| L1 | Ranger | 10.1 | 10.3 | +3% | backflip_shot | 22.0 | 22.6 | +3% |  |
| L1 | Scholar | 9.4 | 9.1 | -3% | iron_body | 32.4 | 34.2 | +6% |  |
| L1 | Wizard | 16.3 | 16.7 | +2% | arcane_bolt | 44.0 | 48.1 | +9% |  |

**15 of 31 rows are within 10% on both numbers** (16 outside).

## Why some rows are outside

- **Whole point bases.** A weapon's base damage is a whole number between 10 and 40, so one point is 3% to 10% of it, and the ladder keeps each tier at least a point above the one below. A Ranger's Combo hit (+21% to +29%) cannot go lower without the tiers touching; the level 30 Ranger presets also keep their Speed points in Precision (180 of them), where Speed's weight on the weapon was 30% of Dexterity's.
- **Strength's Combo bonus is in the weapon's base now.** Before, Strength raised the Combo and Unique by 0.5% a point and not the Skills; now one rate grows both, so the Combo's base is raised for the Strength archetypes and their Melee Skills (Gladiator Reaping Hook, Druid Heartwood Slam, Crusader Falling Star) grow with it (+17% to +44%). A fix is a Melee Skill percent pass, not a stat rule.
- **Hybrids lose their second stat.** A Scholar's Time Warp (Intelligence and Spirit) and a Monk's Thunderclap Palm (Precision and Spirit) were grown by both stats; a Spell or Incantation now grows by one stat, plus its weapon's Spell power (only the six caster families carry it, as designed). Their strongest Skills read -27% to -45%, and Spell power cannot close it for Skills of 50 damage and more.
- Level 1 starters are all within 10% except the Cleric's Holy Spark (+11%).

## Rerun

`godot --headless --path . --script res://tools/trinity_calibration.gd` prints one line per preset. To change the rate: edit `scripts/sim/stat_rules.gd`, run `python3 tools/gen_gear_tiers.py` (it reads the rate), run the tool again.
