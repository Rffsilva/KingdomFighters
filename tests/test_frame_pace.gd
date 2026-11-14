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

	# What a figure keeps between frames (2026-11-14): a stem's art is one record however it is asked for, a
	# head's parts are built once per look and facing, and a look whose colors change gets new tints.
	var arm: Array = figure._art(RIG.base_folder + "/arm")
	_check(is_same(arm, figure._art_in(RIG.base_folder, "arm")), "art by folder and file is the stem's own record")
	_check(is_same(arm, figure._art(RIG.base_folder + "/arm")), "a stem's art is looked up once")
	_check(arm[CharacterPainter.ART_PLAIN] != null and not arm[CharacterPainter.ART_SHAPED], "rim shapes wait for a rim")
	var look := Appearance.new()
	var folder: String = RIG.sex_folders[look.sex]
	var head: Array = figure._head_parts(folder, "S", look, false)
	_check(is_same(head, figure._head_parts(folder, "S", look, false)), "a head's parts are kept")
	_check(head.size() == figure._head_parts(folder, "S", look, true).size() + 1, "a helm that hides the hair drops one part")
	look.hair = 3
	_check(not is_same(head, figure._head_parts(folder, "S", look, false)), "another hair is another list")
	figure._keep_tints(look, null, null)
	var tints: Dictionary = figure._tints
	figure._keep_tints(look, null, null)
	_check(is_same(tints, figure._tints), "a look's tints are kept while its colors stay")
	_check(figure._tints == figure.look_tints(look), "kept tints are the look's tints")
	look.skin = (look.skin + 1) % RIG.skin_tones.size()
	figure._keep_tints(look, null, null)
	_check(figure._tints == figure.look_tints(look) and figure._tints != tints, "a changed skin tone changes the tints")
	look.set_custom("armor_dye", Color(0.2, 0.4, 0.6), RIG.skin_tones.size())
	figure._keep_tints(look, null, null)
	_check(figure._dye == figure.dye_tint(look) and figure._dye.a > 0.0, "a custom dye is picked up")
	# The body's draws kept on the one walk are played and gone: nothing stays for the next figure.
	figure._defer = true
	figure._tex(null, null, Vector2.ZERO, Color.WHITE)
	figure._defer = false
	_check(figure._ops.size() == 4 and figure._ops[0] == CharacterPainter.OP_TEX, "a kept draw is its kind and its values")
	figure._ops.clear()

	for f in _failures:
		print("FAIL: ", f)
	print("test_frame_pace: %s" % ("PASS" if _failures.is_empty() else "FAILED (%d)" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
