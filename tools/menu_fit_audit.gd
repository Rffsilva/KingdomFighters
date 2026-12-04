extends SceneTree
## Opens the menus that cover the courtyard and prints every button that reaches
## past the 1280 x 720 view (OFFSCREEN: a phone can't press it, so a Close or Back
## button there cannot leave the menu) and every panel that outgrows the view.
## Also prints SPILL for a label or button outside the panel that holds it. Run it
## at 1280x720, 1024x576, 960x540 and on a phone's window so the boosted sizes count:
##   xvfb-run -a -s "-screen 0 844x390x24" godot --path . --rendering-driver opengl3 \
##     --resolution 844x390 --script res://tools/menu_fit_audit.gd -- [name ...] [shots=<dir>]
## Exits 1 when anything is off screen.

const SHEET_ARCH := "res://data/archetypes/barbarian.tres"
var _bad := 0
var _shots := ""
## "mouse" on the command line: also hovers every button, tile and slider and
## prints NOMOUSE for one the pointer cannot reach (something covers it, or it
## ignores the mouse), so no control is left to the pad and keys alone.
var _mouse := false
var _hovered := 0
## "text" on the command line: also counts the words each screen shows at once
## (labels, buttons, readers) and prints WORDS per screen and LONG for each
## text over 12 words (`text=<n>` for another limit), to find the cluttered screens without opening pictures.
var _text := false
## Words a text may hold before it is printed; "text=0" prints every text.
var _long_words := 12


func _init() -> void:
	run.call_deferred()


func _sheet() -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Wolfgangmark"
	c.start_as(load(SHEET_ARCH))
	return c


func _sheet_of(arch: String) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Wolfgangmark"
	c.start_as(load("res://data/archetypes/%s.tres" % arch))
	return c


func _members() -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	a.append({"name": "Wolfgangmark", "level": 12, "archetype": "barbarian"})
	return a


var _tabbed := {}


## Checks `node`, then every tab of every TabContainer in it (nested ones too), so a
## screen's second and third tab are measured like its first (round 7).
func _check(label: String, node: Node) -> void:
	await _scan(label, node)
	await _walk_tabs(label, node)


func _walk_tabs(label: String, node: Node) -> void:
	var tcs: Array = node.find_children("*", "TabContainer", true, false)
	if node is TabContainer:
		tcs.append(node)
	for tc in tcs:
		if not tc.is_visible_in_tree() or _tabbed.has(tc.get_instance_id()) or tc.get_tab_count() < 2:
			continue
		_tabbed[tc.get_instance_id()] = true
		var first: int = tc.current_tab
		for i in tc.get_tab_count():
			tc.current_tab = i
			var sub := "%s_tab_%s" % [label, tc.get_tab_title(i).replace(" ", "_")]
			await _scan(sub, node)
			await _walk_tabs(sub, tc.get_child(i))
		tc.current_tab = first


func _scan(label: String, node: Node) -> void:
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
	# Text that spills out of its window (small browser windows, 2026-11-12):
	# a label or button outside the panel that holds it, not in a scroll box.
	for c in node.find_children("*", "Control", true, false):
		if not (c is Label or c is BaseButton) or not c.is_visible_in_tree() or c.size.x <= 0:
			continue
		var holder: Control = null
		var inside_scroll := false
		var q: Node = c.get_parent()
		while q:
			if q is ScrollContainer:
				inside_scroll = true
				break
			if q is PanelContainer and holder == null:
				holder = q
			q = q.get_parent()
		if inside_scroll or holder == null or not holder.is_visible_in_tree():
			continue
		var hr: Rect2 = (holder.get_global_transform() * Rect2(Vector2.ZERO, holder.size)).grow(2.0)
		var cr: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		if not hr.encloses(cr):
			_bad += 1
			print("SPILL [%s] %s '%s' at %d,%d %dx%d outside its panel %d,%d %dx%d" % [label, c.get_class(), str(c.get("text")).left(30), cr.position.x, cr.position.y, cr.size.x, cr.size.y, hr.position.x, hr.position.y, hr.size.x, hr.size.y])
	for c in node.find_children("*", "PanelContainer", true, false):
		var pr: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		if c.is_visible_in_tree() and c.size.x > 0 and (pr.size.x > 1281.0 or pr.size.y > 721.0):
			_bad += 1
			print("TOOBIG [%s] panel %dx%d" % [label, pr.size.x, pr.size.y])
	if _mouse:
		await _hover_all(label, node)
	if _text:
		_count_words(label, node)
	if _shots != "":
		get_root().get_texture().get_image().save_png("%s/%s.png" % [_shots, label])
	print("checked ", label)


func _count_words(label: String, node: Node) -> void:
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720))
	var total := 0
	var texts := 0
	var long: Array[String] = []
	for c in node.find_children("*", "Control", true, false):
		if not (c is Label or c is BaseButton or c is RichTextLabel) or not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		var seen := view.intersects(r)
		var p: Node = c.get_parent()
		while p and seen:
			if p is ScrollContainer:
				seen = (p.get_global_transform() * Rect2(Vector2.ZERO, p.size)).intersects(r)
			p = p.get_parent()
		var t := str(c.get_parsed_text() if c is RichTextLabel else c.get("text")).strip_edges()
		if not seen or t == "":
			continue
		var words := t.split(" ", false).size()
		total += words
		texts += 1
		if words > _long_words:
			long.append("LONG [%s] %d words %s: %s" % [label, words, c.get_class(), t.replace("\n", " / ").left(220)])
	print("WORDS [%s] %d words in %d texts" % [label, total, texts])
	for line in long:
		print(line)


func _hover_all(label: String, node: Node) -> void:
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720))
	var items: Array = node.find_children("*", "Control", true, false)
	if node is Control:
		items.append(node)
	for c in items:
		if not is_instance_valid(c) or not MenuNav.is_focusable(c) or MenuNav.hover_target(c) != c:
			continue
		var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		var at := r.get_center()
		# Scrolled out of its window: the wheel brings it, nothing to hover now.
		var seen := view.has_point(at)
		var p: Node = c.get_parent()
		while p and seen:
			if p is ScrollContainer:
				seen = (p.get_global_transform() * Rect2(Vector2.ZERO, p.size)).has_point(at)
			p = p.get_parent()
		if not seen:
			continue
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		Input.parse_input_event(move)
		await process_frame
		await process_frame
		if not is_instance_valid(c):
			continue
		_hovered += 1
		if get_root().gui_get_focus_owner() != c:
			_bad += 1
			var over := get_root().gui_get_hovered_control()
			print("NOMOUSE [%s] %s '%s' at %d,%d: the pointer lands on %s" % [label, c.get_class(), str(c.get("text")).left(30), at.x, at.y, ("itself, focus stays on %s" % get_root().gui_get_focus_owner()) if over == c else (str(over.get_path()) if over else "nothing")])


## The stat rows are the point of the level and reset pages: at least four of their
## "+" buttons must sit inside the scroll box's visible part (a phone squeezed them to one).
func _stat_rows(screen: Node) -> void:
	var seen := 0
	for c in screen.find_children("*", "Button", true, false):
		if c.text != "+" or not c.is_visible_in_tree():
			continue
		var p: Node = c.get_parent()
		while p and not p is ScrollContainer:
			p = p.get_parent()
		if p == null:
			continue
		var box: Rect2 = p.get_global_transform() * Rect2(Vector2.ZERO, p.size)
		var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		if box.encloses(r):
			seen += 1
	if seen < 4:
		_bad += 1
		print("FEWROWS stat page shows %d stat rows" % seen)


func _find_button(node: Node, starts: String) -> BaseButton:
	for c in node.find_children("*", "BaseButton", true, false):
		if c.is_visible_in_tree() and str(c.get("text")).begins_with(starts):
			return c
	return null


## Saves an account with a few pieces in the Armory and the Kingdom Bank (a better one, a worse one, one
## whose requirements are not met) and some jewels, so the gear screens are measured with something in them.
func _stock_account(c: CharacterSheet) -> void:
	var chest := AccountChest.new()
	var pool: GearPool = load("res://data/loot/gear_pool.tres")
	var gear: GearPoolEntry = pool.entry_of(&"barbarian")
	var pieces: Array[LootItem] = []
	for want in [[ArmorData.Slot.CHEST, 3], [ArmorData.Slot.CHEST, 1], [ArmorData.Slot.PANTS, 4], [ArmorData.Slot.HELM, 2]]:
		for a in gear.armor:
			if a.slot == want[0] and a.tier == want[1]:
				pieces.append(LootItem.new(a, 1, &"barbarian"))
				break
	for w in gear.weapons:
		pieces.append(LootItem.new(w, 2, &"barbarian"))
		break
	for k in pieces.size():
		if k % 2 == 0:
			chest.pieces.append(pieces[k])
		else:
			chest.kingdom.append(pieces[k])
	chest.jewels.assign([3, 2, 1, 1, 1])
	chest.gold = 500
	AccountStore.save(chest, "user://audit_account.json")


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
		"weapon_master_2":
			# A second weapon family (a bow, a staff, a two-handed hammer): other move sets, other text lengths.
			for arch in ["ranger", "wizard", "cleric", "assassin"]:
				var m: Node = _add(load("res://scripts/game/weapon_master.gd").new())
				m.open(_sheet_of(arch))
				await _check("weapon_master_" + arch, m)
				m.queue_free()
		"help_all":
			# Every Glossary part the "?" buttons open.
			for id in load("res://scripts/game/glossary.gd").TOPICS.keys():
				var h: Node = load("res://scripts/game/help_popup.gd").new()
				_add(h)
				h.open(id)
				await _check("help_" + String(id), h)
				h.queue_free()
		"courtyard_pages":
			# The Esc menu's own pages: Training pen, Controls, Info.
			var m: Node = _add(load("res://scripts/game/courtyard_menu.gd").new(InputBindings.new()))
			m.pen = PenOptions.new()
			m.sheet = _sheet()
			m.open()
			await _check("courtyard_menu_main", m)
			m._show_pen(true)
			await _check("courtyard_pen", m)
			m._show_pen(false)
			m._show_controls(true)
			await _check("courtyard_controls", m)
			m._show_controls(false)
			m._show_info(true)
			await _check("courtyard_info", m)
			paused = false
			m.queue_free()
		"skill_book", "skill_book_quests":
			# The Skill book stand: Equipped (a Special equipped, a locked one in the list) and Quests.
			var roster := CharacterRoster.new("user://audit_roster.json")
			var hero := _sheet()
			roster.slots[0] = hero
			var m: Node = load("res://scripts/game/skill_stand.gd").new()
			m.set("account_path", "user://audit_account.json")
			_add(m)
			m.next_tab = 1 if which == "skill_book_quests" else 0
			m.open(roster, 0)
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
			m._show_page(true)
			await _check("helper_quests", m)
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
		"courtyard_pen":
			# The Training pen's Esc menu page (its rows: dummy, race, unit, weapon, drops, level, ...).
			var m: Node = _add(load("res://scripts/game/courtyard_menu.gd").new(InputBindings.new()))
			m.pen = PenOptions.new()
			m.open()
			m._show_pen(true)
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
			# The menu needs its Training Room (bindings, touch, sim): open the real scene's own menu.
			var room: Node = _add(load("res://scenes/training_room.tscn").instantiate())
			await process_frame
			room.menu.open()
			await _check(which, room.menu)
			paused = false
			room.queue_free()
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
			# Every tab, not only the one it opens on.
			for i in m._tab_buttons.size():
				m._set_tab(i)
				await _check("%s_tab%d" % [which, i], m)
			m.queue_free()
		"main":
			var m: Control = load("res://scenes/main_menu.tscn").instantiate()
			_add(m)
			await _check("main", m)
			m._show_battle()
			await _check("battle", m)
			m._show_main()
			m._show_choice()
			await _check("play_choice", m)
			m._show_main()
			m._show_settings()
			await _check("settings_page", m)
			m._show_main()
			m._show_info()
			await _check("info", m)
			m.queue_free()
		"glossary_all":
			# The Info screen's Glossary on every part (on a phone each tile opened, then the tiles again).
			var m: Control = load("res://scenes/main_menu.tscn").instantiate()
			_add(m)
			m._show_info()
			m._info_tabs.current_tab = 1
			var g: GlossaryView = m._glossary
			for id in load("res://scripts/game/glossary.gd").TOPICS.keys():
				if UiTheme.small_screen():
					g._open_tile(id)
				else:
					g.show_part(id)
				await _scan("glossary_" + String(id), m)
				if UiTheme.small_screen():
					g._close_tile()
			await _scan("glossary_list", m)
			m.queue_free()
		"characters":
			var Screen = load("res://scripts/game/characters_screen.gd")
			var screen: Control = Screen.new()
			screen.roster = CharacterRoster.new("user://audit_roster.json")
			_add(screen)
			# After _ready: it loads the saved roster over whatever was set before.
			for k in 2:
				var c := _sheet()
				c.name = "Wolfgangmar%d" % k
				screen.roster.slots[k] = c
			await _check("slots", screen)
			screen._show_name(0)
			await _check("name", screen)
			screen._show_delete(0)
			await _check("delete", screen)
			screen._show_trainer(0)
			await _check("trainer", screen)
			# The Trainer's other pages: each button that opens one, then back to the first.
			for label in ["Level stats", "Combat options"]:
				var b := _find_button(screen, label)
				if b:
					b.pressed.emit()
					await _check("trainer_" + label.replace(" ", "_"), screen)
					screen._show_trainer(0)
					await process_frame
			# The level and reset pages (a character with levels to spend): the stat rows must show.
			screen.roster.slots[0].level = 12
			for page in ["_start_stats", "_start_respend"]:
				screen.call(page, 0)
				await _check("trainer" + page, screen)
				_stat_rows(screen)
			screen._show_creator(2)
			await _check("creator", screen)
			screen.queue_free()
		"timeline":
			var m: Node = _add(TimelineManager.new())
			m.open(_sheet())
			await _check(which, m)
			m.queue_free()
		"world_gate":
			var m: Node = _add(WorldGate.new())
			m.open(_sheet())
			await _check(which, m)
			m.queue_free()
		"gambler":
			var m: Node = _add(Gambler.new())
			m.open(_sheet())
			await _check(which, m)
			m.queue_free()
		"blacksmith", "bank", "armory":
			var roster := CharacterRoster.new("user://audit_roster.json")
			roster.slots[0] = _sheet()
			var m: Node
			if which == "armory":
				m = load("res://scripts/game/gear_chest.gd").new()
			elif which == "bank":
				m = load("res://scripts/game/kingdom_bank.gd").new()
			else:
				m = load("res://scripts/game/celestial_blacksmith.gd").new()
			m.set("account_path", "user://audit_account.json")
			roster.slots[0].stats[0] = 40
			_stock_account(roster.slots[0])
			_add(m)
			m.open(roster, 0)
			if which == "armory":
				m.wearable_only = false
				# The Chest slot, on its second choice: a piece to set against the worn one.
				m.show_tab(0, 3)
				await process_frame
				var tiles: Array = m._list.find_children("*", "ItemTile", true, false)
				if tiles.size() > 1:
					tiles[1].grab_focus()
			await _check(which, m)
			# Every other tab of the screen (its tabs are buttons, not a TabContainer).
			var tabs: Array = m.get_script().get_script_constant_map().get("Tab", {}).values()
			if tabs.is_empty():
				tabs = m.get_script().get_base_script().get_script_constant_map().get("Tab", {}).values()
			if which == "armory":
				tabs = []  # one page: Tab.SKILLS and Tab.BOOK are dead names
			if which == "blacksmith":
				# The Recut tab, on a piece with a cut.
				m.show_tab(m.RECUT_TAB)
				var pieces: Array = m.recut_pieces()
				if not pieces.is_empty():
					m._select(pieces[0])
					m._refresh(false)
				await _check("blacksmith_recut", m)
			for t in tabs:
				if t == tabs[0]:
					continue
				m.show_tab(t)
				await _check("%s_tab%d" % [which, t], m)
			m.queue_free()
		"castle", "throne", "castle_table", "realm":
			var roster := CharacterRoster.new("user://audit_roster.json")
			roster.slots[0] = _sheet()
			var script := {"castle": "castle_menu", "throne": "throne_menu", "castle_table": "castle_table", "realm": "realm_map"}
			var m: Node = load("res://scripts/game/%s.gd" % script[which]).new()
			m.set("account_path", "user://audit_account.json")
			_add(m)
			m.open(roster, 0)
			await _check(which, m)
			m.queue_free()
		"loot":
			var m: Node = _add(load("res://scripts/game/chest_reveal.gd").new())
			var loot := ChestLoot.new()
			loot.jewels = [2, 1, 0]
			loot.gold = 120
			m.show_loot(loot, {"stored": [], "sold": [], "gold": 120}, 100, 0)
			await _check(which, m)
			m.queue_free()
		"world_desk":
			var m: Node = _add(WorldDesk.new())
			m.open_quartermaster(120, true)
			await _check("quartermaster", m)
			m.queue_free()
		"duel_card":
			var m: Node = _add(DuelChallengeCard.new())
			m.open_challenge(1, _sheet())
			await _check(which, m)
			m.queue_free()
		"kingdoms":
			var k := KingdomsScreen.new("ws://audit.invalid")
			_add(k)
			for page in ["_sign_in_page", "_show_register", "_show_forgot", "_show_access", "_show_password", "_show_delete"]:
				k.call(page)
				await _check("kingdoms%s" % page, k)
			k.queue_free()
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
		elif a == "mouse":
			_mouse = true
		elif a == "text" or a.begins_with("text="):
			_text = true
			if a.begins_with("text="):
				_long_words = int(a.substr(5))
		else:
			names.append(a)
	if names.is_empty():
		names = ["herald", "herald_online", "warden", "weapon_master", "marshal", "helper", "gate", "courtyard_menu", "courtyard_pen",
			"settings", "help", "text_prompt", "color_prompt", "combat_ask", "tour_card", "tutorial_menu", "sound_test", "quest_log", "main", "characters", "online", "timeline", "world_gate", "gambler", "blacksmith", "bank", "armory", "skill_book", "skill_book_quests", "kingdoms", "weapon_master_2", "help_all", "glossary_all", "courtyard_pages",
			"castle", "throne", "castle_table", "realm", "loot", "world_desk", "duel_card"]
	for n in names:
		await _case(n)
	if _mouse:
		print("hovered: ", _hovered)
	print("off screen: ", _bad)
	quit(1 if _bad > 0 else 0)
