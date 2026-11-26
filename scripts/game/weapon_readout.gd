class_name WeaponReadout
extends RefCounted
## What menus say about a weapon's damage (2026-10-26): its base damage, its
## school and the damage a character really deals with it, upgrade level
## included. The numbers are read through the same rules the sim uses
## (CombatSim.hit_damage_milli for a weapon's own moves): the attack's percent
## of the weapon's damage, times the upgrade level, grown by its school's stat
## (StatRules.school_permille), times the dual wield bonus and the Precision
## amplifier. `partner` is the weapon in the other hand of the set (null for
## none, and for a two-handed weapon).

const STAT_NAMES := {&"strength": "Strength", &"intelligence": "Intelligence", &"dexterity": "Precision",
	&"spirit": "Spirit"}
const SCHOOL_NAMES := ["Melee", "Ranged", "Spells", "Incantations"]


## The weapon's damage with attack `a` for a character with `stats`, whole
## points, before the target's armor.
static func attack_damage(w: WeaponData, a: ActionData, stats: FighterStats, rules: StatRules,
		partner: WeaponData = null) -> int:
	return (attack_damage_milli(w, a, stats, rules, partner) + 500) / 1000


static func attack_damage_milli(w: WeaponData, a: ActionData, stats: FighterStats, rules: StatRules,
		partner: WeaponData = null) -> int:
	if w == null or a == null:
		return 0
	var held := hands(w, partner)
	var base := w.attack_damage(a) * 1000 * GearLevels.percent(w) / 100
	# A one-handed weapon in the off hand adds a share of its own base (CombatSim.off_hand_base_milli).
	var off := stats.off_hand_weapon()
	if off != null and off != w and a.damage_percent > 0:
		base += off.attack_damage_milli(a) * rules.off_hand_weapon_damage_percent / 100 * GearLevels.percent(off) / 100
	var scaled := rules.grow(base, stats, w.school_stat())
	if held.size() > 1:
		scaled = scaled * (100 + rules.dual_wield_bonus_percent) / 100
	scaled = scaled * rules.amplifier_permille(stats) / 1000
	return scaled * stats.damage_percent() / 100 * rules.soldier_level_damage_percent(stats) / 100


## The weapons in hand when `w` is held with `partner`.
static func hands(w: WeaponData, partner: WeaponData) -> Array[WeaponData]:
	var held: Array[WeaponData] = [w]
	if partner != null and not w.two_handed and not partner.two_handed and not partner.is_off_hand() \
			and not w.is_off_hand():
		held.append(partner)
	return held


## "Base 20 (+3: 23)": the base damage, and with the upgrade level the base it
## becomes.
static func base_text(w: WeaponData) -> String:
	if w.gear_level <= 0:
		return "Base damage %d" % w.damage
	return "Base damage %d (+%d: %d)" % [w.damage, w.gear_level, w.damage * GearLevels.percent(w) / 100]


## "Melee: Strength grows its damage 4.0% a point" (the school of its Combo and Unique), and its Spell power
## for a caster weapon.
static func scaling_text(w: WeaponData, rules: StatRules) -> String:
	if w.is_off_hand():
		return ""
	var text := "%s: %s grows its damage %s%% a point" % [SCHOOL_NAMES[w.school],
		STAT_NAMES[w.school_stat()], String.num(rules.school_damage_tenths_per_point / 10.0, 1)]
	if w.spell_power > 0:
		text += "\nSpell power %d: added to your Spells and Incantations" % w.spell_power
	return text


## The school's damage bonus as a percent: "+34.5%" (what the stat adds to its Combo and Unique).
static func power_text(w: WeaponData, stats: FighterStats, rules: StatRules, _partner: WeaponData = null) -> String:
	return "+%s%%" % String.num(rules.school_bonus_hundredths(stats, w) / 100.0, 1)


## The lines a detail panel shows for `w`: base damage, school, damage bonus and the
## damage of the light, medium and heavy attacks. `stats` null shows only the
## weapon's own numbers.
static func text(w: WeaponData, stats: FighterStats, rules: StatRules, partner: WeaponData = null) -> String:
	if w == null:
		return ""
	var lines := PackedStringArray([base_text(w)])
	var scaling := scaling_text(w, rules)
	if scaling != "":
		lines.append(scaling)
	if w.is_off_hand():
		lines.append(off_hand_text(w, stats, rules))
		return "\n".join(lines)
	if stats == null:
		return "\n".join(lines)
	lines.append("Damage bonus %s" % power_text(w, stats, rules, partner))
	lines.append("Damage: Combo %d, %d, %d, Unique %d" % attack_damage_list(w, stats, rules, partner))
	return "\n".join(lines)


## What an off hand does for its wearer: "Blocked hits cost 32% less Stamina".
## `stats` null: what its scaling stat does, without numbers.
static func off_hand_text(w: WeaponData, stats: FighterStats, rules: StatRules) -> String:
	var amount := rules.off_hand_effect(w, stats) if stats != null else 0
	match w.off_hand_kind:
		WeaponData.OffHand.SHIELD:
			return "Shield: blocked hits cost %.1f%% less Stamina with Strength" % (amount / 10.0) if stats else "Shield: its scaling cuts the Stamina blocked hits cost"
		WeaponData.OffHand.SEAL:
			return "Seal: holding the block drains %.1f%% less Stamina with Spirit" % (amount / 10.0) if stats else "Seal: its scaling cuts the Stamina holding the block drains"
		WeaponData.OffHand.CATALYST:
			return "Catalyst: the block covers %d more directions on each side with Intelligence" % amount if stats else "Catalyst: its scaling widens the block's area"
		WeaponData.OffHand.BUCKLER:
			return "Buckler: the block is %.1f%% faster with Precision" % (amount / 10.0) if stats else "Buckler: its scaling speeds up the block"
	return ""


## [Combo 1, 2, 3, Unique] damage.
static func attack_damage_list(w: WeaponData, stats: FighterStats, rules: StatRules, partner: WeaponData = null) -> Array:
	return [attack_damage(w, w.light_attack, stats, rules, partner),
		attack_damage(w, w.medium_attack, stats, rules, partner),
		attack_damage(w, w.heavy_attack, stats, rules, partner),
		attack_damage(w, w.unique_action(), stats, rules, partner)]


## What a one-handed weapon does in the off hand (dual wield): its parry and
## the share of its damage it adds. `stats` null: the rule only.
static func dual_text(w: WeaponData, stats: FighterStats, rules: StatRules) -> String:
	var parry := ""
	if w.defense:
		parry = "B parries with its %s (%d / %d / %d)" % [w.defense.display_name, w.defense.startup, w.defense.active, w.defense.recovery]
	var lines := PackedStringArray([base_text(w), scaling_text(w, rules), parry])
	if stats == null:
		lines.append("Off hand: adds %d%% of its base damage to your attacks" % rules.off_hand_weapon_damage_percent)
	else:
		lines.append("Off hand: +%s base damage on every attack" % String.num(w.damage * rules.off_hand_weapon_damage_percent / 100.0, 1))
	lines.append("It makes no attacks of its own; needs half its requirement")
	var out := PackedStringArray()
	for line in lines:
		if line != "":
			out.append(line)
	return "\n".join(out)


## "25/40/60": the three attacks' damage.
static func attack_damages(w: WeaponData, stats: FighterStats, rules: StatRules, partner: WeaponData = null) -> String:
	return "%d/%d/%d" % attack_damage_list(w, stats, rules, partner).slice(0, 3)
