class_name SiegeKeeper
extends RefCounted
## What the server does for an online siege (docs/design/battles.md, Online lanes; WorldKeeper's twin): it keeps one
## siege at a time per Kingdom (the Gateway refuses a second while this one lives) and settles the Kingdom exactly once,
## on the report of the starter's game, or of the lowest seat still there if the starter left. The players' games are
## trusted (the server does not run the sim, Ricardo accepts that). The pay is one settlement (`realm_battle`'s):
## spoils to the treasury once, Renown once, the soldiers lost off the army; every player is told what was paid so each
## gets the same summary, and rolls their own chest in their own game.
##
## It answers the Gateway like the other referees (join, left, receive, tick, done, retire, keeps, keep).

const BATTLE: BattleConfig = preload("res://data/battles/battle_config.tres")

var state: ServerState
var ids: Array[int] = []
var valid := true
var over := false
var save_id := 0
## The siege began at this threat, on the Kingdom's clock.
var threat := 1
var begun_at := 0
var kingdom := ""
var settled := false
## An attack on a territory of the realm map (docs/design/realm.md, Friends in an attack), -1 for a defence: settled by
## the realm's rule (the land, the dead, the spoils) instead of the defence's.
var territory := -1
## The played defence of the raid in the air (docs/design/realm.md, step 2): settled by the realm's rule
## (ServerState.settle_defence), and left by everyone without a word it ends as lost.
var defending := false
## Seat -> {id, account, slot, in}; seat 0 is the starter.
var _seats: Array[Dictionary] = [{}, {}, {}]
var _send: Callable


func _init(server_state: ServerState, setup: Dictionary, party_ids: Array, players: Array[Dictionary], kingdom_code: String,
		send := Callable()) -> void:
	_send = send if send.is_valid() else func(_id: int, _text: String): pass
	state = server_state
	kingdom = kingdom_code
	ids.assign(party_ids)
	threat = int(setup.get("monster_level", 1))
	territory = int(setup.get("territory", -1))
	defending = WorldLink.is_defence_setup(setup)
	begun_at = int(state.kingdoms.clock.call())
	for i in mini(ids.size(), _seats.size()):
		_seats[i] = {"id": ids[i], "account": int(players[i].get("account", 0)), "slot": int(players[i].get("slot", -1)), "in": true, "paid": false}


## No late joining: a siege is full from its start.
func join(_seat: int, _id: int, _who: Dictionary, _at: int, _code: String) -> void:
	pass


func cancel_join(_id: int) -> void:
	pass


func receive(_from: int, _packet: String) -> void:
	pass


func tick() -> void:
	pass


func left(from: int, _last: int) -> void:
	for seat in _seats:
		if seat.get("id", -1) == from:
			seat["in"] = false
	# An attack left by everyone without a word ends as lost, so the Kingdom's one attack is not locked.
	if (territory >= 0 or defending) and not settled and done():
		settled = true
		var last: Dictionary = _seats[maxi(ids.find(from), 0)]
		if defending:
			state.settle_defence(kingdom, int(last.get("account", 0)), false, {})
		else:
			state.settle_attack(kingdom, int(last.get("account", 0)), false, {})


func done() -> bool:
	return not _seats.any(func(s): return s.get("in", false))


func keeps(_id: int) -> bool:
	return false


func retire() -> void:
	pass


func keep(_from: int, _at: int, _seat_xp: Array, _text: String) -> void:
	pass


## The seat whose report settles the siege: the lowest still in it (the starter's, while they are).
func settler_id() -> int:
	for seat in _seats:
		if seat.get("in", false):
			return int(seat.id)
	return -1


## Player `from`'s game says what their siege made: the kill `xp` they earned, whether the Kingdom `won` and the
## attackers' level. The player is paid their own (the XP, and on a win a chest at the siege's depth, rolled for their
## own character), once, and told ("SIEGEPAY|{levels, xp, chests}"). Returns whether it paid.
func reward(from: int, xp: int, won: bool, enemy_level: int) -> bool:
	var seat_no := ids.find(from)
	if seat_no < 0 or seat_no >= _seats.size() or _seats[seat_no].get("paid", false) or int(_seats[seat_no].account) <= 0:
		return false
	var seat: Dictionary = _seats[seat_no]
	seat["paid"] = true
	var account: int = seat.account
	var slot: int = seat.slot
	var levels := 0
	var chest_xp := 0
	var count := 0
	if xp > 0:
		state.grant(account, func(v): DungeonRewards.grant(v, slot, clampi(xp, 0, 1000000), 0))
	if won:
		var setup := {"level": BATTLE.chest_depth_of(threat), "gear_level": clampi(enemy_level, 1, 30), "monster_level": clampi(enemy_level, 1, 30),
			"mode": 0, "seed": begun_at + seat_no * 31}
		var got := DungeonReferee.grant_chest(state, {"account": account, "slot": slot}, seat_no, setup, false, 0)
		levels = maxi(int(got.levels), 0)
		chest_xp = int(got.xp)
		count = 1
	_send.call(from, "SIEGEPAY|" + JSON.stringify({"levels": levels, "xp": chest_xp, "chests": count}))
	return true


## Player `from`'s game says the siege ended: `won` and the soldiers `lost` by kind. Only the settling seat's report
## counts, and only the first. Everyone still in the party is told what was paid ("SIEGE|{...}"). Returns whether this
## report settled it.
func settle(from: int, won: bool, lost: Dictionary) -> bool:
	if settled or from != settler_id():
		return false
	settled = true
	var seat: Dictionary = _seats[ids.find(from)] if ids.has(from) else {}
	var answer := state.settle_defence(kingdom, int(seat.get("account", 0)), won, lost) if defending \
			else state.settle_attack(kingdom, int(seat.get("account", 0)), won, lost) if territory >= 0 \
			else state.settle_siege(kingdom, int(seat.get("account", 0)), threat, begun_at, won, lost)
	if not answer.get("ok", false):
		return true
	var text := "SIEGE|" + JSON.stringify({"paid": answer.paid, "won": answer.won})
	for s in _seats:
		if s.get("in", false):
			_send.call(int(s.id), text)
	return true
