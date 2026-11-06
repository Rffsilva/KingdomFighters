extends SceneTree
## Headless tests for the archers (2026-11-06): every race has a Grunt bow, an archer waits at least 5 seconds
## between two shots, and a pack has at most one archer (dungeon rooms and the open world's camps). Run with:
##   godot --headless --path . --script res://tests/test_race_archers.gd

const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GRUNT: UnitData = preload("res://data/units/grunt.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const REGION: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const RACES := ["goblin", "skeleton", "orc", "troll", "demon", "dragonkin"]
const THEMES := ["crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost"]

var _failures: Array[String] = []


func _init() -> void:
	_test_every_race_has_an_archer()
	_test_archers_stay_out_of_normal_picks()
	_test_shot_cooldown()
	_test_one_archer_per_dungeon_room()
	_test_one_archer_per_camp()
	if _failures.is_empty():
		print("test_race_archers: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_every_race_has_an_archer() -> void:
	for id in RACES:
		var race: RaceData = load("res://data/races/%s.tres" % id)
		var bow := race.archer_weapon_for(GRUNT.id)
		_check(bow != null, "%s have an archer's bow" % id)
		if bow == null:
			continue
		_check(bow.ranged and bow.archer and bow.two_handed, "%s: the bow is Ranged, an archer's and two handed" % id)
		_check(bow.soldier_unit == GRUNT.id and not CATALOG.weapons.has(bow), "%s: the bow is a Grunt's, soldiers only" % id)
		_check(bow.shot_cooldown_ticks >= 300, "%s: at least 5 seconds between shots" % id)
		_check(bow.light_attack != null and bow.medium_attack != null and bow.heavy_attack != null and bow.defense != null,
			"%s: the bow has all 4 moves" % id)
		_check(bow.light_attack.projectile != null, "%s: the bow's light shoots an arrow" % id)
		_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % bow.id), "%s: the bow has art" % id)
		_check(ResourceLoader.exists("res://art/icons/weapons/%s.png" % bow.id), "%s: the bow has an icon" % id)
		var held := BRIGAND.with_race(race, GRUNT).equipped_as_soldier(1)
		_check(held.weapon == bow, "%s: variant 1 is the bow" % id)
		var archer := BRIGAND.with_race(race, GRUNT).equipped_as_soldier(0, true, true)
		_check(archer.weapon == bow, "%s: an archer spawn carries the bow" % id)


func _test_archers_stay_out_of_normal_picks() -> void:
	for id in RACES:
		var race: RaceData = load("res://data/races/%s.tres" % id)
		for variant in 6:
			var stats := BRIGAND.with_race(race, GRUNT).equipped_as_soldier(variant, true)
			_check(stats.weapon != null and not stats.weapon.archer, "%s: a normal Grunt carries no bow (variant %d)" % [id, variant])


## An archer's shots are at least `shot_cooldown_ticks` apart, whatever the AI profile says.
func _test_shot_cooldown() -> void:
	for id in RACES:
		var race: RaceData = load("res://data/races/%s.tres" % id)
		var archer := BRIGAND.with_race(race, GRUNT).equipped_as_soldier(0, true, true)
		var player: FighterStats = PLAYER.duplicate()
		player.level = 30
		var sim := CombatSim.new(CONFIG, 5)
		sim.add_fighter(player, Vector2i(0, 0), 0)
		sim.add_fighter(archer, Vector2i(220, 0), 4)
		var shots: Array[int] = []
		var serial := -1
		for t in 1800:
			sim.step([null] as Array[SimInput])
			var f := sim.fighters[1]
			if f.status == FighterState.Status.ACTION and f.action_serial != serial and f.action.projectile != null:
				serial = f.action_serial
				shots.append(t)
		_check(shots.size() >= 2, "%s: the archer shoots more than once in 30 s (%d)" % [id, shots.size()])
		for k in range(1, shots.size()):
			_check(shots[k] - shots[k - 1] >= archer.weapon.shot_cooldown_ticks,
				"%s: shots %d ticks apart" % [id, shots[k] - shots[k - 1]])


func _test_one_archer_per_dungeon_room() -> void:
	var archers := 0
	for id in THEMES:
		var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % id)
		for level in range(1, 5):
			for seed_value in [1, 2, 3]:
				var map := DungeonGenerator.generate(theme, level, seed_value, 1)
				if map == null:
					continue
				var per_room := {}
				for s in map.spawns:
					if s.get("archer", false):
						archers += 1
						per_room[s.room] = int(per_room.get(s.room, 0)) + 1
						_check(s.rank == &"grunt", "%s: only a Grunt is an archer" % id)
						var stats := DungeonRunner.monster_stats(theme, s)
						_check(stats.weapon != null and stats.weapon.archer, "%s: the spawn carries a bow" % id)
				for room in per_room:
					_check(per_room[room] == 1, "%s level %d: one archer to a room" % [id, level])
	_check(archers > 0, "the dungeons have archers")


func _test_one_archer_per_camp() -> void:
	var archers := 0
	for seed_value in range(1, 6):
		var map := WorldGenerator.generate(REGION, seed_value, 1, 3)
		for camp in map.camps:
			var n := 0
			for s in camp.spawns:
				if s.get("archer", false):
					n += 1
					_check(s.rank == &"grunt", "only a Grunt is a camp's archer")
			_check(n <= 1, "camp %d has at most one archer (%d)" % [camp.id, n])
			archers += n
	_check(archers > 0, "the camps have archers")
