extends SceneTree
## Screenshots of the castle courtyard. Needs a display (not --headless):
##   godot --path . --script res://tools/courtyard_shots.gd -- overview out.png [scale=0.5]
##   godot --path . --script res://tools/courtyard_shots.gd -- at=x,y out.png [size=1280x720]
## `overview` stitches the whole courtyard from screens (no HUD), saved at
## `scale` of its size. `at=x,y` stands the character there (courtyard
## pixels) at the normal camera, with the HUD; `size` sets the window (a phone
## window: 844x390 or 390x844).

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const SAVE := "user://courtyard_shots_roster.json"

var _mode := "overview"
var _out := "courtyard.png"
var _scale := 0.5
var _at := Vector2i.ZERO
var _size := Vector2i(1280, 720)
var _level := 5
var _scene: Node
var _frames := 0
var _tiles: Array[Vector2] = []
var _tile := 0
var _canvas: Image
var _origin := Vector2.ZERO


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_mode = user[0] if user.size() > 0 else "overview"
	_out = user[1] if user.size() > 1 else _out
	if _mode.begins_with("at="):
		var xy := _mode.trim_prefix("at=").split(",")
		_at = Vector2i(int(xy[0]), int(xy[1]))
		_mode = "at"
	for a in user.slice(2):
		var kv := a.split("=", true, 1)
		if kv[0] == "scale":
			_scale = float(kv[1])
		elif kv[0] == "kingdom":
			# Seeds the device's Kingdom with this much Renown, for the level chip.
			var chest := AccountStore.load_saved(AccountStore.SAVE_PATH)
			chest.realm.renown = int(kv[1])
			AccountStore.save(chest, AccountStore.SAVE_PATH)
		elif kv[0] == "level":
			_level = int(kv[1])
		elif kv[0] == "size":
			var wh := kv[1].split("x")
			_size = Vector2i(int(wh[0]), int(wh[1]))
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = _level
	roster.slots[0] = c
	roster.save()
	Screen.courtyard_slot = 0
	KingdomTour.mark_offered()
	# No Combat options card: it pauses the courtyard.
	AutoSettings.mark_asked()
	Courtyard.roster_path = SAVE
	if _mode == "overview":
		get_root().size = Vector2i(maxi(int(OS.get_environment("KF_W")), 1280), maxi(int(OS.get_environment("KF_H")), 720))
	else:
		DisplayServer.window_set_size(_size)
		get_root().size = _size
	_scene = load("res://scenes/courtyard.tscn").instantiate()
	get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 6:
		return false
	if _mode == "at":
		if _frames == 6:
			_scene.sim.fighters[0].pos = _at * CombatSim.UNITS_PER_PX
			_scene.view.center_on(_scene.sim.fighters[0].pos)
		if _frames == 12:
			_scene.view._floor_key = []
		if _frames == 30:
			get_root().get_texture().get_image().save_png(_out)
			quit()
		return false
	var view = _scene.view
	if _frames == 6:
		# Park the character in the pen, hide the HUD, freeze the camera.
		_scene.sim.fighters[0].pos = Courtyard.LAYOUT.dummy_spot * CombatSim.UNITS_PER_PX + Vector2i(-60, 0) * CombatSim.UNITS_PER_PX
		_scene.set_physics_process(false)
		# The overview stitches whole screens of the world: no closer camera.
		view.zoom = 1.0
		_scene.view._floor_key = []
		_hide_ui()
		var floor_rect: Rect2 = view._floor_rect()
		floor_rect.position.y -= 0.0
		floor_rect.size.y += 40.0
		# The east wall and its towers stand past the ground.
		floor_rect = floor_rect.grow_individual(20.0, 0.0, 80.0, 0.0)
		_origin = floor_rect.position
		var step := Vector2(get_root().size)
		var y := floor_rect.position.y
		while y < floor_rect.end.y:
			var x := floor_rect.position.x
			while x < floor_rect.end.x:
				_tiles.append(Vector2(x, y))
				x += step.x
			y += step.y
		_canvas = Image.create(int(floor_rect.size.x), int(floor_rect.size.y),
			false, Image.FORMAT_RGBA8)
		_set_camera(view, _tiles[0])
		return false
	_hide_ui()
	if (_frames - 6) % 4 != 3:
		return false
	var img := get_root().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var c := _tiles[_tile]
	var sz := Vector2(get_root().size)
	img.resize(int(sz.x), int(sz.y))
	_canvas.blit_rect(img, Rect2i(Vector2i.ZERO, Vector2i(sz)), Vector2i(c - _origin))
	_tile += 1
	if _tile >= _tiles.size():
		if _scale != 1.0:
			_canvas.resize(int(_canvas.get_width() * _scale), int(_canvas.get_height() * _scale), Image.INTERPOLATE_LANCZOS)
		_canvas.save_png(_out)
		quit()
		return false
	_set_camera(view, _tiles[_tile])
	return false


## Everything but the world: the HUD, the cards, the touch controls.
func _hide_ui() -> void:
	_scene._overlay.visible = false
	for node in _scene.find_children("*", "CanvasLayer", true, false):
		node.visible = false
	for node in _scene.find_children("*", "Control", true, false):
		if node.get_parent() == _scene or node.get_parent() is CanvasLayer:
			node.visible = false
	if _scene.get("touch"):
		_scene.touch.visible = false


func _set_camera(view, c: Vector2) -> void:
	view.camera = c
	view.queue_redraw()
