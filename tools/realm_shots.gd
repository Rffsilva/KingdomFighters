extends SceneTree
## One contact sheet of the realm map, step 2 (4 shots, 2 x 2): the map with tracks, forts, a governor and a raid announced;
## a held territory's card; the governor picker; and the map at phone size (844 x 390, shown at its own pixels) with the
## Steward's advice. Needs a display (not --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/realm_shots.gd -- out.png [full-size-shot-2.png]

const Room := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Desk := preload("res://tests/support/fake_realm_desk.gd")
const ROOM: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const ROSTER := "user://realm_shots_roster.json"
const ACCOUNT := "user://realm_shots_account.json"

var _out := "map-painted.png"
var _room: Node
var _desk := Desk.new()
var _frames := 0
var _shots: Array[Image] = []


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_out = user[0] if user.size() > 0 else _out
	get_root().size = Vector2i(1280, 720)
	var roster := CharacterRoster.new(ROSTER)
	var c := SurvivorCards.sample_character(&"barbarian", 14)
	c.name = "Ivo"
	roster.slots[0] = c
	roster.save()
	AccountStore.save(AccountChest.new(), ACCOUNT)
	AutoSettings.mark_asked()
	Room.roster_path = ROSTER
	Room.account_path = ACCOUNT
	Room.realm_desk = _desk
	Screen.courtyard_slot = 0
	_set_realm()
	_room = load("res://scenes/courtyard.tscn").instantiate()
	get_root().add_child(_room)
	# The keep's great hall is part of the courtyard: stand in it, in front of the throne.
	_room.sim.fighters[0].pos = Vector2i(0, -560) * CombatSim.UNITS_PER_PX


## Five territories held (the capital of the Scrapmoor among them), tracks built, a governor in the hills, two more
## fighters sworn in (one governs the farmland), a raid on the shrine announced for 5 h 12 m from now.
func _set_realm() -> void:
	_desk.keep = 3
	_desk.hold([0, 4, 1, 5, 2], 9)
	_desk.treasury = 700
	_desk.kingdom.goods = {"food": 120, "timber": 100, "stone": 90}
	var r := _desk.state
	for row in [[0, 2, 1, 1], [1, 1, 0, 0], [2, 2, 2, 1], [4, 0, 0, 0], [5, 3, 3, 2]]:
		r.set_track(row[0], "yield", row[1])
		r.set_track(row[0], "fort", row[2])
		r.set_track(row[0], "garrison", row[3])
	r.hold[4] = 28
	r.hold[2] = 74
	r.hold[0] = 90
	r.governors[2] = {"member": "Ann", "code": _desk.swear("Ivo", 14, "barbarian")}
	r.governors[0] = {"member": "Ann", "code": _desk.swear("Mara", 22, "wizard")}
	_desk.swear("Osk", 9, "ranger")
	r.chest_gold[0] = 130
	r.chest_gold[2] = 45
	r.raid = {"territory": 4, "from": 3, "threat": 1, "strength": 8, "announced_at": _desk.now - 2 * 3600,
		"lands_at": _desk.now + 5 * 3600 + 12 * 60, "begun_at": -1}
	r._log("raid", 4, 0, _desk.now - 2 * 3600, _desk.config(), 1)
	r._log("upgraded", 2, 0, _desk.now - 3 * 3600, _desk.config(), 2, "fort")


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_room.sim.fighters[0].pos = Vector2i(ROOM.map_table.get_center().x + 60, ROOM.map_table.end.y + 40) * CombatSim.UNITS_PER_PX
	if _frames < 30 or _frames % 30 != 0:
		return false
	if _frames == 30:
		_room.use_spot(&"map")
		return false
	match _shots.size():
		0:
			_shots.append(get_root().get_texture().get_image())
			_room.map_menu.cursor = 2
			_room.map_menu.open_card()
		1:
			_shots.append(get_root().get_texture().get_image())
			_room.map_menu.close_card()
			_room.map_menu.cursor = 1
			_room.map_menu.open_card()
			_room.map_menu.open_picker(1)
		2:
			_shots.append(get_root().get_texture().get_image())
			_room.map_menu.close_card()
			_room.map_menu.cursor = 4
			_room.map_menu._update()
			get_root().size = Vector2i(844, 390)
		_:
			_shots.append(get_root().get_texture().get_image())
			_finish()
			return true
	return false


func _finish() -> void:
	var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGBA8)
	for k in _shots.size():
		var img: Image = _shots[k].duplicate()
		var at := Vector2i((k % 2) * 960, (k / 2) * 540)
		if k < 3:
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		else:
			at += Vector2i((960 - img.get_width()) / 2, (540 - img.get_height()) / 2)
		sheet.blit_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), at)
	DirAccess.make_dir_recursive_absolute(_out.get_base_dir())
	if OS.get_cmdline_user_args().size() > 1:
		_shots[1].save_png(OS.get_cmdline_user_args()[1])
	sheet.save_png(_out)
	print("saved ", _out)
	quit(0)
