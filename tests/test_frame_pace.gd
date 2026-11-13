extends SceneTree
## Headless test for the performance pass (2026-11-13, "the game is heating my Mac"): the
## frame cap only applies to screens faster than the sim, nothing is paced in a headless run,
## a soft shadow is one list of triangles, the courtyard skips blocks off screen on the live
## view only, and the painter's kept layer lists name the files that exist. Run with:
##   godot --headless --path . --script res://tests/test_frame_pace.gd

const FramePace := preload("res://scripts/game/frame_pace.gd")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const CourtyardPainter := preload("res://scripts/game/courtyard_painter.gd")
const RIG: SpriteRig = preload("res://art/human/rig.tres")

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	# The cap is the sim's tick rate, on fast screens only.
	_check(FramePace.MAX_FPS == CombatSim.TICKS_PER_SECOND, "the cap is the sim's tick rate")
	_check(FramePace.cap_for(120.0) == FramePace.MAX_FPS and FramePace.cap_for(144.0) == FramePace.MAX_FPS,
			"a 120 Hz or 144 Hz screen is capped")
	_check(FramePace.cap_for(60.0) == 0 and FramePace.cap_for(59.94) == 0 and FramePace.cap_for(61.0) == 0,
			"a 60 Hz screen is left to vsync")
	_check(FramePace.cap_for(-1.0) == 0 and FramePace.cap_for(0.0) == 0, "an unknown rate is not capped until measured")
	# It is an autoload, and a headless run (tests, the server) is never paced.
	_check(str(ProjectSettings.get_setting("autoload/FramePace", "")).ends_with("frame_pace.gd"), "FramePace is an autoload")
	_check(not FramePace.paces_here(), "a headless run is not paced")
	_check(Engine.max_fps == 0 and not OS.low_processor_usage_mode, "headless: no cap, no resting (%d)" % Engine.max_fps)

	# A soft shadow: every layer in one triangle list, every index a real point.
	Depth._build_cast()
	var half := Depth.ELLIPSE_SIDES / 2
	var cast_points := (half + 1) * 2 * Depth.SOFT_LAYERS
	var all_points := cast_points + Depth.ELLIPSE_SIDES * Depth.SOFT_LAYERS
	_check(Depth._cast_points == cast_points, "cast layers hold %d points, got %d" % [cast_points, Depth._cast_points])
	var triangles := Depth.SOFT_LAYERS * ((half + 1) * 2 - 2 + Depth.ELLIPSE_SIDES - 2)
	_check(Depth._cast_indices.size() == triangles * 3, "the shadow is %d triangles, got %d indices" % [triangles, Depth._cast_indices.size()])
	var highest := 0
	for i in Depth._cast_indices:
		highest = maxi(highest, i)
	_check(highest == all_points - 1, "indices reach the last point (%d of %d)" % [highest, all_points])

	# The courtyard's blocks: culled off screen on the live view, never on another canvas.
	var view: ArenaView = ArenaView.new()
	root.add_child(view)
	var painter := CourtyardPainter.new(preload("res://data/kingdom/courtyard.tres"), ArenaView.STYLE, view)
	var on := Rect2(600, 300, 40, 40)
	var off := Rect2(4000, 300, 40, 40)
	_check(painter._in_view(view, on, CourtyardPainter.BLOCK_CULL), "a block on screen is drawn")
	_check(not painter._in_view(view, off, CourtyardPainter.BLOCK_CULL), "a block far off screen is skipped")
	_check(painter._in_view(view, Rect2(-100, 300, 40, 40), CourtyardPainter.BLOCK_CULL), "a block just past the edge still casts its shadow in")
	var other := Node2D.new()
	root.add_child(other)
	_check(painter._in_view(other, off, CourtyardPainter.BLOCK_CULL), "nothing is culled on another canvas (the ground's texture)")
	other.queue_free()
	view.queue_free()

	# The painter's kept layers: only files that exist, the outline first, the plain art last.
	var figure := CharacterPainter.new(RIG)
	var layers: Array = figure._layers_at(RIG.base_folder + "/arm")
	_check(not layers.is_empty(), "the base arm has layers")
	for layer in layers:
		_check(ResourceLoader.exists(layer[0]), "kept layer exists: %s" % layer[0])
	if not layers.is_empty():
		_check(layers[-1][1] == CharacterPainter.LAYER_PLAIN or layers[-1][1] in ["_skin", "_cloth", "_hair", "_eyes", "_mark", "_metal"],
				"layers end on the art itself")
		_check(layers.filter(func(l): return l[1] == CharacterPainter.LAYER_INK).size() <= 1, "one outline at most")
	_check(figure._layers_at("res://art/nothing/here").is_empty(), "a stem with no art has no layers")

	for f in _failures:
		print("FAIL: ", f)
	print("test_frame_pace: %s" % ("PASS" if _failures.is_empty() else "FAILED (%d)" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
