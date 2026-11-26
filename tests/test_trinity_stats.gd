extends SceneTree
## Headless tests for the trinity rework's stats (2026-11-26, docs/design/roles-and-stats.md): the school stat grows a
## weapon's Combo and Unique, Spells ignore the weapon's base and add its Spell power, Precision amplifies every
## damage and heal, Spirit grows heals, Strength gives poise, the Speed stat is gone and every old save resets. Run with:
##   godot --headless --path . --script res://tests/test_trinity_stats.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const STAFF: WeaponData = preload("res://data/weapons/staff/staff.tres")
const MISSILE: ActionData = preload("res://data/specials/magic_missile.tres")
const BENEDICTION: ActionData = preload("res://data/specials/benediction.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_school_picks_the_stat()
	_test_spells_ignore_the_weapon()
	_test_amplifier()
	_test_spirit_heals()
	_test_poise()
	_test_speed_is_gone()
	_test_saves_reset()
	_test_generated_data()
	if _failures.is_empty():
		print("test_trinity_stats: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


## A fighter holding `weapon` with `points` in each stat of `stats` (a dictionary), in a sim.
func _fighter(weapon: WeaponData, stats := {}) -> Array:
	var s: FighterStats = PLAYER.duplicate()
	s.weapon = weapon
	s.off_hand = null
	for key in ["strength", "intelligence", "dexterity", "spirit"]:
		s.set(key, int(stats.get(key, 0)))
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(s, Vector2i.ZERO, 0)
	return [sim, sim.fighters[0]]


func _test_school_picks_the_stat() -> void:
	var rules := _rules()
	var schools := {WeaponData.School.MELEE: "strength", WeaponData.School.RANGED: "dexterity",
		WeaponData.School.SPELLS: "intelligence", WeaponData.School.INCANTATIONS: "spirit"}
	for school in schools:
		var key: String = schools[school]
		var w: WeaponData = HAMMER.duplicate()
		w.school = school
		_check(w.school_stat() == StringName(key), "school %d is grown by %s" % [school, key])
		var a := w.light_attack
		var base := w.attack_damage(a) * 1000
		var grown := _fighter(w, {key: 40})
		var amplifier := 1000 + rules.eff(40 if key == "dexterity" else 0) * rules.amplifier_hundredths_per_point / 10000
		var expected: int = base * (1000 + rules.eff(40) * rules.school_damage_tenths_per_point / 1000) / 1000 * amplifier / 1000
		_check(grown[0].hit_damage_milli(grown[1], a, true) == expected, "%s grows its school's Combo (%d, wanted %d)" % [
			key, grown[0].hit_damage_milli(grown[1], a, true), expected])
		# The other three stats do not grow it (Precision only amplifies).
		for other in ["strength", "intelligence", "spirit"]:
			if other == key:
				continue
			var plain := _fighter(w, {other: 40})
			_check(plain[0].hit_damage_milli(plain[1], a, true) == base, "%s does not grow a %s Combo" % [other, key])
	_check(rules.school_damage_tenths_per_point > 0, "the school rate is a number in the rules")


func _test_spells_ignore_the_weapon() -> void:
	var rules := _rules()
	var skill := rules.skill_damage_percent(MISSILE)
	var weak: WeaponData = STAFF.duplicate()
	weak.damage = 1
	weak.spell_power = 0
	var strong: WeaponData = STAFF.duplicate()
	strong.damage = 99
	strong.spell_power = 0
	var a := _fighter(weak, {"intelligence": 40})
	var b := _fighter(strong, {"intelligence": 40})
	var grown := rules.grow(MISSILE.damage * 1000, a[1].stats, &"intelligence")
	_check(a[0].hit_damage_milli(a[1], MISSILE, true) == b[0].hit_damage_milli(b[1], MISSILE, true), "a Spell ignores the weapon's base damage")
	_check(a[0].hit_damage_milli(a[1], MISSILE, true) == grown * skill / 100, "a Spell is its own damage grown by Intelligence (%d)" % a[0].hit_damage_milli(a[1], MISSILE, true))
	var powered: WeaponData = STAFF.duplicate()
	powered.spell_power = 10
	var c := _fighter(powered, {"intelligence": 40})
	var with_power := rules.grow((MISSILE.damage + 10) * 1000, c[1].stats, &"intelligence")
	_check(c[0].hit_damage_milli(c[1], MISSILE, true) == with_power * skill / 100, "Spell power adds to the Spell before the stat grows it")
	var before: int = c[0].hit_damage_milli(c[1], MISSILE, true)
	powered.gear_level = 6
	_check(c[0].hit_damage_milli(c[1], MISSILE, true) > before, "the upgrade level raises Spell power")
	# Strength does not grow a Spell.
	var e := _fighter(weak, {"strength": 40})
	_check(e[0].hit_damage_milli(e[1], MISSILE, true) == MISSILE.damage * 1000 * skill / 100, "Strength does not grow a Spell")


func _test_amplifier() -> void:
	var rules := _rules()
	var none := _fighter(HAMMER, {})
	var amped := _fighter(HAMMER, {"dexterity": 40})
	var a := HAMMER.light_attack
	var plain: int = none[0].hit_damage_milli(none[1], a, true)
	var expected := plain * (1000 + rules.eff(40) * rules.amplifier_hundredths_per_point / 10000) / 1000
	_check(amped[0].hit_damage_milli(amped[1], a, true) == expected and expected > plain, "Precision amplifies a Melee Combo (%d, wanted %d)" % [
		amped[0].hit_damage_milli(amped[1], a, true), expected])
	var spell_plain := _fighter(STAFF, {})
	var spell_amped := _fighter(STAFF, {"dexterity": 40})
	_check(spell_amped[0].hit_damage_milli(spell_amped[1], MISSILE, true) > spell_plain[0].hit_damage_milli(spell_plain[1], MISSILE, true),
		"and a Spell")
	var heal_plain: int = none[0].skill_heal_milli(none[1], BENEDICTION, 100)
	var heal_amped: int = amped[0].skill_heal_milli(amped[1], BENEDICTION, 100)
	_check(heal_amped == heal_plain * (1000 + rules.eff(40) * rules.amplifier_hundredths_per_point / 10000) / 1000 and heal_amped > heal_plain,
		"and a heal (%d, %d)" % [heal_plain, heal_amped])
	_check(rules.amplifier_hundredths_per_point == 15, "0.15% a point")


func _test_spirit_heals() -> void:
	var rules := _rules()
	var none := _fighter(HAMMER, {})
	var spirit := _fighter(HAMMER, {"spirit": 40})
	var heal_plain: int = none[0].skill_heal_milli(none[1], BENEDICTION, 100)
	var heal_spirit: int = spirit[0].skill_heal_milli(spirit[1], BENEDICTION, 100)
	var expected := heal_plain * (1000 + rules.eff(40) * rules.school_damage_tenths_per_point / 1000) / 1000
	_check(heal_spirit == expected, "Spirit grows heals at the school rate (%d, wanted %d)" % [heal_spirit, expected])
	var strength := _fighter(HAMMER, {"strength": 40})
	_check(strength[0].skill_heal_milli(strength[1], BENEDICTION, 100) == heal_plain, "Strength does not grow heals")
	_check(rules.cooldown_cut_tenths_per_point == 3 and rules.cooldown_cut_tenths(spirit[1].stats) == 0, "Intelligence's cooldown cut is stored for step 3")


func _test_poise() -> void:
	var rules := _rules()
	var none := _fighter(HAMMER, {})
	var strong := _fighter(HAMMER, {"strength": 40})
	var bar_plain: int = none[0].poise_max_of(none[1])
	var bar_strong: int = strong[0].poise_max_of(strong[1])
	_check(bar_strong == bar_plain * (1000 + rules.eff(40) * rules.poise_percent_per_point / 100) / 1000 and bar_strong > bar_plain,
		"Strength grows the poise bar by a percent a point (%d to %d)" % [bar_plain, bar_strong])
	var hit_plain: int = none[0].poise_damage_milli(none[1], 2)
	var hit_strong: int = strong[0].poise_damage_milli(strong[1], 2)
	_check(hit_strong == hit_plain * (1000 + rules.eff(40) * rules.poise_percent_per_point / 100) / 1000 and hit_strong > hit_plain,
		"and the poise damage it deals")
	var precise := _fighter(HAMMER, {"dexterity": 40})
	_check(precise[0].poise_max_of(precise[1]) == bar_plain, "Precision does not")


func _names(obj: Object) -> Array:
	return obj.get_property_list().map(func(p): return p.name)


func _test_speed_is_gone() -> void:
	_check("speed" not in _names(FighterStats.new()), "FighterStats has no Speed stat")
	_check("speed" not in _names(StatScaling.new()), "StatScaling has no Speed weight")
	_check("requires_speed" not in _names(ActionData.new()), "no Skill requires Speed")
	_check(&"speed" not in CharacterSheet.STAT_KEYS and "Speed" not in CharacterSheet.STAT_NAMES, "the sheet has no Speed")
	_check(CharacterSheet.STAT_KEYS == [&"strength", &"intelligence", &"dexterity", &"spirit", &"carry_weight", &"vitality"],
		"six stats on the sheet")
	_check("Precision" in CharacterSheet.STAT_NAMES and "Dexterity" not in CharacterSheet.STAT_NAMES, "Dexterity reads Precision")
	_check("action_speed_per_point" not in _names(StatRules.new()) and "two_handed_scaling_percent" not in _names(StatRules.new()),
		"the rules have no Speed or two-handed scaling")
	_check(not StatRules.new().has_method("power") and not StatRules.new().has_method("combine_hands"), "no Power, no combine_hands")


func _test_saves_reset() -> void:
	_check(CharacterSheet.STATS_VERSION == 4, "the stats version is 4")
	var c := CharacterSheet.new()
	c.name = "Reset"
	var d := c.to_dict()
	_check(CharacterSheet.is_current(d) and int(d.stats_v) == 4, "a new save is current")
	d["stats_v"] = 3
	_check(not CharacterSheet.is_current(d), "a save from before the rework is old")
	var cleaned := AccountVault.clean_roster({"slots": [d, c.to_dict()]})
	_check(cleaned.slots[0] == null and cleaned.slots[1] is Dictionary, "the vault resets the old character and keeps the new")
	# A character received from an older game still reads: its Speed points go to Precision.
	var old := c.to_dict()
	old["stats"] = [10, 20, 3, 4, 5, 6, 7]
	old["stats_v"] = 3
	var read := CharacterSheet.from_dict(old)
	_check(read.stats == [10, 20, 8, 4, 6, 7], "old seven stat lists lose Speed into Precision (%s)" % str(read.stats))


func _test_generated_data() -> void:
	var seen := {}
	for w in (load("res://data/training_catalog.tres") as TrainingCatalog).weapons:
		if w.tier <= 0:
			continue
		seen[w.family_id()] = true
		var is_caster: bool = w.family_id() in [&"staff", &"wand", &"catalyst", &"sunward_seal", &"last_rite_sceptre", &"codex_of_ages", &"litany_scroll"]
		_check((w.spell_power > 0) == is_caster, "%s: Spell power only on the caster families" % w.id)
	_check(seen.size() >= 24, "the families are all checked (%d)" % seen.size())
	var schools := {&"war_hammer": 0, &"kestrel_knives": 1, &"staff": 2, &"last_rite_sceptre": 3, &"elderthorn_spear": 0,
		&"windreaper": 1, &"codex_of_ages": 2, &"rimeblood_kris": 1, &"bloodsand_axe": 0, &"censer_flail": 0}
	for w in (load("res://data/training_catalog.tres") as TrainingCatalog).weapons:
		if schools.has(w.family_id()):
			_check(w.school == schools[w.family_id()], "%s is school %d" % [w.id, schools[w.family_id()]])
	# Spell power grows with the tier.
	var last := 0
	for id in ["birch_staff", "staff", "archmage_staff", "sunspire_staff"]:
		var w: WeaponData = load("res://data/weapons/staff/%s.tres" % id)
		_check(w.spell_power > last, "%s has more Spell power than the tier below" % id)
		last = w.spell_power
