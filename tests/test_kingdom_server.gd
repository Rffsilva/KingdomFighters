extends SceneTree
## Headless test for the game server with accounts, over real WebSockets on
## the loopback: the first player registers with the bootstrap invite, makes a
## Kingdom and an invite link, a friend registers through the link, both enter
## the Kingdom's room and see each other, a stranger is refused, a kicked
## player is dropped from the room and can't come back, and anonymous rooms
## are closed. Run with:
##   godot --headless --path . --script res://tests/test_kingdom_server.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_kingdom_server"
const TIMEOUT_MSEC := 20000

class Player:
	extends RefCounted
	var name: String
	var token := ""
	var account_id := 0
	var transport: WsHubTransport
	var link: WorldLink
	var failed := ""
	var ended := ""

var _gateway: Gateway
var _state: ServerState
var _client: AccountClient
var _url := ""
var _started := 0
var _step := 0
var _wait := 0
var _failures: Array[String] = []
var _answer := {}
var _asked := false
var _alice := Player.new()
var _bob := Player.new()
var _cat := Player.new()
var _anon: WsHubTransport
var _anon_error := ""
var _home := ""
var _other := ""
var _invite := ""
var RULES_FAST: ServerRules
var _alice_saw_bob_leave := false


func _initialize() -> void:
	_clean(DIR)
	_started = Time.get_ticks_msec()
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	RULES_FAST = BASE_RULES.duplicate()
	RULES_FAST.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), RULES_FAST)
	_gateway = Gateway.new(rules, Vector2i(5000, 6000), _state)
	if _gateway.listen(0, "127.0.0.1") != OK:
		_fail("the gateway could not listen")
		quit(1)
		return
	_url = "ws://127.0.0.1:%d" % _gateway.ws.port()
	_client = AccountClient.new(_url)
	_alice.name = "Alice"
	_bob.name = "Bob"
	_cat.name = "Cat"


func _reg(email: String, name: String, invite: String) -> Dictionary:
	return {"op": "register", "email": email, "name": name, "password": "longpassword", "invite": invite}


func _clean(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)


func _process(_delta: float) -> bool:
	_gateway.poll()
	_gateway.tick()
	_client.poll()
	for p in [_alice, _bob, _cat]:
		if p.transport != null:
			p.transport.poll()
	if _anon != null:
		_anon.poll()
	if Time.get_ticks_msec() - _started > TIMEOUT_MSEC:
		_fail("timed out at step %d" % _step)
		return _finish()
	_wait += 1
	return _advance()


## Asks once per step and returns the answer when it comes, else an empty dictionary.
func _ask(op: Dictionary) -> Dictionary:
	if not _asked:
		_asked = true
		_answer = {}
		_client.request(op, func(a: Dictionary): _answer = a)
	if _answer.is_empty():
		return {}
	_asked = false
	return _answer


func _next() -> void:
	_step += 1
	_wait = 0


func _enter(p: Player, kingdom: String) -> void:
	p.transport = WsHubTransport.new(_url)
	p.transport.failed.connect(func(why: String): p.failed = why)
	p.transport.connected.connect(func():
		var sheet := CharacterSheet.new()
		sheet.name = p.name
		p.link = WorldLink.new(p.transport, false, sheet, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new())
		p.link.ended.connect(func(why: String): p.ended = why))
	p.transport.enter(kingdom, p.token)


func _advance() -> bool:
	match _step:
		0:
			# No anonymous rooms on an account server.
			if _anon == null:
				_anon = WsHubTransport.new(_url)
				_anon.failed.connect(func(why: String): _anon_error = why)
				_anon.host()
			if _anon_error != "":
				_check(_anon_error == "Sign in to enter a Kingdom.", "anonymous rooms are closed: %s" % _anon_error)
				_next()
		1:
			var a := _ask(_reg("alice@x.com", "Alice", "not-an-invite"))
			if not a.is_empty():
				_check(a.get("error") == "not_invited", "a stranger with a bad link can't sign in")
				_next()
		2:
			var a := _ask(_reg("alice@x.com", "Alice", _state.ensure_bootstrap()))
			if not a.is_empty():
				_check(a.get("ok", false) and a.account.owner, "the first player signs in with the bootstrap link")
				_alice.token = a.token
				_alice.account_id = a.account.id
				_next()
		3:
			var a := _ask({"op": "create_kingdom", "token": _alice.token, "name": "Home"})
			if not a.is_empty():
				_check(a.get("ok", false), "Alice makes a Kingdom")
				_home = a.code
				_next()
		4:
			var a := _ask({"op": "make_invite", "token": _alice.token, "kingdom": _home})
			if not a.is_empty():
				_invite = a.token
				_next()
		5:
			var a := _ask(_reg("bob@x.com", "Bob", _state.kingdoms.make_invite("", _alice.account_id).token))
			if not a.is_empty():
				_check(a.get("ok", false), "Bob makes his account with an access invite")
				_bob.token = a.token
				_bob.account_id = a.account.id
				_check(_state.kingdoms.redeem(_invite, _bob.account_id).kingdom == _home, "and joins the Kingdom with its code")
				_next()
		6:
			var a := _ask({"op": "create_kingdom", "token": _alice.token, "name": "Other"})
			if not a.is_empty():
				_other = a.code
				_next()
		7:
			var a := _ask({"op": "make_invite", "token": _alice.token, "kingdom": _other})
			if not a.is_empty():
				_invite = a.token
				_next()
		8:
			var a := _ask(_reg("cat@x.com", "Cat", _state.kingdoms.make_invite("", _alice.account_id).token))
			if not a.is_empty():
				_cat.token = a.token
				_enter(_alice, _home)
				_enter(_bob, _home)
				_enter(_cat, _home)
				_next()
		9:
			if _alice.link != null and _alice.link.my_id >= 1 and _bob.link != null and _bob.link.my_id >= 1 and _cat.failed != "":
				_check(_cat.failed == "You are not in that Kingdom.", "a stranger is refused: %s" % _cat.failed)
				_check(_gateway.rooms.has(_home) and _gateway.rooms.size() == 1, "the Kingdom's room is the Kingdom's code")
				_next()
		10:
			if _alice.link.remotes.has(_bob.link.my_id) and _bob.link.remotes.has(_alice.link.my_id):
				_alice.link.left.connect(func(id: int): _alice_saw_bob_leave = id == _bob.link.my_id)
				var a := _ask({"op": "members", "token": _alice.token, "kingdom": _home})
				if not a.is_empty():
					var online := 0
					for m in a.members:
						if m.online:
							online += 1
					_check(online == 2, "the member list says who is in the room")
					_next()
		11:
			var a := _ask({"op": "kick", "token": _bob.token, "kingdom": _home, "account": _alice.account_id})
			if not a.is_empty():
				_check(a.get("error") == "forbidden", "Bob the player can't kick")
				_next()
		12:
			var a := _ask({"op": "kick", "token": _alice.token, "kingdom": _home, "account": _bob.account_id})
			if not a.is_empty():
				_check(a.get("ok", false), "Alice kicks Bob")
				_next()
		13:
			if _bob.ended != "" and _alice_saw_bob_leave:
				_check(not _alice.link.remotes.has(_bob.link.my_id), "Bob is out of the room")
				_bob.transport = null
				_enter(_bob, _home)
				_bob.failed = ""
				_next()
		14:
			if _bob.failed != "":
				_check(_bob.failed == "You are not in that Kingdom.", "a kicked player can't come back: %s" % _bob.failed)
				var a := _ask({"op": "delete_kingdom", "token": _alice.token, "kingdom": _home})
				if not a.is_empty():
					_check(a.get("ok", false), "Alice deletes the Kingdom")
					_next()
		15:
			if _alice.ended != "":
				_check(true, "deleting the Kingdom sends its players out")
				return _finish()
	return false


func _finish() -> bool:
	_gateway.close()
	if _failures.is_empty():
		print("test_kingdom_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail(what)


func _fail(what: String) -> void:
	_failures.append(what)
