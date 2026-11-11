extends SceneTree
## Prints the grid (rows of focusable controls) of the menus, as the menu
## navigation sees them. Run: godot --headless --path . --script res://tools/menu_audit.gd -- <screen>

func _init() -> void:
	run.call_deferred()


static func describe(c: Control) -> String:
	var t := ""
	if "text" in c:
		t = str(c.text).substr(0, 18).replace("\n", " ")
	if t == "" and c.tooltip_text != "":
		t = c.tooltip_text.substr(0, 18)
	return "%s'%s'" % [c.get_class(), t]


## With `shots=<dir>`, every dump is also saved as a screenshot with each item's
## row and column drawn on it (needs a display: xvfb-run).
## The smallest comfortable touch target, in pixels.
const TOUCH_MIN := 44
## The smallest target on a phone's real screen (the theme's boost is capped).
const PHONE_MIN := 30

static var shots := ""
static var _tree: SceneTree


class Overlay extends Control:
	var marks: Array = []

	func _draw() -> void:
		for m in marks:
			var r: Rect2 = m[0]
			draw_rect(r, Color(1, 0.8, 0.2, 0.9), false, 2.0)
			var font := ThemeDB.fallback_font
			draw_rect(Rect2(r.position, Vector2(54, 18)), Color(0, 0, 0, 0.75))
			draw_string(font, r.position + Vector2(3, 14), m[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.4))


static func dump(label: String, root: Control) -> void:
	var items := MenuNav.focusables(MenuNav.top_control(root))
	var grid := MenuNav.grid_of(items)
	var rects: Array[Rect2] = grid.rects
	print("== %s: %d items" % [label, items.size()])
	# Touch targets: a finger needs about 44 px in each direction.
	for c in items:
		var r := c.get_global_rect()
		# On a small window (xvfb-run ... --resolution 844x390) the size that
		# counts is the one on the real screen, so scale the view size down.
		var k := minf(UiTheme.screen_scale(), 1.0)
		if c is BaseButton and (r.size.y * k < PHONE_MIN or r.size.x * k < PHONE_MIN):
			print("  SMALL %s %dx%d (%dx%d on screen)" % [describe(c), r.size.x, r.size.y, r.size.x * k, r.size.y * k])
	report_offscreen(label, MenuNav.top_control(root))
	var marks := []
	var rn := 0
	for row in MenuNav.rows_of(rects, grid.zones, grid.zone_rects):
		rn += 1
		var parts := []
		var cn := 0
		for i in row:
			cn += 1
			marks.append([rects[i], "r%d c%d" % [rn, cn]])
			parts.append("%s@%d" % [describe(items[i]), rects[i].get_center().x])
		print("  y%d  %s" % [rects[row[0]].get_center().y, " | ".join(parts)])
	if shots != "" and _tree:
		var overlay := Overlay.new()
		overlay.marks = marks
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var layer := CanvasLayer.new()
		layer.layer = 100
		layer.add_child(overlay)
		_tree.root.add_child(layer)
		await _tree.process_frame
		await _tree.process_frame
		_tree.root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, label.replace(" ", "_")])
		layer.queue_free()


## Prints every visible button of `node` that reaches past the 1280 x 720 view:
## on a phone it can't be pressed. A menu with a Close or Back button off screen
## can't be left by touch.
static func report_offscreen(label: String, node: Node) -> void:
	if node == null or _tree == null:
		return
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720))
	for c in node.find_children("*", "BaseButton", true, false):
		if not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		if r.size.x > 0 and not view.grow(1.0).encloses(r):
			print("  OFFSCREEN [%s] %s at %d,%d %dx%d" % [label, describe(c), r.position.x, r.position.y, r.size.x, r.size.y])


## The Versus picker steers with its own cursor, not Godot's focus, so its
## buttons are listed straight from the tree.
func print_buttons(node: Node) -> void:
	var k := minf(UiTheme.screen_scale(), 1.0)
	for c in node.find_children("*", "BaseButton", true, false):
		var r: Rect2 = c.get_global_rect()
		if c.visible and (r.size.y * k < PHONE_MIN or r.size.x * k < PHONE_MIN):
			print("  SMALL %s %dx%d (%dx%d on screen)" % [describe(c), r.size.x, r.size.y, r.size.x * k, r.size.y * k])


func run() -> void:
	var args := OS.get_cmdline_user_args()
	_tree = self
	var which: String = args[0] if args.size() > 0 else "main"
	if args.size() > 1:
		shots = args[1]
	root.size = Vector2i(1280, 720)
	if OS.get_environment("PHONE") != "":
		DisplayServer.window_set_size(Vector2i(844, 390))
		await process_frame
	match which:
		"main":
			var m: Control = load("res://scenes/main_menu.tscn").instantiate()
			root.add_child(m)
			await process_frame
			await process_frame
			await dump("main", m._first_button)
			m._show_main()
			m._show_battle()
			await process_frame
			await dump("battle", m._first_battle_button)
			m._show_main()
			m._show_settings()
			await process_frame
			await process_frame
			await dump("settings", m._back)
			m._show_main()
			m._show_info()
			await process_frame
			await dump("info", m._info_back)
		"characters":
			var Screen = load("res://scripts/game/characters_screen.gd")
			var screen: Control = Screen.new()
			screen.roster = CharacterRoster.new("user://audit_roster.json")
			for k in 2:
				var c := CharacterSheet.new()
				c.name = "Hero %d" % k
				c.start_as(load("res://data/archetypes/barbarian.tres"))
				screen.roster.slots[k] = c
			screen.roster.save()
			root.add_child(screen)
			await process_frame
			await process_frame
			await dump("slots", screen._body)
			screen._show_name(0)
			await process_frame
			await dump("name", screen._body)
			screen._show_delete(0)
			await process_frame
			await dump("delete", screen._body)
			screen._show_creator(2)
			await process_frame
			await process_frame
			var cr: CharacterCreator = screen._creator
			for st in cr.steps:
				cr.go_to(st)
				await process_frame
				await process_frame
				await dump("creator step %d" % st, cr._options)
			screen._start_stats(0)
			await process_frame
			await dump("stats", screen._body)
			screen._show_weapons()
			await process_frame
			await dump("weapons", screen._body)
			screen._show_armor()
			await process_frame
			await dump("armor", screen._body)
			screen._show_skills()
			await process_frame
			await dump("skills", screen._body)
		"chest":
			var GC = load("res://scripts/game/gear_chest.gd")
			var roster := CharacterRoster.new("user://audit_roster.json")
			var c := CharacterSheet.new()
			c.name = "Hero"
			c.start_as(load("res://data/archetypes/barbarian.tres"))
			roster.slots[0] = c
			var chest = GC.new()
			root.add_child(chest)
			chest.open(roster, 0)
			await process_frame
			await process_frame
			var f := get_root().gui_get_focus_owner()
			await dump("chest equipment", f)
			chest.show_tab(1) if chest.has_method("show_tab") else null
			await process_frame
			await process_frame
			await dump("chest skills", get_root().gui_get_focus_owner())
		"smith":
			var GS = load("res://scripts/game/gear_menu.gd")
			var roster := CharacterRoster.new("user://audit_roster.json")
			var c := CharacterSheet.new()
			c.name = "Hero"
			c.start_as(load("res://data/archetypes/barbarian.tres"))
			roster.slots[0] = c
			var smith = GS.new()
			smith.account_path = "user://audit_account.json"
			root.add_child(smith)
			smith.open(roster, 0)
			smith.account.gold = 5000
			for i in 8:
				var loot := ChestRoller.roll(load("res://data/loot/chest_config.tres"), load("res://data/loot/gear_pool.tres"),
					1, 1, ChestConfig.Difficulty.EASY, smith.sheet.archetype, i + 1, 0)
				smith.account.receive(loot, load("res://data/loot/chest_config.tres"))
			for t in [2, 1, 0]:
				smith.show_tab(t)
				await process_frame
				await process_frame
				await dump("smith tab %d" % t, get_root().gui_get_focus_owner() if get_root().gui_get_focus_owner() else smith)
		"gate":
			var DG = load("res://scripts/game/dungeon_gate.gd")
			var gate = DG.new()
			root.add_child(gate)
			var party: Array[Dictionary] = [{"name": "Ana", "level": 6}, {"name": "Bo", "level": 9}]
			gate.open(party)
			await process_frame
			await process_frame
			await dump("gate", get_root().gui_get_focus_owner())
		"yardmenu":
			var CM = load("res://scripts/game/courtyard_menu.gd")
			var menu = CM.new(InputBindings.new())
			root.add_child(menu)
			menu.open()
			await process_frame
			await process_frame
			await dump("yard menu", get_root().gui_get_focus_owner())
		"tutorial":
			var TM = load("res://scripts/game/tutorial_menu.gd")
			var menu = TM.new()
			root.add_child(menu)
			menu.open()
			await process_frame
			await process_frame
			await dump("tutorial menu", get_root().gui_get_focus_owner())
	match which:
		"training":
			var tr: Node = load("res://scenes/training_room.tscn").instantiate()
			root.add_child(tr)
			await process_frame
			tr.menu.open()
			for t in tr.menu._tabs.get_tab_count():
				tr.menu._tabs.current_tab = t
				await process_frame
				await process_frame
				tr.menu._focus_tab()
				await dump("training tab %d" % t, get_root().gui_get_focus_owner() if get_root().gui_get_focus_owner() else tr.menu._panel)
		"accounts":
			var KS = load("res://scripts/game/kingdoms_screen.gd")
			var screen = KS.new("ws://127.0.0.1:1")
			root.add_child(screen)
			await process_frame
			screen.account = {"name": "Ann", "owner": true}
			for page in ["sign-in", "register", "forgot", "reset", "recover", "key", "list", "access", "password"]:
				match page:
					"sign-in": screen._show_sign_in()
					"register": screen._show_register()
					"forgot": screen._show_forgot()
					"reset": screen._show_reset()
					"recover": screen._show_recover()
					"key": screen._show_key("ABCD-EFGH-JKLM-NPQR")
					"list": screen._list_page([{"name": "Home", "owner": true, "role": "admin", "members": 3, "code": "ABCDE"}])
					"access": screen._access_page([{"token": "abcdefghij"}], [{"id": 1, "name": "Ann", "email": "a@x.com", "owner": true, "disabled": false}, {"id": 2, "name": "Bo", "email": "b@x.com", "owner": false, "disabled": false}, {"id": 3, "name": "Cy", "email": "c@x.com", "owner": false, "disabled": true}])
					"password": screen._show_password()
				await process_frame
				await process_frame
				await dump("accounts " + page, get_root().gui_get_focus_owner() if get_root().gui_get_focus_owner() else screen)
		"versus":
			# The Versus scene's own fit-to-screen loops headless, so the picker
			# is built on its own.
			var catalog: TrainingCatalog = load("res://data/training_catalog.tres")
			var select: CanvasLayer = load("res://scripts/game/versus_select.gd").new()
			select.setup = VersusSetup.new(InputBindings.KEYBOARD_CONTROLLER, catalog.presets.size())
			select.presets.assign(catalog.presets)
			root.add_child(select)
			await process_frame
			await process_frame
			await dump("versus select", select._content)
			select.show_characters()
			await process_frame
			await process_frame
			await dump("versus characters", select._content)
			print_buttons(select)
		"online":
			load("res://scripts/game/courtyard.gd")
			var on: Node = load("res://scenes/online.tscn").instantiate()
			root.add_child(on)
			await process_frame
			await process_frame
			await dump("online start", get_root().gui_get_focus_owner() if get_root().gui_get_focus_owner() else on)
	quit()
