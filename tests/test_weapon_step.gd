extends SceneTree
## Headless tests for the weapon step (docs/content/weapon-step-spec.md, bundle A): Spell power as a factor on a
## Spell, an Incantation and a heal, the tier 1 heal unchanged, a hybrid weapon feeding both halves of a two-part
## Skill, the six one-weapon-in-two-styles pairs, a rescaled Combo and Unique, weapon weight and capacity. Run with:
##   godot --headless --path . --script res://tests/test_weapon_step.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const MISSILE: ActionData = preload("res://data/specials/magic_missile.tres")
const BENEDICTION: ActionData = preload("res://data/specials/benediction.tres")
const TETHERED_FLASH: ActionData = preload("res://data/specials/crescent_moon_flash.tres")
const HOLY_SPARK: ActionData = preload("res://data/specials/holy_spark.tres")
const SOURCE := "res://tools/gear_tier_2_source.json"

# Each pair: the family that sets the ladder, the family that took it.
const PAIRS := [["kestrel_knives", "galewing_recurve"], ["wand", "staff"], ["penitent_lash", "last_rite_sceptre"],
	["gloamfrost_spellblade", "rimeblood_kris"], ["codex_of_ages", "litany_scroll"], ["windreaper", "dawnfist_wraps"]]
const OLD_DAMAGE := {"galewing_recurve": [11, 12, 13, 14], "staff": [17, 18, 19, 20], "last_rite_sceptre": [20, 21, 22, 23],
	"rimeblood_kris": [18, 19, 21, 22], "litany_scroll": [9, 11, 13, 14], "dawnfist_wraps": [15, 16, 18, 19]}

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	# The cast power rule has its own test (test_casts.gd).
	CONFIG.set(&"cast_power_percent_per_second", 0)
	var tests: Array[Callable] = [
		test_spell_power_factor_on_a_spell,
		test_spell_power_factor_on_an_incantation,
		test_spell_power_is_not_multiplied_by_the_upgrade_level_but_the_result_is,
		test_spell_power_percent_of_a_skill,
		test_tier_1_heal_is_as_before,
		test_heal_without_spell_power_drops,
		test_hybrid_weapon_feeds_both_halves,
		test_spell_power_ladders,
		test_the_six_pairs_are_one_weapon,
		test_rescaled_combo_and_unique,
		test_weapon_weights,
		test_equip_weight_counts_the_weapon,
		test_starting_kits_fit_at_level_1,
		test_fit_armor_leaves_room_for_the_weapon,
		test_boss_unique_weapons_weigh_their_tier,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_weapon_step: all %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


## The four tiers of `family`, in order.
func _tiers(family: StringName) -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for t in range(1, 5):
		for w in CATALOG.weapons:
			if w.tier == t and w.family_id() == family and w.unique_id == &"":
				out.append(w)
				break
	return out


func _fighter(weapon: WeaponData, stats := {}) -> Array:
	var s: FighterStats = PLAYER.duplicate()
	s.weapon = weapon
	for key in ["strength", "intelligence", "dexterity", "spirit"]:
		s.set(key, int(stats.get(key, 0)))
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(s, Vector2i.ZERO, 0)
	return [sim, sim.fighters[0]]


func _with_power(w: WeaponData, power: int, level := 0) -> WeaponData:
	var c: WeaponData = w.duplicate()
	c.spell_power = power
	c.gear_level = level
	return c


func test_spell_power_factor_on_a_spell() -> void:
	var rules := _rules()
	var staff := _tiers(&"staff")[2]  # tier 3: Spell power 30
	_check(staff.spell_power == 30, "tier 3 staff has Spell power 30")
	var g := _fighter(staff, {"intelligence": 40})
	var base: int = MISSILE.damage * 1000 * (1000 + 30 * rules.spell_power_tenths_per_point) / 1000
	var expected: int = rules.grow(base, g[1].stats, &"intelligence") * rules.skill_damage_percent(MISSILE) / 100
	_check(g[0].hit_damage_milli(g[1], MISSILE, true) == expected, "a Spell is its base x (1 + 30 x 1.5%%), then the stat (%d, wanted %d)" % [
		g[0].hit_damage_milli(g[1], MISSILE, true), expected])
	_check(1000 + 30 * rules.spell_power_tenths_per_point == 1450, "30 Spell power is +45%%")
	var none := _fighter(_with_power(staff, 0), {"intelligence": 40})
	_check(none[0].hit_damage_milli(none[1], MISSILE, true) * 1450 / 1000 / 10 == g[0].hit_damage_milli(g[1], MISSILE, true) / 10,
		"it is a factor, not a flat add")


func test_spell_power_factor_on_an_incantation() -> void:
	var rules := _rules()
	var sceptre := _tiers(&"last_rite_sceptre")[3]  # tier 4: 40
	var holy := HOLY_SPARK
	var fa := _fighter(_with_power(sceptre, 0), {"spirit": 30})
	var fb := _fighter(sceptre, {"spirit": 30})
	var expected: int = rules.grow(holy.damage * 1000 * (1000 + 40 * rules.spell_power_tenths_per_point) / 1000, fb[1].stats, &"spirit") * rules.skill_damage_percent(holy) / 100
	var got: int = fb[0].hit_damage_milli(fb[1], holy, true)
	_check(abs(got - expected) <= 1000, "an Incantation takes the Spell power factor (%d, wanted %d)" % [got, expected])
	_check(got > fa[0].hit_damage_milli(fa[1], holy, true), "more than with no Spell power")


func test_spell_power_is_not_multiplied_by_the_upgrade_level_but_the_result_is() -> void:
	var rules := _rules()
	var staff := _tiers(&"staff")[1]
	var plain := _fighter(_with_power(staff, 20, 0), {"intelligence": 40})
	var up := _fighter(_with_power(staff, 20, 12), {"intelligence": 40})
	var a: int = plain[0].hit_damage_milli(plain[1], MISSILE, true)
	var b: int = up[0].hit_damage_milli(up[1], MISSILE, true)
	var percent: int = GearLevels.percent(_with_power(staff, 20, 12))
	_check(percent == 160, "+12 is +60%% (%d)" % percent)
	_check(abs(b - a * percent / 100) <= 2, "+12 multiplies the result of the Spell, Spell power not multiplied first (%d vs %d)" % [b, a * percent / 100])
	_check(up[0].spell_power_of(up[1], ActionData.WeaponClass.MAGIC) == 20, "Spell power itself keeps its number at +12")


func test_spell_power_percent_of_a_skill() -> void:
	var rules := _rules()
	var staff := _tiers(&"staff")[3]
	var half: ActionData = MISSILE.duplicate()
	half.spell_power_percent = 50
	var g := _fighter(staff, {"intelligence": 40})
	var full: int = g[0].hit_damage_milli(g[1], MISSILE, true)
	var less: int = g[0].hit_damage_milli(g[1], half, true)
	var none := _fighter(_with_power(staff, 0), {"intelligence": 40})
	var zero: int = none[0].hit_damage_milli(none[1], MISSILE, true)
	_check(zero < less and less < full, "50%% of the weapon's Spell power lies between none and all (%d < %d < %d)" % [zero, less, full])
	_check(MISSILE.spell_power_percent == 100, "the default takes all of it")


func _heal_before(g: Array, a: ActionData, base: int) -> int:
	# The rule before the step: base, then Spirit, then the upgrade level.
	var rules := _rules()
	return base * 1000 * rules.heal_permille(g[1].stats, [&"spirit"]) / 1000 \
		* g[0].gear_level_percent(g[1], a) / 100


func test_tier_1_heal_is_as_before() -> void:
	for family in [&"last_rite_sceptre", &"penitent_lash", &"litany_scroll"]:
		var w := _tiers(family)[0]
		_check(w.spell_power == 10, "%s tier 1 has 10 Spell power" % family)
		var g := _fighter(w, {"spirit": 40})
		var now: int = g[0].skill_heal_milli(g[1], BENEDICTION, 100)
		var before := _heal_before(g, BENEDICTION, 100)
		_check(abs(now - before) <= 1000, "%s tier 1 heals as before (%d, was %d)" % [family, now, before])
	var tier4 := _fighter(_tiers(&"last_rite_sceptre")[3], {"spirit": 40})
	var now4: int = tier4[0].skill_heal_milli(tier4[1], BENEDICTION, 100)
	var before4 := _heal_before(tier4, BENEDICTION, 100)
	_check(abs(now4 - before4 * 1600 / 1150) <= 1000, "tier 4 heals x1.39 (%d, wanted %d)" % [now4, before4 * 1600 / 1150])


func test_heal_without_spell_power_drops() -> void:
	var w := _tiers(&"last_rite_sceptre")[0]
	var with_power := _fighter(w, {"spirit": 40})
	var without := _fighter(_with_power(w, 0), {"spirit": 40})
	var a: int = with_power[0].skill_heal_milli(with_power[1], BENEDICTION, 100)
	var b: int = without[0].skill_heal_milli(without[1], BENEDICTION, 100)
	_check(abs(b - a * 1000 / 1150) <= 1000, "no Spell power heals 87%% (%d of %d)" % [b, a])
	_check(b * 100 / a == 86 or b * 100 / a == 87, "about 87%%")


func test_hybrid_weapon_feeds_both_halves() -> void:
	var rules := _rules()
	var scythe := _tiers(&"windreaper")[3]  # tier 4: hybrid Spell power 24
	_check(scythe.spell_power == 24 and scythe.ranged and scythe.holy, "the tier 4 Scythe is Ranged and Holy with 24")
	var with_power := _fighter(scythe, {"dexterity": 40, "spirit": 40})
	var without := _fighter(_with_power(scythe, 0), {"dexterity": 40, "spirit": 40})
	var part2: ActionData = TETHERED_FLASH.part2
	_check(part2 != null and part2.required_class == ActionData.WeaponClass.HOLY, "the Skill's second part is Holy")
	var first_a: int = with_power[0]._part_damage_milli(with_power[1], TETHERED_FLASH, TETHERED_FLASH, false)
	var first_b: int = without[0]._part_damage_milli(without[1], TETHERED_FLASH, TETHERED_FLASH, false)
	_check(first_a == first_b, "the Ranged half takes the weapon's damage, not its Spell power")
	var second_a: int = with_power[0]._part_damage_milli(with_power[1], TETHERED_FLASH, part2, false)
	var second_b: int = without[0]._part_damage_milli(without[1], TETHERED_FLASH, part2, false)
	_check(second_a > second_b, "the Holy half takes the Spell power (%d over %d)" % [second_a, second_b])
	_check(abs(second_a - second_b * (1000 + 24 * rules.spell_power_tenths_per_point) / 1000) <= 2000, "by its factor")
	_check(with_power[0].hit_damage_milli(with_power[1], TETHERED_FLASH, true) > without[0].hit_damage_milli(without[1], TETHERED_FLASH, true), "the Skill hits harder with it")


func test_spell_power_ladders() -> void:
	var pure := {"wand": 0, "staff": 0, "penitent_lash": 0, "last_rite_sceptre": 0, "codex_of_ages": 0, "litany_scroll": 0}
	for family in pure:
		var got: Array = _tiers(StringName(family)).map(func(w): return w.spell_power)
		_check(got == [10, 20, 30, 40], "%s: Spell power %s" % [family, got])
	for family in ["censer_flail", "dawnbreaker", "thornroot_cudgel", "elderthorn_spear", "rimeblood_kris", "gloamfrost_spellblade", "dawnfist_wraps", "windreaper"]:
		var got: Array = _tiers(StringName(family)).map(func(w): return w.spell_power)
		_check(got == [6, 12, 18, 24], "%s: Spell power %s" % [family, got])
	for family in ["war_hammer", "greatmaul", "kestrel_knives", "galewing_recurve", "bloodsand_axe", "colosseum_halberd"]:
		var got: Array = _tiers(StringName(family)).map(func(w): return w.spell_power)
		_check(got == [0, 0, 0, 0], "%s carries no Spell power: %s" % [family, got])


func test_the_six_pairs_are_one_weapon() -> void:
	for pair in PAIRS:
		var a := _tiers(StringName(pair[0]))
		var b := _tiers(StringName(pair[1]))
		_check(a.size() == 4 and b.size() == 4, "%s and %s have four tiers" % pair)
		if a.size() < 4 or b.size() < 4:
			continue
		for t in 4:
			_check(a[t].damage == b[t].damage and a[t].spell_power == b[t].spell_power and a[t].requirement == b[t].requirement
				and a[t].weight == b[t].weight, "%s and %s agree on tier %d (damage %d / %d, Spell power %d / %d, requirement %d / %d, weight %d / %d)" % [
				pair[0], pair[1], t + 1, a[t].damage, b[t].damage, a[t].spell_power, b[t].spell_power, a[t].requirement, b[t].requirement, a[t].weight, b[t].weight])
	var ladders := {"kestrel_knives": [12, 13, 14, 15], "wand": [22, 23, 24, 25], "penitent_lash": [10, 11, 12, 13],
		"gloamfrost_spellblade": [8, 9, 10, 11], "codex_of_ages": [11, 12, 13, 14], "windreaper": [14, 15, 16, 17]}
	for family in ladders:
		var got: Array = _tiers(StringName(family)).map(func(w): return w.damage)
		_check(got == ladders[family], "%s deals %s" % [family, got])


## The Combo and Unique of the families that took another's ladder deal about what they dealt (average over the tiers).
func test_rescaled_combo_and_unique() -> void:
	var moves: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE)).get("_moves", {})
	_check(not moves.is_empty(), "the original percents are kept")
	for family in OLD_DAMAGE:
		var tiers := _tiers(StringName(family))
		var checked := 0
		for key in moves:
			var move: ActionData = load("res://" + key)
			if move != null and String(move.id).ends_with("_unique") and move.description != "":
				continue  # a signature Unique (2026-12-09) is its own rule, no longer the old percent
			if move == null or not (key.contains("/" + family + "/") or key.contains("/hunting_bow/") and family == "galewing_recurve"):
				continue
			if family == "galewing_recurve" and not (key.ends_with("light.tres") or key.ends_with("medium.tres") or key.ends_with("heavy.tres") or key.contains("galewing")):
				continue
			var old_sum := 0
			var new_sum := 0
			for t in 4:
				old_sum += OLD_DAMAGE[family][t] * moves[key] * 10
				new_sum += tiers[t].attack_damage_milli(move)
			checked += 1
			_check(abs(new_sum - old_sum) * 100 <= old_sum * 3, "%s: %s deals %d, was %d (within 3%%)" % [family, key, new_sum / 4, old_sum / 4])
		_check(checked >= 5, "%s: its moves were checked (%d)" % [family, checked])


func test_weapon_weights() -> void:
	var shield := ["barbarian", "crusader", "druid", "gladiator"]
	for arch in ARCHETYPES.archetypes:
		var expected: Array = [6, 8, 10, 12] if str(arch.id) in shield else [3, 4, 5, 6]
		var seen := 0
		for w in CATALOG.weapons:
			if w.tier == 0 or w.unique_id != &"":
				continue
			if not _family_of(arch).has(String(w.family_id())):
				continue
			seen += 1
			_check(w.weight == expected[w.tier - 1], "%s %s tier %d weighs %d" % [arch.id, w.id, w.tier, w.weight])
		_check(seen == 8, "%s has 8 tiered weapons (%d)" % [arch.id, seen])
	for w in CATALOG.weapons:
		if w.tier == 0:
			_check(w.weight == 0, "untiered %s weighs nothing" % w.id)


const FAMILIES := {"barbarian": ["war_hammer", "greatmaul"], "wizard": ["wand", "staff"], "cleric": ["penitent_lash", "last_rite_sceptre"],
	"ranger": ["kestrel_knives", "galewing_recurve"], "crusader": ["censer_flail", "dawnbreaker"], "gladiator": ["bloodsand_axe", "colosseum_halberd"],
	"monk": ["dawnfist_wraps", "windreaper"], "scholar": ["litany_scroll", "codex_of_ages"], "druid": ["thornroot_cudgel", "elderthorn_spear"],
	"assassin": ["rimeblood_kris", "gloamfrost_spellblade"]}


func _family_of(arch: ArchetypeData) -> Array:
	return FAMILIES.get(str(arch.id), [])


func test_equip_weight_counts_the_weapon() -> void:
	var s: FighterStats = PLAYER.duplicate()
	var w := _tiers(&"war_hammer")[1]
	s.weapon = w
	var armor := 0
	for piece in s.armor():
		armor += piece.weight
	_check(s.equip_weight() == armor + 8, "equip weight is the armor plus the weapon (%d, armor %d)" % [s.equip_weight(), armor])
	s.weapon = null
	_check(s.equip_weight() == armor, "no weapon, no weight")
	_check(_rules().base_carry_capacity == 26, "capacity 26 at level 1")


func test_starting_kits_fit_at_level_1() -> void:
	var rules := _rules()
	for arch in ARCHETYPES.archetypes:
		var c := CharacterSheet.new()
		c.start_as(arch)
		var s := c.fighter_stats()
		var total := 0
		for item in c.owned:
			total += item.weight
		_check(total <= rules.carry_capacity(s), "%s: kit weighs %d of %d with no Carry Weight points" % [arch.id, total, rules.carry_capacity(s)])
		_check(s.weapon != null and s.weapon.weight > 0, "%s starts with a weapon that weighs" % arch.id)
		_check(s.equip_weight() <= rules.carry_capacity(s), "%s wears all of it: %d of %d" % [arch.id, s.equip_weight(), rules.carry_capacity(s)])
		for piece in s.armor():
			_check(piece != null, "%s wears four pieces" % arch.id)
	# The heaviest tier 1 pair: a shield weapon (6) and the heaviest tier 1 armor set.
	var heaviest := 0
	for arch in ARCHETYPES.archetypes:
		var c := CharacterSheet.new()
		c.start_as(arch)
		heaviest = maxi(heaviest, c.fighter_stats().equip_weight())
	_check(heaviest <= 26, "no tier 1 kit is over 26 (%d)" % heaviest)


func test_fit_armor_leaves_room_for_the_weapon() -> void:
	var c := CharacterSheet.new()
	c.start_as(ARCHETYPES.archetypes[0])
	var s := c.fighter_stats()
	var armor: Array = [null, null, null, null]
	for item in c.owned:
		if item is ArmorData:
			armor[item.slot] = item
	var weight := CharacterSheet.armor_weight(armor)
	_check(weight > 0, "the kit has armor (%d)" % weight)
	var w := s.weapon
	_check(CharacterSheet.weapon_weight(s) == w.weight, "weapon_weight reads the weapon in hand")
	# A fit with only the armor's room leaves it all; leaving the weapon's weight out takes a piece off.
	_check(CharacterSheet.fit_armor(armor, weight).count(null) == 0, "armor fits its own weight")
	_check(CharacterSheet.fit_armor(armor, weight - 1).count(null) >= 1, "one under: a piece comes off")
	# A character whose capacity is lower than armor plus weapon sheds armor, never the weapon.
	var typed: Array[ArmorData] = []
	for piece in armor:
		typed.append(piece)
	c.armor = typed
	c.armor_chosen = true
	c.weapons = [w]
	c.weapons_chosen = true
	var tight := StatRules.new()
	tight.base_carry_capacity = w.weight + weight - 1
	var removed := c.shed_overweight(tight)
	_check(removed >= 1, "too heavy with the weapon: armor comes off (%d)" % removed)
	_check(c.weapons[0] == w, "the weapon stays")
	var fitted := c.fighter_stats()
	_check(fitted.equip_weight() <= tight.carry_capacity(fitted), "what is left fits (%d of %d)" % [fitted.equip_weight(), tight.carry_capacity(fitted)])


func test_boss_unique_weapons_weigh_their_tier() -> void:
	var table := {"hexmasters_focus": 3, "aegis_of_the_grave_knight": 8, "throks_bloodmaul": 10}
	for id in table:
		var w: WeaponData = load("res://data/uniques/%s.tres" % id)
		_check(w != null and w.weight == table[id], "%s weighs %d" % [id, table[id]])
	var count := 0
	for w in CATALOG.weapons:
		if w.unique_id != &"":
			count += 1
	var dir := DirAccess.get_files_at("res://data/uniques")
	for f in dir:
		var r = load("res://data/uniques/" + f)
		if r is WeaponData:
			count += 1
			_check(r.weight > 0 and r.tier >= 0, "%s weighs" % f)
