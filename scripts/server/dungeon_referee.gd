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
## account and slot it plays (`players` entries {account, slot}). The game has
## four seats; a player can sit down later (`join`, at the frame the host
## picked) or get up (`left`). Each stay in a seat is a span: it holds the
## player's inputs and is paid for what the seat earned while it lasted. Texts
## to a player come out through `send(player id, text)`: "CHEST|json" answers a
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
## Whether the players' own games are trusted (Ricardo, 2026-10-25: no anti-cheat
## for now). The server then plays no copy: it pays what the players report
## (`report`, `chest`), so a descent costs the server almost nothing. False:
## the server plays the copy described above and judges the checksums.
static var trusting := true

var state: ServerState
var run: DungeonRun
var game: DungeonGame
## The players who went down together, in seat order.
var ids: Array[int] = []
## False when the copy couldn't be built (a player without a character in
## their account): nobody is paid.
var valid := false
## Frame the copy plays next.
var frame := 0
## Per seat: whether the game of the player in it disagreed with the copy.
var cheating: Array[bool] = []

## Every stay in a seat: {seat, id, who ({account, slot}), from, final (-1
## while it lasts), known (frames of its inputs in a row), claims, paid_xp,
## chest_done, cheating, paid_out}.
var _spans: Array[Dictionary] = []
## Per seat: frame -> the input of whoever sat there (the stays don't overlap).
var _remote: Array[Dictionary] = []
var _send: Callable
var _stalled := 0
var _checks := {}
var _gold_paid := false
var _over_paid := false


## `setup`: the room's descent setup; `party_ids`: the player ids in party
## order; `players`: {account, slot} for each; `send`: (player id, text).
func _init(server_state: ServerState, setup: Dictionary, party_ids: Array, players: Array[Dictionary], send: Callable) -> void:
	state = server_state
	ids.assign(party_ids)
	_send = send
	var members: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for i in ids.size():
		var sheet := _vault_sheet(players[i])
		if sheet == null:
			return
		members.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
		presets.append(DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
	run = DungeonRun.new(DungeonRun.THEMES[setup.theme], setup.level, setup.seed, members, setup.monster_level)
	run.mode = setup.mode
	run.seats = DungeonRun.MAX_PARTY
	if not trusting:
		game = DungeonGame.new(run, presets, true)
	for s in DungeonRun.MAX_PARTY:
		_remote.append({})
		cheating.append(false)
	for i in ids.size():
		_spans.append(_new_span(i, ids[i], players[i], 0))
	valid = true


## The character a player plays, from their account, as every player's own game
## builds it (from the character's text), or null.
func _vault_sheet(who: Dictionary) -> CharacterSheet:
	if int(who.get("account", 0)) <= 0:
		return null
	var sheet: CharacterSheet = state.character_of(who.account, int(who.get("slot", -1)))
	if sheet == null:
		return null
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	return CharacterSheet.from_code(sheet.to_code(), rules)


func _new_span(seat: int, id: int, who: Dictionary, from: int) -> Dictionary:
	return {"seat": seat, "id": id, "who": who, "from": from, "final": -1, "known": from, "claims": {},
		"paid_xp": 0, "chest_done": false, "cheating": false, "paid_out": false}


## The stay of player `id` that has not ended, or {}.
func _span_of(id: int) -> Dictionary:
	for span in _spans:
		if span.id == id and span.final < 0:
			return span
	return {}


## Player `id` sits in `seat` from frame `at` on (what the room announced);
## `code` is their character as the room has it, used when their account has
## none to play (their game is followed but they are paid nothing).
func join(seat: int, id: int, who: Dictionary, at: int, code: String) -> void:
	if not valid or seat < 0 or seat >= DungeonRun.MAX_PARTY:
		return
	var sheet := _vault_sheet(who)
	var cheat := false
	if sheet == null:
		var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
		sheet = CharacterSheet.from_code(code, rules)
		cheat = true
		if sheet == null:
			valid = false
			return
	if not trusting:
		game.sit_at(at, seat, DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
	var span := _new_span(seat, id, who, at)
	span.cheating = cheat
	cheating[seat] = cheat
	if trusting:
		_spans.append(span)
		return
	# The input a newcomer's first frames carry is nothing.
	for k in OnlineDescent.INPUT_DELAY:
		_remote[seat][at + k] = 0
	span.known = at
	_advance(span)
	_spans.append(span)


## The join of `id` was called off.
func cancel_join(id: int) -> void:
	var span := _span_of(id)
	if span.is_empty() or frame > span.from:
		return
	if not trusting:
		game.cancel_sit(span.from, span.seat)
		for k in OnlineDescent.INPUT_DELAY:
			_remote[span.seat].erase(span.from + k)
	_spans.erase(span)


func _advance(span: Dictionary) -> void:
	while _remote[span.seat].has(span.known):
		span.known += 1


## A packet of player `from`'s (what PartySession sends): its inputs and the
## checksum it claims. The sender is the room's `from`, never the packet's own side.
func receive(from: int, packet: String) -> void:
	var span := _span_of(from)
	if trusting or not valid or span.is_empty():
		return
	var parts := packet.split(";")
	if parts.size() < 7:
		return
	var start := int(parts[1])
	if int(parts[3]) >= 0:
		span.claims[int(parts[3])] = int(parts[4])
	if parts[6] != "":
		var values := parts[6].split(",")
		var store: Dictionary = _remote[span.seat]
		for k in values.size():
			var f := start + k
			if f >= span.known and not store.has(f):
				store[f] = int(values[k])
	_advance(span)


## Player `from` is out of the dungeon after frame `last` (the host's count).
func left(from: int, last: int) -> void:
	var span := _span_of(from)
	if not valid or span.is_empty():
		return
	span.final = last
	if trusting:
		return
	game.get_up_at(last, span.seat)
	_pay_when_reached()


## Whether everyone has left and the copy has played up to where they did:
## everything is paid and it can be dropped.
func done() -> bool:
	if not valid:
		return true
	for span in _spans:
		if span.final < 0 or (not trusting and frame < span.final):
			return false
	return true


## Plays the frames every player's input is known for.
func tick() -> void:
	if trusting or not valid:
		return
	for k in MAX_CATCH_UP:
		if not _can_play():
			_stalled += 1
			break
		_stalled = 0
		_play()
	_pay_when_reached()


func _can_play() -> bool:
	for span in _spans:
		if frame < span.from or (span.final >= 0 and frame >= span.final):
			continue
		if span.known <= frame and _stalled < STALL_FRAMES:
			return false
	return true


func _play() -> void:
	if frame % CHECK_INTERVAL == 0:
		_checks[frame] = game.checksum()
	var inputs: Array[SimInput] = []
	for s in DungeonRun.MAX_PARTY:
		inputs.append(NetInput.unpack(_remote[s].get(frame, 0)))
		_remote[s].erase(frame - 1)
	game.step(inputs)
	frame += 1
	for span in _spans:
		for f in span.claims.keys():
			if f < frame - CHECK_INTERVAL * 4:
				span.claims.erase(f)
	_judge_claims()


## Compares the claims of checksums the copy has reached.
func _judge_claims() -> void:
	for span in _spans:
		for f in span.claims.keys():
			if _checks.has(f):
				if span.claims[f] != _checks[f]:
					span.cheating = true
					cheating[span.seat] = true
				span.claims.erase(f)


## Pays what has become true: the kills' XP when a player has gone or the
## dungeon is over, the gold when it is cleared.
func _pay_when_reached() -> void:
	var runner := game.runner
	for span in _spans:
		if span.final >= 0 and frame >= span.final and not span.paid_out:
			span.paid_out = true
			_pay_xp(span)
	if (runner.finished or runner.failed) and not _over_paid:
		_over_paid = true
		for span in _spans:
			if span.final < 0:
				_pay_xp(span)
		if runner.finished and not _gold_paid:
			_gold_paid = true
			for span in _spans:
				if span.final < 0:
					_pay_gold(span, game.sim.gold)


func _pay_xp(span: Dictionary) -> void:
	if span.cheating:
		return
	var xp: int = game.runner.xp_of(span.seat) - span.paid_xp
	if xp <= 0:
		return
	span.paid_xp += xp
	var who: Dictionary = span.who
	state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, xp, 0))


func _pay_gold(span: Dictionary, gold: int) -> void:
	if span.cheating or gold <= 0:
		return
	var who: Dictionary = span.who
	state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, 0, gold))


## A trusting referee: player `from` says what their game made so far: the XP
## of their kills (all of it, the referee pays the part not paid yet), the
## dungeon's gold and whether it is cleared. The gold is paid once, on a clear.
func report(from: int, kill_xp: int, gold: int, cleared: bool) -> void:
	var span := _span_of(from)
	if not trusting or not valid or span.is_empty() or span.cheating:
		return
	var who: Dictionary = span.who
	var xp := maxi(kill_xp, 0) - int(span.paid_xp)
	if xp > 0:
		span.paid_xp += xp
		state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, xp, 0))
	span["cleared"] = cleared
	if cleared and gold > 0 and not span.get("gold_paid", false):
		span["gold_paid"] = true
		state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, 0, gold))


## Player `from` asks to break their end chest.
func chest(from: int, claimed_boss := false, claimed_xp := 0) -> void:
	var span := _span_of(from)
	if not valid or span.is_empty():
		return
	var side: int = span.seat
	var boss := claimed_boss
	var xp := maxi(claimed_xp, 0)
	if trusting:
		if span.cheating or span.chest_done or not span.get("cleared", false):
			_send.call(from, "CHEST|{}")
			return
	else:
		var runner := game.runner
		if span.cheating or span.chest_done or not runner.finished or not runner.open_chest(side):
			_send.call(from, "CHEST|{}")
			return
		boss = runner.boss_room_cleared()
		xp = runner.chest_xp[side]
	span.chest_done = true
	var runner_mode: int = run.mode if trusting else game.runner.mode
	span.paid_xp += xp if not trusting else 0
	var who: Dictionary = span.who
	var got := [{}]
	state.grant(who.account, func(v):
		var levels := DungeonRewards.grant(v, who.slot, xp, 0)
		got[0] = {"levels": levels, "opened": DungeonRewards.chest(v, who.slot, side, run.level, runner_mode, run.seed_value, boss)})
	var opened: Dictionary = got[0].opened
	var sold := []
	if not opened.is_empty():
		for k in opened.loot.gear.size():
			if opened.loot.gear[k] in opened.result.sold:
				sold.append(k)
	_send.call(from, "CHEST|" + JSON.stringify({"xp": xp, "levels": maxi(int(got[0].levels), 0), "sold": sold,
		"gold": int(opened.result.gold) if not opened.is_empty() else 0, "boss": boss}))
