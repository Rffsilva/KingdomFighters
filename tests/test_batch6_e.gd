extends SceneTree
## Headless tests for bug batch 6, round 2, bundle E (rules): a replica's guard is not turned into a Unique, a planted
## zone (Black Hole) holds what it pulls instead of dragging it out, Shove of Faith shoves, a rank of "+10% damage" on
## a hit of 1 does something, the Bell Vault's "mends more" node reaches the bell, the Glossary has no dodge charges,
## the Reserve text names no Ultimates. Run with:
##   godot --headless --path . --script res://tests/test_batch6_e.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const Glossary := preload("res://scripts/game/glossary.gd")

var _failures: Array[String] = []


func _init() -> void:
	_test_replica_guard_stays_a_guard()
	_test_black_hole_holds_what_it_pulls()
	_test_shove_of_faith_shoves()
	_test_small_damage_ranks_count()
	_test_bell_heal_node_reaches_the_bell()
	_test_a_boss_is_not_shoved_by_bodies()
	_test_words()
	if _failures.is_empty():
		print("test_batch6_e: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _test_replica_guard_stays_a_guard() -> void:
	for replica in [false, true]:
		var p: FighterStats = PLAYER.duplicate()
		p.weapon = HAMMER
		p.replica = replica
		var sim := CombatSim.new(CONFIG, 1)
		sim.add_fighter(p, Vector2i.ZERO, 0)
		sim.add_fighter(DUMMY.duplicate(), Vector2i(200, 0), 4)
		var ticks_as_unique := 0
		for k in 30:
			var a := SimInput.new()
			a.unique = k == 0
			a.defense_held = k == 0
			var inputs: Array[SimInput] = [a, SimInput.new()]
			sim.step(inputs)
			var f := sim.fighters[0]
			if f.status == FighterState.Status.ACTION and f.action == HAMMER.unique_action():
				ticks_as_unique += 1
		if replica:
			_check(ticks_as_unique == 0, "a replica's guard is never turned into the Unique (%d ticks)" % ticks_as_unique)
		else:
			_check(ticks_as_unique > 0, "the owner's own guard let go within the tap window is the Unique")


func _test_black_hole_holds_what_it_pulls() -> void:
	var special: ActionData = load("res://data/specials/black_hole.tres")
	var p: FighterStats = PLAYER.duplicate()
	p.specials = [special, null]
	p.infinite_specials = true
	p.team = 1
	var sim := CombatSim.new(CONFIG, 3)
	sim.add_fighter(p, Vector2i.ZERO, 2)
	var d: FighterStats = DUMMY.duplicate()
	d.max_health = 90000
	d.team = 0
	sim.add_fighter(d, Vector2i(0, 270), 0)
	sim.scripted_monsters = true
	sim.fighters[1].dormant = false
	var nearest := 100000
	for k in 340:
		var a := SimInput.new()
		a.aim_dir = 2
		a.special_1 = k == 5
		var inputs: Array[SimInput] = [a, SimInput.new()]
		sim.step(inputs)
		nearest = mini(nearest, sim.fighters[1].pos.y / CombatSim.UNITS_PER_PX)
	_check(nearest >= 200, "the Black Hole keeps the enemy in the hole, not dragged to the caster (nearest y %d)" % nearest)


func _test_shove_of_faith_shoves() -> void:
	# Every Skill that has a knockback node in its tree, or a card that says it throws foes back, really shoves.
	for n in ["shove_of_faith", "wings_of_mercy", "avatar_of_dawn", "spear_lunge_beast", "primal_roar", "backflip_shot", "rolling_volley"]:
		var special: ActionData = load("res://data/specials/%s.tres" % n)
		_check(special.shoves and special.push_distance > 0, "%s shoves" % n)


func _test_small_damage_ranks_count() -> void:
	for path in ["res://data/specials/consecrate.tres", "res://data/specials/gravity_well.tres"]:
		var base: ActionData = load(path)
		var up := SkillUpgrades.bake(base, ["power" if path.contains("consecrate") else "heavy"])
		_check(up.damage > base.damage, "%s: one rank of +10%% damage adds at least 1 (%d -> %d)" % [path, base.damage, up.damage])


func _test_bell_heal_node_reaches_the_bell() -> void:
	var base: ActionData = load("res://data/specials/scythe_vault.tres")
	var up := SkillUpgrades.bake(base, ["loud"])
	_check(base.after_zone != null and up.after_zone != null and up.after_zone.projectile.heal_pulse > base.after_zone.projectile.heal_pulse,
		"Bell Vault 'mends 15% more' mends more")


func _test_a_boss_is_not_shoved_by_bodies() -> void:
	var unit: UnitData = load("res://data/units/goblin_warlord.tres")
	var race: RaceData = load("res://data/races/goblin.tres")
	var boss := DungeonRunner.soldier_stats(race, "goblin_warlord", 30)
	var sim := CombatSim.new(CONFIG, 5)
	var p: FighterStats = PLAYER.duplicate()
	p.team = 1
	sim.add_fighter(p, Vector2i.ZERO, 2)
	sim.add_fighter(boss, Vector2i(0, 120), 0)
	sim.scripted_monsters = true
	sim.fighters[1].dormant = false
	var at := sim.fighters[1].pos
	for k in 120:
		var a := SimInput.new()
		a.move_dir = 2
		var inputs: Array[SimInput] = [a, SimInput.new()]
		sim.step(inputs)
	_check(sim.fighters[1].pos == at, "a boss is not shoved by a fighter walking into it (%s -> %s)" % [at, sim.fighters[1].pos])
	_check(unit != null, "the warlord unit loads")


func _test_words() -> void:
	var text := Glossary.text(CONFIG, Color.WHITE)
	_check(not text.contains("costs its charge") and not text.contains("spends one of your Stamina") and not text.contains("[b]dodge refill[/b]"),
		"the Glossary has no dodge charges")
	_check(text.contains("a tap strikes, holding Y raises the shield"), "the Glossary's Block is the held Block")
	var table: AttributeTable = load("res://data/attributes/attribute_table.tres")
	for a in table.attributes:
		_check(not a.description.contains("Ultimate"), "%s names no Ultimates" % a.id)
	for path in ["res://data/archetypes/ranger.tres", "res://data/archetypes/monk.tres", "res://data/archetypes/assassin.tres",
			"res://data/archetypes/gladiator.tres", "res://data/specials/viper_knife.tres", "res://data/specials/death_lotus.tres",
			"res://data/specials/knifepoint_rush.tres"]:
		var r = load(path)
		_check(not str(r.description).contains("Dexterity"), "%s says Agility" % path)
