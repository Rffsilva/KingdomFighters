extends SceneTree
## Opens the menus that cover the courtyard and prints every button that reaches
## past the 1280 x 720 view (OFFSCREEN: a phone can't press it, so a Close or Back
## button there cannot leave the menu) and every panel that outgrows the view.
## Run on a phone's window so the boosted sizes count:
##   xvfb-run -a -s "-screen 0 844x390x24" godot --path . --rendering-driver opengl3 \
##     --resolution 844x390 --script res://tools/menu_fit_audit.gd -- [name ...] [shots=<dir>]
## Exits 1 when anything is off screen.

const SHEET_ARCH := "res://data/archetypes/barbarian.tres"
var _bad := 0
var _shots := ""


func _init() -> void:
	run.call_deferred()


func _sheet() -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Hero"
	c.start_as(load(SHEET_ARCH))
	return c


func _members() -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	a.append({"name": "Hero", "level": 12, "archetype": "barbarian"})
	return a


func _check(label: String, node: Node) -> void:
	for k in 4:
		await process_frame
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720)).grow(1.0)
	for c in node.find_children("*", "BaseButton", true, false):
		if not c.is_visible_in_tree() or c.size.x <= 0:
			continue
		var scrolled := false
		var p: Node = c.get_parent()
		while p:
			if p is ScrollContainer:
				scrolled = true
			p = p.get_parent()
		var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		if not scrolled and not view.encloses(r):
			_bad += 1
			print("OFFSCREEN [%s] %s '%s' at %d,%d %dx%d" % [label, c.get_class(), str(c.get("text")), r.position.x, r.position.y, r.size.x, r.size.y])
	for c in node.find_children("*", "PanelContainer", true, false):
		var pr: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		if c.is_visible_in_tree() and c.size.x > 0 and (pr.size.x > 1281.0 or pr.size.y > 721.0):
			_bad += 1
			print("TOOBIG [%s] panel %dx%d" % [label, pr.size.x, pr.size.y])
	if _shots != "":
		get_root().get_texture().get_image().save_png("%s/%s.png" % [_shots, label])
	print("checked ", label)


func _add(n: Node) -> Node:
	root.add_child(n)
	return n


func _case(which: String) -> void:
	match which:
		"herald":
			var m: Node = _add(load("res://scripts/game/herald_menu.gd").new())
			m.open(false)
			await _check(which, m)
			m.queue_free()
		"herald_online":
			var m: Node = _add(load("res://scripts/game/herald_menu.gd").new())
			m.open(true)
			await _check(which, m)
			m.queue_free()
		"warden":
			var m: Node = _add(load("res://scripts/game/warden_desk.gd").new())
			m.open(_members())
			await _check(which, m)
			m.queue_free()
		"weapon_master":
			var m: Node = _add(load("res://scripts/game/weapon_master.gd").new())
			m.open(_sheet())
			await _check(which, m)
			m.queue_free()
		"marshal":
			var m: Node = _add(Marshal.new())
			m.open(_sheet())
			await _check(which, m)
			m.queue_free()
		"helper":
			var m: Node = _add(load("res://scripts/game/helper.gd").new())
			m.sheet = _sheet()
			m.open()
			await _check(which, m)
			m.queue_free()
		"gate":
			var m: Node = _add(load("res://scripts/game/dungeon_gate.gd").new())
			m.sheet = _sheet()
			m.open(_members())
			await _check(which, m)
			m.queue_free()
		"courtyard_menu":
			var m: Node = _add(load("res://scripts/game/courtyard_menu.gd").new(InputBindings.new()))
			m.open()
			await _check(which, m)
			m.queue_free()
		"settings":
			var m: Node = _add(load("res://scripts/game/settings_overlay.gd").new())
			m.open()
			await _check(which, m)
			m.queue_free()
		"help":
			var h: Node = load("res://scripts/game/help_popup.gd").new()
			_add(h)
			h.open(&"attributes")
			await _check(which, h)
			h.queue_free()
		"text_prompt":
			var m: Node = _add(load("res://scripts/game/text_prompt.gd").new())
			m.open("Name", "Hero", false, 24)
			await _check(which, m)
			m.queue_free()
		"color_prompt":
			var m: Node = _add(load("res://scripts/game/color_prompt.gd").new())
			m.open("Hair color", Color.RED)
			await _check(which, m)
			m.queue_free()
		"combat_ask":
			var m: Node = _add(load("res://scripts/game/combat_ask_card.gd").new())
			m.open()
			await _check(which, m)
			m.queue_free()
		"tour_card":
			var m: Node = _add(load("res://scripts/game/tour_card.gd").new())
			m.open("Armory", "The Armory", "Your gear lives here. ".repeat(12), "Continue", "Skip")
			await _check(which, m)
			m.queue_free()
		"training_menu":
			var m: Node = _add(load("res://scripts/game/training_menu.gd").new())
			m.open()
			await _check(which, m)
			m.queue_free()
		"tutorial_menu":
			# The menu needs its Tutorial (its touch controls and lesson): open the
			# real scene's own menu.
			var tut: Node = _add(load("res://scenes/tutorial.tscn").instantiate())
			await process_frame
			tut.menu.open()
			await _check(which, tut.menu)
			paused = false
			tut.queue_free()
		"sound_test":
			var m: Node = _add(load("res://scripts/game/sound_test.gd").new())
			m.open()
			await _check(which, m)
			m.queue_free()
		"quest_log":
			var m: Node = _add(load("res://scripts/game/quest_log.gd").new())
			m.open(_sheet(), QuestBook.Context.new())
			await _check(which, m)
			m.queue_free()
		"main":
			var m: Control = load("res://scenes/main_menu.tscn").instantiate()
			_add(m)
			await _check("main", m)
			m._show_battle()
			await _check("battle", m)
			m._show_main()
			m._show_settings()
			await _check("settings_page", m)
			m._show_main()
			m._show_info()
			await _check("info", m)
			m.queue_free()
		"characters":
			var Screen = load("res://scripts/game/characters_screen.gd")
			var screen: Control = Screen.new()
			screen.roster = CharacterRoster.new("user://audit_roster.json")
			_add(screen)
			# After _ready: it loads the saved roster over whatever was set before.
			for k in 2:
				var c := _sheet()
				c.name = "Hero %d" % k
				screen.roster.slots[k] = c
			await _check("slots", screen)
			screen._show_name(0)
			await _check("name", screen)
			screen._show_delete(0)
			await _check("delete", screen)
			screen._show_creator(2)
			await _check("creator", screen)
			screen._show_trainer(0)
			await _check("trainer", screen)
			screen.queue_free()
		"online":
			load("res://scripts/game/courtyard.gd")
			var on: Node = load("res://scenes/online.tscn").instantiate()
			_add(on)
			await _check(which, on)
			on.queue_free()


func run() -> void:
	var names: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			_shots = a.substr(6)
		else:
			names.append(a)
	if names.is_empty():
		names = ["herald", "herald_online", "warden", "weapon_master", "marshal", "helper", "gate", "courtyard_menu",
			"settings", "help", "text_prompt", "color_prompt", "combat_ask", "tour_card", "tutorial_menu", "sound_test", "quest_log", "main", "characters", "online"]
	for n in names:
		await _case(n)
	print("off screen: ", _bad)
	quit(1 if _bad > 0 else 0)
