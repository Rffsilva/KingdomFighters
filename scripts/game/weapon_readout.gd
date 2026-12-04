class_name WeaponReadout
extends RefCounted
## What menus say about a weapon's damage (2026-10-26): its base damage, its
## school and the damage a character really deals with it, upgrade level
## included. The numbers are read through the same rules the sim uses
## (CombatSim.hit_damage_milli for a weapon's own moves): the attack's percent
## of the weapon's damage, times the upgrade level, grown by its school's stat
## (StatRules.school_permille) and the Precision amplifier.

const STAT_NAMES := {&"strength": "Strength", &"intelligence": "Intelligence", &"dexterity": "Precision",
	&"spirit": "Spirit"}
const SCHOOL_NAMES := ["Melee", "Ranged", "Spells", "Incantations"]


## The weapon's damage with attack `a` for a character with `stats`, whole
## points, before the target's armor.
static func attack_damage(w: WeaponData, a: ActionData, stats: FighterStats, rules: StatRules) -> int:
	return (attack_damage_milli(w, a, stats, rules) + 500) / 1000


static func attack_damage_milli(w: WeaponData, a: ActionData, stats: FighterStats, rules: StatRules) -> int:
	if w == null or a == null:
		return 0
	var base := w.attack_damage(a) * 1000 * GearLevels.percent(w) / 100
	var scaled := rules.grow_by(base, stats, w.school_stats())
	scaled = scaled * rules.amplifier_permille(stats) / 1000
	return scaled * stats.damage_percent() / 100 * rules.soldier_level_damage_percent(stats) / 100


## "Base 20 (+3: 23)": the base damage, and with the upgrade level the base it
## becomes.
static func base_text(w: WeaponData) -> String:
	if w.gear_level <= 0:
		return "Base damage %d" % w.damage
	return "Base damage %d (+%d: %d)" % [w.damage, w.gear_level, w.damage * GearLevels.percent(w) / 100]


## "Melee: Strength grows its damage 4.0% a point" (the school of its Combo and Unique), and its Spell power
## for a caster weapon.
static func scaling_text(w: WeaponData, rules: StatRules) -> String:
	var keys := w.school_stats()
	var text := ""
	if keys.size() == 2:
		text = "Hybrid: %s and %s grow its damage %s%% a point each, on a %d%% base" % [STAT_NAMES[keys[0]], STAT_NAMES[keys[1]],
			String.num(rules.hybrid_damage_tenths_per_point / 10.0, 2), rules.hybrid_base_percent]
		if w.spell_power > 0:
			text += "\n" + spell_power_text(w, rules)
		return text
	text = "%s: %s grows its damage %s%% a point" % [SCHOOL_NAMES[w.school],
		STAT_NAMES[w.school_stat()], String.num(rules.school_damage_tenths_per_point / 10.0, 1)]
	if w.spell_power > 0:
		text += "\n" + spell_power_text(w, rules)
	return text


## "Spell power 20: your Spells, Incantations and heals are 30% stronger" (the percent from StatRules, so
## a retune changes the words).
static func spell_power_text(w: WeaponData, rules: StatRules) -> String:
	var percent := (rules.spell_power_permille(w.spell_power, 100) - 1000) / 10
	return "Spell power %d: your Spells, Incantations and heals are %d%% stronger" % [w.spell_power, percent]


## "Weight 8" (what the weapon adds to what you carry), "" when it weighs nothing.
static func weight_text(w: WeaponData) -> String:
	return "Weight %d" % w.weight if w.weight > 0 else ""


## The school's damage bonus as a percent: "+34.5%" (what the stat adds to its Combo and Unique).
static func power_text(w: WeaponData, stats: FighterStats, rules: StatRules) -> String:
	return "+%s%%" % String.num(rules.school_bonus_hundredths(stats, w) / 100.0, 1)


## The lines a detail panel shows for `w`: base damage, school, damage bonus and the
## damage of the light, medium and heavy attacks. `stats` null shows only the
## weapon's own numbers.
static func text(w: WeaponData, stats: FighterStats, rules: StatRules) -> String:
	if w == null:
		return ""
	var lines := PackedStringArray([base_text(w)])
	var scaling := scaling_text(w, rules)
	if scaling != "":
		lines.append(scaling)
	if weight_text(w) != "":
		lines.append(weight_text(w))
	if w.blocks():
		lines.append(shield_text())
	if stats == null:
		return "\n".join(lines)
	lines.append("Damage bonus %s" % power_text(w, stats, rules))
	lines.append("Damage: Combo %d, %d, %d, Unique %d" % attack_damage_list(w, stats, rules))
	return "\n".join(lines)


## What a shield weapon adds: Y blocks (time it) and its threat counts double.
static func shield_text() -> String:
	return "Shield attached: Y blocks (time it), and your threat counts double"


## [Combo 1, 2, 3, Unique] damage.
static func attack_damage_list(w: WeaponData, stats: FighterStats, rules: StatRules) -> Array:
	return [attack_damage(w, w.light_attack, stats, rules),
		attack_damage(w, w.medium_attack, stats, rules),
		attack_damage(w, w.heavy_attack, stats, rules),
		attack_damage(w, w.unique_action(), stats, rules)]


## "25/40/60": the three attacks' damage.
static func attack_damages(w: WeaponData, stats: FighterStats, rules: StatRules) -> String:
	return "%d/%d/%d" % attack_damage_list(w, stats, rules).slice(0, 3)
