extends SceneTree
## Headless tests for co-op descents in Online mode: the Gatekeeper's start
## through the host (who goes, refusals), the party's game played through the
## room on a slow, lossy link, leaving, and the dungeon scene and the Online
## courtyard handing the room to each other. Run with:
##   godot --headless --path . --script res://tests/test_online_descent.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Yard := preload("res://scripts/game/online_courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Dungeon := preload("res://scripts/game/dungeon.gd")
const TEST_SAVE := "user://test_online_descent.json"
const TEST_ACCOUNT := "user://test_online_descent_account.json"
const U := CombatSim.UNITS_PER_PX
const PLAY_TICKS := 240

var _failures: Array[String] = []
var _current := ""


## A pretend internet: texts are delivered after `latency` ticks, and the
## unordered channel loses `loss` percent of them.
class Net:
	extends RefCounted
	var tick := 0
	var latency := 0
	var loss := 0
	var rng := RandomNumberGenerator.new()
	var rooms := {}
	var in_flight: Array[Dictionary] = []

	func _init() -> void:
		rng.seed = 7

	func post(to, from: String, channel: String, text: String) -> void:
		if channel == "inp" and loss > 0 and rng.randi_range(0, 99) < loss:
			return
		in_flight.append({"at": tick + latency, "to": to, "from": from, "channel": channel, "text": text})


class Loop:
	extends HubTransport
	var net: Net
	var id: String
	var upstream: Loop
	var guests := {}
	var open := false

	func _init(network: Net, name: String) -> void:
		net = network
		id = name

	func is_supported() -> bool:
		return true

	func host() -> void:
		net.rooms["ROOM3"] = self
		open = true
		hosting.emit("ROOM3")

	func join(code: String) -> void:
		var room: Loop = net.rooms.get(code)
		if room == null:
			failed.emit("No server with that code.")
			return
		upstream = room
		room.guests[id] = self
		open = true
		room.peer_joined.emit(id)
		connected.emit()

	func send(peer: String, channel: String, text: String) -> void:
		var target: Loop = guests.get(peer) if upstream == null else upstream
		if target and target.open:
			net.post(target, id if upstream else "", channel, text)

	func kick(peer: String) -> void:
		var g: Loop = guests.get(peer)
		if g:
			guests.erase(peer)
			net.post(g, "", "close", "")

	func poll() -> void:
		for m in net.in_flight.duplicate():
			if m.to == self and m.at <= net.tick:
				net.in_flight.erase(m)
				if m.channel == "close":
					open = false
					closed.emit()
				elif open:
					message.emit(m.from if upstream == null else "", m.channel, m.text)

	func close() -> void:
		if not open:
			return
		open = false
		if upstream:
			upstream.guests.erase(id)
			upstream.peer_left.emit(id)
		else:
			for g in guests.values():
				net.post(g, "", "close", "")
			guests.clear()


class Player:
	extends RefCounted
	var name: String
	var sheet: CharacterSheet
	var transport: Loop
	var link: WorldLink
	var descent: OnlineDescent
	## What the room told this player: the starts, the refusals, who left (id, frame).
	var starts: Array[Dictionary] = []
	var refusals: Array[String] = []
	var lefts: Array[Vector2i] = []
	var script_ticks := 0
	## Why the connection ended, "" while it holds.
	var ended := ""


func _init() -> void:
	# These tests compare the party with a game played with no network, so a
	# player's own place (PartySession.own_places) is off: with it, a
	# player's guess at the others becomes part of the result.
	PartySession.own_places = false
	_main.call_deferred()


## Both netcodes (PartyNet): the rollback party first, then the owner's. The room, the Gatekeeper and the scene are
## the same; what a session proves about itself (frames, rollbacks, a netcode-free replay) is the rollback's own, and
## the owner's own are the `test_owner_*` ones (a party on the fake room link, a leaver, the host leaving, a late join).
func _main() -> void:
	var shared: Array[Callable] = [
		test_the_host_takes_everyone_in_the_hall,
		test_refusals,
		test_the_deep_online,
		test_a_latecomer_is_told_who_is_down,
		test_a_dedicated_host_starts_descents,
		test_a_lone_guest_on_the_server_is_not_lost,
	]
	var rollback_only: Array[Callable] = [
		test_the_party_plays_one_game_through_the_room,
		test_a_player_who_leaves_or_drops_is_dropped_from_the_game,
		test_a_silent_player_is_dropped_sooner_in_a_descent,
		test_a_player_joins_a_run_in_progress,
		test_a_player_who_dropped_takes_their_seat_back,
		test_a_join_that_never_arrives_is_called_off,
	]
	var owner_only: Array[Callable] = [
		test_owner_the_party_plays_through_the_room,
		test_owner_a_player_leaves_and_the_host_leaves,
		test_owner_a_player_joins_a_run_in_progress,
		test_owner_a_join_that_never_arrives_is_called_off,
	]
	for mode in [PartyNet.ROLLBACK, PartyNet.OWNER]:
		PartyNet.forced = mode
		var label := "rollback" if mode == PartyNet.ROLLBACK else "owner"
		for t in shared + (rollback_only if mode == PartyNet.ROLLBACK else owner_only):
			_current = "%s/%s" % [label, t.get_method()]
			t.call()
		await _scenes()
		print("test_online_descent: %s netcode done" % label)
	PartyNet.forced = -1
	_finish()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _finish() -> void:
	if _failures.is_empty():
		print("test_online_descent: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


# --- Helpers ---

func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _sheet(name: String, archetype := &"barbarian") -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = name
	c.level = 6
	c.archetype = archetype
	return c


func _hall_spot(k: int) -> Vector2i:
	return (LAYOUT.hall.get_center() + Vector2i(k * 30, 0)) * U


func _player(net: Net, name: String) -> Player:
	var p := Player.new()
	p.name = name
	p.sheet = _sheet(name)
	p.transport = Loop.new(net, name)
	return p


func _wire(p: Player) -> void:
	p.link.hall = LAYOUT.hall
	p.link.descent_started.connect(func(setup: Dictionary, ids: Array):
		setup["ids"] = ids
		p.starts.append(setup))
	p.link.descent_refused.connect(func(reason: String): p.refusals.append(reason))
	p.link.descent_left.connect(func(id: int, last: int): p.lefts.append(Vector2i(id, last)))


func _host(p: Player) -> void:
	p.transport.hosting.connect(func(_code):
		p.link = WorldLink.new(p.transport, true, p.sheet, _rules())
		_wire(p))
	p.transport.host()


func _join(p: Player) -> void:
	p.transport.connected.connect(func():
		p.link = WorldLink.new(p.transport, false, p.sheet, _rules())
		p.link.ended.connect(func(reason): p.ended = reason)
		_wire(p))
	p.transport.join("ROOM3")


## Everyone takes a tick; `at(player)` is where each stands, in sim units
## (`standing`), so the host learns the positions.
func _tick(net: Net, players: Array, ticks: int, standing := {}) -> void:
	for k in ticks:
		net.tick += 1
		for p in players:
			if p.link == null or p.link._over:
				continue
			p.link.poll()
			if p.descent == null:
				var at: Vector2i = standing.get(p, Vector2i(-9000, 9000) * U)
				p.link.tick(0, at, 0)


func _room(count: int, hall := true) -> Dictionary:
	var net := Net.new()
	var players: Array = []
	var host := _player(net, "Hana")
	_host(host)
	players.append(host)
	for k in count - 1:
		var g := _player(net, "G%d" % k)
		_join(g)
		players.append(g)
	var standing := {}
	for k in players.size():
		if hall:
			standing[players[k]] = _hall_spot(k)
	_tick(net, players, 6, standing)
	return {"net": net, "players": players, "standing": standing}


# --- Tests ---

func test_the_host_takes_everyone_in_the_hall() -> void:
	var room := _room(4)
	var net: Net = room.net
	var players: Array = room.players
	var standing: Dictionary = room.standing
	# The last one stands in the courtyard instead.
	standing[players[3]] = Vector2i(0, 0)
	_tick(net, players, 6, standing)
	players[1].link.request_descent(1, 2, 7, 0, false)
	_tick(net, players, 6, standing)
	for p in players:
		_check(p.starts.size() == 1, "%s hears about the descent" % p.name)
		_check(p.link.is_delving(0) and p.link.is_delving(1) and p.link.is_delving(2) and not p.link.is_delving(3),
			"%s knows who is down (the three in the hall)" % p.name)
	var setup: Dictionary = players[0].starts[0]
	_check(setup.ids == [0, 1, 2], "the party is the three in the hall, in id order: %s" % [setup.ids])
	_check(setup.theme == 1 and setup.level == 2 and setup.monster_level == 7 and setup.mode == 0, "the setup is what was asked")
	for p in players:
		_check(p.starts[0].seed == setup.seed and setup.seed >= 1, "everybody has the same seed")
	# A player who is down can't ask again.
	players[1].link.request_descent(0, 1, 1, 0, false)
	_tick(net, players, 6, standing)
	_check(players[1].starts.size() == 1, "a second start while down does nothing")
	# The one in the courtyard can't start from there; the hall's emptied of free players.
	players[3].link.request_descent(0, 1, 1, 0, false)
	_tick(net, players, 6, standing)
	_check(players[3].refusals.size() == 1 and players[3].refusals[0].contains("hall"), "standing outside is refused: %s" % [players[3].refusals])


## The Deep (docs/design/the-deep.md): a party goes down at a Depth every member has open, the host draws the theme
## from the seed and plays the theme's boss floor.
func test_the_deep_online() -> void:
	var deep: DeepConfig = preload("res://data/dungeons/deep_config.tres")
	var net := Net.new()
	var players: Array = []
	var open := [3, 5, 2]
	for k in 3:
		var p := _player(net, "D%d" % k)
		p.sheet.level = 30
		p.sheet.dungeon_floors["dragons_roost"] = 3
		p.sheet.deep_open = open[k]
		if k == 0:
			_host(p)
		else:
			_join(p)
		players.append(p)
	var standing := {}
	for k in players.size():
		standing[players[k]] = _hall_spot(k)
	_tick(net, players, 6, standing)
	players[0].link.request_descent(0, 4, 33, 0, false)
	_tick(net, players, 6, standing)
	_check(players[0].starts.is_empty() and players[0].refusals.size() == 1 and players[0].refusals[0].contains("Depth 3"),
		"a party can't go down a Depth a member has not opened: %s" % [players[0].refusals])
	players[0].link.request_descent(0, 4, 51, 0, false)
	_tick(net, players, 6, standing)
	_check(players[0].starts.is_empty() and players[0].refusals.size() == 2, "a Depth past the last built one is refused")
	players[1].link.request_descent(0, 4, 32, 0, false)
	_tick(net, players, 6, standing)
	_check(players[0].starts.size() == 1, "the party goes down the lowest open Depth")
	var setup: Dictionary = players[0].starts[0]
	var drawn := deep.theme_index(setup.seed, DungeonRun.THEMES.size())
	_check(setup.theme == drawn and setup.monster_level == 32
		and setup.level == DungeonRun.THEMES[drawn].level_of_floor(DungeonRun.THEMES[drawn].floor_count()),
		"the host draws the theme from the seed and plays its boss floor at the Depth's level")
	for p in players:
		_check(p.starts.size() == 1 and p.starts[0].theme == setup.theme and p.starts[0].level == setup.level, "%s hears the same Deep run" % p.name)
	var run := DungeonRun.new(DungeonRun.THEMES[setup.theme], setup.level, setup.seed, [] as Array[Dictionary], setup.monster_level)
	_check(run.depth == 2 and run.make_map().depth == 2, "the party's run is Depth 2")
	# This week's Depth: the week's seed at the fixed Depth, drawn by the host's clock.
	var net2 := Net.new()
	var pair: Array = []
	var stand2 := {}
	for k in 2:
		var p := _player(net2, "W%d" % k)
		p.sheet.level = 30
		p.sheet.dungeon_floors["dragons_roost"] = 3
		p.sheet.deep_open = 7
		if k == 0:
			_host(p)
		else:
			_join(p)
		pair.append(p)
		stand2[p] = _hall_spot(k)
	_tick(net2, pair, 6, stand2)
	pair[0].link.request_descent(0, 4, 30 + deep.weekly_depth + 1, 0, false, true)
	_tick(net2, pair, 6, stand2)
	_check(pair[0].starts.is_empty() and pair[0].refusals.size() == 1 and pair[0].refusals[0].contains("This week"), "this week's Depth is only its own Depth: %s" % [pair[0].refusals])
	pair[1].link.request_descent(0, 4, 30 + deep.weekly_depth, 0, false, true)
	_tick(net2, pair, 6, stand2)
	_check(pair[0].starts.size() == 1 and pair[0].starts[0].seed == deep.weekly_seed(DeepRules.this_week()), "a guest's request plays the week's seed")
	_check(pair[0].starts[0].theme == deep.theme_index(pair[0].starts[0].seed, DungeonRun.THEMES.size()) and pair[1].starts[0].seed == pair[0].starts[0].seed,
		"...the same theme and seed for everyone")


func test_refusals() -> void:
	var room := _room(5)
	var net: Net = room.net
	var players: Array = room.players
	var standing: Dictionary = room.standing
	players[0].link.request_descent(0, 1, 1, 0, false)
	_tick(net, players, 4, standing)
	_check(players[0].starts.is_empty() and players[0].refusals.size() == 1 and players[0].refusals[0].contains("at most"),
		"five in the hall are too many for a dungeon: %s" % [players[0].refusals])
	players[1].link.request_descent(0, 1, 1, 0, false)
	_tick(net, players, 6, standing)
	_check(players[1].refusals.size() == 1 and players[1].starts.is_empty(), "the refusal reaches a guest too")
	standing[players[4]] = Vector2i(0, 0)
	for bad in [[5, 1, 1, 0], [0, 5, 1, 0], [0, 1, 0, 0], [0, 1, 99, 0], [0, 1, 1, 2]]:
		players[0].link.request_descent(bad[0], bad[1], bad[2], bad[3], false)
	_tick(net, players, 6, standing)
	_check(players[0].starts.is_empty() and players[0].refusals.size() == 6, "a theme, level or monster level that doesn't exist is refused")
	players[0].link.request_descent(0, 1, 1, 0, false)
	_tick(net, players, 6, standing)
	_check(players[0].starts.size() == 1, "with the fifth out of the hall the four go down")
	_check(players[0].starts[0].ids.size() == 4, "all four of them")


func test_a_latecomer_is_told_who_is_down() -> void:
	var room := _room(2)
	var net: Net = room.net
	var players: Array = room.players
	var standing: Dictionary = room.standing
	players[1].link.request_descent(0, 1, 1, 0, false)
	_tick(net, players, 6, standing)
	var late := _player(net, "Late")
	_join(late)
	players.append(late)
	_tick(net, players, 8, standing)
	_check(late.link.is_delving(0) and late.link.is_delving(1) and not late.link.is_delving(late.link.my_id),
		"someone who comes in later is told who is down")


func test_a_lone_guest_on_the_server_is_not_lost() -> void:
	# Nobody else is in the room, so no positions come: the server's keep-alive does.
	var net := Net.new()
	var server := Loop.new(net, "server")
	var room := WorldLink.new(server, true, null, _rules())
	server.net.rooms["ROOM3"] = server
	server.open = true
	var g := _player(net, "Alone")
	_join(g)
	var standing := {g: _hall_spot(0)}
	for n in WorldLink.TIMEOUT_TICKS + 60:
		net.tick += 1
		room.poll()
		room.tick_room()
		_tick(net, [g], 1, standing)
	_check(g.ended == "", "a guest alone with the server is not lost: %s" % g.ended)


func test_a_dedicated_host_starts_descents() -> void:
	# The game server's room has no player of its own: it still takes the hall down.
	var net := Net.new()
	var server := Loop.new(net, "server")
	var room := WorldLink.new(server, true, null, _rules())
	room.hall = LAYOUT.hall
	server.net.rooms["ROOM3"] = server
	server.open = true
	var players: Array = []
	for k in 3:
		var g := _player(net, "G%d" % k)
		_join(g)
		players.append(g)
	var standing := {}
	for k in 3:
		standing[players[k]] = _hall_spot(k)
	for n in 8:
		net.tick += 1
		room.poll()
		room.tick_room()
		_tick(net, players, 1, standing)
	players[2].link.request_descent(0, 1, 5, 0, false)
	for n in 8:
		net.tick += 1
		room.poll()
		room.tick_room()
		_tick(net, players, 1, standing)
	var ids: Array = players[0].starts[0].ids if not players[0].starts.is_empty() else []
	_check(ids == [1, 2, 3], "the server takes the three in the hall: %s" % [ids])
	# Their packets go through the server to the others of the party only.
	for p in players:
		p.descent = OnlineDescent.new(p.link, p.starts[0], p.starts[0].ids)
	var got := [0, 0, 0]
	for k in 3:
		var kk := k
		players[k].link.descent_packet.connect(func(_packet: String): got[kk] += 1)
	players[0].link.send_descent_packet("0;0;0;-1;0;0,0,0;1,2")
	for n in 6:
		net.tick += 1
		room.poll()
		_tick(net, players, 1, standing)
	_check(got == [0, 1, 1], "the sender gets nothing back, the others one each: %s" % [got])


## The party's games, each built the way the Online courtyard builds them.
func _go_down(room: Dictionary, requester := 1) -> Array:
	var players: Array = room.players
	players[requester].link.request_descent(0, 2, 6, 0, false)
	_tick(room.net, players, 6, room.standing)
	var party: Array = []
	for p in players:
		if p.starts.is_empty() or not p.starts[0].ids.has(p.link.my_id):
			continue
		p.descent = OnlineDescent.new(p.link, p.starts[0], p.starts[0].ids)
		party.append(p)
	return party


func _input_of(side: int, f: int) -> int:
	if f >= PLAY_TICKS:
		return 0
	var input := SimInput.new()
	input.move_dir = ((f / 20) * 7 + side * 3) % 9 - 1
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.normal = h % 11 == 0
	input.special_1 = h % 47 == 3
	return NetInput.pack(input)


## The party plays: every tick a player polls the room, keeps it alive and steps the game.
func _play(net: Net, party: Array, ticks: int) -> void:
	for k in ticks:
		net.tick += 1
		for p in party:
			if p.link._over:
				continue
			p.link.poll()
			p.link.idle_tick()
			p.descent.step(_input_of(p.descent.side, p.descent.frame()))


func test_the_party_plays_one_game_through_the_room() -> void:
	var room := _room(3)
	var net: Net = room.net
	net.latency = 2
	net.loss = 8
	# Stand the party in the first room that has monsters in it, the same in every game.
	var party := _go_down(room)
	_check(party.size() == 3, "all three are down")
	for p in party:
		var g: DungeonGame = p.descent.game
		var at := g.map.tile_to_px(g.map.rooms[_first_monster_room(g)].rect.get_center())
		for k in 3:
			g.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * U
	_play(net, party, PLAY_TICKS + 500)
	var rolled := 0
	for p in party:
		var s: PartySession = p.descent.session
		_check(s.frame > PLAY_TICKS + 5, "%s played the whole script (frame %d)" % [p.name, s.frame])
		_check(s.desync_frame == -1, "%s's checksums agree" % p.name)
		rolled += s.rollbacks
	_check(rolled > 0, "the slow link made them roll back")
	var first: OnlineDescent = party[0].descent
	var seen := {}
	for p in party:
		seen[p.descent.session.frame] = true
	_check(first.run.theme == DungeonRun.THEMES[0] and first.run.level == 2 and first.run.monster_level == 6, "the run is what the Gatekeeper set")
	_check(first.ids == [0, 1, 2] and party[1].descent.side == 1, "sides follow the party order")
	# All three end where one netcode-free game with the same fighters ends.
	for p in party:
		var s: PartySession = p.descent.session
		var ref := DungeonGame.new(first.run, _presets(first), true)
		var at := ref.map.tile_to_px(ref.map.rooms[_first_monster_room(ref)].rect.get_center())
		for k in 3:
			ref.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * U
		for f in s.frame:
			var values: Array[SimInput] = []
			for side in 3:
				values.append(NetInput.unpack(0 if f < s.input_delay else _input_of(side, f - s.input_delay)))
			values.append(NetInput.unpack(0))
			ref.step(values)
		_check(ref.checksum() == p.descent.game.checksum(), "%s ends where a netcode-free game does (frame %d)" % [p.name, s.frame])


func _presets(descent: OnlineDescent) -> Array[FighterStats]:
	var out: Array[FighterStats] = []
	for id in descent.ids:
		out.append(DungeonGame.player_stats(descent.sheet_of(id).to_preset(CATALOG.presets, BASE)))
	return out


func _first_monster_room(g: DungeonGame) -> int:
	for r in g.runner.rooms.size():
		if not g.runner.rooms[r].monsters.is_empty():
			return r
	return 0


func test_a_player_who_leaves_or_drops_is_dropped_from_the_game() -> void:
	var room := _room(3)
	var net: Net = room.net
	var party := _go_down(room, 0)
	var host: Player = party[0]
	var leaver: Player = party[2]
	_play(net, party, 120)
	var before: int = host.descent.session.frame
	_check(before > 60, "the party plays (frame %d)" % before)
	leaver.link.leave_descent()
	var rest: Array = [party[0], party[1]]
	_play(net, rest, 80)
	_check(not host.link.is_delving(leaver.link.my_id) and not party[1].link.is_delving(leaver.link.my_id), "everybody learns they left")
	_check(host.descent.left == [2] and party[1].descent.left == [2], "and the parties' games hear it")
	_check(host.descent.session._final[2] > 0 and host.descent.session._final[2] == party[1].descent.session._final[2],
		"with the same frame their inputs end at (%d)" % host.descent.session._final[2])
	_check(host.descent.session.has_finished(2) and party[1].descent.session.has_finished(2), "the sessions stop waiting for them")
	_check(host.descent.session.frame > before + 60 and party[1].descent.session.frame > before + 60, "the others play on")
	# A dropped connection does the same.
	party[1].link.close()
	_play(net, [party[0]], 60)
	_tick(net, [party[0]], 5)
	_check(host.descent.session.has_finished(1) and not host.link.is_delving(party[1].link.my_id), "a dropped player is let go of too")
	_check(host.descent.session.frame > before + 100, "and the last one keeps playing")


func test_a_silent_player_is_dropped_sooner_in_a_descent() -> void:
	var room := _room(3)
	var net: Net = room.net
	var party := _go_down(room, 0)
	var host: Player = party[0]
	_play(net, party, 60)
	_check(WorldLink.DESCENT_TIMEOUT_TICKS < WorldLink.TIMEOUT_TICKS, "a descent waits less than the courtyard")
	# The third player's game freezes: the other two play on.
	_play(net, [party[0], party[1]], WorldLink.DESCENT_TIMEOUT_TICKS + 30)
	_check(not host.link.is_delving(party[2].link.my_id), "a player silent for four seconds is let go of")
	_check(host.descent.session.has_finished(2), "and the party stops waiting for them")


## The party plays while some players still stand in the courtyard.
func _play_with(net: Net, party: Array, waiting: Array, standing: Dictionary, ticks: int) -> void:
	for k in ticks:
		net.tick += 1
		for p in party:
			if p.link._over:
				continue
			p.link.poll()
			p.link.idle_tick()
			p.descent.step(_input_of(p.descent.side, p.descent.frame()))
		for p in waiting:
			if p.link._over:
				continue
			p.link.poll()
			p.link.tick(0, standing.get(p, Vector2i(-9000, 9000) * U), 0)


## A run of Hana and G0 under way, with G1 standing outside the hall.
func _two_down() -> Dictionary:
	var room := _room(3)
	room.standing[room.players[2]] = Vector2i(0, 0)
	_tick(room.net, room.players, 10, room.standing)
	var party := _go_down(room, 0)
	return {"room": room, "party": party, "late": room.players[2]}


## The start that told `p` to join a run in progress, or {}.
func _join_start(p: Player) -> Dictionary:
	for start in p.starts:
		if start.join_frame >= 0:
			return start
	return {}


## G1 walks into the hall and joins the run through the Gatekeeper's request.
func _join_now(setup: Dictionary, late: Player, party: Array) -> void:
	var room: Dictionary = setup.room
	room.standing[late] = _hall_spot(2)
	_play_with(room.net, party, [late], room.standing, 10)
	var open: Array = late.link.joinable_runs()
	_check(open.size() == 1 and late.link.runs[open[0]].free == 2, "the run shows two free seats: %s" % [late.link.runs])
	if open.is_empty():
		return
	late.link.request_join(open[0])
	_play_with(room.net, party, [late], room.standing, 6)


func test_a_player_joins_a_run_in_progress() -> void:
	var setup := _two_down()
	var net: Net = setup.room.net
	net.latency = 2
	net.loss = 5
	var party: Array = setup.party
	var late: Player = setup.late
	_check(party.size() == 2, "two are down")
	_play_with(net, party, [late], setup.room.standing, 120)
	_join_now(setup, late, party)
	var told := _join_start(late)
	_check(not told.is_empty() and told.join_frame >= 120 and told.seat == 2,
		"the newcomer is told the run, the frame and their seat: %s" % [told])
	if told.is_empty():
		return
	var join_frame: int = told.join_frame
	_check(told.ids.size() == 4 and told.ids[2] == late.link.my_id, "and the seats: %s" % [told.ids])
	late.descent = OnlineDescent.new(late.link, told, told.ids)
	party.append(late)
	_check(not late.descent.ready, "the newcomer waits for the game")
	# Until the game reaches the newcomer nobody goes past their frame.
	var passed := false
	var stood := false
	for k in 300:
		_play_with(net, party, [], {}, 1)
		if not late.descent.ready:
			for p in party:
				passed = passed or p.descent.session.frame > join_frame
			stood = stood or party[0].descent.session.frame == join_frame
	_check(stood and not passed, "the party waits at the frame the newcomer sits down at (%d)" % join_frame)
	_play_with(net, party, [], {}, PLAY_TICKS + 400)
	_check(late.descent.ready, "the game reached the newcomer")
	_check(late.link.runs.values().all(func(r): return r.free == 1), "the run shows one free seat now")
	var sheet2: CharacterSheet = party[2].descent.sheet_of(late.link.my_id)
	for p in party:
		var s: PartySession = p.descent.session
		_check(s.frame > PLAY_TICKS + 5, "%s played on (frame %d)" % [p.name, s.frame])
		_check(s.desync_frame == -1, "%s's checksums agree" % p.name)
		var ref := DungeonGame.new(party[0].descent.run, _presets(party[0].descent), true)
		ref.sit_at(join_frame, 2, DungeonGame.player_stats(sheet2.to_preset(CATALOG.presets, BASE)))
		for f in s.frame:
			var values: Array[SimInput] = []
			for side in 3:
				var v := 0
				if f >= s.input_delay and (side < 2 or f >= join_frame + s.input_delay):
					v = _input_of(side, f - s.input_delay)
				values.append(NetInput.unpack(v))
			values.append(NetInput.unpack(0))
			ref.step(values)
		_check(ref.checksum() == p.descent.game.checksum(), "%s ends where a netcode-free game does (frame %d)" % [p.name, s.frame])


func test_a_player_who_dropped_takes_their_seat_back() -> void:
	var setup := _two_down()
	var net: Net = setup.room.net
	var party: Array = setup.party
	var late: Player = setup.late
	_play_with(net, party, [late], setup.room.standing, 100)
	# G0's connection dies.
	var dropped: Player = party[1]
	dropped.link.close()
	_play_with(net, [party[0]], [late], setup.room.standing, 60)
	_check(not party[0].link.is_delving(dropped.link.my_id), "the host lets go of the dropped player")
	_check(party[0].descent.seat_ids[1] == -1 and not party[0].descent.game.runner.seated[1] or party[0].descent.session.frame < 130,
		"their seat is free")
	# G0 comes back to the room as a new player with the same character and joins.
	var net2 := net
	var back := _player(net2, "G0")
	_join(back)
	_play_with(net, [party[0]], [late, back], setup.room.standing, 10)
	setup.room.standing[back] = _hall_spot(1)
	_play_with(net, [party[0]], [late, back], setup.room.standing, 10)
	var open: Array = back.link.joinable_runs()
	_check(open.size() == 1, "the dropped player sees the run to join")
	if open.is_empty():
		return
	back.link.request_join(open[0])
	_play_with(net, [party[0]], [late, back], setup.room.standing, 6)
	var back_told := _join_start(back)
	_check(not back_told.is_empty() and back_told.seat == 1, "they get their old seat back (%s)" % [back_told.get("seat", -1)])


func test_a_join_that_never_arrives_is_called_off() -> void:
	var setup := _two_down()
	var net: Net = setup.room.net
	var party: Array = setup.party
	var late: Player = setup.late
	_play_with(net, party, [late], setup.room.standing, 60)
	_join_now(setup, late, party)
	_check(not _join_start(late).is_empty(), "the newcomer was sent down")
	# The newcomer's game never starts (its window closed): nobody answers.
	_play_with(net, party, [], {}, WorldLink.JOIN_TIMEOUT_TICKS + 30)
	_check(not party[0].link.is_delving(late.link.my_id), "the host called the join off")
	_check(party[0].descent.seat_ids[2] == -1, "the seat is free again")
	_check(party[0].link.runs.values().all(func(r): return r.free == 2), "and the run shows it")
	var frame_before: int = party[0].descent.session.frame
	_play_with(net, party, [], {}, 60)
	_check(party[0].descent.session.frame > frame_before + 30, "the party plays on")


# --- The owner's netcode through the room ---

## Where player `k`'s own fighter stands on machine `p`'s screen, in pixels.
func _seen(p: Player, k: int) -> Vector2i:
	return p.descent.game.sim.fighters[p.descent.game.runner.players[k]].pos / U


func test_owner_the_party_plays_through_the_room() -> void:
	var room := _room(3)
	var net: Net = room.net
	net.latency = 2
	net.loss = 8
	var party := _go_down(room)
	_check(party.size() == 3, "all three are down")
	for p in party:
		_check(p.descent.owner != null and p.descent.session == null, "%s plays on the owner's netcode" % p.name)
		var g: DungeonGame = p.descent.game
		var at := g.map.tile_to_px(g.map.rooms[_first_monster_room(g)].rect.get_center())
		for k in 3:
			g.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * U
	# Where each one's own fighter is on its own machine before the network could have touched it.
	var own_alone := {}
	for p in party:
		var g: DungeonGame = p.descent.game
		var ref := DungeonGame.new(p.descent.run, _presets(p.descent), true)
		var at := ref.map.tile_to_px(ref.map.rooms[_first_monster_room(ref)].rect.get_center())
		for k in 3:
			ref.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * U
		own_alone[p] = ref
	_play(net, party, PLAY_TICKS + 500)
	for p in party:
		_check(p.descent.frame() > PLAY_TICKS + 5, "%s played the whole script (tick %d)" % [p.name, p.descent.frame()])
		_check(p.descent.owner_transport.received > 20, "%s heard the others (%d datagrams)" % [p.name, p.descent.owner_transport.received])
		_check(not p.descent.desynced(), "nothing to desync")
	# Everybody's own fighter is the same place on every screen once it stands still.
	for k in 3:
		for p in party:
			var gap := (_seen(p, k) - _seen(party[k], k)).length()
			_check(gap < 30, "%s sees %s within %d px of where their machine has them" % [p.name, party[k].name, gap])
	# The shared world agrees: the same rooms cleared and the same kills.
	for p in party:
		_check(p.descent.game.runner.kills == party[0].descent.game.runner.kills, "%s counts the host's kills (%d, %d)" % [
			p.name, p.descent.game.runner.kills, party[0].descent.game.runner.kills])
	_check(party[0].descent.owner.is_host() and not party[1].descent.owner.is_host(), "the lowest seat is the host")


func test_owner_a_player_leaves_and_the_host_leaves() -> void:
	var room := _room(3)
	var net: Net = room.net
	net.latency = 2
	var party := _go_down(room)
	_play(net, party, 120)
	# The last seat walks out: told at once, the others free its seat.
	var gone: Player = party[2]
	gone.descent.leave()
	gone.link.leave_descent()
	var rest: Array = [party[0], party[1]]
	_play(net, rest, 60)
	_check(party[0].descent.seat_ids[2] == -1 and not party[0].descent.game.runner.seated[2], "the host's game has their seat free")
	_check(party[1].descent.seat_ids[2] == -1, "and so does the other guest's")
	var before: int = party[1].descent.frame()
	# The host walks out too: the lowest seat left is the host and its own picture is the truth.
	party[0].descent.leave()
	party[0].link.leave_descent()
	_play(net, [party[1]], 300)
	_check(party[1].descent.owner.is_host() and party[1].descent.owner.took_over == 1, "the guest became the host")
	_check(not party[1].descent.game.sim.scripted_monsters, "and runs the monsters now")
	_check(party[1].descent.frame() > before + 250, "the last player keeps playing")


func test_owner_a_player_joins_a_run_in_progress() -> void:
	var setup := _two_down()
	var net: Net = setup.room.net
	net.latency = 2
	net.loss = 5
	var party: Array = setup.party
	var late: Player = setup.late
	_check(party.size() == 2, "two are down")
	_play_with(net, party, [late], setup.room.standing, 120)
	_join_now(setup, late, party)
	var told := _join_start(late)
	_check(not told.is_empty() and told.seat == 2, "the newcomer is told the run and their seat: %s" % [told])
	if told.is_empty():
		return
	late.descent = OnlineDescent.new(late.link, told, told.ids)
	party.append(late)
	_check(not late.descent.ready and late.descent.owner.joining, "the newcomer waits for the game")
	_play_with(net, party, [], {}, PLAY_TICKS + 400)
	_check(late.descent.ready, "the game reached the newcomer")
	_check(late.link.runs.values().all(func(r): return r.free == 1), "the run shows one free seat now")
	for p in party:
		_check(p.descent.game.runner.seated[2] and p.descent.seat_ids[2] == late.link.my_id, "%s has the newcomer seated" % p.name)
		_check(p.descent.frame() > PLAY_TICKS, "%s played on (tick %d)" % [p.name, p.descent.frame()])
	_check(late.descent.game.runner.kills >= 0 and late.descent.game.sim.tick > 120, "the newcomer's game came with the party's tick (%d)" % late.descent.game.sim.tick)
	_check(not party[0].descent.desynced() and late.descent.owner_transport.via_room == false, "and talks straight afterwards")


func test_owner_a_join_that_never_arrives_is_called_off() -> void:
	var setup := _two_down()
	var net: Net = setup.room.net
	var party: Array = setup.party
	var late: Player = setup.late
	_play_with(net, party, [late], setup.room.standing, 60)
	_join_now(setup, late, party)
	_check(not _join_start(late).is_empty(), "the newcomer was sent down")
	_play_with(net, party, [], {}, WorldLink.JOIN_TIMEOUT_TICKS + 30)
	_check(not party[0].link.is_delving(late.link.my_id), "the host called the join off")
	_check(party[0].descent.seat_ids[2] == -1, "the seat is free again")
	var frame_before: int = party[0].descent.frame()
	_play_with(net, party, [], {}, 60)
	_check(party[0].descent.frame() > frame_before + 30, "the party plays on")


# --- The scenes ---

func _scenes() -> void:
	_current = "scenes (%s)" % ("owner" if PartyNet.use_owner() else "rollback")
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[0] = _sheet("Una")
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Dungeon.roster_path = TEST_SAVE
	Dungeon.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var net := Net.new()
	var host := _player(net, "Una")
	host.transport.host()
	var link := WorldLink.new(host.transport, true, roster.slots[0], _rules())
	var yard = Yard.new()
	var opened: Array[String] = []
	yard.open_scene = func(path: String): opened.append(path)
	yard.link = link
	yard.room_code = "ROOM3"
	root.add_child(yard)
	_check(link.hall == LAYOUT.hall, "the courtyard tells the link where the gate hall is")
	var guest := _player(net, "Gil")
	_join(guest)
	var world := OnlineWorld.new(guest.link, Courtyard.make_sim(guest.sheet), CATALOG.presets, BASE)
	var step := func(n: int, guest_in_hall := true):
		for k in n:
			net.tick += 1
			yard._physics_process(1.0 / 60.0)
			world.sim.fighters[0].pos = _hall_spot(1) if guest_in_hall else Vector2i.ZERO
			world.step(SimInput.new())
	step.call(5)
	yard.sim.fighters[0].pos = _hall_spot(0)
	step.call(5)
	_check(yard.staging_party().size() == 2, "the hall shows both players")
	# The Gatekeeper's Descend asks the host; the host's courtyard hears the answer.
	var run := DungeonRun.new(DungeonRun.THEMES[0], 1, 5, yard.staging_party(), 6)
	yard.gate.daily = false
	yard._on_descend(run)
	step.call(8)
	_check(opened == [Yard.DUNGEON], "the courtyard changes to the dungeon (%s)" % [opened])
	var current := DungeonRun.current
	_check(current != null and current.online != null and current.online.ids == [0, 1], "the dungeon run carries the online descent")
	_check(current.online.side == 0 and current.party.size() == 2 and current.party[1].name == "Gil", "its party is the two of them")
	_check(yard.staging_party().size() == 1, "those who went down don't count in the hall")
	# The guest's game is built too (as the guest's courtyard would).
	var guest_descent := OnlineDescent.new(guest.link, guest.starts[0], guest.starts[0].ids)
	guest.descent = guest_descent
	_check(guest_descent.side == 1 and guest_descent.game.sim.fighters.size() > 2, "the guest's game has both players and the monsters")
	# The dungeon scene plays it, keeping the room's link alive.
	yard.queue_free()
	await process_frame
	_check(not link._over, "the courtyard leaving for the dungeon leaves the room open")
	var scene = load("res://scenes/dungeon.tscn").instantiate()
	var left_to: Array[String] = []
	scene.open_scene = func(path: String): left_to.append(path)
	root.add_child(scene)
	_check(scene.me == 0 and scene.sim == current.online.game.sim and scene.view.hud_fighter == 0 and scene.touch.fighter == 0,
		"the dungeon scene plays the party's game as player 0")
	_check(not scene.menu.pauses, "an online descent never pauses behind the menu")
	for k in 90:
		net.tick += 1
		guest.link.poll()
		guest.link.idle_tick()
		guest_descent.step(0)
		scene._physics_process(1.0 / 60.0)
	_check(current.online.frame() > 40, "the party's game advances (frame %d)" % current.online.frame())
	scene._overlay.queue_redraw()
	await process_frame
	# Going up hands the room back.
	scene._go_up()
	_check(left_to == [Dungeon.ONLINE], "going up opens the Online scene")
	_check(OnlineMode.resume.get("link") == link and OnlineMode.resume.code == "ROOM3" and OnlineMode.resume.slot == 0,
		"with the same room's link to resume")
	_check(not link.is_delving(0), "the player is no longer down")
	scene.queue_free()
	await process_frame
	# The lobby puts the courtyard of the same room back.
	ServerEndpoint.forced_off = true
	var lobby = load("res://scenes/online.tscn").instantiate()
	root.add_child(lobby)
	_check(lobby._inside and lobby.link == link, "the Online scene resumes the same link")
	var back: Array = lobby.get_children().filter(func(n): return n is Yard)
	_check(back.size() == 1 and back[0].resumed and back[0].link == link, "and the courtyard is back, resumed")
	_check(back[0].sim != null and back[0].world != null, "with its world")
	lobby.queue_free()
	ServerEndpoint.forced_off = false
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
