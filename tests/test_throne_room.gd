extends SceneTree
## Headless tests for the keep's great hall (the throne room of The castle step 1, folded into the courtyard 2026-11-14):
## the hall's stations as courtyard spots and their CLOSED board before level 10, the courtyard scene (walk into the
## hall, use a station, its menu over the courtyard, no scene change), the three menus (Throne, Castle table, Roll of fighters) on
## the device's Kingdom and on a pretend server, admins only for building, the roll's limit and level, and that a pad
## reaches every control. Run with:
##   godot --headless --path . --script res://tests/test_throne_room.gd

const ThroneMenu := preload("res://scripts/game/throne_menu.gd")
const CastleTable := preload("res://scripts/game/castle_table.gd")
const RollMenu := preload("res://scripts/game/roll_menu.gd")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const ROOM: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const COURT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const ROSTER := "user://test_throne_room.json"
const ACCOUNT := "user://test_throne_room_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_test_stop_and_layout()
	_test_art()
	await _test_scene()
	await _test_table()
	await _test_roll()
	await _test_throne()
	if _failures.is_empty():
		print("test_throne_room: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## The character walks north for `ticks` (the sim alone: a scene's own input is the pad's).
func _walk(sim: CombatSim, ticks: int) -> void:
	for k in ticks:
		var input := SimInput.new()
		input.move_dir = 6
		sim.step([input] as Array[SimInput])


func _hero(level: int, name := "Dice") -> CharacterSheet:
	var hero := SurvivorCards.sample_character(&"barbarian", level)
	hero.name = name
	return hero


func _roster(levels: Array) -> CharacterRoster:
	var roster := CharacterRoster.new(ROSTER)
	for k in levels.size():
		roster.slots[k] = _hero(int(levels[k]), "Hero%d" % k)
	roster.save()
	return roster


func _account(treasury := 5000, goods := {"food": 600, "timber": 600, "stone": 600}) -> AccountChest:
	var account := AccountChest.new()
	account.realm.treasury = treasury
	account.realm.goods = goods.duplicate()
	account.realm.produced_at = int(Time.get_unix_time_from_system())
	account.realm.buildings = {"keep": 3}
	AccountStore.save(account, ACCOUNT)
	return account


func _menu(script: GDScript, roster: CharacterRoster):
	var m = script.new()
	m.account_path = ACCOUNT
	root.add_child(m)
	return m


# --- The stop ---

## The rendered castle (art/castle/): every piece on the table's one canvas, the goods' and buildings' real icons.
func _test_art() -> void:
	var base := CastleArt.texture("table_base")
	_check(base != null and base.get_size() == CastleArt.TABLE_SIZE * 3.0, "the table's base is on the table canvas")
	for id in CastleConfig.BUILDINGS:
		for stage in 4:
			for entry in CastleArt.ORDER:
				if entry[0] != str(id):
					continue
				var tex := CastleArt.texture(str(entry[1]) % stage)
				_check(tex != null and tex.get_size() == CastleArt.TABLE_SIZE * 3.0, "%s's look %d is drawn on the same canvas (%s)" % [id, stage, entry[1]])
		_check(CastleArt.icon(id) != null, "%s has its icon" % id)
	for key in CastleArt.ANCHORS:
		_check(CastleArt.texture(key) != null, "the room's %s is drawn" % key)
	for good in CastleConfig.GOODS:
		_check(GoodIcons.texture(good) != null, "%s has its icon" % good)
	_check(GoodIcons.oath() != null, "the oath has its icon")
	_check(CastleArt.stage_of(0) == 0 and CastleArt.stage_of(3) == 1 and CastleArt.stage_of(7) == 2 and CastleArt.stage_of(8) == 3, "three looks by level")
	var painter = load("res://scripts/game/courtyard_painter.gd").new(ROOM, load("res://art/style/kingdom.tres"), load("res://scripts/game/arena_view.gd").new())
	_check(painter.props().size() >= 40, "the painter draws the castle, the hall's stations included")
	painter.view.free()


func _test_stop_and_layout() -> void:
	var low := _hero(5)
	var high := _hero(10)
	_check(not StopReveal.is_open(&"throne", low) and StopReveal.hint(&"throne", low) != "", "the throne room is closed before level 10")
	_check(StopReveal.is_open(&"throne", high), "...and open at level 10")
	_check(&"throne" in StopReveal.closed_ids(low), "its CLOSED board is on the map for a young character")
	var ids := []
	for s in COURT.spots():
		ids.append(s.id)
	for id in [&"throne", &"table", &"roll", &"map", &"tree"]:
		_check(id in ids, "the hall has a %s station as a courtyard spot" % id)
		_check(not StopReveal.is_open(id, low) and StopReveal.hint(id, low) != "" and StopReveal.is_open(id, high), "%s is shut below level 10 and open from it" % id)
		_check(COURT.great_hall().intersects(COURT.spots()[ids.find(id)].area), "%s stands inside the keep's hall" % id)
	_check(Courtyard.start_point(&"throne") == COURT.spawn, "the retired throne room's id falls back to the keep's steps")
	_check(Courtyard.start_point(&"map") == COURT.spawn_map and COURT.great_hall().has_point(COURT.spawn_map), "coming back from a march lands by the map table")
	for r in COURT.hall_solid():
		_check(not r.has_point(COURT.spawn_map), "the arrival is not inside a solid piece")
	for id in [&"throne", &"table", &"roll", &"map", &"tree"]:
		_check(Courtyard.new()._spot_text(id) != "", "the %s station has a prompt" % id)


# --- The scene ---

func _test_scene() -> void:
	_roster([12])
	_account()
	Courtyard.roster_path = ROSTER
	Courtyard.account_path = ACCOUNT
	Screen.courtyard_slot = 0
	var yard: Node = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	for i in 5:
		await process_frame
	_check(yard.sim != null and yard.throne_menu != null and yard.map_menu != null, "the courtyard has the hall's menus")
	# Walk in through the open front: one scene, no loading.
	yard.sim.fighters[0].pos = Vector2i(0, COURT.keep.end.y + 40) * CombatSim.UNITS_PER_PX
	_walk(yard.sim, 200)
	yard._physics_process(1.0 / 60.0)
	_check(COURT.great_hall().has_point(yard.feet()), "a level 12 character walks up the steps into the hall")
	yard.sim.fighters[0].pos = Vector2i(COURT.table.get_center().x, COURT.table.end.y + 20) * CombatSim.UNITS_PER_PX
	for i in 3:
		yard._physics_process(1.0 / 60.0)
	_check(yard.spot.get("id", &"") == &"table", "standing by the table finds its station")
	yard.use_spot(&"table")
	_check(yard.table_menu.visible and yard.get_tree().paused, "using it opens the castle table over the courtyard and holds the room")
	yard.table_menu.close()
	await process_frame
	_check(not yard.get_tree().paused and not yard._menu_up(), "closing it gives the courtyard back")
	for id in [&"throne", &"roll"]:
		yard.use_spot(id)
		_check(yard._menu_up(), "%s opens its menu" % id)
		(yard.throne_menu if id == &"throne" else yard.roll_menu).close()
		await process_frame
	_check(not yard.tree_open() and yard.painter.tree_shown == false, "the Great Tree stays hidden until a point waits or a character reaches level 30")
	yard.use_spot(&"tree")
	_check(not yard._menu_up(), "...and using it does nothing")
	yard.use_spot(&"map")
	_check(yard.map_menu.visible, "the map table opens the realm map")
	yard.map_menu.close()
	await process_frame
	_check(Courtyard.arrive_at == &"", "no arrival is left set by a station")
	yard.queue_free()
	await process_frame
	# Below level 10 the hall's doors are shut: the steps are a wall and the stations say so.
	_roster([5])
	var young: Node = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(young)
	for i in 3:
		await process_frame
	young.sim.fighters[0].pos = Vector2i(0, COURT.keep.end.y + 40) * CombatSim.UNITS_PER_PX
	_walk(young.sim, 200)
	young._physics_process(1.0 / 60.0)
	_check(not COURT.great_hall().has_point(young.feet()) and young.painter.hall_closed, "a level 5 character finds the hall's doors shut")
	young.use_spot(&"throne")
	_check(not young._menu_up() and young.message.contains("level 10"), "its throne says to reach level 10")
	young.queue_free()
	await process_frame


# --- The castle table ---

func _test_table() -> void:
	var roster := _roster([12])
	_account(5000, {"food": 600, "timber": 600, "stone": 600})
	var m = _menu(CastleTable, roster)
	m.clock = func() -> int: return int(Time.get_unix_time_from_system())
	m.open(roster, 0)
	await process_frame
	await process_frame
	root.size = Vector2i(1280, 720)
	_check(m.is_admin() and m._pieces.size() == CastleConfig.BUILDINGS.size(), "a solo player is an admin and sees a piece for every building")
	var before: int = m.realm().building_level(&"farm")
	_check(m.build(&"farm") and m.realm().building_level(&"farm") == before + 1, "a build pays and raises the level")
	_check(AccountStore.load_saved(ACCOUNT).realm.building_level(&"farm") == before + 1, "...and is saved")
	_check(not m.build(&"watchtower") or m.realm().building_level(&"watchtower") <= 3, "a build is held to the Keep's level")
	m.realm().goods["timber"] = 0
	_check(not m.build(&"quarry") and "timber" in m.message.to_lower(), "short of timber says so")
	_check(CastleTable.effect_text(&"walls", 5, C) != "" and CastleTable.effect_text(&"watchtower", 4, C).contains("archers"), "every building says what it does")
	# The cursor moves over the pieces by pad: every control is reachable.
	var items := MenuNav.focusables(MenuNav.top_control(m))
	var grid := MenuNav.grid_of(items)
	var seen := {}
	var queue := [0]
	while not queue.is_empty():
		var i: int = queue.pop_back()
		if i < 0 or seen.has(i):
			continue
		seen[i] = true
		for dir in MenuNav.DIRECTIONS:
			queue.append(MenuNav.pick(grid.rects, i, dir, grid.rects[i].get_center().x, grid.zones, grid.zone_rects))
	_check(items.size() >= 9 and seen.size() == items.size(), "a pad reaches every piece and button (%d of %d)" % [seen.size(), items.size()])
	_check(m.get_viewport().gui_get_focus_owner() != null, "the menu opens with a cursor")
	# Only admins build, in an Online Kingdom.
	var ops := []
	var remote_state := KingdomState.new()
	remote_state.treasury = 5000
	remote_state.produced_at = 1
	remote_state.goods = {"food": 600, "timber": 600, "stone": 600}
	remote_state.buildings = {"keep": 3}
	var admin := [false]
	m.remote_kingdom = "ABC"
	m.bank_request = func(op: Dictionary, done: Callable) -> void:
		ops.append(op)
		var answer := {"ok": true, "realm": remote_state.to_dict(), "member": "7", "admin": admin[0], "name": "Ember"}
		if op.op == "realm_build":
			var why := remote_state.build("Dice", StringName(op.building), 5, K, C)
			answer = {"ok": why == "", "error": why, "realm": remote_state.to_dict(), "member": "7", "admin": admin[0], "name": "Ember"}
		done.call(answer)
	m.open(roster, 0)
	await process_frame
	_check(not m.is_admin() and ops.size() == 1 and ops[0].op == "realm_get", "an Online member asks the server and is not an admin")
	_check(not m.cancel_order(0) and ops.size() == 1 and m.message.contains("admins"), "a member's call-off is refused before the server is asked")
	_check(m.build(&"farm") and ops.size() == 2 and remote_state.building_level(&"farm") == 1, "a member's build goes through the server")
	admin[0] = true
	m.open(roster, 0)
	await process_frame
	_check(m.is_admin() and m.build(&"farm") and remote_state.building_level(&"farm") == 2, "an admin's build goes through the server")
	m.queue_free()
	await process_frame


# --- The roll ---

func _test_roll() -> void:
	var roster := _roster([12, 15, 20, 5])
	_account()
	var m = _menu(RollMenu, roster)
	m.open(roster, 0)
	await process_frame
	var a: CharacterSheet = roster.slots[0]
	var b: CharacterSheet = roster.slots[1]
	var c: CharacterSheet = roster.slots[2]
	var young: CharacterSheet = roster.slots[3]
	_check(not m.swear(young), "below level 10 is refused")
	_check(m.swear(a) and m.sworn_code(a.name) != "", "a fighter of level 12 is sworn in")
	_check(m.swear(b), "...and a second")
	_check(not m.swear(c) and m.realm().sworn_of(m.member()).size() == CastleConfig.new().sworn_limit, "a third is over the limit")
	_check(AccountStore.load_saved(ACCOUNT).realm.sworn_of("me").size() == 2, "the roll is saved")
	_check(m.swear(a) and m.realm().sworn_of(m.member()).size() == 2, "swearing again renews the oath, it does not take a place")
	a.level += 2
	KingdomDues.refresh_oath(a, "", ACCOUNT)
	_check(AccountStore.load_saved(ACCOUNT).realm.sworn_of("me").has(a.to_code()), "walking in with a sworn fighter refreshes its saved code")
	KingdomDues.refresh_oath(c, "", ACCOUNT)
	_check(AccountStore.load_saved(ACCOUNT).realm.sworn_of("me").size() == 2, "...and a fighter not sworn is left alone")
	_check(m.unswear(a) and m.sworn_code(a.name) == "" and m.swear(c), "taking one off the roll frees a place")
	_check(RollMenu.name_in(m.sworn_code(c.name)) == c.name, "the roll holds the character's code")
	m.queue_free()
	await process_frame


# --- The throne ---

func _test_throne() -> void:
	var roster := _roster([12])
	var account := _account(1000)
	account.gold = 500
	AccountStore.save(account, ACCOUNT)
	var m = _menu(ThroneMenu, roster)
	m.clock = func() -> int: return int(Time.get_unix_time_from_system())
	m.open(roster, 0)
	await process_frame
	_check(m.kingdom_name() == "Your Kingdom" and m.is_admin(), "a solo Kingdom has a name and one admin")
	_check(m.give(100) and m.realm().treasury == 1100 and m.account.gold == 400, "a gift goes to the treasury from the purse")
	_check(m.realm().ledger.back().kind == KingdomState.GIFT, "...with a ledger line")
	_check(m.get_viewport().gui_get_focus_owner() != null, "the throne opens with a cursor")
	m.queue_free()
	await process_frame
