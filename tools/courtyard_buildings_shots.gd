extends SceneTree
## One contact sheet of the courtyard buildings (castle management part 4), 1280 wide: the six stops at level 5, then the
## Forge's stop at levels 1, 3 and 5. Needs a display (not --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/courtyard_buildings_shots.gd -- out.png

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ROSTER := "user://yard_shots_roster.json"
## {building id: stop id in the layout}, the shots in order: id and level.
const SHOTS := [[&"forge", 5], [&"vault", 5], [&"training_yard", 5], [&"school_of_arms", 5], [&"library", 5], [&"dice_table", 5],
	[&"forge", 1], [&"forge", 3], [&"forge", 5]]
const CROP := Vector2i(426, 300)

var _out := "courtyard_buildings.png"
var _roster: CharacterRoster
var _scene: Node
var _frames := 0
var _crops: Array[Image] = []
var _phase := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_out = user[0] if user.size() > 0 else _out
	get_root().size = Vector2i(1280, 720)
	var roster := CharacterRoster.new(ROSTER)
	var c := SurvivorCards.sample_character(&"barbarian", 30)
	c.name = "Ivo"
	roster.slots[0] = c
	roster.save()
	_roster = roster


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2 and _scene == null:
		Screen.courtyard_slot = 0
		KingdomTour.mark_offered()
		Courtyard.roster_path = ROSTER
		_scene = load("res://scenes/courtyard.tscn").instantiate()
		get_root().add_child(_scene)
		return false
	if _scene == null or _frames < 14:
		return false
	if _frames == 14:
		_scene._overlay.visible = false
		for node in _scene.find_children("*", "CanvasLayer", true, false):
			node.visible = false
		for node in _scene.find_children("*", "Control", true, false):
			if node.get_parent() == _scene or node.get_parent() is CanvasLayer:
				node.visible = false
	var shot: Array = SHOTS[_phase]
	var id: StringName = shot[0]
	var stop: Rect2i = Courtyard.LAYOUT.get(_scene.painter.GROWTH_STOPS[id])
	var step := (_frames - 14) % 24
	if step == 0:
		# Park the character in the pen, freeze the camera with the stop's middle at the screen's (640, 430).
		_scene.sim.fighters[0].pos = Courtyard.LAYOUT.dummy_spot * CombatSim.UNITS_PER_PX
		_scene.set_physics_process(false)
		_scene.view.zoom = 1.0
		_scene.painter.yard_levels = {id: shot[1]}
		_scene.view.camera = Vector2.ZERO
		_scene.view.camera = _scene.painter.at(Vector2(stop.get_center())) - Vector2(640, 430)
		_scene.view._floor_key = []
		_scene.view.queue_redraw()
	if step == 20:
		var img: Image = get_root().get_texture().get_image()
		var piece := Image.create(CROP.x, CROP.y, false, Image.FORMAT_RGBA8)
		piece.blit_rect(img, Rect2i(640 - CROP.x / 2, 430 - 215, CROP.x, CROP.y), Vector2i.ZERO)
		_crops.append(piece)
		_phase += 1
		if _phase >= SHOTS.size():
			var sheet := Image.create(1280, CROP.y * 3, false, Image.FORMAT_RGBA8)
			for k in _crops.size():
				sheet.blit_rect(_crops[k], Rect2i(Vector2i.ZERO, CROP), Vector2i((k % 3) * (CROP.x + 1), (k / 3) * CROP.y))
			sheet.save_png(_out)
			print("saved ", _out)
			quit(0)
	return false
