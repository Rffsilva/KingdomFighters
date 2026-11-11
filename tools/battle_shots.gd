extends SceneTree
## Screenshots of the siege's screens (Battles step 1, B6). Needs a display (not --headless):
##   godot --path . --script res://tools/battle_shots.gd -- <marshal|siege|summary> out.png
## `marshal` is the Marshal's page over the courtyard's dark; `siege` plays a siege for a while and shoots the field
## with its HUD; `summary` wins a siege and shoots the courtyard with the loot summary on it.

const Battle := preload("res://scripts/game/battle.gd")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ROSTER := "user://battle_shots_roster.json"
const ACCOUNT := "user://battle_shots_account.json"
const SIEGE_TICKS := 900

var _mode := "marshal"
var _out := "battle.png"
var _scene: Node
var _frames := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_mode = user[0] if user.size() > 0 else _mode
	_out = user[1] if user.size() > 1 else _out
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_root().size = Vector2i(1280, 720)
	Marshal.force_on = true
	AutoSettings.mark_asked()
	KingdomTour.mark_offered()
	var hero := CharacterSheet.new()
	hero.start_as(load("res://data/archetypes/barbarian.tres"))
	hero.name = "Ivo"
	hero.level = 12
	var roster := CharacterRoster.new(ROSTER)
	roster.slots[0] = hero
	roster.save()
	var account := AccountChest.new()
	account.realm.treasury = 640
	account.realm.army = {"grunt": 9, "archer": 3, "champion": 2, "elite": 1}
	account.realm.siege_open = 3
	AccountStore.save(account, ACCOUNT)
	Screen.courtyard_slot = 0
	Battle.roster_path = ROSTER
	Battle.account_path = ACCOUNT
	Courtyard.roster_path = ROSTER
	BattleSetup.reset()
	BattleSetup.seed_value = 7
	BattleSetup.race = &"goblin"
	if _mode == "marshal":
		var back := ColorRect.new()
		back.color = Color(0.08, 0.07, 0.06)
		back.set_anchors_preset(Control.PRESET_FULL_RECT)
		get_root().add_child(back)
		var page := Marshal.new()
		page.account_path = ACCOUNT
		get_root().add_child(page)
		page.open(hero)
		_scene = page
	elif _mode == "siege":
		BattleSetup.threat = 2
		_scene = load("res://scenes/battle.tscn").instantiate()
		get_root().add_child(_scene)
	else:
		BattleSetup.threat = 1
		_scene = load("res://scenes/battle.tscn").instantiate()
		get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _mode == "siege":
		if _frames < SIEGE_TICKS:
			_scene._physics_process(0.0)
			return false
		if _frames == SIEGE_TICKS + 5:
			_save()
		return false
	if _mode == "summary":
		if _frames == 30:
			_scene.run.won = true
			_scene._physics_process(0.0)
		if _frames == 40:
			_scene.free()
			_scene = load("res://scenes/courtyard.tscn").instantiate()
			get_root().add_child(_scene)
		if _frames == 120:
			_save()
		return false
	if _frames == 20:
		_save()
	return false


func _save() -> void:
	get_root().get_texture().get_image().save_png(_out)
	quit()
