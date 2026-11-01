extends SceneTree
## Headless tests for the gear tiers (docs/design/equipment-and-loot.md, Gear
## tiers): every archetype's 4 tiers of weapons and armor, the 10% weapon
## ladder, armor scaling and the requirements in the gear chest. Run with:
##   godot --headless --path . --script res://tests/test_gear_tiers.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const BARBARIAN: ArchetypeData = preload("res://data/archetypes/barbarian.tres")
const PRESET: FighterStats = preload("res://data/presets/barbarian_war_hammer.tres")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const TEST_SAVE := "user://test_gear_tiers.json"
## The Barbarian's sets, tier 1 to 4.
const SETS := ["tribesman", "warlord", "bloodbear", "jotun_king"]
const REQUIREMENTS := [6, 30, 60, 90]
## The archetypes' armor types (each has a set per tier).
const TIERED_TYPES := [ArmorData.ArmorType.PLATE, ArmorData.ArmorType.ARCANE, ArmorData.ArmorType.DUELIST,
	ArmorData.ArmorType.VESTMENTS, ArmorData.ArmorType.BRIGANDINE, ArmorData.ArmorType.TEMPLAR_MAIL,
	ArmorData.ArmorType.BARKHIDE, ArmorData.ArmorType.SHADOWWEAVE, ArmorData.ArmorType.RUNECLOTH,
	ArmorData.ArmorType.PILGRIM_WRAPS]
const ARMOR_STATS := ["defense", "barrier", "glancing_percent", "health_percent"]

var _failures: Array[String] = []


func _init() -> void:
	_test_weapon_tiers()
	_test_weapon_ladder()
	_test_armor_tiers()
	_test_barbarian_sets()
	_test_armor_scaling()
	_test_untiered_armor_stays_flat()
	_test_archetypes_start_in_tier_1()
	_test_tomes_turn_with_the_fighter()
	_test_shields_and_blades_turn_with_the_fighter()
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


## The tier 2 weapons of the archetypes' families (the presets' weapons).
func _families() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for w in CATALOG.weapons:
		if w.tier == 2:
			out.append(w)
	return out


## Family `two`'s weapon of tier `tier`.
func _tier_of(two: WeaponData, tier: int) -> WeaponData:
	if tier == 2:
		return two
	for w in CATALOG.weapons:
		if w.tier == tier and w.family == two.id:
			return w
	return null


func _weapon(family: String, tier: int) -> WeaponData:
	return _tier_of(load("res://data/weapons/%s/%s.tres" % [family, family]), tier)


## A tier's requirement: half in each stat for a hybrid.
func _requirement(tier: int, stats: int, off_hand := false) -> int:
	return REQUIREMENTS[tier - 1] / stats / (2 if off_hand else 1)


func _top_weight(w: WeaponData) -> int:
	var top := 0
	for key in [&"strength", &"intelligence", &"dexterity", &"spirit", &"speed"]:
		top = maxi(top, int(w.scaling.get(key)))
	return top


## The 3 weapon tiers next to each family's tier 2 weapon: the same moves
## and kind, requirements 6 / 30 / 60 / 90 in its main stats (half in each
## for a hybrid), a higher base damage and the same scaling as they climb
## (a spell weapon keeps its base and grows its scaling, an off hand grows its weight), all in the catalog and drawn.
func _test_weapon_tiers() -> void:
	var families := _families()
	_check(families.size() == 24, "24 weapon families have tiers (%d)" % families.size())
	for two in families:
		var stats := two.required_stats()
		for t in range(1, 5):
			var w := _tier_of(two, t)
			if w == null:
				_check(false, "%s has a tier %d" % [two.id, t])
				continue
			_check(w.requirement == _requirement(t, stats.size(), two.is_off_hand()),
				"%s needs %d (an off hand needs half)" % [w.id, _requirement(t, stats.size(), two.is_off_hand())])
			_check(w.required_stats() == stats, "%s needs its family's stats" % w.id)
			_check(w.family_id() == two.id, "%s is of the %s family" % [w.id, two.id])
			_check(w.light_attack == two.light_attack and w.medium_attack == two.medium_attack
				and w.heavy_attack == two.heavy_attack and w.defense == two.defense, "%s has its family's moves" % w.id)
			_check(w.two_handed == two.two_handed and w.is_shield == two.is_shield and w.melee == two.melee
				and w.magic == two.magic and w.holy == two.holy and w.ranged == two.ranged,
				"%s is the same kind of weapon" % w.id)
			_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % w.id)
				or ResourceLoader.exists("res://art/weapons/%s/arm.png" % w.id), "%s has art" % w.id)
			if t > 1:
				var below := _tier_of(two, t - 1)
				if below == null:
					continue
				var spell := two.magic or two.holy
				if two.is_off_hand():
					# An off hand's weight is the strength of its block: it grows with the tier.
					_check(w.damage <= below.damage, "%s: a lower base than %s" % [w.id, below.id])
					_check(_top_weight(w) > _top_weight(below), "%s: higher scaling than %s" % [w.id, below.id])
				elif spell:
					_check(w.damage == below.damage, "%s: the same base as %s" % [w.id, below.id])
					_check(_top_weight(w) > _top_weight(below), "%s: higher scaling than %s" % [w.id, below.id])
				else:
					# About one scaling for every tier (2026-10-30): the base makes the step, the
					# weight only takes up what whole-point bases miss.
					_check(w.damage > below.damage, "%s: a higher base than %s" % [w.id, below.id])
					_check(absi(_top_weight(w) - _top_weight(below)) * 100 <= _top_weight(below) * 20,
						"%s: about the same scaling as %s" % [w.id, below.id])


## The light, medium and heavy attacks' damage with `w` in hand at `points`
## in each of its main stats, added up.
func _attacks_damage(w: WeaponData, points: int) -> int:
	var s: FighterStats = PLAYER.duplicate()
	for key in w.required_stats():
		s.set(key, points)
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
	for two in _families():
		for t in range(2, 5):
			var w := _tier_of(two, t)
			var below := _tier_of(two, t - 1)
			if w == null or below == null or w.is_off_hand():
				continue
			var at: int = w.requirement
			var gain := _attacks_damage(w, at) * 1000 / _attacks_damage(below, at)
			# The ladder was solved with Strength's old flat melee bonus (10%); Strength is
			# a percent now, so the gain reads up to about 16%.
			_check(gain >= 1080 and gain <= 1170, "%s is about 10%% over %s at %d (%.1f%%)" % [
				w.id, below.id, at, gain / 10.0 - 100])


## A tier's full set of an armor type.
func _set_of(type: int, tier: int) -> Array[ArmorData]:
	var out: Array[ArmorData] = []
	for piece in CATALOG.armor:
		if piece.tier == tier and piece.armor_type == type:
			out.append(piece)
	return out


func _total(pieces: Array[ArmorData], key: String) -> int:
	var t := 0
	for piece in pieces:
		t += int(piece.get(key))
	return t


## Each archetype's armor type has a full set per tier: 4 pieces, its tier's
## requirement, +0.25% a point; every value and the weight grow tier on
## tier, and tier 1 can be carried at level 1.
func _test_armor_tiers() -> void:
	var capacity := StatRules.new().base_carry_capacity
	for type in TIERED_TYPES:
		var sets: Array = []
		for t in range(1, 5):
			var pieces := _set_of(type, t)
			sets.append(pieces)
			_check(pieces.size() == 4, "type %d tier %d is a full set (%d pieces)" % [type, t, pieces.size()])
			var slots := {}
			for piece in pieces:
				slots[piece.slot] = true
				var stats: int = maxi(piece.required_stats().size(), 1)
				_check(piece.requirement == _requirement(t, stats) and piece.scaling == 25,
					"%s needs %d and scales" % [piece.id, _requirement(t, stats)])
				_check(DirAccess.get_files_at("res://art/armor/%s" % piece.art_folder()).size() > 0,
					"%s has art" % piece.id)
			_check(slots.size() == 4, "type %d tier %d covers every slot" % [type, t])
		_check(_total(sets[0], "weight") <= capacity, "type %d's tier 1 set can be carried at level 1" % type)
		for t in range(1, 4):
			_check(_total(sets[t], "weight") > _total(sets[t - 1], "weight"), "type %d tier %d weighs more" % [type, t + 1])
			for key in ARMOR_STATS:
				if _total(sets[0], key) > 0:
					_check(_total(sets[t], key) > _total(sets[t - 1], key), "type %d tier %d has more %s" % [
						type, t + 1, key])


## The Barbarian's sets: Plate, values 100 / 125 / 155 / 190% and weight
## 100 / 130 / 165 / 200% of tier 1's; the Warlord set keeps its defense.
func _test_barbarian_sets() -> void:
	var defense := []
	var weight := []
	for t in range(1, 5):
		var pieces := _set_of(ArmorData.ArmorType.PLATE, t)
		for piece in pieces:
			_check(piece.resource_path.contains("/%s/" % SETS[t - 1]), "%s is in the %s set" % [piece.id, SETS[t - 1]])
		defense.append(_total(pieces, "defense"))
		weight.append(_total(pieces, "weight"))
	_check(defense == [24, 30, 37, 46], "set defense 24 / 30 / 37 / 46 (%s)" % [defense])
	_check(weight == [20, 26, 33, 40], "set weight 20 / 26 / 33 / 40 (%s)" % [weight])


## Armor values grow with the stat: +0.25% per effective point.
func _test_armor_scaling() -> void:
	var s: FighterStats = PLAYER.duplicate()
	var pieces := _set_of(ArmorData.ArmorType.PLATE, 2)
	for piece in pieces:
		s.set(CharacterSheet.ARMOR_KEYS[piece.slot], piece)
	s.strength = 0
	_check(s.total_defense() == 0, "the Warlord set gives nothing at Str 0 (%d)" % s.total_defense())
	s.strength = pieces[0].requirement
	_check(s.total_defense() >= 30, "the Warlord set gives 30 defense once Str is met (%d)" % s.total_defense())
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


## Every tome (a book that turns with the fighter, the rig's books with
## "turns") has its art for each drawn facing, so it turns with the Scholar
## on every tier.
func _test_tomes_turn_with_the_fighter() -> void:
	var rig: SpriteRig = load("res://art/human/rig.tres")
	var tomes := 0
	for w in CATALOG.weapons:
		var entry: Dictionary = rig.books.get(w.family_id(), {})
		if not entry.get("turns", false):
			continue
		tomes += 1
		for dir in ["S", "SE", "E", "NE", "N"]:
			var path := "%s/%s/weapon_%s.png" % [rig.weapon_folder, w.id, dir]
			_check(ResourceLoader.exists(path), "%s has its %s art" % [w.id, dir])
	_check(tomes >= 4, "the 4 tier tomes turn (found %d)" % tomes)


## Shields and held blades, hammers and staffs have art for each drawn facing.
func _test_shields_and_blades_turn_with_the_fighter() -> void:
	var rig: SpriteRig = load("res://art/human/rig.tres")
	var checked := 0
	for w in CATALOG.weapons:
		var id := w.family_id()
		if rig.books.has(id) or id in rig.off_hand_held or rig.dangling.has(id) or w.id == "fists":
			continue
		if not ResourceLoader.exists("%s/%s/weapon.png" % [rig.weapon_folder, w.id]):
			continue
		checked += 1
		for dir in ["S", "SE", "E", "NE", "N"]:
			_check(ResourceLoader.exists("%s/%s/weapon_%s.png" % [rig.weapon_folder, w.id, dir]), "%s has its %s art" % [w.id, dir])
	_check(checked >= 40, "weapons and shields turn (found %d)" % checked)


## A new character of any archetype starts in its tier 1 gear, meets its
## requirements and can carry it; the presets fight in tier 2.
func _test_archetypes_start_in_tier_1() -> void:
	var rules := StatRules.new()
	for arch in ARCHETYPES.archetypes:
		var c := CharacterSheet.new()
		c.start_as(arch)
		var s := c.fighter_stats()
		var weight := 0
		for item in c.owned:
			_check(item.tier == 1, "%s: %s is tier 1" % [arch.id, item.display_name])
			if item is WeaponData:
				_check(item.requirements_met(s), "%s: %s can be wielded" % [arch.id, item.display_name])
			else:
				_check(s.meets_requirement(item), "%s: %s can be worn" % [arch.id, item.display_name])
				weight += item.weight
		_check(weight <= rules.carry_capacity(s), "%s can carry its armor (%d)" % [arch.id, weight])
		var preset: FighterStats = load(_preset_path(arch.id))
		_check(preset.weapon.tier >= 3 and preset.chest.tier == preset.weapon.tier, "the %s preset fights in tier 3 or 4" % arch.id)
	var barbarian := CharacterSheet.new()
	barbarian.start_as(BARBARIAN)
	_check(barbarian.owned.size() == 6, "a Barbarian starts with a weapon, a shield and 4 armor pieces")
	_check(PRESET.weapon.tier == 4, "the Barbarian preset fights in the Jotun King tier")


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
	chest.account_path = "user://test_gear_tiers_account.json"
	root.add_child(chest)
	chest.open(roster, 0)
	_check(warlord in GearChest.choices(0, c, chest._armory_copies()), "the War Hammer is listed (it waits in the Armory)")
	_check(not chest.meets(warlord) and not chest.equip(0, warlord), "but can't be wielded at Str 6")
	_check(not chest.equip(GearChest.HANDS + ArmorData.Slot.CHEST, mantle), "nor the Fur Mantle worn")
	_check(chest.equip(0, _weapon("war_hammer", 1)), "the Stonehead Hammer can")
	c.stats[0] = 30
	_check(chest.meets(warlord) and chest.equip(0, warlord), "at Str 30 the War Hammer can")
	var old := CharacterSheet.from_dict({"name": "Old", "level": 1})
	chest.sheet = old
	_check(chest.meets(_weapon("war_hammer", 4)), "a character made before archetypes has no requirements")
	chest.queue_free()


## The first preset of an archetype (data/presets/<archetype>_<weapon>.tres).
func _preset_path(archetype) -> String:
	for f in DirAccess.get_files_at("res://data/presets"):
		if f.begins_with(str(archetype) + "_") and f.ends_with(".tres"):
			return "res://data/presets/" + f
	return ""
