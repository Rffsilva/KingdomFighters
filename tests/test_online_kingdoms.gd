extends SceneTree
## Headless test for Online mode with the game server's accounts: the account
## pages come first (a saved sign-in), a Kingdom is opened, the character is
## picked and the Kingdom's room entered over a real WebSocket; an admin's
## room button makes a Kingdom invite code and a player's room has none. Run with:
##   godot --headless --path . --script res://tests/test_online_kingdoms.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Yard := preload("res://scripts/game/online_courtyard.gd")
const DIR := "user://test_online_kingdoms"
const ROSTER := "user://test_online_kingdoms_roster.json"
const SESSION := "user://session.cfg"

var _gateway: Gateway
var _state: ServerState
var _url := ""
var _failures: Array[String] = []


func _initialize() -> void:
	# A dead server is reported at once here (the game waits for a hosted server that is starting).
	AccountClient.wake_msec = 0
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _run() -> void:
	var d := DirAccess.open(DIR)
	if d != null:
		for f in d.get_files():
			d.remove(f)
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var stat_rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_gateway = Gateway.new(stat_rules, Vector2i(5000, 6000), _state)
	_gateway.listen(0, "127.0.0.1")
	_url = "ws://127.0.0.1:%d" % _gateway.ws.port()
	process_frame.connect(func():
		_gateway.poll()
		_gateway.tick())
	var alice := _ask({"op": "register", "email": "a@x.com", "name": "Alice", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var home := _ask({"op": "create_kingdom", "token": alice.token, "name": "Home"})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
			"invite": _ask({"op": "make_access", "token": alice.token}).token})
	_state.kingdoms.redeem(_ask({"op": "make_invite", "token": alice.token, "kingdom": home.code}).token, bob.account.id)
	var roster := CharacterRoster.new(ROSTER)
	var sheet := CharacterSheet.new()
	sheet.name = "Una"
	roster.slots[0] = sheet
	roster.save()
	Courtyard.roster_path = ROSTER

	for who in [["Alice", alice, true], ["Bob", bob, false]]:
		AccountSession.save_token(_url, who[1].token, SESSION)
		var mode := OnlineMode.new()
		mode.server_url = _url
		root.add_child(mode)
		_check(mode._accounts and mode._kingdoms != null, "%s: the account pages are used" % who[0])
		_check(await _until(func(): return mode._kingdoms.page == KingdomsScreen.Page.LIST and _has_text(mode._kingdoms, "Home")), "%s: the saved sign-in lists the Kingdom" % who[0])
		_press(mode._kingdoms, "Home")
		_check(await _until(func(): return mode._kingdoms.page == KingdomsScreen.Page.KINGDOM), "%s: the Kingdom opens" % who[0])
		_press(mode._kingdoms, "Enter the Kingdom")
		_check(mode.screen == OnlineMode.Screen.START, "%s: then the character is picked" % who[0])
		_check(not mode._enter_button.disabled and mode.slot == 0, "%s: a character is ready" % who[0])
		if who[2]:
			_check(mode._create_button.visible, "%s: a free slot offers the character creator" % who[0])
			mode._open_creator()
			_check(mode._creator != null and not mode._panels[OnlineMode.Screen.START].visible, "%s: it opens in place of the page" % who[0])
			# The lobby uses the Kingdom screen's own creator (#626): make a Wizard
			# named Newbie (its kit is fixed since skill rework 2 step 3).
			var screen: Control = mode._creator
			var creator: CharacterCreator = screen._creator
			var wizard: ArchetypeData = screen.ARCHETYPES.find(&"wizard")
			creator.choose_archetype(wizard)
			creator.go_to(CharacterCreator.Step.NAME)
			creator._name_edit.text = "Newbie"
			creator.next()
			_check(mode._creator == null and mode.screen == OnlineMode.Screen.START, "%s: finishing returns to the page" % who[0])
			_check(mode._roster.slots[1] != null and mode._roster.slots[1].name == "Newbie" and mode.slot == 1, "%s: the new character is made and picked" % who[0])
			var saved := CharacterRoster.new(ROSTER)
			saved.load_saved()
			_check(saved.slots[1] != null and saved.slots[1].name == "Newbie", "%s: and saved" % who[0])
			mode.slot = 0
		mode._enter_button.pressed.emit()
		_check(await _until(func(): return mode._inside), "%s: the Kingdom's room is entered" % who[0])
		var yard: Node = null
		for c in mode.get_children():
			if c is Yard:
				yard = c
		_check(yard != null and yard.account_room, "%s: the room knows it is a Kingdom's" % who[0])
		await process_frame
		mode.queue_free()
		await process_frame
		await process_frame
	await _skip_single_tests(alice, home)
	await _rejoin_tests(alice, home)
	AccountSession.save_token(_url, "", SESSION)
	if _failures.is_empty():
		print("test_online_kingdoms: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## Play's one front door: an account with one Kingdom goes on to its character step (the list stays
## behind Back); with several, the list shows as before; without the flag the list always shows.
func _skip_single_tests(alice: Dictionary, home: Dictionary) -> void:
	AccountSession.save_token(_url, alice.token, SESSION)
	for flagged in [false, true]:
		OnlineMode.skip_single = flagged
		var mode := OnlineMode.new()
		mode.server_url = _url
		root.add_child(mode)
		if flagged:
			_check(await _until(func(): return mode.screen == OnlineMode.Screen.START and str(mode._kingdom.get("code", "")) == str(home.code)),
					"one Kingdom skips the list to the character step")
			_check(mode._kingdoms.page == KingdomsScreen.Page.LIST, "the list is behind it")
		else:
			_check(await _until(func(): return mode._kingdoms.page == KingdomsScreen.Page.LIST), "without Play's flag the list shows")
			await process_frame
			_check(mode.screen == OnlineMode.Screen.KINGDOMS, "and stays")
		_check(not OnlineMode.skip_single, "the flag is used up")
		mode.queue_free()
		await process_frame
	_ask({"op": "create_kingdom", "token": alice.token, "name": "Second"})
	OnlineMode.skip_single = true
	var several := OnlineMode.new()
	several.server_url = _url
	root.add_child(several)
	_check(await _until(func(): return several._kingdoms.page == KingdomsScreen.Page.LIST), "two Kingdoms show the list")
	await process_frame
	_check(several.screen == OnlineMode.Screen.KINGDOMS, "several Kingdoms are not skipped")
	several.queue_free()
	await process_frame


## A room lost to the connection is entered again by itself: straight back in
## when the server answers, trying again while it can't be reached, and the
## Kingdoms list when the server turns the player away or the tries run out.
func _rejoin_tests(alice: Dictionary, home: Dictionary) -> void:
	var kingdom := {"code": home.code, "name": "Home", "role": "admin"}
	AccountSession.save_token(_url, alice.token, SESSION)
	OnlineMode.rejoin = {"slot": 0, "kingdom": kingdom, "tries": 0}
	var mode := OnlineMode.new()
	mode.server_url = _url
	root.add_child(mode)
	_check(await _until(func(): return mode._inside), "a lost room is entered again by itself")
	_check(OnlineMode.rejoin.is_empty(), "then there is nothing left to rejoin")
	mode.queue_free()
	await process_frame
	await process_frame

	var dead := "ws://127.0.0.1:1"
	AccountSession.save_token(dead, alice.token, SESSION)
	OnlineMode.rejoin = {"slot": 0, "kingdom": kingdom, "tries": 0}
	mode = OnlineMode.new()
	mode.server_url = dead
	root.add_child(mode)
	_check(await _until(func(): return int(OnlineMode.rejoin.get("tries", 0)) >= 1, 20000), "an unreachable server is tried again")
	_check(mode._rejoining and mode.screen == OnlineMode.Screen.WAITING, "while the player waits")
	mode._cancel()
	_check(not mode._rejoining and OnlineMode.rejoin.is_empty(), "Cancel gives up")
	_check(mode.screen == OnlineMode.Screen.KINGDOMS, "to the Kingdoms")
	mode.queue_free()
	await process_frame
	AccountSession.save_token(dead, "", SESSION)

	AccountSession.save_token(_url, "", SESSION)
	OnlineMode.rejoin = {"slot": 0, "kingdom": kingdom, "tries": 0}
	mode = OnlineMode.new()
	mode.server_url = _url
	root.add_child(mode)
	_check(not mode._rejoining and OnlineMode.rejoin.is_empty(), "without a saved sign-in there is nothing to rejoin with")
	mode.queue_free()
	await process_frame


## `limit_ms` outlasts the transport's own 10 second connect timeout for the
## unreachable server, where a refused connection is slow to fail (Windows).
func _until(cond: Callable, limit_ms := 10000) -> bool:
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < limit_ms:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _has_text(s: KingdomsScreen, text: String) -> bool:
	for b in s._column.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			return true
	return false


func _press(s: KingdomsScreen, text: String) -> void:
	for b in s._column.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and not b.disabled:
			b.pressed.emit()
			return
	_failures.append("no button '%s' on page %d" % [text, s.page])
