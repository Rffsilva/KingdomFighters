extends SceneTree
## Golden trace of DungeonRunner for the TypeScript port (migration, runners slice).
##   godot --headless --path . --script res://tools/golden/trace_dungeon_run.gd -- <out.json>
## Each scenario builds a dungeon, a CombatSim and a runner, then plays a list of steps the TypeScript side repeats:
##   {"put": [x, y]}      the player stands on that tile
##   {"run": n}           n ticks of the runner and the sim, nobody pressing anything
##   {"kill": room}       every living monster of that room takes a lethal hit
##   {"chest": slot}      the player's chest is opened (open_chest anywhere)
## After each step: the runner's save() and a summary of every fighter (team, health, position, dormant).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const U := CombatSim.UNITS_PER_PX
## theme, level, seed, party, monster level, seats, depth
const CASES := [
	[&"crypt", 2, 7, 1, 10, 0, 0],
	[&"graveyard", 3, 12, 2, 8, 0, 0],
	[&"warcamp", 4, 99, 4, 20, 4, 0],
	[&"dragons_roost", 4, 5, 1, 38, 0, 8],
	[&"troll_caverns", 4, 777, 2, 33, 0, 5],
]


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_dungeon_run.json"
	var scenarios: Array = []
	for c in CASES:
		scenarios.append(_scenario(c))
	GoldenCodec.write(out_path, {"scenarios": scenarios})
	quit(0)


func _summary(sim: CombatSim) -> Array:
	var out: Array = []
	for f in sim.fighters:
		out.append([f.stats.team, f.health_milli, f.pos.x, f.pos.y, f.dormant, str(f.stats.id) if "id" in f.stats else ""])
	return out


func _scenario(c: Array) -> Dictionary:
	var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % c[0])
	var map := DungeonGenerator.generate(theme, c[1], c[2], c[3], c[4], c[5], c[6])
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	var sim := CombatSim.new(config, 5)
	var players: Array[int] = []
	for i in c[3]:
		var stats: FighterStats = PLAYER.duplicate()
		stats.refill_on_ko = false
		players.append(sim.add_fighter(stats, map.tile_to_px(map.start_tiles[i]), 0))
	var runner := DungeonRunner.new(map, theme, sim, players)
	var steps: Array = []
	var after: Array = []
	var script: Array = []
	# A tour: every room in order of the main path, then the side rooms; in each, wait, kill, wait.
	var order: Array = map.main_path.duplicate()
	for r in map.rooms:
		if not order.has(r.id):
			order.append(r.id)
	for id in order:
		var room: Dictionary = map.rooms[id]
		var ctr: Vector2i = room.rect.get_center()
		script.append({"put": [ctr.x, ctr.y]})
		script.append({"run": 90})
		script.append({"kill": id})
		script.append({"run": 60})
	script.append({"chest": 0})
	script.append({"run": 600})
	for s in script:
		if s.has("put"):
			sim.fighters[players[0]].pos = map.tile_to_px(Vector2i(s.put[0], s.put[1])) * U
			runner.step()
		elif s.has("run"):
			for k in int(s.run):
				# The players are kept on their feet (a tour with nobody fighting back would end at the first mini-boss).
				for p in players:
					sim.fighters[p].health_milli = sim.fighters[p].max_health() * 1000 if sim.fighters[p].health_milli > 0 else 0
				var inputs: Array[SimInput] = []
				for i in sim.fighters.size():
					inputs.append(SimInput.new())
				sim.step(inputs)
				runner.step()
		elif s.has("kill"):
			for m in runner.rooms[s.kill].monsters:
				sim.hazard_hit(m, 100000000)
			runner.step()
		elif s.has("chest"):
			s["ret"] = runner.open_chest(s.chest, true)
		steps.append(s)
		after.append({"runner": runner.save(), "events": runner.events.duplicate(true), "fighters": _summary(sim), "xp": runner.kill_xp.duplicate(), "finished": runner.finished})
	return {"in": {"theme": c[0], "level": c[1], "seed": c[2], "party": c[3], "monster_level": c[4], "seats": c[5], "depth": c[6]}, "steps": steps, "after": after}
