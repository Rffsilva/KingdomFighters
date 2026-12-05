extends SceneTree
## Records what the Godot combat sim does, tick by tick, so another implementation can be checked against it
## (the migration spike, docs: the plan "Migration plan: Kingdom Fighters to PixiJS and TypeScript").
##   godot --headless --path . --script res://tools/trace_dump.gd -- <scenario> <out.json>
## Scenarios: `walk` (two fighters walk, collide, hit the arena edge). The file holds the data the other side needs
## (arena, speed, radius: read from the real resources) and, per tick, each fighter's position (sim units) and facing.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const BARBARIAN: FighterStats = preload("res://data/presets/barbarian_war_hammer.tres")
const WIZARD: FighterStats = preload("res://data/presets/wizard_wand.tres")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var scenario: String = args[0] if args.size() > 0 else "walk"
	var out_path: String = args[1] if args.size() > 1 else "/tmp/trace_%s.json" % scenario
	var trace := _walk() if scenario == "walk" else {}
	if trace.is_empty():
		push_error("unknown scenario " + scenario)
		quit(1)
		return
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(trace))
	file.close()
	print("wrote ", out_path, ": ", trace.ticks.size(), " ticks")
	quit(0)


## The script of the walk: (first tick, fighter, direction) pairs, a direction of -1 is "stand still".
const SCRIPT := [
	[0, 0, 0], [0, 1, -1],      # A walks east into B, who stands still: A shoves B along
	[200, 1, 4],                # B walks west, head on against A: they push on each other
	[330, 0, 2], [330, 1, 6],   # A south, B north
	[420, 0, 1], [420, 1, 3],   # A south-east, B south-west
	[560, 0, 0], [560, 1, 0],   # both east: B is pushed along, then they stack against the east wall
	[760, 0, 5], [760, 1, 7],   # A north-west, B north-east
	[900, 0, -1], [900, 1, -1],
]
const TICKS := 1000


func _walk() -> Dictionary:
	var a: FighterStats = BARBARIAN.duplicate()
	var b: FighterStats = WIZARD.duplicate()
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(a, Vector2i(-300, -60), 0)
	sim.add_fighter(b, Vector2i(300, -40), 4)
	var speeds: Array[int] = []
	var radii: Array[int] = []
	for f in sim.fighters:
		speeds.append(sim.move_speed_of(f))
		radii.append(f.stats.radius())
	var dirs: Array[int] = [-1, -1]
	var ticks: Array = []
	for t in TICKS:
		for s in SCRIPT:
			if s[0] == t:
				dirs[s[1]] = s[2]
		var inputs: Array[SimInput] = []
		for i in 2:
			var input := SimInput.new()
			input.move_dir = dirs[i]
			inputs.append(input)
		sim.step(inputs)
		var row: Array = []
		for f in sim.fighters:
			row.append([f.pos.x, f.pos.y, f.facing])
		ticks.append(row)
	for i in 2:
		if sim.move_speed_of(sim.fighters[i]) != speeds[i]:
			push_error("speed changed during the scenario")
	return {
		"scenario": "walk",
		"units_per_px": CombatSim.UNITS_PER_PX,
		"ticks_per_second": CombatSim.TICKS_PER_SECOND,
		"arena_half_width": CONFIG.arena_half_width,
		"arena_half_height": CONFIG.arena_half_height,
		"walls": CONFIG.walls.size(),
		"fighters": [
			{"pos_px": [-300, -60], "facing": 0, "move_speed": speeds[0], "radius": radii[0], "id": "barbarian_war_hammer"},
			{"pos_px": [300, -40], "facing": 4, "move_speed": speeds[1], "radius": radii[1], "id": "wizard_wand"},
		],
		"script": SCRIPT,
		"facing_vectors": Facing.VECTORS.map(func(v): return [v.x, v.y]),
		"ticks": ticks,
	}
