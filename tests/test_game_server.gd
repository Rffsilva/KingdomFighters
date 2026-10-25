extends SceneTree
## Headless test for the game server's rooms (Gateway) with real WebSockets on
## the loopback: a player creates a room, another joins by its code, a third
## asks for a code that doesn't exist; they see each other (the server is the
## host and has no player 0), walking is passed on, two marks start a duel for
## both, a leaver is dropped, and an empty room closes. Run with:
##   godot --headless --path . --script res://tests/test_game_server.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const TIMEOUT_MSEC := 20000

class Player:
	extends RefCounted
	var name: String
	var transport: WsHubTransport
	var link: WorldLink
	var failed := ""
	var duel_seed := -2
	var duel_ids: Array = []
	var frame := 0

var _gateway: Gateway
var _url := ""
var _a: Player
var _b: Player
var _c: Player
var _failures: Array[String] = []
var _started := 0
var _step := 0
var _wait_ticks := 0
var _a_left_id := -1
var _b_saw_leave := false


func _initialize() -> void:
	_started = Time.get_ticks_msec()
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_gateway = Gateway.new(rules, Vector2i(5000, 6000))
	if _gateway.listen(0, "127.0.0.1") != OK:
		_fail("the gateway could not listen")
		quit(1)
		return
	_url = "ws://127.0.0.1:%d" % _gateway.ws.port()
	_a = _player("Alice")
	_a.transport.host()


func _player(name: String) -> Player:
	var p := Player.new()
	p.name = name
	p.transport = WsHubTransport.new(_url)
	p.transport.failed.connect(func(why: String): p.failed = why)
	p.transport.connected.connect(func():
		var sheet := CharacterSheet.new()
		sheet.name = name
		p.link = WorldLink.new(p.transport, false, sheet, _rules())
		p.link.duel_started.connect(func(s: int, ids: Array): p.duel_seed = s; p.duel_ids = ids))
	return p


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _process(_delta: float) -> bool:
	_gateway.poll()
	for p in [_a, _b, _c]:
		if p != null:
			p.transport.poll()
	if Time.get_ticks_msec() - _started > TIMEOUT_MSEC:
		_fail("timed out at step %d" % _step)
		return _finish()
	_wait_ticks += 1
	_gateway.tick()
	return _advance()


## One step of the story at a time, each waiting for what it needs.
func _advance() -> bool:
	match _step:
		0:
			if _a.link != null and _a.link.my_id >= 1:
				_check(_a.transport.room_code.length() == NetTransport.CODE_LENGTH, "the server made a room code")
				_check(_a.link.my_id >= 1, "the creator is a player of the room, not its host")
				_b = _player("Bob")
				_b.transport.join(_a.transport.room_code)
				_c = _player("Cleo")
				_c.transport.join("ZZZZZ")
				_next()
		1:
			if _b.link != null and _b.link.my_id >= 1 and _c.failed != "":
				_check(_c.failed == "No server with that code.", "an unknown code is refused: %s" % _c.failed)
				_check(_b.link.my_id != _a.link.my_id, "players get their own ids")
				_next()
		2:
			if _a.link.remotes.has(_b.link.my_id) and _b.link.remotes.has(_a.link.my_id):
				_check(not _a.link.remotes.has(0) and not _b.link.remotes.has(0), "the server has no player 0")
				_check(_a.link.count() == 2 and _b.link.count() == 2, "both count two players")
				_check(_gateway.players() == 2 and _gateway.rooms.size() == 1, "the server holds one room of two")
				_check(_a.link.remotes[_b.link.my_id].sheet.name == "Bob", "Alice sees Bob's character")
				# Bob may already have heard Alice walk, so only her row and start are fixed.
				_check(_a.link.remotes[_b.link.my_id].pos == Vector2i(5000, 6000), "a newcomer appears at the spawn")
				_check(_b.link.remotes[_a.link.my_id].pos.y == 6000 and _b.link.remotes[_a.link.my_id].pos.x >= 5000, "Alice is seen from the spawn on")
				_next()
		3:
			_walk(_a, 0)
			_walk(_b, 1)
			if _wait_ticks > 5:
				var seen: WorldLink.Remote = _b.link.remotes[_a.link.my_id]
				if seen.pos.x >= 8000:
					_check(seen.pos.y == 6000, "Alice's position is passed on")
					_next()
		4:
			_a.link.ready_at(0)
			_b.link.ready_at(1)
			_next()
		5:
			if _a.duel_seed != -2 and _b.duel_seed != -2:
				_check(_a.duel_seed == _b.duel_seed, "both get the same duel seed")
				_check(_a.duel_ids == [_a.link.my_id, _b.link.my_id], "Alice is P1 and Bob P2")
				_check(_a.duel_ids == _b.duel_ids, "both hear the same duelists")
				_a_left_id = _a.link.my_id
				_b.link.left.connect(func(id: int): _b_saw_leave = id == _a_left_id)
				_a.link.close()
				_next()
		6:
			if _b_saw_leave:
				_check(not _b.link.remotes.has(_a_left_id), "Bob no longer sees Alice")
				_check(_gateway.players() == 1, "the server counts one player")
				_b.link.close()
				_next()
		7:
			if _gateway.players() == 0 or _wait_ticks > 30:
				for k in Gateway.EMPTY_ROOM_TICKS + 1:
					_gateway.tick()
				_check(_gateway.rooms.is_empty(), "an empty room closes")
				return _finish()
	return false


func _next() -> void:
	_step += 1
	_wait_ticks = 0


## Alice walks right, Bob stands: their packets are sent every few ticks.
func _walk(p: Player, which: int) -> void:
	p.frame += 1
	p.link.tick(0, Vector2i(5000 + (p.frame * 100 if which == 0 else 0), 6000), 0)


func _finish() -> bool:
	_gateway.close()
	if _failures.is_empty():
		print("test_game_server: all passed")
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
