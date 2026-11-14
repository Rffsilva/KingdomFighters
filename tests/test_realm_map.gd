extends SceneTree
## Headless tests for the realm map screen (realm map step 1): the cursor moves between neighbouring territories, the
## card shows the territory's kind, race, threat, pay and what waits, a refused attack shows its reason and never
## reaches the desk, an allowed one emits attack_started, X collects every chest, and the pad and touch paths work.
## The screen only talks to the (fake) desk. Run with:
##   godot --headless --path . --script res://tests/test_realm_map.gd

const Screen := preload("res://scripts/game/realm_map.gd")
const Desk := preload("res://tests/support/fake_realm_desk.gd")
const Room := preload("res://scripts/game/throne_room.gd")
const CFG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const ROOM: ThroneRoomLayout = preload("res://data/kingdom/throne_room.tres")
const ROSTER := "user://test_realm_map.json"
const ACCOUNT := "user://test_realm_map_account.json"

var _failures: Array[String] = []
var _started := []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_test_cursor_steps()
	_test_sounds()
	await _test_card_and_collect()
	await _test_attacks()
	await _test_pad_and_touch()
	await _test_room()
	await _test_painted()
	await _test_held_card()
	await _test_governor()
	await _test_defend()
	await _test_marks()
	await _test_news_and_tip()
	if _failures.is_empty():
		print("test_realm_map: OK")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _screen(desk: RefCounted) -> Control:
	var s: Control = Screen.new()
	s.desk = desk
	root.add_child(s)
	return s


func _press(s: Control, event: InputEvent) -> void:
	s._input(event)


func _joy(button: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


func _action(name: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = true
	return e


# --- The cursor ---

func _test_cursor_steps() -> void:
	_check(Screen.step(CFG, 0, Vector2.RIGHT) == 1, "right of the first farmland is its forest")
	_check(Screen.step(CFG, 0, Vector2.DOWN) == 5, "down is the capital of the land")
	_check(Screen.step(CFG, 0, Vector2.LEFT) == 4, "left is the shrine")
	_check(Screen.step(CFG, 0, Vector2.UP) == 0, "nothing lies above the top row: the cursor stays")
	_check(Screen.step(CFG, 16, Vector2.LEFT) == 7 or Screen.step(CFG, 16, Vector2.LEFT) == 15, "a neighbour in another land can be stepped to")
	# Every territory can reach every other by steps (no dead ends).
	var seen := {0: true}
	var todo := [0]
	while not todo.is_empty():
		var at: int = todo.pop_back()
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var to := Screen.step(CFG, at, d)
			if not seen.has(to):
				seen[to] = true
				todo.append(to)
	_check(seen.size() == CFG.territory_count(), "the cursor reaches all %d territories (%d reached)" % [CFG.territory_count(), seen.size()])


# --- Cards, top bar and collect ---

## The map has its own sounds: in the bank, short, and played where the map used a menu or gold sound before.
func _test_sounds() -> void:
	var bank := SoundBank.load_file()
	var text := FileAccess.get_file_as_string("res://scripts/game/realm_map.gd")
	for n in [&"realm_open", &"realm_move", &"realm_collect", &"realm_march"]:
		_check(bank != null and bank.has(n), "the bank has %s" % n)
		_check(text.contains("&\"%s\"" % n), "the map plays %s" % n)
		_check(bank.length_seconds(n) < 1.2, "%s is under 1.2 s" % n)
	_check(not text.contains("&\"ui_move\"") and not text.contains("&\"gold_pickup\""), "the map no longer borrows the menu's move or the gold pickup")


func _test_card_and_collect() -> void:
	var desk := Desk.new()
	var s := _screen(desk)
	await process_frame
	s.open()
	await process_frame
	_check(s.visible and s.cursor == 0, "the map opens with the cursor on the first land we can attack")
	_check(desk.log.has("refresh"), "opening asks the desk to refresh")
	var info: Dictionary = s.card_info(0)
	_check(info.kind == "farmland" and info.race == "goblin" and info.threat == 1 and info.pay == 25 and not info.held, "a farmland's card: kind, race, threat, pay")
	var capital: Dictionary = s.card_info(5)
	_check(capital.kind == "capital" and capital.pay == 100 and capital.threat == 5, "a capital pays four times and has five skulls")
	_check(s.card_info(3).pay == 50, "a market town pays double")
	s.open_card()
	_check(s.card_open and s._attack_button != null and s._back_button != null, "A opens the card with an Attack button")
	s.close_card()
	desk.hold([0, 4], 10)
	s._update()
	var held: Dictionary = s.card_info(0)
	_check(held.held and held.waiting == 250 and held.why == "own", "a held land's card shows our gold waiting")
	_check((s._chips.land as Label).text == "2 / 3", "top bar: held / limit (Keep 1 allows 3)")
	_check((s._chips.pay as Label).text.begins_with("50") and (s._chips.waiting as Label).text.begins_with("500"), "top bar: gold an hour and gold waiting")
	s.collect()
	_check(desk.treasury == 500 and desk.state.waiting() == 0, "collect empties every chest into the treasury in one press")
	_check(s.message.begins_with("500"), "...and says how much")
	s.collect()
	_check(s.message == "Nothing waits yet.", "collecting again finds nothing")
	var done := []
	s.closed.connect(func(): done.append(true))
	s.close()
	_check(done.size() == 1 and not s.visible, "close hides the map and says so")
	s.queue_free()
	await process_frame


# --- Attacks ---

func _test_attacks() -> void:
	var desk := Desk.new()
	var s := _screen(desk)
	_started.clear()
	s.attack_started.connect(func(t: int, kit: Dictionary): _started.append([t, kit]))
	await process_frame
	s.open()
	await process_frame
	s.cursor = 5
	s.open_card()
	_check(s.card_info(5).why == "not_adjacent" and s.card_info(5).reason_line != "", "far land: the card holds its reason as a line")
	s.attack()
	_check(s.last_refusal == "not_adjacent" and s.message == Screen.REASON_LINES.not_adjacent, "a refused attack shows its reason")
	_check(not desk.log.any(func(l): return str(l).begins_with("begin_attack")), "...and never reaches the desk")
	_check(_started.is_empty(), "...nor starts a siege")
	s.close_card()
	# An allowed attack.
	s.cursor = 0
	s.open_card()
	s.attack()
	_check(_started.size() == 1 and _started[0][0] == 0 and _started[0][1] == desk.kit, "an allowed attack emits attack_started(territory, kit) and stops")
	_check(desk.state.attacking == 0 and not s.card_open, "the desk locked the land and the card closed")
	s.cursor = 1
	s.open_card()
	s.attack()
	_check(s.last_refusal == "attacking", "a second attack during a fight says a fight is on")
	s.close_card()
	s.finish_attack(true, {})
	_check(desk.state.is_held(0) and s.message == "The land is yours.", "finishing a won siege makes the land ours")
	# The land limit.
	desk.keep = 0
	desk.state.held.append(4)
	s.cursor = 1
	_check(s.card_info(1).why == "limit", "at the limit the card says why")
	s.open_card()
	s.attack()
	_check(s.last_refusal == "limit" and s.message == Screen.REASON_LINES.limit, "...and the refused attack shows the limit")
	s.close_card()
	# A desk that refuses by itself (a fight somebody else started).
	desk.keep = 5
	desk.refuse_with = "locked"
	s.cursor = 1
	s.open_card()
	s.attack()
	_check(s.last_refusal == "locked" and s.message == "Can't attack now.", "the desk's own refusal is shown too")
	s.queue_free()
	await process_frame


# --- Pad, keyboard and touch ---

func _test_pad_and_touch() -> void:
	var desk := Desk.new()
	desk.hold([0], 4)
	desk.keep = 2
	var s := _screen(desk)
	await process_frame
	s.open()
	await process_frame
	await process_frame
	var start: int = s.cursor
	_press(s, _action("ui_right"))
	_check(s.cursor == Screen.step(CFG, start, Vector2.RIGHT) and s.cursor != start, "the stick or D-pad right moves the cursor to a neighbour")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_LEFT
	key.keycode = KEY_LEFT
	key.pressed = true
	_press(s, key)
	_check(s.cursor == start, "the left arrow moves it back")
	_press(s, _joy(JOY_BUTTON_Y))
	_check(s.news_open, "Y shows the news")
	_press(s, _joy(JOY_BUTTON_B))
	_check(not s.news_open and s.visible, "B closes the news, one level, and the map stays")
	s.open_card()
	_press(s, _joy(JOY_BUTTON_B))
	_check(not s.card_open and s.visible, "B closes the card, one level")
	_press(s, _joy(JOY_BUTTON_B))
	_check(s.visible, "B on the map itself does nothing")
	_press(s, _joy(JOY_BUTTON_X))
	_check(desk.treasury == 100 and s.message.begins_with("100"), "X collects every chest")
	# Touch: a tap on a territory opens its card.
	s.painter.fit(Rect2(Vector2.ZERO, s._stage.size))
	s.tap(s.painter.spot_pos(3))
	_check(s.cursor == 3 and s.card_open, "a tap on a territory selects it and opens its card")
	_check(s.card_info(3).kind == "market_town", "...the market town")
	s.close_card()
	s.tap(s.painter.from_screen(Vector2(-500, -500)) + Vector2(-9999, -9999))
	_check(not s.card_open, "a tap on bare parchment opens nothing")
	# Mouse: the pointer over a territory moves the cursor there, without opening its card.
	s.hover(s.painter.spot_pos(5))
	_check(s.cursor == 5 and not s.card_open, "the pointer over a territory moves the cursor to it")
	s.hover(s.painter.from_screen(Vector2(-500, -500)) + Vector2(-9999, -9999))
	_check(s.cursor == 5, "the pointer over bare parchment keeps the cursor")
	_press(s, _joy(JOY_BUTTON_START))
	_check(not s.visible, "Start leaves the map")
	s.queue_free()
	await process_frame


# --- The throne room's fourth station ---

func _test_room() -> void:
	var sheet := CharacterSheet.new()
	sheet.name = "Mapper"
	sheet.level = 12
	var roster := CharacterRoster.new(ROSTER)
	roster.slots = [sheet]
	roster.save()
	AccountStore.save(AccountStore.load_saved(ACCOUNT), ACCOUNT)
	Room.roster_path = ROSTER
	Room.account_path = ACCOUNT
	load("res://scripts/game/characters_screen.gd").courtyard_slot = 0
	var desk := Desk.new()
	Room.realm_desk = desk
	var room: Node = load("res://scenes/throne_room.tscn").instantiate()
	room.open_scene = func(_path: String): pass
	root.add_child(room)
	for i in 5:
		await process_frame
	var found := false
	for s in ROOM.spots():
		found = found or s.id == &"map"
	_check(found and Room.spot_text(&"map") != "", "the room has a map table station with a prompt")
	for r in ROOM.solid:
		_check(not r.has_point(ROOM.spawn), "the spawn is not inside a solid piece")
	room.sim.fighters[0].pos = Vector2i(ROOM.map_table.get_center().x, ROOM.map_table.end.y + 20) * CombatSim.UNITS_PER_PX
	for i in 3:
		await physics_frame
	_check(room.spot.get("id", &"") == &"map", "standing by the map table finds its station")
	room.use_spot(&"map")
	_check(room.map_menu.visible and room.get_tree().paused, "using it opens the realm map and holds the room")
	_check(room.map_menu.desk == desk, "the map has the desk the room was handed")
	room.map_menu.close()
	await process_frame
	_check(not room.get_tree().paused, "closing the map gives the room back")
	Room.realm_desk = null
	room.queue_free()
	await process_frame


# --- The painted look ---

func _test_painted() -> void:
	var style: ArtStyle = load("res://art/style/kingdom.tres")
	var painter := RealmMapPainter.new(style, CFG)
	painter.fit(Rect2(0, 0, 1100, 500))
	var coast := painter.coast_polygon()
	_check(coast.size() > 100, "the map has a coast")
	var all_placed := true
	var all_inside := true
	var all_ground := true
	var kinds := {}
	for id in CFG.territory_count():
		all_placed = all_placed and RealmMapPainter.has_place(CFG.kind_of(id))
		kinds[CFG.kind_of(id)] = true
		var p := Vector2(CFG.territory(id).pos)
		for d in [Vector2(-36, 0), Vector2(36, 0), Vector2(0, -20), Vector2(0, 20)]:
			if not Geometry2D.is_point_in_polygon(p + d, coast):
				all_inside = false
				print("outside: ", id, p + d)
		all_ground = all_ground and painter.territory_ground(id).size() >= 3
	_check(all_placed and kinds.size() == 6, "every territory has a drawn place for its kind (all six kinds)")
	_check(all_inside, "every place stands on the landmass")
	_check(all_ground, "every territory has its own ground")
	_check(not Geometry2D.is_point_in_polygon(Vector2(CFG.home_pos), coast), "the castle stands off the coast, on its isle")
	# The marks: held, attackable, coins, attacked.
	var realm := RealmState.new()
	realm.held = [0, 4]
	realm.chest_gold = {0: 150, 4: 10}
	realm.attacking = 1
	var m0 := painter.marks_of(0, realm, 4)
	_check(m0.held and m0.coins == 3 and not m0.attackable, "held land with much gold shows the banner and a full coin stack")
	_check(painter.marks_of(4, realm, 4).coins == 1, "a little gold shows one coin")
	_check(painter.marks_of(1, realm, 4).attacked and not painter.marks_of(1, realm, 4).attackable, "a fight on shows crossed swords, no outline")
	realm.attacking = -1
	_check(painter.marks_of(3, realm, 4).attackable and not painter.marks_of(3, realm, 4).held, "land beside ours can be attacked")
	_check(not painter.marks_of(20, realm, 4).attackable, "land far from ours has no outline")
	realm.attacking = 1
	# The small life: off with reduced effects.
	ViewSettings.set_reduced_effects(true, "user://test_realm_painter.cfg")
	_check(not RealmMapPainter.life_allowed(), "reduced effects switch the small life off")
	ViewSettings.set_reduced_effects(false, "user://test_realm_painter.cfg")
	_check(RealmMapPainter.life_allowed(), "...and on again")
	DirAccess.remove_absolute("user://test_realm_painter.cfg")
	ViewSettings.reduced_effects = -1
	# Drawing runs through on a canvas, still or moving, without an error.
	var canvas := Control.new()
	canvas.size = Vector2(1100, 500)
	root.add_child(canvas)
	var ok := {"ground": false, "marks": false}
	canvas.draw.connect(func():
		painter.draw_ground(canvas)
		ok.ground = true
		painter.animated = true
		painter.time = 3.0
		painter.draw_marks(canvas, realm, 4, 3)
		painter.animated = false
		painter.draw_marks(canvas, realm, 4, -1)
		ok.marks = true)
	canvas.queue_redraw()
	await process_frame
	await process_frame
	_check(ok.ground and ok.marks, "the ground and the marks draw")
	canvas.queue_free()
	# Touch targets are as large as before the painted look (51 units at the stage's scale is 27 px or more).
	_check(RealmMapPainter.HIT_RADIUS * painter.scale >= 27.0, "a place's touch target is at least as large as before")
	await process_frame


# --- Step 2: the card of held land ---

## A desk with land 0 (farmland), 4 (shrine) and 1 held, rich enough to build, the Keep at `keep`.
func _rich_desk(keep := 4) -> Desk:
	var desk := Desk.new()
	desk.hold([0, 4, 1], 2)
	desk.keep = keep
	desk.treasury = 100000
	desk.kingdom.goods = {"food": 500, "timber": 500, "stone": 500}
	return desk


func _test_held_card() -> void:
	var desk := _rich_desk()
	var s := _screen(desk)
	await process_frame
	s.open()
	await process_frame
	s.cursor = 0
	s.open_card()
	_check(s.card_open and s._upgrade_buttons.size() == 3, "the card of held land has an Upgrade button for each of the three tracks")
	_check(s.card_info(0).hold == 60 and s.card_info(0).held, "...and its Hold starts at 60")
	var gold0 := desk.treasury
	s.upgrade(0, "fort")
	var cost := CFG.track_cost("fort", 1)
	_check(desk.state.track_level(0, "fort") == 1 and desk.log.has("upgrade:0:fort"), "Upgrade buys the next level through the desk")
	_check(desk.treasury == gold0 - int(cost.gold) and desk.kingdom.goods_of(&"stone") == 500 - int(cost.stone), "...paying gold and goods")
	_check(s.card_open and s._upgrade_buttons.size() == 3 and s.message.contains("Fort raised to 1"), "...the card stays, rebuilt, and says what was bought")
	# Every refusal shows its line and never reaches the desk.
	desk.treasury = 0
	var n := desk.log.size()
	s.upgrade(0, "yield")
	_check(s.message == "Not enough gold." and desk.log.size() == n, "no gold: a line, the desk is not asked")
	desk.treasury = 100000
	desk.kingdom.goods["timber"] = 0
	s.upgrade(0, "yield")
	_check(s.message == "Not enough timber." and desk.log.size() == n, "short of a good: the line names it")
	desk.kingdom.goods["timber"] = 500
	desk.keep = 1
	s.upgrade(0, "fort")
	_check(s.message == "Keep level 2 needed." and desk.state.track_level(0, "fort") == 1, "the Keep caps a track")
	desk.keep = 5
	for k in 4:
		s.upgrade(0, "garrison")
	s.upgrade(0, "garrison")
	_check(desk.state.track_level(0, "garrison") == 5 and s.message.contains("Garrison raised to 5"), "a track reaches level 5")
	s.upgrade(0, "garrison")
	_check(s.message == "Fully built." and desk.state.track_level(0, "garrison") == 5, "...and no further")
	_check(RealmAdvice.upgrade_reason(desk.state, CFG, 5, desk.stores(), 3, "fort") == "not_held", "land that is not ours cannot be upgraded")
	# A desk that refuses by itself shows its reason too.
	s.queue_free()
	await process_frame


func _test_governor() -> void:
	var desk := _rich_desk()
	var ivo := desk.swear("Ivo")
	var mara := desk.swear("Mara", 20)
	var s := _screen(desk)
	await process_frame
	s.open()
	await process_frame
	s.cursor = 0
	s.open_card()
	_check(s._gov_button != null and s._gov_button.text == "Station", "an empty seat offers Station")
	s.open_picker(0)
	_check(s.picker_open, "Station opens the picker")
	s.station(0, ivo)
	_check(desk.state.governor_of(0).get("code", "") == ivo and not s.picker_open, "picking a fighter stations them and returns to the card")
	_check(s._gov_button.text == "Send home" and desk.state.pay_at(0, CFG) == CFG.pay_with(0, 0, true), "...the seat is filled and the land pays 10 percent more")
	# The same fighter cannot govern two lands.
	s.close_card()
	s.cursor = 4
	s.open_card()
	s.open_picker(4)
	s.station(4, ivo)
	_check(desk.state.governor_of(4).is_empty() and s.message.contains("governs"), "a fighter who governs elsewhere is refused, with a line")
	_check(not desk.log.any(func(l): return l == "govern:4"), "...before the desk is asked")
	s.station(4, mara)
	_check(desk.state.governor_of(4).get("code", "") == mara, "another fighter can govern the second land")
	# B closes one level: the picker, then the card, then nothing.
	s.ungovern(4)
	_check(desk.state.governor_of(4).is_empty() and s.message == "The governor goes home.", "Send home empties the seat")
	s.open_picker(4)
	_press(s, _joy(JOY_BUTTON_B))
	_check(not s.picker_open and s.card_open, "B closes the picker only")
	_press(s, _joy(JOY_BUTTON_B))
	_check(not s.card_open and s.visible, "B closes the card, not the map")
	s.queue_free()
	await process_frame


func _raid_on(desk: Desk, territory: int, hours := 8) -> void:
	desk.state.raid = {"territory": territory, "from": 3, "threat": CFG.threat_of(territory), "strength": CFG.strength_of(CFG.threat_of(territory)),
		"announced_at": desk.now, "lands_at": desk.now + hours * RealmState.HOUR, "begun_at": -1}


func _test_defend() -> void:
	var desk := _rich_desk()
	var s := _screen(desk)
	var kits := []
	s.defence_started.connect(func(k: Dictionary): kits.append(k))
	await process_frame
	s.open()
	await process_frame
	s.cursor = 0
	s.open_card()
	_check(s._defend_button == null and not s._defend_top.visible, "no raid: no Defend button")
	s.close_card()
	_raid_on(desk, 0)
	s._update()
	_check(s._raid_chip.visible and s._raid_label.text == "Raid in 8 h 0 m" and s._defend_top.visible, "the top bar says when the raid lands and offers Defend")
	s.cursor = 0
	s.open_card()
	_check(s._defend_button != null, "the raided land's card has a Defend button")
	s.defend_raid()
	_check(kits.size() == 1 and kits[0].territory == 0 and desk.log.has("begin_defence") and int(desk.state.raid.begun_at) >= 0, "Defend begins the defence and emits defence_started(kit)")
	_check(not s.card_open, "...and stops there")
	s.finish_defence(true, {})
	_check(desk.log.has("settle_defence:true") and desk.state.raid.is_empty() and desk.state.hold_of(0) > 60 and s.message == "The raid is beaten.", "finish_defence settles it: the raid is beaten and the Hold rises")
	# A raid that has landed, or none, cannot be ridden out to.
	s.defend_raid()
	_check(kits.size() == 1 and s.message == "No raid to ride out to.", "with no raid in the air Defend says so")
	s.queue_free()
	await process_frame


func _test_marks() -> void:
	var desk := _rich_desk(4)
	desk.state.set_track(0, "fort", 3)
	desk.state.set_track(1, "yield", 1)
	desk.state.hold[4] = 20
	var style: ArtStyle = load("res://art/style/kingdom.tres")
	var painter := RealmMapPainter.new(style, CFG)
	painter.stores = desk.stores()
	painter.now = desk.now
	desk.state.governors[0] = {"member": "Ann", "code": desk.swear("Ivo")}
	_raid_on(desk, 4)
	var m0 := painter.marks_of(0, desk.state, 4)
	_check(m0.fort == 3 and m0.governed and m0.hold == 60 and not m0.hold_low and m0.upgrade, "a held land's marks: Fort level, governor, Hold, and an upgrade it can afford")
	_check(painter.marks_of(4, desk.state, 4).hold_low and painter.marks_of(4, desk.state, 4).raided, "a Hold under 34 is red, and the raided land is marked")
	_check(painter.marks_of(4, desk.state, 4).raid_left == 8 * 3600, "...with its countdown in seconds")
	_check(painter.marks_of(1, desk.state, 4).goods == "timber" and painter.marks_of(0, desk.state, 4).goods == "", "Yield 1 shows the land's goods (a forest makes Timber)")
	painter.stores = {"gold": 0}
	_check(not painter.marks_of(0, desk.state, 4).upgrade, "poor: no up arrow")
	var canvas := Control.new()
	canvas.size = Vector2(1100, 500)
	root.add_child(canvas)
	painter.fit(Rect2(0, 0, 1100, 500))
	var ok := {"drew": false}
	canvas.draw.connect(func():
		painter.animated = true
		painter.time = 2.0
		painter.draw_marks(canvas, desk.state, 4, 0, 0.7)
		painter.animated = false
		painter.draw_marks(canvas, desk.state, 4, -1)
		for t in ["yield", "fort", "garrison"]:
			painter.draw_track(canvas, t, Vector2(20, 20), 36.0)
		for g in ["food", "timber", "stone", "renown"]:
			painter.draw_good(canvas, g, Vector2(20, 20), 24.0)
		for k in ["raid", "beaten", "lost_raid", "land_lost", "upgraded"]:
			painter.draw_news_mark(canvas, k, Vector2(20, 20), 28.0)
		painter.draw_hold_big(canvas, Vector2(30, 30), 56.0, 61)
		painter.draw_defence_bar(canvas, Vector2(10, 10), 200.0, 12, 16)
		ok.drew = true)
	canvas.queue_redraw()
	await process_frame
	await process_frame
	_check(ok.drew, "the step 2 marks and pictures draw")
	canvas.queue_free()
	await process_frame


func _test_news_and_tip() -> void:
	Tips.save_path = "user://test_realm_map_tips.cfg"
	Tips.allow_in_headless = true
	Tips.reset()
	var desk := _rich_desk()
	var s := _screen(desk)
	await process_frame
	s.open()
	await process_frame
	_check(not Tips.is_shown(&"realm_raid"), "no raid: the raid tip waits")
	_raid_on(desk, 0)
	s.message = ""
	s._update()
	_check(s.message == Tips.TEXTS[&"realm_raid"] and Tips.is_shown(&"realm_raid"), "the first raid announced shows its tip")
	s.message = ""
	s._update()
	_check(s.message == "", "...once")
	var r := desk.state
	r._log("raid", 0, 0, 10, CFG, 1)
	r._log("beaten", 0, 0, 20, CFG, 85)
	r._log("lost_raid", 0, 30, 30, CFG, 51)
	r._log("land_lost", 4, 0, 40, CFG)
	r._log("upgraded", 0, 0, 50, CFG, 2, "fort")
	s.toggle_news()
	_check(s.news_open, "the news opens")
	_check(s.news_line(r.news[r.news.size() - 1]).begins_with("Fort 2:") and s.news_line(r.news[r.news.size() - 2]).begins_with("Land lost:"), "upgrades and lost land have lines")
	_check(s.news_line(r.news[r.news.size() - 3]).contains("30 gold") and s.news_line(r.news[r.news.size() - 4]).begins_with("Raid beaten:"), "lost and beaten raids have lines")
	s.close_card()
	Tips.reset()
	Tips.allow_in_headless = false
	Tips.save_path = Tips.SAVE_PATH
	DirAccess.remove_absolute("user://test_realm_map_tips.cfg")
	s.queue_free()
	await process_frame
