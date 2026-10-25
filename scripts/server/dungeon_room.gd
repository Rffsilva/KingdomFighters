class_name DungeonRoom
extends RefCounted
## A dungeon run on the game server (docs/design/server.md, dungeon runs on the
## server): the party's DungeonSession stepped once per tick from the inputs
## the players send, the frames passed to every player, and the rewards
## written into their accounts' vaults. Plain texts in and out so the Gateway
## can put it on its WebSockets and tests can drive it without any.
##
## From a client: "R|I|n|packed" (its input for its tick n, NetInput; in
## order), "R|CHEST" (break my chest) and "R|LEAVE".
## To a client: "R|BEGIN|json" (the run and the party's characters, the
## player's own place), "R|F|first|frame/frame" (frames: each player's packed
## input, comma separated; the first frame is tick `first`), "R|C|tick|sum" (the
## sim's checksum, to catch a desync), "R|END|json" (cleared or fell, what each
## player earned), "R|CHEST|json" (what the chest held) and "R|LEFT" (back to
## the courtyard).

## Ticks of inputs sent to the clients in one text (30 texts a second).
const SEND_EVERY := 2
## Inputs a player may have waiting; past that the oldest are folded in.
const MAX_QUEUE := 6
## Ticks between the sim's checksums (10 seconds).
const CHECK_EVERY := 600
## Inputs kept for one player at most (a client sending far faster than 60 a second).
const MAX_BACKLOG := 120
## Ticks a run may last (30 minutes) and an ended run is kept for the chests (10 minutes).
const MAX_TICKS := 108000
const END_HOLD_TICKS := 36000

## The room is done: every player is gone or the end was held long enough.
signal finished
## A player goes back to the courtyard (its client id).
signal released(client: int)


class Member:
	extends RefCounted
	var client := -1
	var account := 0
	## The vault slot of the character.
	var slot := 0
	var queue: Array[int] = []
	var last := 0
	var next_in := 0
	var present := true
	var paid_xp := 0
	var chest_done := false


var session: DungeonSession
var members: Array[Member] = []
var state: ServerState
var closed := false

var _send: Callable
var _frames: Array[Array] = []
var _over_ticks := 0
var _settled := false
var _results := {}


## `party` entries are {client, account, slot, sheet}, in party order; `send`
## takes (client id, text).
func _init(server_state: ServerState, run: DungeonRun, party: Array[Dictionary], send: Callable) -> void:
	state = server_state
	_send = send
	var sheets: Array[CharacterSheet] = []
	for p in party:
		var m := Member.new()
		m.client = p.client
		m.account = p.account
		m.slot = p.slot
		members.append(m)
		sheets.append(p.sheet)
	session = DungeonSession.new(run, sheets)
	for i in members.size():
		_send.call(members[i].client, "R|BEGIN|" + JSON.stringify(_begin_json(run, sheets, i)))


static func _begin_json(run: DungeonRun, sheets: Array[CharacterSheet], me: int) -> Dictionary:
	var party := []
	for c in sheets:
		party.append(c.to_dict())
	return {"theme": DungeonRun.THEMES.find(run.theme), "level": run.level, "monster_level": run.monster_level,
		"mode": run.mode, "seed": run.seed_value, "party": party, "me": me}


func has_client(client: int) -> bool:
	return _member_of(client) != null


## One text from a client (after "R|").
func handle(client: int, text: String) -> void:
	var m := _member_of(client)
	if m == null or closed:
		return
	var parts := text.split("|")
	match parts[0]:
		"I":
			if parts.size() >= 3 and int(parts[1]) == m.next_in:
				m.next_in += 1
				if m.queue.size() < MAX_BACKLOG:
					m.queue.append(int(parts[2]) & 0x1FFFF)
		"CHEST":
			_chest(m)
		"LEAVE":
			_leave(m, true)


func tick() -> void:
	if closed:
		return
	if session.is_over():
		if not _settled:
			_flush()
			_settle()
		_over_ticks += 1
		if _over_ticks > END_HOLD_TICKS:
			_close()
		return
	var frame: Array[int] = []
	for m in members:
		frame.append(_take(m))
	session.step(frame)
	_frames.append(frame)
	if session.ticks >= MAX_TICKS:
		session.runner.failed = true
	if session.is_over() or session.ticks % SEND_EVERY == 0:
		_flush()
	if session.ticks % CHECK_EVERY == 0:
		_to_all("R|C|%d|%s" % [session.ticks, session.checksum()])
	if session.is_over():
		_settle()


## The next input of a member: the oldest waiting, or what the last one
## probably still is. A backlog is folded into one so no press is lost.
func _take(m: Member) -> int:
	if m.queue.is_empty():
		m.last = NetInput.predict(m.last)
		return m.last
	var buttons_mask := ~((1 << NetInput.DIR_BITS) - 1)
	var v: int = m.queue.pop_front()
	while m.queue.size() > MAX_QUEUE:
		var next: int = m.queue.pop_front()
		v = (next & ((1 << NetInput.DIR_BITS) - 1)) | ((v | next) & buttons_mask)
	m.last = v
	return v


func _flush() -> void:
	if _frames.is_empty():
		return
	var out := []
	for f in _frames:
		out.append(",".join(f.map(func(v): return str(v))))
	_to_all("R|F|%d|%s" % [session.ticks - _frames.size(), "/".join(out)])
	_frames.clear()


## Kill XP is kept whatever happens; the gold only when the dungeon is cleared.
func _settle() -> void:
	if _settled:
		return
	_settled = true
	var pool := session.sim.gold
	var cleared := session.cleared()
	var present := 0
	for m in members:
		present += 1 if m.present else 0
	var xps := []
	var golds := []
	var levels := []
	for i in members.size():
		var m: Member = members[i]
		var xp: int = session.runner.xp_of(i) - m.paid_xp
		var gold := DungeonRewards.gold_share(pool, members.size(), cleared) if m.present else 0
		var got := [0]
		if xp > 0 or gold > 0:
			state.grant(m.account, func(v): got[0] = DungeonRewards.grant(v, m.slot, xp, gold))
		m.paid_xp += maxi(xp, 0)
		xps.append(xp)
		golds.append(gold)
		levels.append(maxi(got[0], 0))
	_results = {"cleared": cleared, "xp": xps, "gold": golds, "levels": levels}
	_to_all("R|END|" + JSON.stringify(_results))


func _chest(m: Member) -> void:
	var i := members.find(m)
	if not session.cleared() or m.chest_done or not session.runner.open_chest(i):
		_send.call(m.client, "R|CHEST|{}")
		return
	m.chest_done = true
	var runner := session.runner
	var boss: bool = runner.boss_room_cleared()
	var xp: int = runner.chest_xp[i]
	var got := [{}]
	state.grant(m.account, func(v):
		var levels := DungeonRewards.grant(v, m.slot, xp, 0)
		var opened := DungeonRewards.chest(v, m.slot, i, session.run.level, runner.mode, session.run.seed_value, boss)
		got[0] = {"levels": levels, "opened": opened})
	m.paid_xp += xp
	var opened: Dictionary = got[0].opened
	var sold := []
	if not opened.is_empty():
		for k in opened.loot.gear.size():
			if opened.loot.gear[k] in opened.result.sold:
				sold.append(k)
	_send.call(m.client, "R|CHEST|" + JSON.stringify({"xp": xp, "levels": maxi(int(got[0].levels), 0), "sold": sold,
		"gold": int(opened.result.gold) if not opened.is_empty() else 0, "boss": boss}))
	_to_all("R|OPENED|%d" % i)


## A player leaves (back to the courtyard when `tell`, else their connection
## dropped). Before the end, the XP their kills gave is theirs (kept whatever
## happens); the gold of the pool is not.
func _leave(m: Member, tell: bool) -> void:
	if not m.present:
		return
	if not session.is_over():
		var xp: int = session.runner.xp_of(members.find(m)) - m.paid_xp
		if xp > 0:
			state.grant(m.account, func(v): DungeonRewards.grant(v, m.slot, xp, 0))
			m.paid_xp += xp
	m.present = false
	if tell:
		_send.call(m.client, "R|LEFT")
		released.emit(m.client)
	_check_empty()


## A player's connection dropped.
func disconnected(client: int) -> void:
	var m := _member_of(client)
	if m != null:
		_leave(m, false)


func _check_empty() -> void:
	for m in members:
		if m.present:
			return
	_close()


## Ends the run now (the server is closing).
func close() -> void:
	_close()


func _close() -> void:
	if closed:
		return
	if not _settled and not session.is_over():
		session.runner.failed = true
		_settle()
	for m in members:
		if m.present:
			m.present = false
			_send.call(m.client, "R|LEFT")
			released.emit(m.client)
	closed = true
	finished.emit()


func _to_all(text: String) -> void:
	for m in members:
		if m.present:
			_send.call(m.client, text)


func _member_of(client: int) -> Member:
	for m in members:
		if m.client == client and m.present:
			return m
	return null
