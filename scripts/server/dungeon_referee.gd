class_name DungeonReferee
extends RefCounted
## The game server's own copy of a co-op descent (docs/design/server.md,
## dungeon runs on the server). The players' games run on rollback netcode
## through the room; the server never steps their games, it follows the
## party's: it reads the packets the room passes on, keeps each player's real
## inputs, and plays a DungeonGame of its own, built from the characters in
## the players' accounts (not the ones the players say they have), one frame
## at a time once every player's input for it is known. What that copy sees
## is the truth: the XP of the kills, the gold of a cleared dungeon and the end
## chest are paid into the accounts' vaults from it, and a player whose game
## disagrees with the copy (the checksums every 30 frames differ) is paid
## nothing.
##
## The party is the room's `G` message: `ids` in party order, each with the
## account and slot it plays (`players` entries {account, slot}). Texts to a
## player come out through `send(player id, text)`: "CHEST|json" answers a
## chest request (WorldLink.tell puts the "R|" before it).

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The players compare a checksum of the confirmed state this often (PartySession).
const CHECK_INTERVAL := 30
## Frames the copy plays in one tick at most, to catch up after a lull.
const MAX_CATCH_UP := 4
## Frames a player's input may be missing (their packets lost) before the
## copy plays it as nothing, so one dead connection can't stall the payout.
const STALL_FRAMES := 600

var state: ServerState
var run: DungeonRun
var game: DungeonGame
var ids: Array[int] = []
## False when the copy couldn't be built (a player without a character in
## their account): nobody is paid.
var valid := false
## Frame the copy plays next.
var frame := 0
## Sides whose game disagreed with the copy.
var cheating: Array[bool] = []

var _players: Array[Dictionary] = []
var _send: Callable
var _remote: Array[Dictionary] = []
var _known: Array[int] = []
var _final: Array[int] = []
var _gone: Array[bool] = []
var _stalled := 0
var _checks := {}
var _claims: Array[Dictionary] = []
var _paid_xp: Array[int] = []
var _gold_paid := false
var _over_paid := false
var _chest_done: Array[bool] = []


## `setup`: the room's descent setup; `party_ids`: the player ids in party
## order; `players`: {account, slot} for each; `send`: (player id, text).
func _init(server_state: ServerState, setup: Dictionary, party_ids: Array, players: Array[Dictionary], send: Callable) -> void:
	state = server_state
	ids.assign(party_ids)
	_players = players
	_send = send
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var members: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for i in ids.size():
		var sheet: CharacterSheet = null
		if int(players[i].get("account", 0)) > 0:
			sheet = state.character_of(players[i].account, int(players[i].get("slot", -1)))
		if sheet == null:
			return
		# As every player's own game builds it: from the character's text.
		sheet = CharacterSheet.from_code(sheet.to_code(), rules)
		if sheet == null:
			return
		members.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
		presets.append(sheet.to_preset(CATALOG.presets, BASE))
	run = DungeonRun.new(DungeonRun.THEMES[setup.theme], setup.level, setup.seed, members, setup.monster_level)
	run.mode = setup.mode
	game = DungeonGame.new(run, presets)
	for i in ids.size():
		_remote.append({})
		_known.append(0)
		_final.append(-1)
		_gone.append(false)
		cheating.append(false)
		_claims.append({})
		_paid_xp.append(0)
		_chest_done.append(false)
	valid = true


## A packet of player `from`'s (what PartySession sends): its inputs and the
## checksum it claims. The sender is the room's `from`, never the packet's own side.
func receive(from: int, packet: String) -> void:
	var side := ids.find(from)
	if not valid or side < 0 or _gone[side]:
		return
	var parts := packet.split(";")
	if parts.size() < 7:
		return
	var start := int(parts[1])
	if int(parts[3]) >= 0:
		_claims[side][int(parts[3])] = int(parts[4])
	if parts[6] != "":
		var values := parts[6].split(",")
		for k in values.size():
			var f := start + k
			if f >= _known[side] and not _remote[side].has(f):
				_remote[side][f] = int(values[k])
	while _remote[side].has(_known[side]):
		_known[side] += 1


## Player `from` is out of the dungeon after frame `last` (the host's count).
func left(from: int, last: int) -> void:
	var side := ids.find(from)
	if not valid or side < 0 or _gone[side]:
		return
	_final[side] = last
	_gone[side] = true
	_pay_when_reached(side)


## Whether everyone has left and the copy has played up to where they did:
## everything is paid and it can be dropped.
func done() -> bool:
	if not valid:
		return true
	for s in ids.size():
		if not _gone[s] or frame < _final[s]:
			return false
	return true


## Plays the frames every player's input is known for.
func tick() -> void:
	if not valid:
		return
	for k in MAX_CATCH_UP:
		if not _can_play():
			_stalled += 1
			break
		_stalled = 0
		_play()
	_pay_when_reached(-1)


func _can_play() -> bool:
	for s in ids.size():
		if _final[s] >= 0 and frame >= _final[s]:
			continue
		if _known[s] <= frame and _stalled < STALL_FRAMES:
			return false
	return true


func _play() -> void:
	if frame % CHECK_INTERVAL == 0:
		_checks[frame] = game.checksum()
	var inputs: Array[SimInput] = []
	for s in ids.size():
		var v := 0
		if _remote[s].has(frame):
			v = _remote[s][frame]
		inputs.append(NetInput.unpack(v))
		_remote[s].erase(frame - 1)
	game.step(inputs)
	frame += 1
	for s in ids.size():
		for f in _claims[s].keys():
			if f < frame - CHECK_INTERVAL * 4:
				_claims[s].erase(f)
	_judge_claims()


## Compares the claims of checksums the copy has reached.
func _judge_claims() -> void:
	for s in ids.size():
		for f in _claims[s].keys():
			if _checks.has(f):
				if _claims[s][f] != _checks[f]:
					cheating[s] = true
				_claims[s].erase(f)


## Pays what has become true: the kills' XP when a player has gone or the
## dungeon is over, the gold when it is cleared.
func _pay_when_reached(side: int) -> void:
	var runner := game.runner
	if side >= 0 and frame >= _final[side]:
		_pay_xp(side)
	for s in ids.size():
		if _gone[s] and frame >= _final[s]:
			_pay_xp(s)
	if (runner.finished or runner.failed) and not _over_paid:
		_over_paid = true
		for s in ids.size():
			if not _gone[s]:
				_pay_xp(s)
		if runner.finished and not _gold_paid:
			_gold_paid = true
			for s in ids.size():
				if not _gone[s]:
					_pay_gold(s, game.sim.gold)


func _pay_xp(side: int) -> void:
	if cheating[side]:
		return
	var xp: int = game.runner.xp_of(side) - _paid_xp[side]
	if xp <= 0:
		return
	_paid_xp[side] += xp
	var who: Dictionary = _players[side]
	state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, xp, 0))


func _pay_gold(side: int, gold: int) -> void:
	if cheating[side] or gold <= 0:
		return
	var who: Dictionary = _players[side]
	state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, 0, gold))


## Player `from` asks to break their end chest.
func chest(from: int) -> void:
	var side := ids.find(from)
	if not valid or side < 0:
		return
	var runner := game.runner
	if cheating[side] or _chest_done[side] or not runner.finished or not runner.open_chest(side):
		_send.call(from, "CHEST|{}")
		return
	_chest_done[side] = true
	var who: Dictionary = _players[side]
	var boss: bool = runner.boss_room_cleared()
	var xp: int = runner.chest_xp[side]
	_paid_xp[side] += xp
	var got := [{}]
	state.grant(who.account, func(v):
		var levels := DungeonRewards.grant(v, who.slot, xp, 0)
		got[0] = {"levels": levels, "opened": DungeonRewards.chest(v, who.slot, side, run.level, runner.mode, run.seed_value, boss)})
	var opened: Dictionary = got[0].opened
	var sold := []
	if not opened.is_empty():
		for k in opened.loot.gear.size():
			if opened.loot.gear[k] in opened.result.sold:
				sold.append(k)
	_send.call(from, "CHEST|" + JSON.stringify({"xp": xp, "levels": maxi(int(got[0].levels), 0), "sold": sold,
		"gold": int(opened.result.gold) if not opened.is_empty() else 0, "boss": boss}))
