extends SceneTree
## One contact sheet of the Great Tree: the keep's great hall with its tapestry and the door's leaf, and the tree screen with
## some ranks spent (1280 wide). Needs a display (not --headless):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/great_tree_shots.gd -- out.png

const Room := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const T: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")
const ROSTER := "user://tree_shots_roster.json"
const ACCOUNT := "user://tree_shots_account.json"

var _out := "passive_tree.png"
var _room: Node
var _frames := 0
var _shots: Array[Image] = []


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_out = user[0] if user.size() > 0 else _out
	get_root().size = Vector2i(1280, 720)
	var roster := CharacterRoster.new(ROSTER)
	var c := SurvivorCards.sample_character(&"barbarian", 30)
	c.name = "Ivo"
	roster.slots[0] = c
	roster.save()
	var account := AccountChest.new()
	for l in range(1, 4):
		account.realm.renown += KingdomDues.CONFIG.renown_to_next(l)
	for id in [&"delver_rare", &"delver_rare", &"delver_rare", &"delver_rare", &"delver_jewel", &"delver_jewel", &"delver_gold",
			&"warlord_gold", &"warlord_gold", &"warlord_gold", &"warlord_food", &"warlord_food", &"artisan_success"]:
		account.realm.tree_buy(id)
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
	if _frames < 25 or _frames % 25 != 0:
		return false
	_shots.append(get_root().get_texture().get_image())
	if _shots.size() == 1:
		_room.use_spot(&"tree")
		return false
	var sheet := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	var tree: Image = _shots[1]
	sheet.blit_rect(tree, Rect2i(0, 0, 1280, 720), Vector2i.ZERO)
	var small: Image = _shots[0].duplicate()
	small.resize(420, 236, Image.INTERPOLATE_LANCZOS)
	sheet.save_png(_out)
	var room_out := _out.get_basename() + "_room.png"
	small.save_png(room_out)
	print("saved ", _out)
	quit(0)
	return true
