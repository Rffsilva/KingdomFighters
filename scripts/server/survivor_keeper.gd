class_name SurvivorKeeper
extends RefCounted
## What the server does for an online Survivors party (the twin of DungeonReferee,
## much smaller: Ricardo does not mind cheating, so the players' games are
## trusted). It keeps the party's game as the Kingdom's Survivors slot (DungeonSaves
## kind "survivor") so a party can come back to it after a disconnect or a release,
## and it pays what the players' games say: the XP of their kills and, when a
## player leaves, the chest of the run.
##
## It answers the Gateway like a referee does (join, left, receive, tick, done,
## retire, keeps, keep) so the room treats both the same way.

const MAX_KEPT_TEXT := 3000000
const MIN_SAVE_FRAMES := 300
const SURVIVORS: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")

var state: ServerState
var saves: DungeonSaves
var ids: Array[int] = []
var valid := true
var over := false
var save_id := 0
## The Kingdom's code (the Gateway sets it): its passive tree pays this party's run.
var kingdom := ""
var _setup := {}
var _names: Array[String] = ["", "", "", ""]
## Seat -> {id, account, slot, in, paid_xp, chest_done}.
var _seats: Array[Dictionary] = [{}, {}, {}, {}]
var _kept := {}
var _send: Callable


func _init(server_state: ServerState, setup: Dictionary, party_ids: Array, players: Array[Dictionary], kept_games: DungeonSaves = null,
		kept := {}, send := Callable()) -> void:
	_send = send if send.is_valid() else func(_id: int, _text: String): pass
	state = server_state
	saves = kept_games
	ids.assign(party_ids)
	_setup = {"seed": int(setup.get("seed", 1)), "theme": int(setup.get("theme", SurvivorGame.SURVIVOR_KIND)), "level": int(setup.get("level", 0)),
		"monster_level": int(setup.get("monster_level", 1)),
		"made_for": int(setup.get("made_for", ids.size()))}
	if not kept.is_empty():
		save_id = int(kept.id)
		_kept = kept.duplicate(true)
		_kept.kind = DungeonSaves.KIND_SURVIVOR
		for k in mini(kept.names.size(), _names.size()):
			_names[k] = str(kept.names[k])
		return
	for i in ids.size():
		_sit(i, ids[i], players[i])


func _sit(seat: int, id: int, who: Dictionary) -> void:
	var sheet: CharacterSheet = null
	if int(who.get("account", 0)) > 0:
		sheet = state.character_of(who.account, int(who.get("slot", -1)))
	if sheet != null:
		_names[seat] = sheet.name
	_seats[seat] = {"id": id, "account": int(who.get("account", 0)), "slot": int(who.get("slot", -1)), "in": true,
		"paid_xp": 0, "chest_done": false}


func join(seat: int, id: int, who: Dictionary, _at: int, _code: String) -> void:
	if seat < 0 or seat >= _seats.size():
		return
	var back: bool = not _seats[seat].is_empty() and _seats[seat].account == int(who.get("account", 0))
	var paid: int = int(_seats[seat].get("paid_xp", 0)) if back else 0
	_sit(seat, id, who)
	_seats[seat].paid_xp = paid
	if not ids.has(id):
		ids.append(id)


func cancel_join(id: int) -> void:
	for seat in _seats.size():
		if _seats[seat].get("id", -1) == id and _seats[seat].get("in", false):
			_seats[seat].in = false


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


func keeps(id: int) -> bool:
	return save_id > 0 and save_id == id


## The party is gone: what was kept stays for them to come back to.
func retire() -> void:
	if saves != null and not over and not _kept.is_empty():
		saves.put(_kept)


## A player's game at frame `at` as text ("-": the run is lost or finished).
func keep(from: int, at: int, _seat_xp: Array, text: String) -> void:
	if saves == null or over or _seat_of(from) < 0:
		return
	if text == "-":
		over = true
		if save_id > 0:
			saves.remove(save_id)
		_kept = {}
		return
	if text.length() > MAX_KEPT_TEXT or at < MIN_SAVE_FRAMES:
		return
	if save_id == 0:
		save_id = saves.new_id()
	_kept = {"id": save_id, "kind": DungeonSaves.KIND_SURVIVOR, "setup": _setup, "names": _names.duplicate(), "frame": at,
		"text": text, "credit": [0, 0, 0, 0], "members": []}
	saves.put(_kept)


## Player `from`'s game says what it made: `kill_xp` (all of its kills so far;
## what is not paid yet is), `gold` (all of the gold the run made so far, the
## player's share), and when `chest_level` > 0 the player left, so the chest of
## that level opens with `chest_xp`; `rounds` is SurvivorGame.WON_ROUNDS when the
## run was won (a boss chest), else 0.
func reward(from: int, kill_xp: int, chest_xp: int, chest_level: int, rounds: int, total_gold: int, boss_kills: Array = []) -> void:
	var seat := _seat_of(from)
	if seat < 0 or int(_seats[seat].account) <= 0:
		return
	var s: Dictionary = _seats[seat]
	var fresh := maxi(kill_xp - int(s.paid_xp), 0)
	s.paid_xp = maxi(kill_xp, int(s.paid_xp))
	var gold := maxi(total_gold - int(s.get("paid_gold", 0)), 0)
	var ranks: Dictionary = state.ranks_of(kingdom, int(s.account)) if kingdom != "" else {}
	gold = FeastEffects.more_gold(ranks, PassiveEffects.more(ranks, &"survivor_coins", gold))
	s.paid_gold = maxi(total_gold, int(s.get("paid_gold", 0)))
	var cash: bool = chest_level > 0 and not s.chest_done
	var slot: int = s.slot
	var account: int = s.account
	if not cash:
		if fresh > 0 or gold > 0:
			state.grant(account, func(v): DungeonRewards.grant(v, slot, fresh, gold, state.xp_tenths(kingdom, account), state.renown_percent(kingdom, account)))
		return
	s.chest_done = true
	if fresh > 0 or gold > 0:
		state.grant(account, func(v): DungeonRewards.grant(v, slot, fresh, gold, state.xp_tenths(kingdom, account), state.renown_percent(kingdom, account)))
	var perks := PassiveEffects.survivor_perks(ranks)
	perks["gold"] = int(perks.get("gold", 0)) + PassiveEffects.percent(ranks, &"survivor_lump")
	var boss: bool = rounds >= SurvivorGame.WON_ROUNDS
	var got := DungeonReferee.grant_chest(state, {"account": account, "slot": slot}, seat, {"level": SURVIVORS.chest_depth(boss_kills.size()),
			"gear_level": chest_level, "monster_level": 1, "seed": int(_setup.seed) + rounds, "boss_kills": boss_kills, "survivors": true, "kingdom": kingdom, "perks": perks}, boss, maxi(chest_xp, 0))
	state.use_fed(kingdom, account)
	var opened: Dictionary = got.opened
	var sold := []
	if not opened.is_empty():
		for k in opened.loot.gear.size():
			if opened.loot.gear[k] in opened.result.sold:
				sold.append(k)
	_send.call(from, "CHEST|" + JSON.stringify({"xp": got.xp, "levels": maxi(int(got.levels), 0), "sold": sold,
			"gold": int(opened.result.gold) if not opened.is_empty() else 0, "boss": boss,
			"quick": PassiveEffects.quick_study(ranks, int(_setup.seed) + rounds),
			"misses_by": opened.get("misses_by", {})}))


func _seat_of(id: int) -> int:
	for seat in _seats.size():
		if _seats[seat].get("id", -1) == id:
			return seat
	return -1
