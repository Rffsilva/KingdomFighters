extends SceneTree
## Headless tests for the gear tiers (docs/design/equipment-and-loot.md, Gear
## tiers): the Barbarian's 4 tiers of weapons and armor, the 10% weapon
## ladder, armor scaling and the requirements in the gear chest. Run with:
##   godot --headless --path . --script res://tests/test_gear_tiers.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BARBARIAN: ArchetypeData = preload("res://data/archetypes/barbarian.tres")
const PRESET: FighterStats = preload("res://data/presets/barbarian.tres")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const TEST_SAVE := "user://test_gear_tiers.json"
## Each family's tier 2 weapon (the one from before the tiers) and the
## weapons of tiers 1, 3 and 4.
const FAMILIES := {
	"war_hammer": ["stonehead_hammer", "clawband_hammer", "jotun_rune_hammer"],
	"greatmaul": ["stonehead_maul", "clawband_maul", "jotun_rune_maul"],
	"round_shield": ["hide_shield", "bloodbear_shield", "jotun_bulwark"],
}
const SETS := ["tribesman", "warlord", "bloodbear", "jotun_king"]
const REQUIREMENTS := [6, 30, 60, 90]

var _failures: Array[String] = []


func _init() -> void:
	_test_weapon_tiers()
	_test_weapon_ladder()
	_test_armor_tiers()
	_test_armor_scaling()
	_test_untiered_armor_stays_flat()
	_test_barbarian_starts_in_tier_1()
	_finish.call_deferred()


## The gear chest needs the scene tree running.
func _finish() -> void:
	_test_gear_chest_checks_requirements()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	if _failures.is_empty():
		print("test_gear_tiers: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _weapon(family: String, tier: int) -> WeaponData:
	var id: String = family if tier == 2 else FAMILIES[family][[0, 0, 1, 2][tier - 1]]
	return load("res://data/weapons/%s/%s.tres" % [family, id])


func _plate_set(tier: int) -> Array[ArmorData]:
	var out: Array[ArmorData] = []
	for piece in CATALOG.armor:
		if piece.tier == tier and piece.armor_type == ArmorData.ArmorType.PLATE:
			out.append(piece)
	return out


## The weapon tiers: same moves as their family, tiers 1 to 4, requirements
## 6 / 30 / 60 / 90 in Strength, lower base damage and higher scaling as
## they climb, all in the catalog.
func _test_weapon_tiers() -> void:
	for family in FAMILIES:
		var two := _weapon(family, 2)
		for t in range(1, 5):
			var w := _weapon(family, t)
			_check(w.tier == t and w.requirement == REQUIREMENTS[t - 1], "%s is tier %d, needs %d" % [w.id, t, REQUIREMENTS[t - 1]])
			_check(w.required_stats() == [&"strength"], "%s needs Strength" % w.id)
			_check(w.light_attack == two.light_attack and w.medium_attack == two.medium_attack
				and w.heavy_attack == two.heavy_attack and w.defense == two.defense, "%s has its family's moves" % w.id)
			_check(w.two_handed == two.two_handed and w.is_shield == two.is_shield and w.melee == two.melee,
				"%s is the same kind of weapon" % w.id)
			_check(CATALOG.weapons.has(w), "%s is in the catalog" % w.id)
			_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % w.id), "%s has art" % w.id)
			if t > 1:
				var below := _weapon(family, t - 1)
				_check(w.damage < below.damage and w.scaling.strength > below.scaling.strength,
					"%s: lower base, higher scaling than %s" % [w.id, below.id])


## The light, medium and heavy attacks' damage with `w` in hand at `points`
## Strength, added up.
func _attacks_damage(w: WeaponData, points: int) -> int:
	var s: FighterStats = PLAYER.duplicate()
	s.strength = points
	s.weapon = null if w.is_shield else w
	s.off_hand = w if w.is_shield else null
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(s, Vector2i.ZERO, 0)
	var f := sim.fighters[0]
	var total := 0
	for a in [w.light_attack, w.medium_attack, w.heavy_attack]:
		total += sim.hit_damage_milli(f, a, true)
	return total


## Each tier's attacks are about 10% stronger than the one below once its
## requirement is met (each attack's base is rounded to whole points, so
## the 3 are added up).
func _test_weapon_ladder() -> void:
	for family in FAMILIES:
		for t in range(2, 5):
			var w := _weapon(family, t)
			var below := _weapon(family, t - 1)
			var at: int = REQUIREMENTS[t - 1]
			var gain := _attacks_damage(w, at) * 1000 / _attacks_damage(below, at)
			_check(gain >= 1080 and gain <= 1120, "%s is about 10%% over %s at %d Strength (%.1f%%)" % [
				w.id, below.id, at, gain / 10.0 - 100])


## Each set: 4 pieces of Plate, its tier's requirement, a flat +0.25% a point
## scaling; values 100 / 125 / 155 / 190% and weight 100 / 130 / 165 / 200% of
## tier 1's; the Warlord set keeps its defense.
func _test_armor_tiers() -> void:
	var defense := []
	var weight := []
	for t in range(1, 5):
		var pieces := _plate_set(t)
		_check(pieces.size() == 4, "tier %d is a full set (%d pieces)" % [t, pieces.size()])
		var d := 0
		var w := 0
		for piece in pieces:
			d += piece.defense
			w += piece.weight
			_check(piece.requirement == REQUIREMENTS[t - 1] and piece.scaling == 25,
				"%s needs %d and scales" % [piece.id, REQUIREMENTS[t - 1]])
			_check(piece.resource_path.contains("/%s/" % SETS[t - 1]), "%s is in the %s set" % [piece.id, SETS[t - 1]])
			_check(ResourceLoader.exists("res://art/armor/%s/arm.png" % piece.art_folder())
				or DirAccess.get_files_at("res://art/armor/%s" % piece.art_folder()).size() > 0, "%s has art" % piece.id)
		defense.append(d)
		weight.append(w)
	_check(defense == [24, 30, 37, 46], "set defense 24 / 30 / 37 / 46 (%s)" % [defense])
	_check(weight == [20, 26, 33, 40], "set weight 20 / 26 / 33 / 40 (%s)" % [weight])


## Armor values grow with the stat: +0.25% per effective point.
func _test_armor_scaling() -> void:
	var s: FighterStats = PLAYER.duplicate()
	var pieces := _plate_set(2)
	for piece in pieces:
		s.set(CharacterSheet.ARMOR_KEYS[piece.slot], piece)
	s.strength = 0
	_check(s.total_defense() == 30, "the Warlord set gives 30 defense at Str 0 (%d)" % s.total_defense())
	s.strength = 90
	var rules := StatRules.new()
	var expected := 0
	for piece in pieces:
		# 90 Strength is 84 effective points: +21%.
		expected += piece.defense * (10000 + 84 * 25) / 10000
	_check(s.total_defense() == expected and expected > 30, "and %d at Str 90 (%d)" % [expected, s.total_defense()])
	_check(s.total_defense(rules) == s.total_defense(), "counted by the stat rules")
	# The sim takes the scaled defense off hits.
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(s, Vector2i.ZERO, 0)
	var t := sim.fighters[0]
	_check(sim.after_defense_milli(100000, t) == 100000 * CONFIG.defense_scale / (CONFIG.defense_scale + expected),
		"hits are reduced by the scaled defense")


## Pieces without a scaling (the generic tiers, soldier gear) keep their values.
func _test_untiered_armor_stays_flat() -> void:
	var s: FighterStats = PLAYER.duplicate()
	var piece: ArmorData = load("res://data/armor/tiers/plate/fortified_chest.tres")
	s.chest = piece
	s.strength = 90
	_check(piece.tier == 0 and piece.scaling == 0 and s.total_defense() == piece.defense,
		"a generic piece's defense stays flat")


## A new Barbarian starts in Tribesman gear (tier 1), meets its requirements
## and can carry it; the preset fights in the Warlord tier.
func _test_barbarian_starts_in_tier_1() -> void:
	var c := CharacterSheet.new()
	c.start_as(BARBARIAN)
	var s := c.fighter_stats()
	for item in c.owned:
		_check(item.tier == 1, "%s is tier 1" % item.display_name)
		if item is WeaponData:
			_check(item.requirements_met(s), "%s can be wielded at Str 6" % item.display_name)
		else:
			_check(s.meets_requirement(item), "%s can be worn at Str 6" % item.display_name)
	_check(c.owned.size() == 6, "a weapon, a shield and 4 armor pieces")
	_check(PRESET.weapon.tier == 2 and PRESET.chest.tier == 2, "the preset fights in the Warlord tier")


## The gear chest lists owned gear whose requirements aren't met, locked.
func _test_gear_chest_checks_requirements() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Brann"
	c.start_as(BARBARIAN)
	var warlord := _weapon("war_hammer", 2)
	var mantle: ArmorData = load("res://data/armor/warlord/fur_mantle.tres")
	c.owned.append(warlord)
	c.owned.append(mantle)
	roster.slots[0] = c
	roster.save()
	var chest := GearChest.new()
	root.add_child(chest)
	chest.open(roster, 0)
	_check(warlord in GearChest.choices(0, c), "the War Hammer is listed")
	_check(not chest.meets(warlord) and not chest.equip(0, warlord), "but can't be wielded at Str 6")
	_check(not chest.equip(GearChest.HANDS + ArmorData.Slot.CHEST, mantle), "nor the Fur Mantle worn")
	_check(chest.equip(0, _weapon("war_hammer", 1)), "the Stonehead Hammer can")
	c.stats[0] = 30
	_check(chest.meets(warlord) and chest.equip(0, warlord), "at Str 30 the War Hammer can")
	var old := CharacterSheet.from_dict({"name": "Old", "level": 1})
	chest.sheet = old
	_check(chest.meets(_weapon("war_hammer", 4)), "a character made before archetypes has no requirements")
	chest.queue_free()
