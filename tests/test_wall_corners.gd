extends SceneTree
## A body pushed out of one wall must not end inside another (corridor corners where two wall rects meet). Run with:
##   godot --headless --path . --script res://tests/test_wall_corners.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const U := CombatSim.UNITS_PER_PX

var _failures: Array[String] = []


func _init() -> void:
	_test_inner_corner()
	_test_fuzz()
	_test_no_far_side()
	if _failures.is_empty():
		print("test_wall_corners: all passed")
	else:
		for f in _failures:
			printerr("FAIL: ", f)
	quit(1 if not _failures.is_empty() else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _sim(walls: Array) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 3000
	config.arena_half_height = 3000
	config.loot = null
	var typed: Array[Rect2i] = []
	for w in walls:
		typed.append(w)
	config.walls = typed
	var sim := CombatSim.new(config, 3)
	var p: FighterStats = PLAYER.duplicate()
	sim.add_fighter(p, Vector2i.ZERO, 0)
	return sim


## True when the body's centre lies strictly inside a wall grown by its radius.
func _inside(sim: CombatSim, pos: Vector2i, r: int) -> bool:
	for wall in sim.config.walls:
		if pos.x > (wall.position.x - r) * U and pos.x < (wall.end.x + r) * U \
				and pos.y > (wall.position.y - r) * U and pos.y < (wall.end.y + r) * U:
			return true
	return false


func _test_inner_corner() -> void:
	# An L of two walls whose grown squares overlap in the corner.
	var sim := _sim([Rect2i(0, 0, 40, 400), Rect2i(0, 360, 400, 40)])
	var f := sim.fighters[0]
	var r := f.stats.radius()
	for dx in range(-3, 40):
		for dy in range(-3, 40):
			f.pos = Vector2i(-r + dx, 360 - r + dy) * U + Vector2i(7, 3)
			sim._clamp_static(f)
			_check(not _inside(sim, f.pos, r), "inner corner offset %d,%d leaves the body in a wall" % [dx, dy])


## Real dungeon walls: bodies dropped anywhere near the floor end clear of every wall.
func _test_fuzz() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var theme: DungeonTheme = load("res://data/dungeons/themes/crypt.tres")
	for level in [1, 2, 3, 4]:
		var map := DungeonGenerator.generate(theme, level, 7 + level, 1, 10)
		var sim := _sim(map.wall_rects())
		sim.config.arena_half_width = map.half_size_px().x
		sim.config.arena_half_height = map.half_size_px().y
		var f := sim.fighters[0]
		var r := f.stats.radius()
		var half := map.half_size_px()
		var bad := 0
		for k in 4000:
			var step := Vector2i(rng.randi_range(-8, 8), rng.randi_range(-8, 8))
			var tile := Vector2i(rng.randi_range(0, map.size.x - 1), rng.randi_range(0, map.size.y - 1))
			if not map.is_floor(tile):
				continue
			f.pos = (map.tile_to_px(tile) + Vector2i(rng.randi_range(-40, 40), rng.randi_range(-40, 40))) * U
			sim._clamp_static(f)
			if _inside(sim, f.pos, r):
				bad += 1
		_check(bad == 0, "level %d: %d bodies left inside a wall" % [level, bad])


## A body shoved deep into a wall in one tick is not thrown out on the wall's far side: it stays on the side it stood on.
func _test_no_far_side() -> void:
	var sim := _sim([Rect2i(0, -200, 64, 400)])
	var f := sim.fighters[0]
	var r := f.stats.radius()
	var inputs: Array[SimInput] = [SimInput.new()]
	for shove in [20, 60, 64 + r, 64 + 2 * r + 30]:
		f.pos = Vector2i(-r - 2, 0) * U
		f.push_total = Vector2i(shove, 0) * U
		f.push_frames = 1
		f.push_done = 0
		sim.step(inputs)
		_check(f.pos.x <= -r * U, "a %d px shove put the body at x %d px, past the wall's near side" % [shove, f.pos.x / U])
		_check(not _inside(sim, f.pos, r), "a %d px shove left the body in the wall" % shove)
	# A walk along the wall is not held back by the rule.
	f.pos = Vector2i(-r - 2, 0) * U
	f.push_total = Vector2i(0, 40) * U
	f.push_frames = 1
	f.push_done = 0
	sim.step(inputs)
	_check(f.pos.y == 40 * U, "a push along the wall is not stopped (y %d)" % (f.pos.y / U))
