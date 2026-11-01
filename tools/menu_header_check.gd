extends SceneTree
## Opens each courtyard menu at a window size and saves screenshots, reporting
## whether the header strip + Stats button show and Tab / Esc behave.
## godot --path . --script res://tools/menu_header_check.gd -- <out dir> <WxH> [menus csv]

var _out := "menu_out"
var _size := Vector2i(1280, 720)
var _root: Node
var _queue: Array = []
var _step := 0
var _wait := 0
var _cur := ""
const MENUS := {
	"armory": "chest", "gemsmith": "smith", "blacksmith": "blacksmith",
	"kingdom_bank": "kingdom_bank", "gatekeeper": "gate", "helper": "helper",
	"combat_master": "combat_master", "herald": "herald_menu", "quests": "quest_log", "esc": "menu",
}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	var p := a[1].split("x")
	_size = Vector2i(int(p[0]), int(p[1]))
	_queue = (a[2].split(",") if a.size() > 2 else MENUS.keys())
	DirAccess.make_dir_recursive_absolute(_out)
	var roster = load("res://scripts/game/character_roster.gd").new()
	var c = load("res://scripts/game/character_sheet.gd").new()
	c.name = "Ivo"
	c.level = 12
	c.xp = 1500
	var pr = load("res://data/presets/barbarian_war_hammer.tres")
	c.weapons.assign([pr.weapon, pr.off_hand])
	c.armor.assign([pr.helm, pr.gloves, pr.chest, pr.pants])
	c.weapons_chosen = true
	c.armor_chosen = true
	c.stats.assign([pr.strength, pr.intelligence, pr.dexterity, pr.spirit, pr.speed, pr.carry_weight, pr.vitality])
	c.specials.assign(pr.specials)
	c.supers.assign(pr.supers)
	c.ultimates.assign([pr.ultimate])
	c.set_skills.resize(4)
	c.pick_skills_from(pr)
	c.skills_chosen = true
	roster.slots[0] = c
	roster.save()
	load("res://scripts/game/characters_screen.gd").courtyard_slot = 0
	get_root().content_scale_size = _size
	get_root().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_root = load("res://scenes/courtyard.tscn").instantiate()
	get_root().add_child(_root)
	_wait = 40


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)


func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)


func _shot(tag: String) -> void:
	var f := "%s/%s_%s.png" % [_out, _cur, tag]
	get_root().get_texture().get_image().save_png(f)


func _find_header(n: Node) -> Node:
	if n is MenuHeader and n.is_visible_in_tree():
		return n
	for ch in n.get_children():
		var r := _find_header(ch)
		if r:
			return r
	return null


func _report(tag: String) -> void:
	var h: MenuHeader = _find_header(_root) as MenuHeader
	if h == null:
		print("RESULT %s %s: no visible MenuHeader" % [_cur, tag])
		return
	var vp := get_root().get_visible_rect().size
	var r := h.get_global_rect()
	var sb: Button = h.get("_stats_button")
	var gold: Label = h.get("_gold")
	var clipped := r.end.x > vp.x + 1 or h.size.x < h.get_combined_minimum_size().x - 1
	var sbr := sb.get_global_rect()
	print("RESULT %s %s: header=%s min=%s vp=%s clipped=%s stats_btn=%s vis=%s onscreen=%s gold_vis=%s focus=%s" % [
		_cur, tag, r, h.get_combined_minimum_size(), vp, clipped, sbr, sb.visible,
		Rect2(Vector2.ZERO, vp).encloses(sbr), gold.visible, str(get_root().gui_get_focus_owner())])


func _process(_d: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _step:
		0:
			if _queue.is_empty():
				print("DONE")
				quit()
				return true
			_cur = _queue.pop_front()
			if _cur == "esc":
				_key(KEY_ESCAPE)
			elif _cur == "quests":
				_root.call("_open_quests")
			elif _cur == "herald":
				_root.call("open_herald")
			else:
				_root.call("use_spot", StringName(_cur))
			_step = 1
			_wait = 20
		1:
			_shot("open")
			_report("open")
			_key(KEY_TAB)
			_step = 2
			_wait = 15
		2:
			_shot("stats")
			var h = _find_header(_root)
			print("RESULT %s tab: stats_open=%s" % [_cur, h.is_stats_open() if h else "n/a"])
			_key(KEY_ESCAPE)
			_step = 3
			_wait = 15
		3:
			var h = _find_header(_root)
			print("RESULT %s esc1: header_visible=%s stats_open=%s focus_after=%s" % [_cur, h != null, h.is_stats_open() if h else "n/a", str(get_root().gui_get_focus_owner())])
			_pad(JOY_BUTTON_BACK)
			_step = 5
			_wait = 15
		5:
			var h = _find_header(_root)
			print("RESULT %s pad_back: stats_open=%s" % [_cur, h.is_stats_open() if h else "n/a"])
			_pad(JOY_BUTTON_B)
			_step = 6
			_wait = 15
		6:
			var h = _find_header(_root)
			print("RESULT %s pad_b: stats_open=%s menu_open=%s focus_after=%s" % [_cur, h.is_stats_open() if h else "n/a", h != null, str(get_root().gui_get_focus_owner())])
			_key(KEY_ESCAPE)
			_step = 4
			_wait = 20
		4:
			var h = _find_header(_root)
			print("RESULT %s esc2: menu_still_open=%s" % [_cur, h != null])
			if h != null:
				_key(KEY_ESCAPE)
			_step = 0
			_wait = 20
	return false
