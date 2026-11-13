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
