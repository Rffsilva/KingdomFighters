extends SceneTree
## Bug batch 5, bundle A (2026-12-09): Skills and gear rules that did less than their text. Assassinate, Final Contract and
## Bell Vault hit an enemy near or far (their blade used to swing after the dash, past it), Migration's herd runs again
## from where it set off, a Special whose heal sits in a part, a trail or a zone counts as healing for the Shepherd's
## discount, and a piece worn short of its requirement gives no armor attribute. Run with:
##   godot --headless --path . --script res://tests/test_batch5_a.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FighterLoadout := preload("res://scripts/game/fighter_loadout.gd")
const BIG_HEALTH := 1000000

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_dashes_that_pass_through_hit_near_and_far,
		test_migration_runs_the_herd_again_from_where_it_set_off,
		test_a_special_that_heals_in_a_part_counts_as_healing,
		test_a_piece_worn_short_gives_no_attribute,
		test_long_trail_lengthens_the_trail,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _preset(arch: String) -> FighterStats:
	for f in DirAccess.get_files_at("res://data/presets"):
		if f.begins_with(arch + "_") and f.ends_with(".tres"):
			return load("res://data/presets/" + f)
	return null


## A sim with a level 30 `arch` holding `skill`, and a dummy at each of `spots` (px, south of it); the damage each took
## after `ticks` of the Skill cast at tick 5.
func _cast(arch: String, is_super: bool, skill: ActionData, spots: Array, ticks: int) -> Array[int]:
	var preset := _preset(arch)
	var me: FighterStats = PLAYER.duplicate()
	FighterLoadout.dress(me, preset)
	for stat in [&"level", &"strength", &"precision", &"intelligence", &"spirit", &"max_health"]:
		if stat in preset:
			me.set(stat, preset.get(stat))
	if is_super:
		me.specials = [null, null]
		me.supers = [skill]
	else:
		me.specials = [skill, null]
		me.supers = []
	me.team = 1
	me.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(me, Vector2i.ZERO, 2)
	for at in spots:
		var d: FighterStats = DUMMY.duplicate()
		d.team = 2
		d.health_regen = false
		d.ai_attack_interval = 0
		d.max_health = BIG_HEALTH
		sim.add_fighter(d, at, 4)
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	var before: Array[int] = []
	for f in sim.fighters:
		before.append(f.health_milli)
	for i in ticks:
		var p := SimInput.new()
		if i == 5:
			p.move_dir = 2
			if is_super:
				p.super_move = true
			else:
				p.special_1 = true
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)
	var lost: Array[int] = []
	for i in range(1, sim.fighters.size()):
		lost.append(maxi(before[i] - sim.fighters[i].health_milli, 0))
	return lost


func test_the_dashes_that_pass_through_hit_near_and_far() -> void:
	var cases := [["assassin", false, "res://data/specials/assassinate.tres"], ["assassin", true, "res://data/supers/final_contract.tres"],
		["monk", false, "res://data/specials/scythe_vault.tres"]]
	for c in cases:
		for dist in [40, 100, 160]:
			var lost := _cast(c[0], c[1], load(c[2]), [Vector2i(0, dist)], 120)
			_check(lost[0] > 0, "%s hits an enemy %d px ahead" % [c[2], dist])


func test_migration_runs_the_herd_again_from_where_it_set_off() -> void:
	var stampede: ActionData = load("res://data/supers/stampede.tres")
	var spots := [Vector2i(0, 60), Vector2i(0, 150), Vector2i(0, 250), Vector2i(0, 400)]
	var plain := 0
	for l in _cast("druid", true, SkillUpgrades.bake(stampede, []), spots, 400):
		plain += l
	var migrated := 0
	for l in _cast("druid", true, SkillUpgrades.bake(stampede, ["migration"]), spots, 400):
		migrated += l
	_check(plain > 0, "the plain herd hits")
	_check(migrated * 10 > plain * 13, "two more runs add at least a third (%d against %d)" % [migrated, plain])


func test_a_special_that_heals_in_a_part_counts_as_healing() -> void:
	var sim := CombatSim.new(CONFIG)
	for path in ["res://data/specials/iron_march.tres", "res://data/specials/scythe_vault.tres", "res://data/specials/mending_light.tres"]:
		_check(sim._heals(load(path)), "%s heals" % path)
	for path in ["res://data/specials/arcane_bolt.tres", "res://data/specials/skull_cracker.tres"]:
		_check(not sim._heals(load(path)), "%s does not heal" % path)


func test_a_piece_worn_short_gives_no_attribute() -> void:
	var table: AttributeTable = load("res://data/attributes/attribute_table.tres")
	var kind := -1
	for i in table.attributes.size():
		if table.attributes[i].id == &"vitality":
			kind = i
	var code := table.code(kind, 2)
	var piece: ArmorData = load("res://data/armor/starweaver/starweaver_chest.tres").duplicate()
	piece.attributes = [code]
	piece.rarity = 1
	var stats: FighterStats = PLAYER.duplicate()
	stats.chest = piece
	stats.intelligence = 0
	stats.spirit = 0
	var effect := table.effect_of(code)
	_check(stats.armor_attribute(effect) == 0, "a piece short of its requirement adds nothing")
	stats.intelligence = 999
	stats.spirit = 999
	_check(stats.armor_attribute(effect) == table.value_of(code), "once the requirement is met it adds its value")


func test_long_trail_lengthens_the_trail() -> void:
	var dash: ActionData = load("res://data/specials/lightwing_dash.tres")
	var plain := SkillUpgrades.bake(dash, ["range"])
	var one := SkillUpgrades.bake(dash, ["range", "last"])
	var two := SkillUpgrades.bake(dash, ["range", "last", "last"])
	_check(one.trail_action.projectile.lifetime > plain.trail_action.projectile.lifetime, "one rank lengthens the trail")
	_check(two.trail_action.projectile.lifetime > one.trail_action.projectile.lifetime, "two ranks lengthen it more")
