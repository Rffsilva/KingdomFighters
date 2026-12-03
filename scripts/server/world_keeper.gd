class_name WorldKeeper
extends RefCounted
## What the server does for an online Open World party (SurvivorKeeper's smaller twin; the players' games are trusted,
## Ricardo does not mind cheating): it pays what each player's game says when they walk out of the moor, the XP and the
## coins of their share and a chest for each camp chest they opened (a rolled chest of the outing's level; the god's is
## a boss chest). Nothing is kept for a later visit: an outing is not continued.
##
## It answers the Gateway like a referee does (join, left, receive, tick, done, retire, keeps, keep) so the room treats
## all of them the same way.

var state: ServerState
var ids: Array[int] = []
var valid := true
var over := false
var save_id := 0
## The Kingdom's code (the Gateway sets it): its passive tree pays this party's outing.
var kingdom := ""
var _setup := {}
## Seat -> {id, account, slot, in, paid}.
var _seats: Array[Dictionary] = [{}, {}, {}, {}]
var _send: Callable


func _init(server_state: ServerState, setup: Dictionary, party_ids: Array, players: Array[Dictionary], send := Callable()) -> void:
	_send = send if send.is_valid() else func(_id: int, _text: String): pass
	state = server_state
	ids.assign(party_ids)
	_setup = {"seed": int(setup.get("seed", 1)), "level": int(setup.get("level", 0)),
		"monster_level": int(setup.get("monster_level", 1))}
	for i in ids.size():
		_seats[i] = {"id": ids[i], "account": int(players[i].get("account", 0)), "slot": int(players[i].get("slot", -1)),
			"in": true, "paid": false}


## A player takes a seat in the outing under way: paid like the others, for what their own game says they made.
func join(seat: int, id: int, who: Dictionary, _at: int, _code: String) -> void:
	if seat < 0 or seat >= _seats.size():
		return
	_seats[seat] = {"id": id, "account": int(who.get("account", 0)), "slot": int(who.get("slot", -1)), "in": true, "paid": false}
	if not ids.has(id):
		ids.append(id)


func cancel_join(id: int) -> void:
	for seat in _seats.size():
		if _seats[seat].get("id", -1) == id and _seats[seat].get("in", false):
			_seats[seat] = {}


func receive(_from: int, _packet: String) -> void:
	pass


func tick() -> void:
	pass


func left(from: int, _last: int) -> void:
	for seat in _seats.size():
		if _seats[seat].get("id", -1) == from:
			_seats[seat].in = false


func done() -> bool:
	return not _seats.any(func(s): return s.get("in", false))


func keeps(_id: int) -> bool:
	return false


func retire() -> void:
	pass


func keep(_from: int, _at: int, _seat_xp: Array, _text: String) -> void:
	pass


## Player `from`'s game says what the outing made: `xp` and `gold` (this player's), `chests` camp chests opened and
## whether the god's chest was among them. Paid once.
func reward(from: int, xp: int, gold: int, chests: int, god: bool, units: Array = []) -> void:
	var seat := _seat_of(from)
	if seat < 0 or int(_seats[seat].account) <= 0 or _seats[seat].paid:
		return
	var s: Dictionary = _seats[seat]
	s.paid = true
	var slot: int = s.slot
	var account: int = s.account
	if xp > 0 or gold > 0:
		state.grant(account, func(v): DungeonRewards.grant(v, slot, maxi(xp, 0), maxi(gold, 0), state.xp_tenths(kingdom, account), state.renown_percent(kingdom, account)))
	var levels := 0
	var chest_xp := 0
	var count := clampi(chests, 0, 64)
	for k in count:
		var boss: bool = god and k == count - 1
		# A camp's chest, a field boss's and the god's roll at their region's loot depths; the gear's tier follows
		# the outing's monsters (ChestConfig).
		var unit := str(units[k]) if k < units.size() else "-"
		var hard: bool = not boss and unit == "+"
		var field_boss: bool = not boss and unit != "-" and unit != "" and not hard
		var region_of := int(_setup.level)
		var region: WorldRegion = WorldRun.ALL[region_of] if region_of >= 0 and region_of < WorldRun.ALL.size() else WorldRun.ALL[0]
		var depth := region.chest_depth + (region.hard_chest_depth_bonus if hard else 0)
		var setup := {"level": region.god_chest_depth if boss else (region.boss_chest_depth if field_boss else mini(depth, 4)),
				"gear_level": clampi(_setup.monster_level, 1, 30), "monster_level": 1, "seed": int(_setup.seed) + k * 31}
		if boss:
			# The god's own unique, when it has one (the setup's `level` is the region's number).
			var region_no := int(_setup.level)
			if region_no >= 0 and region_no < WorldRun.ALL.size() and WorldRun.ALL[region_no].god != null:
				setup["boss_id"] = WorldRun.ALL[region_no].god.unit
		# A field boss's chest rolls that boss's unique, at the same chance as a solo outing's.
		if field_boss:
			setup["boss_kills"] = [unit]
			setup["survivors"] = false
		setup["kingdom"] = kingdom
		if kingdom != "":
			var wild := PassiveEffects.world_perks(state.ranks_of(kingdom, account))
			setup["perks"] = {"unique": int(wild.unique), "cart": int(wild.get("cart", 0))} if boss else ({"unique": int(wild.unique), "jewel": int(wild.jewel), "cart": int(wild.get("cart", 0))} if field_boss else {"gold": int(wild.gold), "cart": int(wild.get("cart", 0))})
		var got := DungeonReferee.grant_chest(state, {"account": account, "slot": slot}, seat, setup, boss, 0)
		levels += maxi(int(got.levels), 0)
		chest_xp += int(got.xp)
	state.use_fed(kingdom, account)
	_send.call(from, "WORLD|" + JSON.stringify({"levels": levels, "xp": chest_xp, "chests": count}))


func _seat_of(id: int) -> int:
	for seat in _seats.size():
		if _seats[seat].get("id", -1) == id:
			return seat
	return -1
