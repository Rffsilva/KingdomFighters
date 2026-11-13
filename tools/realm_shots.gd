extends SceneTree
## One contact sheet of the realm map (4 shots, 2 x 2): the map at the start, five territories held with gold waiting and
## one under attack, a territory card, and the map at phone size (844 x 390, shown at its own pixels). Needs a display (not --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/realm_shots.gd -- out.png [full-size-shot-2.png]

const Room := preload("res://scripts/game/throne_room.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Desk := preload("res://tests/support/fake_realm_desk.gd")
const ROOM: ThroneRoomLayout = preload("res://data/kingdom/throne_room.tres")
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
	_desk.keep = 4
	_room = load("res://scenes/throne_room.tscn").instantiate()
	get_root().add_child(_room)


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
			_desk.hold([0, 4, 1, 5, 2], 9)
			_desk.state.attacking = 3
			_room.map_menu.cursor = 18
			_room.map_menu._update()
		1:
			_shots.append(get_root().get_texture().get_image())
			_room.map_menu.open_card()
		2:
			_shots.append(get_root().get_texture().get_image())
			_room.map_menu.close_card()
			_room.map_menu.cursor = 18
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
