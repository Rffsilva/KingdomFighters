extends SceneTree
## A planted zone (Burning Ground, Black Hole...) hurts every enemy standing in
## it on each pulse, not one enemy per pulse. Run with:
##   godot --headless --path . --script res://tests/test_zone_multi_hit.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const HOLY_WEAPON: WeaponData = preload("res://data/weapons/censer_flail/squire_flail.tres")
const BURNING_GROUND: ActionData = preload("res://data/specials/burning_ground.tres")
const ARCANE_ORB: ActionData = preload("res://data/specials/arcane_orb.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_planted_zones_hit_everyone,
		test_burning_ground_hurts_three_enemies,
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


func test_planted_zones_hit_everyone() -> void:
	_check(BURNING_GROUND.projectile.hits_everyone(), "Burning Ground's zone hits everyone in it")
	_check(not ARCANE_ORB.projectile.hits_everyone(),
		"a moving orb still hits one target")


## The caster with Burning Ground and three enemies inside its zone.
func test_burning_ground_hurts_three_enemies() -> void:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = HOLY_WEAPON
	player.off_hand = null
	var none: Array[ActionData] = []
	player.supers = none
	player.ultimate = null
	var only: Array[ActionData] = [BURNING_GROUND]
	player.specials = only
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	for k in 3:
		var d: FighterStats = DUMMY.duplicate()
		d.ai_attack_interval = 0
		d.weapon = null
		sim.add_fighter(d, Vector2i(50 + 12 * k, -30 + 30 * k), 4)
	var hurt := {}
	for i in 120:
		var inputs: Array[SimInput] = []
		for _k in sim.fighters.size():
			inputs.append(SimInput.new())
		if i == 0:
			inputs[0].special_1 = true
		sim.step(inputs)
		for e in sim.events:
			if e.get("type") == "hit":
				hurt[e.target] = true
	_check(hurt.has(1) and hurt.has(2) and hurt.has(3), "all 3 enemies were hit (got %s)" % [hurt.keys()])
