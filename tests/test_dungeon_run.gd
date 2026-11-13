extends SceneTree
## Headless tests for running a dungeon: teams, sleeping monsters,
## the room runner (waking, clearing, spikes, the end), the
## Gatekeeper's menu and the dungeon scene. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_run.gd

const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GOBLIN: RaceData = preload("res://data/races/goblin.tres")
const GRUNT: UnitData = preload("res://data/units/grunt.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Dungeon := preload("res://scripts/game/dungeon.gd")
const DungeonScene := Dungeon
const Courtyard := preload("res://scripts/game/courtyard.gd")
const DungeonGate := preload("res://scripts/game/dungeon_gate.gd")
const TEST_SAVE := "user://test_dungeon_run.json"
const TEST_ACCOUNT := "user://test_dungeon_run_account.json"
const U := CombatSim.UNITS_PER_PX

var _failures: Array[String] = []


func _init() -> void:
	_test_teams()
	_test_arrows_pass_allies()
	_test_no_dungeon_archers()
	_test_dormant()
	_test_hazard()
	_test_pack_wakes()
	_test_runner()
	_test_skeleton_room()
	_test_spikes()
	_test_xp()
	_test_chests()
	_test_boss_end()
	_test_minimap()
	_test_run()
	_test_gate_menu.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _step(sim: CombatSim, ticks: int, input := SimInput.new()) -> void:
	for k in ticks:
		var inputs: Array[SimInput] = [input]
		for i in range(1, sim.fighters.size()):
			inputs.append(SimInput.new())
		sim.step(inputs)


func _sim_with(walls: Array[Rect2i] = []) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.walls = walls
	return CombatSim.new(config, 3)


## Fighters of one team don't hurt each other; team 0 is everyone against
## everyone.
func _test_teams() -> void:
	var sim := _sim_with()
	var a_stats: FighterStats = PLAYER.duplicate()
	a_stats.team = 1
	var b_stats: FighterStats = PLAYER.duplicate()
	b_stats.team = 1
	sim.add_fighter(a_stats, Vector2i(-40, 0), 0)
	sim.add_fighter(b_stats, Vector2i(40, 0), 4)
	_check(not CombatSim.hostile(sim.fighters[0], sim.fighters[1]), "teammates aren't enemies")
	var light := SimInput.new()
	light.normal = true
	_step(sim, 60, light)
	_check(sim.fighters[1].health_milli == sim.fighters[1].max_health() * 1000, "a teammate's light attack hurts nobody")
	var other := _sim_with()
	other.add_fighter(PLAYER.duplicate(), Vector2i(-40, 0), 0)
	other.add_fighter(PLAYER.duplicate(), Vector2i(40, 0), 4)
	_check(CombatSim.hostile(other.fighters[0], other.fighters[1]), "team 0 is everyone against everyone")
	_step(other, 60, light)
	_check(other.fighters[1].health_milli < other.fighters[1].max_health() * 1000, "...and the attack lands")
	var enemy: FighterStats = PLAYER.duplicate()
	enemy.team = 2
	var third := sim.add_fighter(enemy, Vector2i(0, 200), 0)
	_check(CombatSim.hostile(sim.fighters[0], sim.fighters[third]), "teams 1 and 2 are enemies")


## A soldier's arrow flies through the soldiers on its team and hits the enemy
## behind them; with no teams (team 0) the same arrow stops at the first body.
func _test_arrows_pass_allies() -> void:
	for team in [2, 0]:
		var sim := _sim_with()
		var archer: FighterStats = BRIGAND.with_race(GOBLIN, GRUNT).equipped_as_soldier(1)
		var ally: FighterStats = BRIGAND.with_race(GOBLIN, GRUNT).equipped_as_soldier(0)
		var target: FighterStats = PLAYER.duplicate()
		archer.team = team
		ally.team = team
		target.team = 1 if team != 0 else 0
		sim.add_fighter(archer, Vector2i(0, 0), 0)
		sim.add_fighter(ally, Vector2i(160, 0), 4)
		sim.add_fighter(target, Vector2i(420, 0), 4)
		var shoot := SimInput.new()
		shoot.normal = true
		for k in 150:
			var inputs: Array[SimInput] = [shoot if k == 0 else SimInput.new(), SimInput.new(), SimInput.new()]
			sim.step(inputs)
		var ally_hurt: bool = sim.fighters[1].health_milli < sim.fighters[1].max_health() * 1000
		var target_hurt: bool = sim.fighters[2].health_milli < sim.fighters[2].max_health() * 1000
		if team == 0:
			_check(ally_hurt and not target_hurt, "with no teams the arrow stops at the first body")
		else:
			_check(not ally_hurt, "an arrow flies through the soldier in front of the archer")
			_check(target_hurt, "...and hits the enemy behind it")


## Archers are off for now (2026-10-25): no dungeon monster of either race
## carries a bow, whichever variant the spawn's tile picks.
func _test_no_dungeon_archers() -> void:
	for race_path in ["res://data/races/goblin.tres", "res://data/races/skeleton.tres"]:
		var race: RaceData = load(race_path)
		for unit_id in [&"grunt", &"champion", &"elite"]:
			var unit: UnitData = load("res://data/units/%s.tres" % unit_id)
			for variant in 6:
				var stats: FighterStats = BRIGAND.with_race(race, unit).equipped_as_soldier(variant, true)
				_check(stats.weapon != null and not stats.weapon.ranged,
					"a dungeon %s %s carries no bow (variant %d)" % [race.id, unit_id, variant])


## A dormant fighter does nothing until woken.
func _test_dormant() -> void:
	var sim := _sim_with()
	sim.add_fighter(PLAYER.duplicate(), Vector2i(-80, 0), 0)
	var stats: FighterStats = BRIGAND.duplicate()
	stats.team = 2
	var m := sim.add_fighter(stats, Vector2i(80, 0), 4)
	sim.fighters[m].dormant = true
	var start := sim.fighters[m].pos
	_step(sim, 120)
	_check(sim.fighters[m].pos == start, "a sleeping monster stays put")
	sim.fighters[m].dormant = false
	_step(sim, 240)
	_check(sim.fighters[m].pos != start or sim.fighters[0].health_milli < sim.fighters[0].max_health() * 1000,
		"a woken monster goes for the player")


## A monster woken by a hit from outside (a bow from the doorway) wakes its
## room-mates, without the room being entered.
func _test_pack_wakes() -> void:
	var made := _runner(2)
	var map: DungeonMap = made[0]
	var sim: CombatSim = made[1]
	var runner: DungeonRunner = made[2]
	var pack: Array = []
	for r in runner.rooms:
		if r.monsters.size() >= 2:
			pack = r.monsters
			break
	if pack.is_empty():
		return
	var shot: int = pack[0]
	sim.fighters[shot].dormant = false
	sim.fighters[shot].provoked_by = 0
	runner.step()
	for m in pack:
		_check(not sim.fighters[m].dormant, "a hit wakes the whole pack")
		_check(sim.fighters[m].provoked_by == 0, "...and it hunts the shooter")


func _test_hazard() -> void:
	var sim := _sim_with()
	sim.add_fighter(PLAYER.duplicate(), Vector2i.ZERO, 0)
	var before := sim.fighters[0].health_milli
	sim.hazard_hit(0, 20)
	_check(sim.fighters[0].health_milli == before - 20000, "a hazard takes its damage")
	_check(sim.events.any(func(e): return e.type == "hazard" and e.damage == 20), "...and reports it")


func _runner(level: int, seed_value := 7, hero_level := 10) -> Array:
	var map := DungeonGenerator.generate(THEME, level, seed_value, 1, hero_level)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	var sim := CombatSim.new(config, 5)
	var stats: FighterStats = PLAYER.duplicate()
	stats.refill_on_ko = false
	var p := sim.add_fighter(stats, map.tile_to_px(map.start_tiles[0]), 0)
	var players: Array[int] = [p]
	var runner := DungeonRunner.new(map, THEME, sim, players)
	return [map, sim, runner]


func _put(sim: CombatSim, map: DungeonMap, tile: Vector2i) -> void:
	sim.fighters[0].pos = map.tile_to_px(tile) * U


## Monsters sleep until a player walks into their room (no door shuts behind
## them); a room is cleared when its monsters are dead; ambushes arrive on entry; the end of the chest room's guard ends the dungeon.
func _test_runner() -> void:
	var made := _runner(4)
	var map: DungeonMap = made[0]
	var sim: CombatSim = made[1]
	var runner: DungeonRunner = made[2]
	_check(sim.fighters[0].stats.team == DungeonRunner.PLAYER_TEAM, "the player is on team 1")
	var idle := 0
	for s in map.spawns:
		if s.trigger == &"idle":
			idle += 1
	_check(sim.fighters.size() == 1 + idle, "only the idle monsters are there at the start")
	var asleep := true
	for i in range(1, sim.fighters.size()):
		asleep = asleep and sim.fighters[i].dormant and sim.fighters[i].stats.team == DungeonRunner.MONSTER_TEAM
	_check(asleep, "they sleep, on team 2")
	# Every room with monsters: enter, they wake, kill, the room is cleared.
	var fought := 0
	for r in map.rooms:
		if r.kind == &"chest":
			continue
		_put(sim, map, r.rect.get_center())
		runner.step()
		var state: Dictionary = runner.rooms[r.id]
		_check(state.entered, "room %d is entered" % r.id)
		for m in state.monsters:
			_check(not sim.fighters[m].dormant, "room %d's monsters woke" % r.id)
		if not state.monsters.is_empty():
			fought += 1
			for m in state.monsters:
				sim.hazard_hit(m, 1000000)
			runner.step()
			_check(state.cleared, "room %d is cleared when its monsters are dead" % r.id)
	_check(fought > 0, "the level has rooms with monsters")
	# An ambush room.
	var ambush := -1
	for r in map.rooms:
		if r.kind == &"ambush":
			ambush = r.id
	if ambush >= 0:
		var fresh := _runner(4)
		var fmap: DungeonMap = fresh[0]
		var fsim: CombatSim = fresh[1]
		var frunner: DungeonRunner = fresh[2]
		var before: int = fsim.fighters.size()
		_put(fsim, fmap, fmap.rooms[ambush].rect.get_center())
		frunner.step()
		_check(fsim.fighters.size() > before and frunner.events.any(func(e): return e.type == &"ambush"),
			"an ambush brings its monsters in on entry")
	# The end.
	_check(not runner.finished, "not finished while the chest room's guard stands")
	_put(sim, map, map.rooms[map.chest_room].rect.get_center())
	runner.step()
	for m in runner.rooms[map.chest_room].monsters:
		sim.hazard_hit(m, 1000000)
	runner.step()
	_check(runner.finished, "clearing the chest room ends the dungeon")
	for p in runner.players:
		sim.hazard_hit(p, 1000000)
	runner.step()
	_check(runner.failed, "everyone down fails the run")


## Kills give XP at once: the rank's pool times the monster's level, split
## by the party, times the player's level difference; a mini-boss is worth 3.
func _test_xp() -> void:
	var made := _runner(4)
	var map: DungeonMap = made[0]
	var sim: CombatSim = made[1]
	var runner: DungeonRunner = made[2]
	_check(runner.xp_of(0) == 0 and runner.kills == 0, "no XP before a kill")
	var room: int = map.chest_room
	_put(sim, map, map.rooms[room].rect.get_center())
	runner.step()
	var guard: int = runner.rooms[room].monsters[0]
	var spawn: Dictionary = runner._spawn_of[guard]
	var config := preload("res://data/xp_config.tres")
	var level: int = sim.fighters[0].stats.level
	var want := XpRules.kill_xp(config, XpRules.kill_pool(config, spawn.rank, spawn.level, DungeonRunner.is_mini_boss(spawn)), spawn.level, level, 1, 0)
	sim.hazard_hit(guard, 1000000)
	runner.step()
	_check(runner.kills == 1 and runner.kill_xp[0] == want and want > 0,
		"a kill gives its XP (%d, wanted %d)" % [runner.kill_xp[0], want])
	runner.step()
	_check(runner.kills == 1, "a monster is counted once")
	# A mini-boss pays three times its rank.
	var mini_room := -1
	for r in map.rooms:
		if r.kind == &"mini_boss":
			mini_room = r.id
	if mini_room >= 0:
		var before: int = runner.kill_xp[0]
		_put(sim, map, map.rooms[mini_room].rect.get_center())
		runner.step()
		for m in runner.rooms[mini_room].monsters:
			if runner._spawn_of[m].has("drop"):
				var s: Dictionary = runner._spawn_of[m]
				sim.hazard_hit(m, 1000000)
				runner.step()
				var pool := XpRules.kill_pool(config, s.rank, s.level, true)
				_check(runner.kill_xp[0] - before == XpRules.kill_xp(config, pool, s.level, level, 1, 0),
					"a mini-boss is worth three times its rank")
	# The floor's boss drops gold like a mini-boss but is paid as a Boss, once (experience.md).
	_check(not DungeonRunner.is_mini_boss({"rank": &"boss", "drop": {}}) and DungeonRunner.is_mini_boss({"rank": &"elite", "drop": {}})
		and not DungeonRunner.is_mini_boss({"rank": &"elite"}), "a boss with a gold drop is not a mini-boss for XP")
	# A skeleton's bones are not a kill until broken.
	var party_xp := XpRules.kill_xp(config, 100, 10, 10, 4, 0)
	_check(party_xp == 25, "a party of 4 shares a pool of 100: 25 each")


## The chest opens only once the dungeon is cleared and only by its owner
## standing next to it; its XP is its own.
func _test_chests() -> void:
	var made := _runner(2)
	var map: DungeonMap = made[0]
	var sim: CombatSim = made[1]
	var runner: DungeonRunner = made[2]
	var chest := runner.chest_feature(0)
	_check(not chest.is_empty() and chest.slot == 0, "player 0 has a chest")
	_put(sim, map, chest.tile)
	_check(runner.at_chest(0) and not runner.open_chest(0), "a chest stays shut until the dungeon is cleared")
	_put(sim, map, map.rooms[map.chest_room].rect.get_center())
	runner.step()
	for m in runner.rooms[map.chest_room].monsters:
		sim.hazard_hit(m, 1000000)
	runner.step()
	_check(runner.chests_ready(), "clearing the chest room readies the chests")
	_put(sim, map, map.start_tiles[0])
	_check(not runner.at_chest(0) and not runner.open_chest(0), "it only opens when you stand by it")
	_put(sim, map, chest.tile)
	_check(runner.open_chest(0) and runner.chest_opened[0], "standing by it, the chest opens")
	var want := XpRules.chest_xp(preload("res://data/xp_config.tres"), map.monster_level, map.level,
		sim.fighters[0].stats.level, 0)
	_check(runner.chest_xp[0] == want and want > 0, "...for the chest's XP (%d)" % runner.chest_xp[0])
	_check(not runner.open_chest(0), "a chest opens once")
	_check(runner.events.any(func(e): return e.type == &"chest_opened"), "...and says so")
	# A dead owner cannot open it.
	var other := _runner(2)
	var osim: CombatSim = other[1]
	var orunner: DungeonRunner = other[2]
	orunner.finished = true
	_put(osim, other[0], orunner.chest_feature(0).tile)
	osim.hazard_hit(0, 1000000)
	_check(not orunner.at_chest(0), "a fallen character cannot open the chest")


## A skeleton's bones still count as a living monster: a room is not cleared
## until they are broken.
func _test_skeleton_room() -> void:
	var made := _runner(4)
	var map: DungeonMap = made[0]
	var sim: CombatSim = made[1]
	var runner: DungeonRunner = made[2]
	var skeleton: RaceData = load("res://data/races/skeleton.tres")
	for r in map.rooms:
		if r.kind == &"chest":
			continue
		_put(sim, map, r.rect.get_center())
		runner.step()
		var state: Dictionary = runner.rooms[r.id]
		if state.monsters.is_empty():
			continue
		for m in state.monsters:
			sim.fighters[m].stats = sim.fighters[m].stats.with_race(skeleton, sim.fighters[m].stats.unit)
			sim.hazard_hit(m, 1000000)
		runner.step()
		_check(not state.cleared, "bones keep room %d from clearing" % r.id)
		for m in state.monsters:
			sim._break_bones(sim.fighters[m], m, 0)
		runner.step()
		_check(state.cleared, "room %d clears once the bones are broken" % r.id)
		return
	_check(false, "a room with monsters to test")


func _test_spikes() -> void:
	var spike := {"period": 100, "up": 30, "phase": 10}
	_check(DungeonRunner.spikes_up(spike, 90) and not DungeonRunner.spikes_up(spike, 50), "the spikes cycle")
	var made := _runner(2)
	var map: DungeonMap = made[0]
	var sim: CombatSim = made[1]
	var runner: DungeonRunner = made[2]
	var tile := Vector2i(-1, -1)
	var feature := {}
	for f in map.features:
		if f.kind == &"spikes":
			tile = f.tile
			feature = f
			break
	if tile.x < 0:
		return
	_put(sim, map, tile)
	var before := sim.fighters[0].health_milli
	var hurt := false
	for k in feature.period * 2:
		runner.step()
		sim.step([SimInput.new()] as Array[SimInput])
		sim.fighters[0].pos = map.tile_to_px(tile) * U
		if sim.fighters[0].health_milli < before:
			hurt = true
			break
	_check(hurt, "standing on spikes that come up hurts")


## The run: the monsters' level is the party's average unless changed, the map
## follows the seed.
func _test_run() -> void:
	var party: Array[Dictionary] = [{"name": "A", "level": 5}, {"name": "B", "level": 10}]
	var run := DungeonRun.new(THEME, 2, 9, party)
	_check(run.party_level() == 8 and run.monster_level == 8, "the monsters' level is the party's average (halves up)")
	var set := DungeonRun.new(THEME, 2, 9, party, 20)
	_check(set.monster_level == 20 and set.make_map().monster_level == 20, "...unless the players set it")
	_check(set.make_map().party_size == 2, "the map is for the whole party")
	_check(DungeonRun.average_level([] as Array[Dictionary]) == 1, "an empty party averages level 1")
	var a := run.make_map().to_dict()
	var b := DungeonRun.new(THEME, 2, 9, party).make_map().to_dict()
	_check(a == b, "the same run makes the same map")


func _test_floors() -> void:
	var crypt := DungeonRun.THEMES[0]
	var yard := DungeonRun.THEMES[1]
	_check(crypt.floor_count() == 3 and crypt.level_of_floor(1) == 2 and crypt.level_of_floor(3) == 4 and crypt.floor_of_level(3) == 2
		and crypt.floor_of_level(1) == 0, "a dungeon has 3 floors playing its levels 2 to 4")
	_check(crypt.level_data(crypt.level_of_floor(1)).end_rank == &"elite" and crypt.level_data(crypt.level_of_floor(2)).end_rank == &"fighter"
		and crypt.level_data(crypt.level_of_floor(3)).boss_room, "floor 1 ends with an Elite, floor 2 with a Fighter, floor 3 with the boss")
	var sheet := CharacterSheet.new()
	_check(DungeonRun.dungeon_open(sheet, 0) and not DungeonRun.dungeon_open(sheet, 1), "the second dungeon starts locked")
	_check(DungeonRun.floor_open(sheet, 0, 1) and not DungeonRun.floor_open(sheet, 0, 2), "only floor 1 is open at first")
	var run := DungeonRun.new(crypt, 2, 5, [{"name": "A", "level": 5}] as Array[Dictionary])
	_check(run.floor_number() == 1 and run.record_clear(sheet) and not run.record_clear(sheet), "clearing a floor is written once")
	_check(DungeonRun.floor_open(sheet, 0, 2) and not DungeonRun.floor_open(sheet, 0, 3), "...and opens the next floor")
	sheet.record_clear(crypt.id, 3)
	_check(DungeonRun.dungeon_open(sheet, 1) and DungeonRun.floor_open(sheet, 1, 1) and not DungeonRun.floor_open(sheet, 1, 2),
		"the boss floor opens the next dungeon")
	var again := CharacterSheet.from_dict(sheet.to_dict())
	_check(again.floors_cleared(crypt.id) == 3 and again.floors_cleared(yard.id) == 0, "progress is saved with the character")
	_check(not "dungeon_floors" in JSON.parse_string(sheet.to_code()), "...and not sent in a character's code")
	var gate: DungeonGate = DungeonGate.new()
	root.add_child(gate)
	var fresh := CharacterSheet.new()
	gate.sheet = fresh
	var party: Array[Dictionary] = [{"name": "Ana", "level": 6}]
	gate.open(party)
	gate.pick_floor(2)
	gate.pick_theme(1)
	_check(gate.floor_number() == 1 and gate.theme_index == 0, "locked floors and dungeons can't be picked")
	_check(gate._floor_pick.next.disabled and gate._theme_pick.next.disabled, "...and their arrows are greyed out")
	_check(gate._theme_pick.prev.disabled and gate._floor_pick.prev.disabled, "...as are the arrows at the first option")
	_check(gate._theme_pick.icon.text.contains("Lv 1-5"), "the Gatekeeper shows the recommended levels on the dungeon selector")
	fresh.record_clear(crypt.id, 3)
	gate.open(party)
	gate.pick_theme(1)
	_check(gate.theme_index == 1 and gate.floor_number() == 1, "beating the boss unlocks the Graveyard")
	fresh.record_clear(yard.id, 1)
	gate.pick_theme(0)
	_check(gate.floor_number() == 3, "switching to a dungeon picks its highest open floor")
	gate.pick_theme(1)
	_check(gate.floor_number() == 2, "...the Graveyard's second floor once the first is cleared")
	gate.pick_floor(1)
	gate.open(party)
	_check(gate.floor_number() == 2, "the menu opens on the highest open floor")
	# A remembered earlier floor never wins over the highest open one (also after a restart).
	DungeonGate.last_theme = 1
	DungeonGate.last_level = yard.level_of_floor(1)
	var fresh_gate: DungeonGate = DungeonGate.new()
	root.add_child(fresh_gate)
	fresh_gate.sheet = fresh
	fresh_gate.open(party)
	_check(fresh_gate.theme_index == 1 and fresh_gate.floor_number() == 2,
		"the remembered dungeon opens on its highest open floor, not the floor played last")
	fresh_gate.queue_free()
	DungeonGate.last_theme = -1
	gate.queue_free()


func _test_gate_menu() -> void:
	_test_floors()
	# The menu opens on the last dungeon and floor went down (quick play): start from floor 1.
	DungeonGate.last_theme = 0
	DungeonGate.last_level = 2
	var gate: DungeonGate = DungeonGate.new()
	root.add_child(gate)
	var party: Array[Dictionary] = [{"name": "Ana", "level": 6}, {"name": "Bo", "level": 9}]
	gate.open(party)
	_check(gate.visible and gate.monster_level == 8 and gate.floor_number() == 1 and gate.level == 2, "the menu opens on floor 1, monsters at the party's average")
	gate.pick_floor(2)
	_check(gate._detail.text != "", "the Gatekeeper describes the floor")
	gate.pick_monster_level(12)
	_check(gate.level == 3 and gate.floor_number() == 2 and gate.monster_level == 12, "the floor and the monsters' level are set apart")
	gate.pick_monster_level(0)
	_check(gate.monster_level == 8, "the party's level brings the suggestion back")
	gate.pick_monster_level(99)
	_check(gate.monster_level == DungeonRun.max_level(), "the monsters' level stops at the top")
	gate.pick_daily(true)
	var dailies: Array = []
	gate.descend.connect(func(r): dailies.append(r))
	gate._on_start()
	_check(dailies.size() == 1 and dailies[0].seed_value == DungeonRun.todays_seed(), "today's seed starts the daily dungeon")
	_check(DungeonRun.daily_seed(20000) == DungeonRun.daily_seed(20000) and DungeonRun.daily_seed(20000) != DungeonRun.daily_seed(20001)
		and DungeonRun.daily_seed(20000) >= 1 and DungeonRun.daily_seed(20000) <= 999999, "a day's seed is stable, differs by day and stays in range")
	gate.pick_daily(false)
	gate.pick_mode(ChestConfig.Difficulty.HARDCORE)
	_check(gate.mode == ChestConfig.Difficulty.EASY, "only Easy can be picked for now")
	_check(gate._mode_buttons.size() == 1 and not gate._mode_buttons[0].disabled and gate._mode_buttons[0].text == "Easy",
		"only Easy is shown: Medium and Hardcore have no names on the Gatekeeper (2026-11-11)")
	var got: Array = []
	gate.descend.connect(func(r): got.append(r))
	gate._on_start()
	_check(got.size() == 1 and got[0].mode == ChestConfig.Difficulty.EASY and got[0].level == 3 and got[0].monster_level == DungeonRun.max_level()
		and got[0].party.size() == 2, "Descend hands the run over")
	_check(not gate.visible, "...and closes the menu")
	gate.open(party, false, "Not now.")
	_check(gate._start.disabled and gate._note.text == "Not now.", "a blocked descent says why")
	var crowd: Array[Dictionary] = []
	for k in DungeonRun.MAX_PARTY + 1:
		crowd.append({"name": "P%d" % k, "level": 3})
	gate.open(crowd)
	_check(gate._start.disabled, "a crowd is too big for a dungeon")
	got.clear()
	gate._on_start()
	_check(got.is_empty(), "...and can't start")
	var closed := []
	gate.closed.connect(func(): closed.append(1))
	gate.close()
	_check(closed.size() == 1 and not gate.visible, "Step back closes it")
	for n in 4:
		_check(DungeonGate.describe(THEME, n + 1) != "", "level %d is described" % (n + 1))
	# The bosses' faces and names are the portraits above the words (test_item_icons); the words say there is one.
	_check(DungeonGate.describe(THEME, 4).contains("Boss: one of the %d" % THEME.bosses.size()), "level 4 says a boss waits")
	_check(DungeonGate.boss_short_name(THEME.bosses[0]) != "" and DungeonGate.boss_names(THEME)[0].contains(DungeonGate.boss_short_name(THEME.bosses[0])),
		"a boss's portrait is named by its short name")
	_check(not DungeonGate.describe(THEME, 3).contains("BOSS"), "level 3 has no boss")
	gate.queue_free()
	_test_scene()


func _test_scene() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 6
	roster.slots[0] = c
	roster.save()
	Dungeon.roster_path = TEST_SAVE
	Dungeon.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var party: Array[Dictionary] = [{"name": "Ivo", "level": 6}]
	DungeonRun.current = DungeonRun.new(THEME, 2, 7, party)
	var scene = load("res://scenes/dungeon.tscn").instantiate()
	root.add_child(scene)
	_check(scene.sim != null and scene.sim.fighters[0].stats.refill_on_ko == false, "the dungeon scene builds the run")
	_check(scene.view.live_floor.is_valid() and scene.view.scroll_vertical, "its floor is live and its camera scrolls both ways")
	for k in 120:
		scene._physics_process(1.0 / 60.0)
	_check(scene.outcome == "", "nothing ends in two seconds")
	# Clear the chest room: the gold is kept.
	var owned_start: int = scene.character.owned.size()
	var map: DungeonMap = scene.map
	scene.sim.gold = 37
	scene.sim.fighters[0].pos = map.tile_to_px(map.rooms[map.chest_room].rect.get_center()) * U
	scene._physics_process(1.0 / 60.0)
	for m in scene.runner.rooms[map.chest_room].monsters:
		scene.sim.hazard_hit(m, 1000000)
	scene._physics_process(1.0 / 60.0)
	_check(scene.outcome == "cleared" and scene.banked == 37, "clearing the dungeon keeps the gold")
	_check(AccountStore.load_saved(TEST_ACCOUNT).gold >= 37, "...in the account")
	_check(scene._paid_loot != null and AccountStore.load_saved(TEST_ACCOUNT).gold == 37 + scene._paid_loot.gold,
		"the chest's loot is paid into the account at once, so closing the game can't lose it")
	_check(scene.xp_banked > 0 and scene.character.xp + (scene.character.level - 6) > 0 or scene.xp_banked > 0,
		"the kills' XP is added to the character")
	# The exit gate: Use at it leaves through it, the loot goes to the account, the XP to the
	# character and the summary waits for the courtyard (RunLoot).
	scene.outcome_ticks = DungeonScene.END_DELAY_TICKS + 1
	scene.sim.fighters[0].pos = map.tile_to_px(scene.runner.chest_feature(0).tile) * U
	var xp_before: int = scene.xp_banked
	var owned_before: int = owned_start
	RunLoot.pending.clear()
	var went := []
	scene.open_scene = func(path: String): went.append(path)
	_check(scene._use_after_end(), "Use at the gate leaves through it")
	_check(went.size() == 1 and went[0] == Dungeon.COURTYARD, "...up to the courtyard")
	_check(scene.runner.chest_opened[0] and scene.chest_loot != null, "...the run's loot is settled")
	_check(RunLoot.pending.size() == 1 and RunLoot.pending[0].loot == scene.chest_loot, "...and its summary waits for the courtyard")
	_check(not scene.reveal.visible, "...nothing is shown in the dungeon")
	var account := AccountStore.load_saved(TEST_ACCOUNT)
	_check(scene.character.owned.size() - owned_before + account.pieces.size() + scene.chest_result.sold.size() == scene.chest_loot.gear.size(),
		"the gear went to the character's own chest (or spilled to the account chest, or was sold)")
	_check(scene.character.owned.size() - owned_before == scene.chest_loot.gear.size() - scene.chest_result.sold.size() - account.pieces.size(),
		"...the character's chest first")
	_check(account.gold == 37 + scene.chest_loot.gold, "...with the gold, paid once")
	_check(scene.xp_banked > xp_before, "...and the run's XP went to the character")
	var pieces := account.pieces.size()
	var kept: int = account.gold
	_check(scene._use_after_end() and went.size() == 2, "Use again leaves again")
	_check(RunLoot.pending.size() == 1, "...without a second summary")
	_check(AccountStore.load_saved(TEST_ACCOUNT).pieces.size() == pieces, "nothing is given twice")
	scene.queue_free()
	# Leaving a cleared dungeon from anywhere goes through the gate too.
	RunLoot.pending.clear()
	DungeonRun.current = DungeonRun.new(THEME, 2, 7, party)
	var leaver = load("res://scenes/dungeon.tscn").instantiate()
	root.add_child(leaver)
	leaver.sim.fighters[0].pos = map.tile_to_px(map.rooms[map.chest_room].rect.get_center()) * U
	leaver._physics_process(1.0 / 60.0)
	for m in leaver.runner.rooms[map.chest_room].monsters:
		leaver.sim.hazard_hit(m, 1000000)
	leaver._physics_process(1.0 / 60.0)
	leaver.outcome_ticks = DungeonScene.END_DELAY_TICKS + 1
	var left_to := []
	leaver.open_scene = func(path: String): left_to.append(path)
	_check(not leaver.runner.at_chest(0), "the player is away from the gate")
	_check(leaver._use_after_end() and left_to.size() == 1, "Use away from the gate leaves")
	_check(leaver.runner.chest_opened[0] and leaver.chest_loot != null and RunLoot.pending.size() == 1,
		"...through the gate: the loot is settled and a summary waits")
	leaver.queue_free()
	kept = AccountStore.load_saved(TEST_ACCOUNT).gold
	# A fallen character loses the gold.
	DungeonRun.current = DungeonRun.new(THEME, 1, 3, party)
	var lost = load("res://scenes/dungeon.tscn").instantiate()
	root.add_child(lost)
	lost.sim.gold = 12
	lost.sim.hazard_hit(0, 1000000)
	lost._physics_process(1.0 / 60.0)
	lost._physics_process(1.0 / 60.0)
	_check(lost.outcome == "fell" and lost.banked == 0, "falling loses the gold")
	_check(AccountStore.load_saved(TEST_ACCOUNT).gold == kept, "...the account keeps what it had")
	RunLoot.pending.clear()
	lost.open_scene = func(_path: String): pass
	lost._go_up()
	_check(RunLoot.pending.size() == 1 and RunLoot.pending[0].loot.gear.is_empty(),
		"leaving after a fall leaves an empty summary (the XP is kept)")
	RunLoot.pending.clear()
	lost.queue_free()
	_test_solo_continue(party)
	DungeonRun.current = null
	Screen.courtyard_slot = -1
	Dungeon.roster_path = CharacterRoster.SAVE_PATH
	Dungeon.account_path = AccountStore.SAVE_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	if _failures.is_empty():
		print("test_dungeon_run: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## A solo run is kept on the device, continues from where it was, and is deleted by a fall, a clear and leaving.
func _test_solo_continue(party: Array[Dictionary]) -> void:
	DungeonSave.path_override = "user://test_dungeon_run.dat"
	DungeonSave.clear()
	Screen.courtyard_slot = 0
	DungeonRun.current = DungeonRun.new(THEME, 2, 7, party)
	var a = load("res://scenes/dungeon.tscn").instantiate()
	root.add_child(a)
	for k in DungeonSave.AUTOSAVE_TICKS + 5:
		a._physics_process(1.0 / 60.0)
	_check(DungeonSave.fits(0, "Ivo"), "a solo run is kept on the device while it goes on")
	var tick: int = a.sim.tick
	a.sim.gold = 11
	var text := FileAccess.get_file_as_string(DungeonSave.file_path())
	var kept := DungeonSave.read()
	_check(int(kept.setup.seed) == 7 and int(kept.setup.level) == 2, "with its setup")
	# Continue: the gate offers it, and the scene builds from it.
	var gate := DungeonGate.new()
	gate.party = party
	var offered := Courtyard.new()
	offered.character = a.character
	_check(offered.joinable_runs().size() == 1 and offered.joinable_runs()[0].has("solo"), "the Gatekeeper offers Continue")
	offered.free()
	var run := DungeonSave.make_run(kept, party)
	_check(run.seed_value == 7 and not run.kept.is_empty(), "the kept run makes a run to continue")
	a.queue_free()
	DungeonRun.current = run
	var b = load("res://scenes/dungeon.tscn").instantiate()
	root.add_child(b)
	_check(b.sim.tick == int(kept.sim.tick) and b.sim.tick <= tick, "the continued run goes on from the saved tick")
	_check(b.sim.gold == int(kept.sim.gold), "with its gold")
	_check(b.run.kept.is_empty(), "the kept text is used once")
	# A fall deletes the save at once, before the result shows.
	b.sim.hazard_hit(0, 100000000)
	b._physics_process(1.0 / 60.0)
	_check(not DungeonSave.fits(0, "Ivo"), "a fall deletes the kept run")
	DungeonSave.store(DungeonSave.pack(0, "Ivo", b.run, b.sim, b.runner))
	_check(DungeonSave.fits(0, "Ivo"), "(a kept run again)")
	b._physics_process(1.0 / 60.0)
	_check(not DungeonSave.fits(0, "Ivo"), "and a character who is down never keeps one")
	b.queue_free()
	# Leaving gives it up.
	DungeonSave.store(text)
	DungeonRun.current = DungeonSave.make_run(kept, party)
	var c = load("res://scenes/dungeon.tscn").instantiate()
	root.add_child(c)
	c.open_scene = func(_path: String): pass
	c._go_up()
	_check(not DungeonSave.fits(0, "Ivo"), "leaving the dungeon gives the kept run up")
	RunLoot.pending.clear()
	c.queue_free()
	# A clear deletes it.
	DungeonSave.store(text)
	DungeonRun.current = DungeonSave.make_run(kept, party)
	var d = load("res://scenes/dungeon.tscn").instantiate()
	root.add_child(d)
	d._finish("cleared")
	_check(not DungeonSave.fits(0, "Ivo"), "a clear deletes the kept run")
	d.queue_free()
	DungeonSave.clear()
	DungeonSave.path_override = ""


## The minimap shows only the tiles the player has been near.
func _test_minimap() -> void:
	var made := _runner(2, 3)
	var map: DungeonMap = made[0]
	var mini := DungeonMinimap.new(map)
	_check(mini.seen_count() == 0, "the minimap starts blank")
	var start: Vector2i = map.start_tiles[0]
	mini.explore(start)
	_check(mini.is_seen(start) and mini.seen_count() > 20, "the start is seen")
	_check(not mini.is_seen(map.tile_to_px(Vector2i.ZERO) * 0 + Vector2i(map.size.x - 1, map.size.y - 1)),
		"a far corner is not")
	var before := mini.seen_count()
	mini.explore(start)
	_check(mini.seen_count() == before, "seeing a tile twice counts once")
	mini.explore(Vector2i(-50, -50))
	_check(mini.seen_count() == before, "outside the grid is ignored")
	var style := ArtStyle.new()
	_check(DungeonMinimap.mate_color(style, 0) != DungeonMinimap.mate_color(style, 1)
		and DungeonMinimap.mate_color(style, 0) != style.grace_pale, "party seats get their own dot colors")
	var names := {}
	for seat in 4:
		names[DungeonMinimap.mate_color_name(seat)] = true
	_check(names.size() == 4, "each party seat has a color name")


## A level 4 dungeon ends with its boss: asleep until the party walks into the
## chest room, and the chests stay shut until it is dead.
func _test_boss_end() -> void:
	var made := _runner(4)
	var map: DungeonMap = made[0]
	var sim: CombatSim = made[1]
	var runner: DungeonRunner = made[2]
	var room: int = map.chest_room
	_check(map.boss_room == room and runner.rooms[room].monsters.is_empty(), "the boss isn't there before the party enters")
	var chest := runner.chest_feature(0)
	_put(sim, map, map.rooms[room].rect.get_center())
	runner.step()
	var bosses: Array = runner.rooms[room].monsters.filter(func(m): return runner._spawn_of[m].rank == &"boss")
	_check(bosses.size() == 1 and runner.rooms[room].monsters.size() == 1, "the boss alone arrives when the party enters")
	_put(sim, map, chest.tile)
	_check(not runner.boss_room_cleared() and not runner.chests_ready() and not runner.open_chest(0), "the chest is shut while the boss lives")
	sim.hazard_hit(bosses[0], 100000000)
	runner.step()
	_check(runner.boss_room_cleared() and runner.finished and runner.open_chest(0), "the boss's death opens the chests")
