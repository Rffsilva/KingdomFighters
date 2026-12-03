class_name Gateway
extends RefCounted
## The game server's front door (docs/design/server.md, phase 1): accepts the
## clients' WebSockets (WsServer), lets each one create a room or join one by
## its code ("G|CREATE", "G|JOIN|CODE"; answered "G|OK|CODE" or "G|ERR|why"),
## and then passes its texts to that room's WorldLink, which plays the host
## with no player of its own. After the first answer a text is "c" (the
## reliable channel) or "i" (the unordered one) followed by the message, the
## same as WsHubTransport.
##
## With a `ServerState` (accounts) the front door asks for more: a client
## first asks about its account and Kingdoms ("S|" and a JSON request, answered
## "S|" and a JSON reply, see ServerState) and enters a Kingdom's room with
## {"op": "enter", "token": ..., "kingdom": CODE}; only its members get in, and
## a kick or a deleted Kingdom drops the player from the room. Without one
## (tests, local play) anyone may create or join a room by its code.
##
## Call `poll()` every frame and `tick()` once per physics tick (60 a second).

## Rooms the server holds at once.
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const MAX_ROOMS := 100
## Ticks an empty room is kept before it closes (30 seconds).
const EMPTY_ROOM_TICKS := 1800
## Ticks between the Gatekeeper's lists of kept dungeons being cleaned of old ones.
const SAVED_REFRESH_TICKS := 600
const LAG_LOG_TICKS := 600
const LAG_BUDGET_USEC := 16667
## Ticks a connection may stay without asking for a room (10 seconds).
const GREETING_TICKS := 600
## Ticks a refused connection is kept open, so its answer gets through.
const REFUSAL_TICKS := 6
## Requests one connection may make before it enters a room.
const MAX_REQUESTS := 20

signal room_opened(code: String)
signal room_closed(code: String)


## What a room's WorldLink talks through: texts to a client go out over the
## gateway's WebSocket, and what clients send comes in through `deliver`.
class RoomTransport:
	extends HubTransport
	var gateway: Gateway

	func is_supported() -> bool:
		return true

	func send(peer: String, channel: String, text: String) -> void:
		gateway._send_to(int(peer), channel, text)

	func kick(peer: String) -> void:
		gateway.ws.kick(int(peer))

	func close() -> void:
		pass

	func deliver(peer: String, channel: String, text: String) -> void:
		message.emit(peer, channel, text)


class Room:
	extends RefCounted
	var code: String
	var transport: RoomTransport
	var link: WorldLink
	var empty_ticks := 0
	## A Kingdom's room (its code is the Kingdom's), else an anonymous one.
	var kingdom := false
	## Player id -> the character slot of their account they play.
	var slots := {}
	## The descents under way, each followed by a referee; player id -> its referee.
	## (DungeonReferee, or SurvivorKeeper for a Survivors party.)
	var referees: Array = []
	var referee_of := {}
	## The room's own copy of the courtyard (see ServerCourtyard), or null (`Gateway.courtyard_sim` off).
	var courtyard: ServerCourtyard
	## Run number (the room's) -> its referee.
	var referee_of_run := {}
	## The Kingdom's kept dungeons (null in an anonymous room).
	var saves: DungeonSaves


var ws := WsServer.new()
var rooms := {}
var stat_rules: StatRules
## Whether each room walks a fighter of its own per player (`ServerCourtyard`).
## Off (`ServerRules.courtyard_sim`, 2026-11-13): the players' games say where
## they stand since 2026-11-01, so the room only passes positions on.
var courtyard_sim := false
## Accounts and Kingdoms; null for anonymous rooms.
var state: ServerState
## Where a newcomer appears in the courtyard (sim units).
var spawn := Vector2i.ZERO
## The gate hall in pixels: where the party for a descent stands.
var hall := Rect2i()
## The Survive door's yard in pixels: where the party for a Survivors run stands.
var arena_yard := Rect2i()
## The Open World gate's spot (pixels): where a party stands to go out onto the moor.
var world_yard := Rect2i()
## The Marshal's staging area in pixels: where a party stands to ride out to a siege together.
var siege_yard := Rect2i()
## The map table in the keep's great hall in pixels (the courtyard's ground): where a party stands to march on a territory together.
var map_yard := Rect2i()

## Client id -> the room it is in, or null before its first message.
var _clients := {}
var _waiting := {}
var _requests := {}
## Client id -> the account it entered a room as.
var _account_of := {}
## Refused client id -> ticks left before it is dropped.
var _refused := {}
var _ticks := 0
## Lag log: how long the referees took, summed over a window of ticks.
var _ref_usec := 0
var _ref_worst := 0
var _ref_over := 0
var _ref_active := 0


func _init(rules: StatRules, spawn_point := Vector2i.ZERO, accounts: ServerState = null, hall_rect := Rect2i(), arena_rect := Rect2i(), world_rect := Rect2i()) -> void:
	stat_rules = rules
	courtyard_sim = accounts != null and accounts.rules.courtyard_sim
	spawn = spawn_point
	hall = hall_rect
	arena_yard = arena_rect
	world_yard = world_rect
	state = accounts
	if state:
		state.is_online = _is_online
		state.membership_ended.connect(_membership_ended)
		state.account_disabled.connect(_account_disabled)
	ws.client_connected.connect(_on_connected)
	ws.client_closed.connect(_on_closed)
	ws.message.connect(_on_message)


func listen(port: int, bind_address := "*") -> Error:
	return ws.listen(port, bind_address)


func poll() -> void:
	ws.poll()


func tick() -> void:
	_ticks += 1
	if _ticks % LAG_LOG_TICKS == 0:
		_flush_lag_log()
	for code in rooms.keys():
		var room: Room = rooms[code]
		if room.courtyard:
			room.courtyard.step()
		room.link.tick_room()
		var started := Time.get_ticks_usec()
		for referee in room.referees.duplicate():
			referee.tick()
			if referee.done():
				room.referees.erase(referee)
				referee.retire()
				_refresh_saved(room)
				for run in room.referee_of_run.keys():
					if room.referee_of_run[run] == referee:
						room.referee_of_run.erase(run)
		if not room.referees.is_empty():
			_note_referee_time(Time.get_ticks_usec() - started, room.referees.size())
		if room.saves != null and (_ticks + room.code.hash()) % SAVED_REFRESH_TICKS == 0:
			room.saves.expire()
			_close_idle_slots(room)
			_refresh_saved(room)
		if room.link.count() == 0:
			room.empty_ticks += 1
			if room.empty_ticks > EMPTY_ROOM_TICKS:
				_close_room(room)
		else:
			room.empty_ticks = 0
	for id in _refused.keys():
		_refused[id] -= 1
		if _refused[id] <= 0:
			_refused.erase(id)
			ws.kick(id)
	for id in _waiting.keys():
		_waiting[id] += 1
		if _waiting[id] > GREETING_TICKS:
			_waiting.erase(id)
			ws.kick(id)
	# What this tick sent leaves now, not at the next frame.
	ws.flush()


## Every LAG_LOG_TICKS the referees' cost goes to the log, only while a descent
## is running: the average and worst tick against the 16.7 ms a tick has.
func _note_referee_time(usec: int, count: int) -> void:
	_ref_usec += usec
	_ref_worst = maxi(_ref_worst, usec)
	_ref_active += count
	if usec > LAG_BUDGET_USEC:
		_ref_over += 1


func _flush_lag_log() -> void:
	if _ref_active > 0:
		printerr("lag: referees avg %.1f ms worst %.1f ms over budget %d ticks of %d, %d referee-ticks" % [
				_ref_usec / 1000.0 / LAG_LOG_TICKS, _ref_worst / 1000.0, _ref_over, LAG_LOG_TICKS, _ref_active])
	_ref_usec = 0
	_ref_worst = 0
	_ref_over = 0
	_ref_active = 0


func players() -> int:
	var n := 0
	for room in rooms.values():
		n += room.link.count()
	return n


## Open connections, in a room or not.
func connections() -> int:
	return _clients.size()


func close() -> void:
	for room in rooms.values().duplicate():
		_close_room(room)
	ws.close()


func _on_connected(id: int) -> void:
	_clients[id] = null
	_waiting[id] = 0
	_requests[id] = 0


func _on_closed(id: int) -> void:
	_waiting.erase(id)
	_refused.erase(id)
	_requests.erase(id)
	_account_of.erase(id)
	var room: Room = _clients.get(id)
	_clients.erase(id)
	if room != null and rooms.has(room.code):
		room.transport.peer_left.emit(str(id))


func _on_message(id: int, text: String) -> void:
	if not _clients.has(id):
		return
	var room: Room = _clients[id]
	if room != null:
		if text.length() > 1:
			room.transport.deliver(str(id), "ctl" if text[0] == "c" else "inp", text.substr(1))
		return
	if text.begins_with("S|"):
		_request(id, text.substr(2))
		return
	var parts := text.split("|", true, 2)
	if parts[0] != "G" or parts.size() < 2:
		return
	if state != null:
		_refuse(id, "Sign in to enter a Kingdom.")
		return
	match parts[1]:
		"CREATE":
			if rooms.size() >= MAX_ROOMS:
				_refuse(id, "The game server is full. Try again later.")
			else:
				_enter(id, _open_room())
		"JOIN":
			var code := NetTransport.clean_code(parts[2] if parts.size() > 2 else "")
			if rooms.has(code):
				_enter(id, rooms[code])
			else:
				_refuse(id, "No server with that code.")


## An account request before the room: "enter" is the gateway's, the rest is
## the ServerState's.
func _request(id: int, json: String) -> void:
	_requests[id] = _requests.get(id, 0) + 1
	if state == null or _requests[id] > MAX_REQUESTS:
		_refuse(id, "The game server does not take that.")
		return
	var parsed := JSON.new()
	if parsed.parse(json) != OK or not parsed.data is Dictionary:
		return
	var op: Dictionary = parsed.data
	if str(op.get("op", "")) == "enter":
		_enter_kingdom(id, op)
		return
	# Whatever the client wrote, `_from` is where the connection really is.
	op["_from"] = ws.address_of(id)
	state.handle(op, func(answer: Dictionary): ws.send(id, "S|" + JSON.stringify(answer)))


func _enter_kingdom(id: int, op: Dictionary) -> void:
	var account := state.accounts.account_for(str(op.get("token", "")), state.rules.session_days)
	var code := NetTransport.clean_code(str(op.get("kingdom", "")))
	if account.is_empty():
		_refuse(id, "Sign in again.")
	elif state.kingdoms.role_of(code, account.id) == "":
		_refuse(id, "You are not in that Kingdom.")
	elif not rooms.has(code) and rooms.size() >= MAX_ROOMS:
		_refuse(id, "The game server is full. Try again later.")
	else:
		# The same account twice (a refreshed page): the old connection goes.
		for other in _clients.keys():
			if other != id and _account_of.get(other) == account.id and _clients[other] != null \
					and _clients[other].code == code:
				ws.kick(other)
		_account_of[id] = account.id
		_enter(id, rooms[code] if rooms.has(code) else _open_room(code))


func _open_room(code := "") -> Room:
	var room := Room.new()
	room.kingdom = code != ""
	room.code = code if room.kingdom else NetTransport.random_code()
	while not room.kingdom and rooms.has(room.code):
		room.code = NetTransport.random_code()
	room.transport = RoomTransport.new()
	room.transport.gateway = self
	room.link = WorldLink.new(room.transport, true, null, stat_rules)
	room.link.spawn = spawn
	room.link.hall = hall
	room.link.arena_yard = arena_yard
	room.link.world_yard = world_yard
	room.link.siege_yard = siege_yard
	room.link.map_yard = map_yard
	if courtyard_sim:
		room.courtyard = ServerCourtyard.new(room.link, CATALOG.presets, BASE)
	if room.courtyard and state and room.kingdom:
		room.courtyard.vault_sheet = func(id: int) -> CharacterSheet: return _vault_character(room, id)
	if room.kingdom:
		if state:
			room.saves = DungeonSaves.new(state.store, room.code)
			room.saves.known_account = func(account: int) -> bool: return state.accounts.accounts.has(account)
			room.link.kept_game = func(id: int) -> Dictionary: return _kept_game(room, id)
			room.link.descent_resumed.connect(func(run: int, kept: Dictionary): _room_resumed(room, run, kept))
			room.link.live_close_asked.connect(func(id: int): _room_close_live(room, id))
			_refresh_saved(room)
		room.link.server_asked.connect(func(id: int, text: String): _room_asked(room, id, text))
		if state:
			room.link.siege_kit = func(_requester: int, threat: int) -> Dictionary: return state.siege_kit(room.code, threat)
			room.link.attack_kit = func(_requester: int, territory: int) -> Dictionary: return state.attack_kit(room.code, territory)
			room.link.defence_kit = func(_requester: int) -> Dictionary: return state.defence_kit(room.code)
		room.link.descent_started.connect(func(setup: Dictionary, ids: Array): _room_descent(room, setup, ids))
		room.link.descent_relayed.connect(func(from: int, packet: String): _room_relayed(room, from, packet))
		room.link.descent_left.connect(func(id: int, last: int): _room_left(room, id, last))
		room.link.descent_joined.connect(func(run: int, seat: int, id: int, frame: int, _provider: int): _room_joined(room, run, seat, id, frame))
		room.link.descent_join_cancelled.connect(func(run: int, _seat: int, id: int): _room_join_cancelled(room, run, id))
	rooms[room.code] = room
	room_opened.emit(room.code)
	return room


## The character in the vault slot the player of `id` plays, or null (no
## account, no slot): what their courtyard fighter is built from.
func _vault_character(room: Room, id: int) -> CharacterSheet:
	var peer := room.link.peer_of(id)
	if peer == "" or not _account_of.has(int(peer)):
		return null
	return state.character_of(int(_account_of[int(peer)]), int(room.slots.get(id, -1)))


## A player wrote to the server itself: the character slot of their account
## they play ("SLOT|n"), or a request to their descent's referee ("CHEST").
func _room_asked(room: Room, id: int, text: String) -> void:
	var parts := text.split("|")
	match parts[0]:
		"SLOT":
			if parts.size() > 1:
				room.slots[id] = int(parts[1])
				# The courtyard fighter is the vault's character in that slot.
				if room.courtyard:
					room.courtyard.refresh(id)
		"CHEST":
			if room.referee_of.has(id):
				# "CHEST|boss|xp|boss id": the player's game says whether the boss room is cleared, the chest's XP and which boss it was.
				room.referee_of[id].chest(id, parts.size() > 1 and parts[1] == "1", int(parts[2]) if parts.size() > 2 else 0,
					StringName(parts[3]) if parts.size() > 3 else &"", parts.size() > 4 and parts[4] == "1", int(parts[5]) if parts.size() > 5 else 0)
			else:
				room.link.tell(id, "CHEST|{}")
		"BOARD":
			# The Gatekeeper's card asks for this week's best times of the Kingdom (the Deep's weekly Depth).
			room.link.tell(id, "BOARD|" + JSON.stringify(state.kingdoms.times_of(room.code, DeepRules.this_week()) if room.kingdom else []))
		"CKPT":
			# "CKPT|frame|xp0,xp1,xp2,xp3|text": the game of a seated player, to keep;
			# "CKPT|-": the dungeon is cleared or lost.
			if room.referee_of.has(id) and parts.size() > 1:
				if parts[1] == "-":
					room.referee_of[id].keep(id, 0, [], "-")
				elif parts.size() > 3:
					room.referee_of[id].keep(id, int(parts[1]), Array(parts[2].split(",")).map(func(n): return int(n)), parts[3])
		"SURVIVE":
			# "SURVIVE|kill xp|chest xp|chest level|won rounds|gold|act bosses that fell, comma separated": what the player's Survivors game made;
			# a chest level above 0 means they left and the chest opens.
			if room.referee_of.has(id) and room.referee_of[id] is SurvivorKeeper and parts.size() > 5:
				room.referee_of[id].reward(id, int(parts[1]), int(parts[2]), int(parts[3]), int(parts[4]), int(parts[5]),
					Array(parts[6].split(",", false)) if parts.size() > 6 else [])
		"WORLD":
			# "WORLD|xp|gold|chests|god|units": what the player's Open World outing made, paid when they walk out; `units`
			# lists, per chest in the order opened, the field boss unit whose chest it was ("-" for any other).
			if room.referee_of.has(id) and room.referee_of[id] is WorldKeeper and parts.size() > 4:
				room.referee_of[id].reward(id, int(parts[1]), int(parts[2]), int(parts[3]), parts[4] == "1",
					Array(parts[5].split(",", false)) if parts.size() > 5 else [])
		"SIEGE":
			# "SIEGE|won|kind:count,kind:count": the settling seat's game says how the siege ended (SiegeKeeper settles once).
			if room.referee_of.has(id) and room.referee_of[id] is SiegeKeeper and parts.size() > 1:
				var lost := {}
				for pair in (parts[2] if parts.size() > 2 else "").split(",", false):
					var kv := pair.split(":")
					if kv.size() == 2:
						lost[kv[0]] = int(kv[1])
				room.referee_of[id].settle(id, parts[1] == "1", lost)
		"SIEGEPAY":
			# "SIEGEPAY|xp|won|enemy level": this player's pay for their siege (SiegeKeeper.reward), once.
			if room.referee_of.has(id) and room.referee_of[id] is SiegeKeeper and parts.size() > 3:
				room.referee_of[id].reward(id, int(parts[1]), parts[2] == "1", int(parts[3]))
		"REPORT":
			# "REPORT|kill xp|gold|cleared|boss room cleared": what the player's game made so far.
			if room.referee_of.has(id) and parts.size() > 3:
				room.referee_of[id].report(id, int(parts[1]), int(parts[2]), parts[3] == "1", parts.size() > 4 and parts[4] == "1", parts.size() > 5 and parts[5] == "1")


## A descent started in the room: the server's referee follows it, with the
## characters in the players' accounts.
func _room_descent(room: Room, setup: Dictionary, ids: Array) -> void:
	var players: Array[Dictionary] = []
	for id in ids:
		players.append({"account": int(_account_of.get(int(room.link.peer_of(id)), 0)) if room.link.peer_of(id) != "" else 0,
			"slot": int(room.slots.get(id, -1))})
	var referee = SiegeKeeper.new(state, setup, ids, players, room.code, func(id: int, text: String): room.link.tell(id, text)) if WorldLink.is_siege_setup(setup) \
			else WorldKeeper.new(state, setup, ids, players, func(id: int, text: String): room.link.tell(id, text)) if WorldLink.is_world_setup(setup) \
			else (SurvivorKeeper.new(state, setup, ids, players, room.saves, {}, func(id: int, text: String): room.link.tell(id, text)) if WorldLink.is_survivor_setup(setup) \
			else DungeonReferee.new(state, setup, ids, players, func(id: int, text: String): room.link.tell(id, text), room.saves))
	if not referee.valid:
		return
	if (referee is DungeonReferee or referee is WorldKeeper or referee is SurvivorKeeper) and room.kingdom:
		referee.kingdom = room.code
	room.referees.append(referee)
	room.referee_of_run[int(setup.get("run", 0))] = referee
	for id in ids:
		if id >= 0:
			room.referee_of[id] = referee


## The kept dungeon `id` as the room's host hands it out: not while a referee
## still follows its party.
func _kept_game(room: Room, id: int) -> Dictionary:
	for referee in room.referees:
		if referee.keeps(id):
			return {}
	return room.saves.get_save(id)


## The first player to continue a kept dungeon opened it as run `run`: a
## referee follows it from its frame, the players seat themselves as they join.
func _room_resumed(room: Room, run: int, kept: Dictionary) -> void:
	var referee = SurvivorKeeper.new(state, kept.setup, [], [], room.saves, kept, func(id: int, text: String): room.link.tell(id, text)) if WorldLink.is_party_theme(int(kept.setup.theme)) \
			else DungeonReferee.resumed(state, kept, func(id: int, text: String): room.link.tell(id, text), room.saves)
	if not referee.valid:
		return
	if referee is SurvivorKeeper and room.kingdom:
		referee.kingdom = room.code
	room.referees.append(referee)
	room.referee_of_run[run] = referee


## A player asks the Gatekeeper to close the Kingdom's live dungeon: not while
## anybody is down there; a member of the dungeon may (anybody, if it has no
## record of its members). A dungeon that was won pays the chests nobody opened
## into their players' Armories first.
func _room_close_live(room: Room, id: int) -> void:
	if room.saves == null or room.saves.slot(DungeonSaves.KIND_DUNGEON).is_empty():
		room.link.notice(id, "There is no dungeon to close.")
		return
	if not room.referees.is_empty() or not room.link.runs.is_empty():
		room.link.notice(id, "Somebody is down there: close it when everyone is up.")
		return
	var entry: Dictionary = room.saves.slot(DungeonSaves.KIND_DUNGEON)
	var peer := room.link.peer_of(id)
	var account := int(_account_of.get(int(peer), 0)) if peer != "" else 0
	var members: Array = entry.get("members", [])
	# A won dungeon waiting for its adventurers' chests is not closed by idling,
	# so once it has been idle for the usual time any member of the Kingdom may close it.
	var abandoned: bool = DungeonSaves.holds_chests(entry, room.saves.known_account) and state.rules.slot_idle_minutes > 0 \
			and room.saves.now() - int(entry.saved_at) > state.rules.slot_idle_minutes * 60
	if not abandoned and not members.is_empty() and not members.any(func(m): return int(m.account) == account):
		room.link.notice(id, "Only the adventurers of that dungeon can close it.")
		return
	var paid := DungeonReferee.close_live(state, room.saves, entry)
	_refresh_saved(room)
	if paid > 0:
		room.link.notice(id, "The dungeon is closed. %d unopened chest%s went to %s Armory." % [paid,
			"" if paid == 1 else "s", "its owner's" if paid == 1 else "their owners'"])
	else:
		room.link.notice(id, "The dungeon is closed.")


## Closes the Kingdom's live slots nobody has been in for
## `ServerRules.slot_idle_minutes`: like Close it at the handler (a won dungeon
## pays the chests nobody opened), never while a party is down there.
func _close_idle_slots(room: Room) -> void:
	var minutes := state.rules.slot_idle_minutes
	if minutes <= 0 or not room.referees.is_empty() or not room.link.runs.is_empty():
		return
	for entry in room.saves.idle(minutes * 60):
		DungeonReferee.close_live(state, room.saves, entry)


## Tells the room which kept dungeons the Gatekeeper offers: the ones no
## referee follows now.
func _refresh_saved(room: Room) -> void:
	if room.saves == null:
		return
	var live := []
	for referee in room.referees:
		if referee.save_id > 0:
			live.append(referee.save_id)
	room.link.set_saved(room.saves.listing(live, state.rules.slot_idle_minutes * 60))


## A player takes a seat in a descent under way.
func _room_joined(room: Room, run: int, seat: int, id: int, frame: int) -> void:
	var referee = room.referee_of_run.get(run)
	if referee == null:
		return
	var peer := room.link.peer_of(id)
	var who := {"account": int(_account_of.get(int(peer), 0)) if peer != "" else 0, "slot": int(room.slots.get(id, -1))}
	var remote = room.link.remotes.get(id)
	referee.join(seat, id, who, frame, remote.code if remote else "")
	room.referee_of[id] = referee


func _room_join_cancelled(room: Room, run: int, id: int) -> void:
	var referee = room.referee_of_run.get(run)
	if referee:
		referee.cancel_join(id)
	room.referee_of.erase(id)


func _room_relayed(room: Room, from: int, packet: String) -> void:
	if room.referee_of.has(from):
		room.referee_of[from].receive(from, packet)


func _room_left(room: Room, id: int, last: int) -> void:
	var referee = room.referee_of.get(id)
	if referee == null:
		return
	referee.left(id, last)
	room.referee_of.erase(id)


func _enter(id: int, room: Room) -> void:
	_waiting.erase(id)
	_clients[id] = room
	ws.send(id, "G|OK|" + room.code)
	room.transport.peer_joined.emit(str(id))


func _refuse(id: int, why: String) -> void:
	ws.send(id, "G|ERR|" + why)
	_waiting.erase(id)
	_clients.erase(id)
	_refused[id] = REFUSAL_TICKS


func _close_room(room: Room) -> void:
	for referee in room.referees:
		referee.retire()
	for id in _clients.keys():
		if _clients[id] == room:
			_clients[id] = null
	room.link.close()
	rooms.erase(room.code)
	room_closed.emit(room.code)


func _is_online(account_id: int, kingdom: String) -> bool:
	for id in _account_of:
		if _account_of[id] == account_id and _clients.get(id) != null and _clients[id].code == kingdom:
			return true
	return false


## A member was removed from a Kingdom (account 0: the Kingdom is gone).
func _membership_ended(kingdom: String, account_id: int) -> void:
	for id in _clients.keys():
		var room: Room = _clients[id]
		if room != null and room.code == kingdom and (account_id == 0 or _account_of.get(id) == account_id):
			ws.kick(id)


func _account_disabled(account_id: int) -> void:
	for id in _account_of.keys():
		if _account_of[id] == account_id:
			ws.kick(id)


func _send_to(id: int, channel: String, text: String) -> void:
	if channel == "ctl":
		ws.send(id, "c" + text)
	else:
		# Inputs and positions are sent again every tick: a client that is behind
		# gets the newest, not a queue of old ones.
		ws.send_lossy(id, "i" + text)
