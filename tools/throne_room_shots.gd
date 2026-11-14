extends SceneTree
## One contact sheet of the keep's great hall: the room from the door, the throne, the castle table young and grown, and the
## roll of fighters (1280 wide, 2 columns, 3 rows). Needs a display (not --headless):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/throne_room_shots.gd -- out.png

const Room := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ROSTER := "user://throne_shots_roster.json"
const ACCOUNT := "user://throne_shots_account.json"

var _out := "throne_room.png"
var _room: Node
var _frames := 0
var _shots: Array[Image] = []
var _steps := ["room", "throne", "table_young", "table_grown", "roll"]
var _account: AccountChest


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_out = user[0] if user.size() > 0 else _out
	get_root().size = Vector2i(1280, 720)
	var roster := CharacterRoster.new(ROSTER)
	for k in 3:
		var c := SurvivorCards.sample_character([&"barbarian", &"cleric", &"wizard"][k], 12 + k * 4)
		c.name = ["Ivo", "Maren", "Tull"][k]
		roster.slots[k] = c
	roster.save()
	var account := AccountChest.new()
	_account = account
	account.gold = 1200
	account.realm.renown = 90000
	account.realm.treasury = 2600
	account.realm.produced_at = int(Time.get_unix_time_from_system())
	account.realm.goods = {"food": 420, "timber": 380, "stone": 250}
	account.realm.buildings = {"keep": 4, "farm": 3, "lumber_camp": 2, "quarry": 1, "storehouse": 2, "walls": 5, "barracks": 7}
	account.realm.sworn = {"me": [roster.slots[1].to_code()]}
	account.realm.give("Ivo", 100, int(Time.get_unix_time_from_system()), KingdomDues.CONFIG)
	AccountStore.save(account, ACCOUNT)
	AutoSettings.mark_asked()
	Room.roster_path = ROSTER
	Room.account_path = ACCOUNT
	Screen.courtyard_slot = 0
	_room = load("res://scenes/courtyard.tscn").instantiate()
	get_root().add_child(_room)
	# The keep's great hall is part of the courtyard: stand in it, in front of the throne.
	_room.sim.fighters[0].pos = Vector2i(0, -560) * CombatSim.UNITS_PER_PX


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 20 or _frames % 20 != 0:
		return false
	var step := _shots.size()
	if step > 0:
		_shots.append(get_root().get_texture().get_image())
	else:
		_shots.append(get_root().get_texture().get_image())
	if _shots.size() >= _steps.size():
		_finish()
		return true
	for menu in [_room.throne_menu, _room.table_menu, _room.roll_menu]:
		if menu.visible:
			menu.close()
	match _steps[_shots.size()]:
		"throne": _room.use_spot(&"throne")
		"table_young":
			_set_levels({"keep": 1, "farm": 1, "lumber_camp": 1, "storehouse": 1, "walls": 1})
			_room.use_spot(&"table")
		"table_grown":
			var grown := {}
			for id in CastleConfig.BUILDINGS:
				grown[str(id)] = 10
			_set_levels(grown)
			_room.use_spot(&"table")
		"roll": _room.use_spot(&"roll")
	return false


func _set_levels(levels: Dictionary) -> void:
	_account.realm.buildings = levels
	AccountStore.save(_account, ACCOUNT)


func _finish() -> void:
	var sheet := Image.create(1280, 1080, false, Image.FORMAT_RGBA8)
	for k in _shots.size():
		var img: Image = _shots[k].duplicate()
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i((k % 2) * 640, (k / 2) * 360))
	if _out.ends_with(".png") and OS.get_cmdline_user_args().size() > 1:
		(_shots[0] as Image).save_png(OS.get_cmdline_user_args()[1])
	sheet.save_png(_out)
	print("saved ", _out)
	quit(0)
