extends SceneTree
## Frame cost of a dungeon run: the sim (runner + sim step) and, with a display, the whole frame.
##   godot --headless --path . --script res://tools/dungeon_bench.gd -- [level=4] [seed=7] [theme=crypt] [ticks=600] [walk=1]
## Under xvfb (`xvfb-run -a -s "-screen 0 1280x720x24" ... --rendering-driver opengl3`) it also prints the
## draw time per frame. The character walks along the map's rooms so monsters wake.

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Dungeon := preload("res://scripts/game/dungeon.gd")
const SAVE := "user://bench_roster.json"

var _args := {}
var _scene: Node
var _frames := 0
var _frame_us := PackedInt64Array()
var _last := 0
var _ticks := 600
var _floor_us := 0
var _proc := 0.0
var _phys := 0.0
var _props_us := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		_args[kv[0]] = kv[1]
	_ticks = int(_args.get("ticks", "600"))
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 20
	c.start_as(load("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	roster.save()
	Screen.courtyard_slot = 0
	Dungeon.roster_path = SAVE
	Dungeon.account_path = "user://bench_account.json"
	get_root().size = Vector2i(1280, 720)
	var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % _args.get("theme", "crypt"))
	var party: Array[Dictionary] = [{"name": "Ivo", "level": 20}]
	DungeonRun.current = DungeonRun.new(theme, int(_args.get("level", "4")), int(_args.get("seed", "7")), party)
	_scene = load("res://scenes/dungeon.tscn").instantiate()
	get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if _frames > 5:
		_frame_us.append(now - _last)
	_last = now
	if _frames > 5:
		_proc += Performance.get_monitor(Performance.TIME_PROCESS)
		_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	_frames += 1
	if _frames == 3:
		var fighters: int = _scene.sim.fighters.size()
		print("fighters: ", fighters)
		var wrapped: Array[Dictionary] = []
		for pr in _scene.view.props:
			var d: Callable = pr.draw
			wrapped.append({"y": pr.y, "draw": func(canvas):
				var t := Time.get_ticks_usec()
				d.call(canvas)
				_props_us += Time.get_ticks_usec() - t})
		_scene.view.props = wrapped
		print("props: ", wrapped.size())
		var inner: Callable = _scene.view.live_floor
		_scene.view.live_floor = func(canvas):
			var t := Time.get_ticks_usec()
			inner.call(canvas)
			_floor_us += Time.get_ticks_usec() - t
	if _frames > 3 and _args.get("walk", "1") == "1":
		# Hop to the next room every 120 frames so the monsters wake and fight.
		var rooms: Array = _scene.map.rooms
		var r = rooms[(_frames / 120) % rooms.size()]
		if _frames % 120 == 0:
			_scene.sim.fighters[0].pos = _scene.map.tile_to_px(r.rect.get_center()) * CombatSim.UNITS_PER_PX
	if _frames >= _ticks:
		var sorted := Array(_frame_us)
		sorted.sort()
		var total := 0
		for v in sorted:
			total += v
		print("frames %d  mean %.2f ms  p50 %.2f  p95 %.2f  max %.2f" % [sorted.size(), total / 1000.0 / sorted.size(),
			sorted[sorted.size() / 2] / 1000.0, sorted[int(sorted.size() * 0.95)] / 1000.0, sorted[-1] / 1000.0])
		print("floor (tiles, dressing, doors): %.2f ms/frame" % [_floor_us / 1000.0 / _frames])
		print("process %.2f ms, physics %.2f ms (per frame, engine monitors)" % [_proc * 1000.0 / sorted.size(), _phys * 1000.0 / sorted.size()])
		print("props: %.2f ms/frame" % [_props_us / 1000.0 / _frames])
		var sim: CombatSim = _scene.sim
		var t0 := Time.get_ticks_usec()
		for i in 120:
			_scene.runner.step()
			sim.step([SimInput.new()] as Array[SimInput])
		print("sim only: %.2f ms/tick (runner + step, %d fighters)" % [(Time.get_ticks_usec() - t0) / 1000.0 / 120.0, sim.fighters.size()])
		return true
	return false
