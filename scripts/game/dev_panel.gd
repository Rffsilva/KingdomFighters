extends CanvasLayer
## The dev playtest panel (autoload `DevPanel`, docs/dev-tools.md): F10 or the
## small DEV button opens it. It is only built when `DevTools.enabled()` (the
## page has `?dev=1`, or the game runs with `--dev`); otherwise it frees itself
## at once. It works on the character and the sim of the scene on screen (the
## courtyard or a dungeon), offline only.

var RULES := _rules()
const XP: XpConfig = preload("res://data/xp_config.tres")

var god := false
var _panel: PanelContainer
var _status: Label


func _ready() -> void:
	if not DevTools.enabled():
		queue_free()
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	# `?dev=1&kf_scene=res://tools/pack_probe.tscn` opens a tool scene at once (the pack probe, docs/tech.md).
	if OS.has_feature("web"):
		var scene := str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kf_scene') || '')", true))
		if scene.begins_with("res://tools/") and ResourceLoader.exists(scene):
			get_tree().change_scene_to_file.call_deferred(scene)
	var toggle := _button("DEV", func(): _panel.visible = not _panel.visible)
	toggle.position = Vector2(4, 4)
	add_child(toggle)
	_panel = PanelContainer.new()
	_panel.position = Vector2(4, 40)
	_panel.visible = false
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_status = Label.new()
	box.add_child(_status)
	_row(box, "Level", [1, 5, 10, 15, 20, 25, 30], func(v): _character_do(func(c): DevTools.set_level(c, v, RULES)))
	_row(box, "XP", [1000, 10000, 100000], func(v): _character_do(func(c): DevTools.add_xp(c, v, RULES, XP)))
	_row(box, "Gold", [1000, 100000], func(v): _account_do(func(a, _c): DevTools.grant_gold(a, v)))
	_row(box, "Treasury", [1000, 10000, 100000], func(v): _account_do(func(a, _c): DevTools.grant_treasury(a, v, int(Time.get_unix_time_from_system()))))
	_row(box, "Jewels each", [5, 50], func(v): _account_do(func(a, _c): DevTools.grant_jewels(a, v)))
	_row(box, "Gear tier", [1, 2, 3, 4], func(v): _account_do(func(a, c): _say("%d pieces" % DevTools.grant_gear(a, c.archetype, v)) if c else null))
	_row(box, "Open dungeon", [1, 2, 3, 4, 5, 6], func(v): _character_do(func(c): DevTools.open_dungeon(c, v - 1)))
	_row(box, "Open the Deep", [1, 2, 3, 5, 6, 10], func(v): _character_do(func(c): DevTools.open_deep(c, v, RULES)))
	var fight := HBoxContainer.new()
	box.add_child(fight)
	fight.add_child(_button("God: off", func(): god = not god; _god_button(fight.get_child(0))))
	fight.add_child(_button("Heal", func(): _sim_do(func(s, me): DevTools.refill(s, me))))
	fight.add_child(_button("Kill all", func(): _sim_do(func(s, me): _say("%d down" % DevTools.kill_all(s, me)))))


func _god_button(b: Button) -> void:
	b.text = "God: on" if god else "God: off"


func _row(box: Container, title: String, values: Array, act: Callable) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := Label.new()
	l.text = title
	l.custom_minimum_size.x = 100
	row.add_child(l)
	for v in values:
		row.add_child(_button(str(v), func(): act.call(v)))


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _say(text: String) -> void:
	_status.text = text


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F10:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if god:
		_sim_do(func(s, me): DevTools.refill(s, me))


## Runs `act(sheet)` on the scene's character, saves it, and rebuilds the
## courtyard so its fighter takes the change (a dungeon run goes on).
func _character_do(act: Callable) -> void:
	var scene := get_tree().current_scene
	var c: CharacterSheet = scene.get("character") if scene else null
	var roster: CharacterRoster = scene.get("roster")
	if c == null or roster == null:
		_say("No character on this screen: open one from Kingdom first")
		return
	act.call(c)
	roster.save()
	_say("%s: level %d, %d xp" % [c.name, c.level, c.xp])
	if scene.scene_file_path.ends_with("courtyard.tscn"):
		get_tree().reload_current_scene()


## Runs `act(account, sheet)` and saves the account chest.
func _account_do(act: Callable) -> void:
	var scene := get_tree().current_scene
	var c: CharacterSheet = scene.get("character") if scene else null
	var account := AccountStore.load_saved()
	act.call(account, c)
	AccountStore.save(account)
	if _status.text == "":
		_say("Saved")


func _sim_do(act: Callable) -> void:
	var scene := get_tree().current_scene
	var sim: CombatSim = scene.get("sim") if scene else null
	if sim == null or sim.fighters.is_empty():
		return
	var me = scene.get("me")
	act.call(sim, me if me != null else 0)


func _rules() -> StatRules:
	var config: SimConfig = preload("res://data/sim_config.tres")
	return config.stat_rules if config.stat_rules else StatRules.new()
