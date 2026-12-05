extends SceneTree
## Golden trace of the Open World generator and runner for the TypeScript port (migration, runners slice).
##   godot --headless --path . --script res://tools/golden/trace_world.gd -- <out.json>
## `maps`: WorldGenerator.generate for every region over a few seeds, party sizes and monster levels (the region
## data comes from the data exporter). `runs`: for a few regions a tour of the camps: the player stands in a camp,
## the runner and sim run, the camp's monsters die, they run again; after each step the camps' plain state, the
## runner's events and a summary of every fighter.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const U := CombatSim.UNITS_PER_PX
const REGIONS := ["scrapmoor", "barrowfields", "cinderspine", "deepmoss", "ember_marches", "warcamp", "ember_arena", "hoard_arena",
	"hollow_arena", "sky_roost", "ulgrim_arena", "warcamp_arena"]
const SEEDS := [1, 5, 31337]
const RUN_REGIONS := ["scrapmoor", "barrowfields", "deepmoss", "ember_marches"]


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_world.json"
	var maps: Array = []
	var n := 0
	for r in REGIONS:
		var region: WorldRegion = load("res://data/world/regions/%s.tres" % r)
		for s in SEEDS:
			var party := 1 + (n % 4)
			var mlevel: int = [0, 3, 12, 30][n % 4]
			n += 1
			var map := WorldGenerator.generate_arena(region, s, party, mlevel) if r.ends_with("_arena") or r == "sky_roost" else WorldGenerator.generate(region, s, party, mlevel)
			maps.append({"in": {"region": r, "seed": s, "party": party, "monster_level": mlevel}, "map": _plain(map)})
	var runs: Array = []
	for r in RUN_REGIONS:
		runs.append(_run(r, 3))
	GoldenCodec.write(out_path, {"maps": maps, "runs": runs})
	quit(0)


## An object's (or dictionary's) plain data: what the codec can write, objects dropped.
func _plain(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			if v == null:
				return null
			var out := {}
			for p in v.get_property_list():
				if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p.name).begins_with("_"):
					var x: Variant = v.get(p.name)
					if typeof(x) == TYPE_OBJECT and not (x is WorldRegion):
						if x != null and x is Resource and not (x is Script):
							continue
						if x != null and not (x is RefCounted):
							continue
					out[p.name] = _plain(x)
			return out
		TYPE_ARRAY:
			var a: Array = []
			for i in v:
				if typeof(i) == TYPE_OBJECT and i != null:
					continue
				a.append(_plain(i))
			return a
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				if typeof(v[k]) == TYPE_OBJECT and v[k] != null:
					continue
				d[k] = _plain(v[k])
			return d
	return v


func _summary(sim: CombatSim) -> Array:
	var out: Array = []
	for f in sim.fighters:
		out.append([f.stats.team, f.health_milli, f.pos.x, f.pos.y, f.dormant])
	return out


func _run(region_id: String, seed_value: int) -> Dictionary:
	var region: WorldRegion = load("res://data/world/regions/%s.tres" % region_id)
	var map := WorldGenerator.generate(region, seed_value, 1, 3)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 3)
	var steps: Array = []
	var after: Array = []
	var script: Array = []
	for k in mini(map.camps.size(), 6):
		var c: Vector2i = map.camps[k].center
		script.append({"put": [c.x, c.y]})
		script.append({"run": 150})
		script.append({"kill": k})
		script.append({"run": 90})
	for s in script:
		if s.has("put"):
			sim.fighters[p].pos = Vector2i(s.put[0], s.put[1]) * U
			runner.step()
		elif s.has("run"):
			for t in int(s.run):
				sim.fighters[p].health_milli = sim.fighters[p].max_health() * 1000
				var inputs: Array[SimInput] = []
				for i in sim.fighters.size():
					inputs.append(SimInput.new())
				sim.step(inputs)
				runner.step()
		elif s.has("kill"):
			var camp: Dictionary = map.camps[s.kill]
			for i in sim.fighters.size():
				var f := sim.fighters[i]
				if i != p and f.stats.team != sim.fighters[p].stats.team and (f.pos / U - camp.center).length() < camp.radius * 2:
					sim.hazard_hit(i, 100000000)
			runner.step()
		steps.append(s)
		after.append({"camps": _plain(runner.camps), "events": _plain(runner.events), "fighters": _summary(sim)})
	return {"in": {"region": region_id, "seed": seed_value}, "steps": steps, "after": after}
