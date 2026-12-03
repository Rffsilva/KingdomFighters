extends Node
## Server load check (phase 0 of the server-hosted Kingdom plan): how much CPU
## one dungeon room costs the combat sim, so we know how many rooms fit in a
## server process. Plays a crypt level with a party of 4 (the presets, driven
## by the Versus AI) against the dungeon's goblins, tick by tick, and prints
## the time a tick takes (mean, 99th percentile, worst), the share of the 16.7
## ms a 60 Hz tick has, how long a state snapshot takes, and how many such
## rooms one core could run. Run with:
##   godot --headless --path . res://tools/server_bench.tscn
## From an exported server binary (export templates ignore --script), run its
## scene: `./kf-server.x86_64 --headless res://tools/server_bench.tscn -- ...`.
## Optional arguments after `--`, as key=value: `ticks=3600` (default 3600, a
## minute), `level=3` (dungeon level), `party=4`, `swarm=0` (1 = every enemy
## starts around the players, the worst case, instead of in the dungeon's
## rooms), `rooms=1` (how many rooms run side by side in this process).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const AI_PROFILE: AiProfile = preload("res://data/ai/versus.tres")
const BRIGAND_AI: AiProfile = preload("res://data/ai/brigand.tres")
const FighterLoadout := preload("res://scripts/game/fighter_loadout.gd")
const GOBLIN: RaceData = preload("res://data/races/goblin.tres")
const BUDGET_USEC := 16667
## `walls=0` leaves the dungeon's walls out, `enemies=N` keeps only the first N.
var _walls := true
var _max_enemies := 1000


func _ready() -> void:
	var ticks := 3600
	var level := 3
	var party := 4
	var swarm := false
	var rooms := 1
	_walls = true
	_max_enemies = 1000
	for arg in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=")
		match kv[0]:
			"ticks": ticks = int(kv[1])
			"level": level = int(kv[1])
			"party": party = int(kv[1])
			"swarm": swarm = kv[1] == "1"
			"rooms": rooms = maxi(1, int(kv[1]))
			"walls": _walls = kv[1] != "0"
			"enemies": _max_enemies = int(kv[1])
	var sims: Array[CombatSim] = []
	var enemy_count := 0
	for r in rooms:
		var sim := _build(level, party, swarm, 7 + r)
		enemy_count = sim.fighters.size() - party
		sims.append(sim)
	print("crypt level %d, party %d, %s: %d enemies in each of %d room(s)" % [
		level, party, "swarm around the players" if swarm else "in the dungeon's rooms", enemy_count, rooms])
	var times: Array[int] = []
	var snap_usec := 0
	var snaps := 0
	var empty: Array[SimInput] = []
	for t in ticks:
		var start := Time.get_ticks_usec()
		for sim in sims:
			sim.step(empty)
		times.append(Time.get_ticks_usec() - start)
		if t % 30 == 0:
			var s0 := Time.get_ticks_usec()
			var snap: String = sims[0].snapshot().sha1_text()
			var state := sims[0].save_state()
			snap_usec += Time.get_ticks_usec() - s0
			snaps += 1
			if snap == "" or state.is_empty():
				push_error("empty snapshot")
	times.sort()
	var total := 0
	for x in times:
		total += x
	var mean := total / float(times.size())
	var p99: int = times[int(times.size() * 0.99)]
	print("per tick (all %d room(s)): mean %.2f ms, p99 %.2f ms, worst %.2f ms" % [
		rooms, mean / 1000.0, p99 / 1000.0, times[-1] / 1000.0])
	print("share of a 60 Hz tick: mean %.1f%%, p99 %.1f%%" % [100.0 * mean / BUDGET_USEC, 100.0 * p99 / BUDGET_USEC])
	print("checksum + save_state of one room: %.2f ms (every 30 ticks)" % [snap_usec / float(maxi(1, snaps)) / 1000.0])
	var per_room := mean / rooms
	print("rooms per core at the mean: ~%d; at the p99 (%.2f ms/room): ~%d" % [
		int(BUDGET_USEC / per_room), p99 / 1000.0 / rooms, int(BUDGET_USEC / (float(p99) / rooms))])
	print("final state checksum (room 1): %s" % sims[0].snapshot().sha1_text())
	print("fighters alive at the end: %d of %d" % [_alive(sims[0]), sims[0].fighters.size()])
	get_tree().quit(0)


func _alive(sim: CombatSim) -> int:
	var n := 0
	for f in sim.fighters:
		if f.status != FighterState.Status.KO:
			n += 1
	return n


## A room's sim: `party` players, then the dungeon's enemies.
func _build(level: int, party: int, swarm: bool, seed_value: int) -> CombatSim:
	var m := DungeonGenerator.generate(THEME, level, seed_value, party, 30)
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = m.half_size_px().x
	config.arena_half_height = m.half_size_px().y
	if _walls:
		config.walls = m.wall_rects()
	print("walls: %d rectangles" % config.walls.size()) if seed_value == 7 else null
	var sim := CombatSim.new(config, seed_value)
	var presets := CATALOG.presets
	for i in party:
		var f: FighterStats = PLAYER.duplicate()
		FighterLoadout.dress(f, presets[i % presets.size()])
		f.refill_on_ko = true
		f.ai = AI_PROFILE
		sim.add_fighter(f, m.tile_to_px(m.start_tiles[i % m.start_tiles.size()]), 0)
	var centre := Vector2i.ZERO
	if swarm:
		centre = sim.fighters[0].pos / CombatSim.UNITS_PER_PX
	var k := 0
	for s in m.spawns.slice(0, _max_enemies):
		var unit_path := "res://data/units/%s.tres" % s.rank
		var unit: UnitData = load(unit_path) if ResourceLoader.exists(unit_path) else load("res://data/units/grunt.tres")
		var e: FighterStats = PLAYER.with_race(GOBLIN, unit).equipped_as_soldier()
		e.level = s.level
		e.refill_on_ko = true
		e.ai = BRIGAND_AI
		var pos: Vector2i = m.tile_to_px(s.tile)
		if swarm:
			pos = centre + Vector2i(120 + 40 * (k % 6), -120 + 40 * (k / 6 % 6))
		sim.add_fighter(e, pos, 4)
		k += 1
	return sim
