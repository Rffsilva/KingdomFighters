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
##
## Continue dungeons: with a `DungeonSaves` the referee keeps the descent's game
## for the party to come back to. A trusting referee has no copy, so a seated
## player's game sends one (`keep`: the game as text at a frame, and the XP its
## kills had made then) every few seconds; a copying referee makes its own every
## CHECKPOINT_FRAMES, when a room is cleared and when everyone has gone. A
## dungeon that is cleared or lost is not kept. `DungeonReferee.resumed` follows
## a kept game: its seats start empty and the players who press Continue sit
## down at its frame like any newcomer (`join`). Kills made after the checkpoint
## were paid already: `_credit` stops them being paid again when they are
## made again.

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
## Frames between a copying referee's checkpoints (10 seconds, Proposed), and the
## least a descent must have played to be worth continuing (5 seconds).
const CHECKPOINT_FRAMES := 600
const MIN_SAVE_FRAMES := 300
## The most a player's checkpoint text may be (characters).
const MAX_KEPT_TEXT := 3000000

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
## Per seat: frame -> where that player's own game had its character (x, y,
## facing) after the frame; the copy puts it there (PartySession).
var _places: Array[Dictionary] = []
var _send: Callable
var _stalled := 0
var _checks := {}
var _gold_paid := false
var _over_paid := false
## The kept games of the Kingdom (null: none are kept), this descent's id there
## (0 until it is first kept), what its checkpoints repeat (the setup, who sat
## in each seat), the XP each seat had made at the checkpoint, the XP paid
## beyond it per seat (`_credit`), and the frame a copying referee's next
## checkpoint is due.
var saves: DungeonSaves
## The Kingdom this descent started in ("" for a room that is not a Kingdom): this week's Depth posts to its board.
var kingdom := ""
var save_id := 0
var _setup := {}
var _names: Array[String] = ["", "", "", ""]
var _kept_xp: Array[int] = [0, 0, 0, 0]
var _credit: Array[int] = [0, 0, 0, 0]
var _next_check := 0
## What was kept last: a DungeonSaves entry (empty until something is).
var _kept := {}
## The Kingdom's one live dungeon (2026-10-25): everyone who ever sat in it
## ({account, slot, seat, name, opened}), whether it is won (its chests wait for
## the members who haven't opened theirs) and whether the boss room was cleared.
## They are kept with the game, so the dungeon outlives the party.
var members: Array[Dictionary] = []
var cleared := false
var boss_cleared := false
## The dungeon ended (lost, or every chest opened): nothing is kept any more.
var over := false


## `setup`: the room's descent setup; `party_ids`: the player ids in party
## order; `players`: {account, slot} for each; `send`: (player id, text).
func _init(server_state: ServerState, setup: Dictionary, party_ids: Array, players: Array[Dictionary], send: Callable,
		kept_games: DungeonSaves = null, kept := {}) -> void:
	state = server_state
	ids.assign(party_ids)
	_send = send
	saves = kept_games
	if not kept.is_empty():
		_resume(setup, kept)
		return
	var party: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for i in ids.size():
		var sheet := _vault_sheet(players[i])
		if sheet == null:
			return
		party.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
		presets.append(DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
	run = DungeonRun.new(DungeonRun.THEMES[setup.theme], setup.level, setup.seed, party, setup.monster_level)
	run.seats = DungeonRun.MAX_PARTY
	run.made_for = int(setup.get("made_for", ids.size()))
	_setup = _setup_of(setup, run)
	if not trusting:
		game = DungeonGame.new(run, presets, true)
	for s in DungeonRun.MAX_PARTY:
		_remote.append({})
		_places.append({})
		cheating.append(false)
	for i in ids.size():
		_spans.append(_new_span(i, ids[i], players[i], 0))
		_names[i] = party[i].name
		_note_member(i, players[i], party[i].name)
	_next_check = CHECKPOINT_FRAMES
	valid = true


## The dungeon of a kept game (`kept`, a DungeonSaves entry) with nobody in it.
func _resume(setup: Dictionary, kept: Dictionary) -> void:
	run = DungeonRun.new(DungeonRun.THEMES[setup.theme], setup.level, setup.seed, [] as Array[Dictionary], setup.monster_level)
	run.seats = DungeonRun.MAX_PARTY
	run.made_for = int(setup.get("made_for", 1))
	_setup = _setup_of(setup, run)
	if not trusting:
		game = DungeonGame.new(run, [] as Array[FighterStats], true)
		if not game.unpack(kept.text, {}):
			return
		frame = game.sim.tick
	for s in DungeonRun.MAX_PARTY:
		_remote.append({})
		_places.append({})
		cheating.append(false)
	for k in mini(kept.names.size(), _names.size()):
		_names[k] = kept.names[k]
	for k in mini(kept.get("credit", []).size(), _credit.size()):
		_credit[k] = int(kept.credit[k])
	save_id = int(kept.id)
	_kept = kept
	for m in kept.get("members", []):
		members.append(m.duplicate())
	cleared = bool(kept.get("cleared", false))
	boss_cleared = bool(kept.get("boss", false))
	_next_check = frame + CHECKPOINT_FRAMES
	valid = true


func _setup_of(setup: Dictionary, dungeon: DungeonRun) -> Dictionary:
	return {"seed": dungeon.seed_value, "theme": setup.theme, "level": dungeon.level,
		"monster_level": dungeon.monster_level, "mode": 0, "made_for": dungeon.made_for}


## A referee for the kept game `kept` of `kept_games`: the party's seats are empty
## until players join (`join`, at frame `kept.frame`).
static func resumed(server_state: ServerState, kept: Dictionary, send: Callable, kept_games: DungeonSaves) -> DungeonReferee:
	return DungeonReferee.new(server_state, kept.setup, [], [] as Array[Dictionary], send, kept_games, kept)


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
	return {"seat": seat, "id": id, "who": who, "from": from, "final": -1, "known": from, "placed": from, "claims": {},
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
	# A character coming back to its seat of a kept game is not paid again for
	# the kills it made after the checkpoint.
	if _names[seat] == sheet.name:
		span.paid_xp = _credit[seat]
	_credit[seat] = 0
	_names[seat] = sheet.name
	span.cheating = cheat
	cheating[seat] = cheat
	var member := _note_member(seat, who, sheet.name)
	span.chest_done = member.opened
	if cleared:
		span["cleared"] = true
		span["boss"] = boss_cleared
	if trusting:
		_spans.append(span)
		_persist()
		return
	# The input a newcomer's first frames carry is nothing.
	for k in OnlineDescent.INPUT_DELAY:
		_remote[seat][at + k] = 0
	span.known = at
	_advance(span)
	_spans.append(span)


## Writes down that the character of `who` sat in `seat` (once: a member who
## comes back is the same member), and returns the member.
func _note_member(seat: int, who: Dictionary, name: String) -> Dictionary:
	for m in members:
		if m.account == int(who.get("account", 0)) and m.slot == int(who.get("slot", -1)):
			m.seat = seat
			m.name = name
			return m
	var m := {"account": int(who.get("account", 0)), "slot": int(who.get("slot", -1)), "seat": seat, "name": name,
		"opened": false}
	members.append(m)
	return m


## Whether the dungeon is over: won, with every member's chest opened.
func chests_all_opened() -> bool:
	if not cleared:
		return false
	for m in members:
		if not m.opened:
			return false
	return true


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
	while _places[span.seat].has(span.placed):
		span.placed += 1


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
	# Where the player's own character stood (PartySession): the copy puts it there too.
	if parts.size() >= 8:
		var head := parts[7].split(":", true, 1)
		if head.size() == 2 and head[1] != "":
			var at := int(head[0])
			var entries := head[1].split(",")
			for k in entries.size():
				var xyf := entries[k].split("/")
				if xyf.size() == 3 and at + k >= span.placed:
					_places[span.seat][at + k] = Vector3i(int(xyf[0]), int(xyf[1]), int(xyf[2]))
	_advance(span)


## Player `from` is out of the dungeon after frame `last` (the host's count).
func left(from: int, last: int) -> void:
	var span := _span_of(from)
	if not valid or span.is_empty():
		return
	span.final = last
	if trusting:
		_open_forgotten_chest(span)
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
	# With everyone gone the copy stands where they left it: playing on would
	# play the empty seats' frames and call the dungeon lost.
	for k in (0 if done() else MAX_CATCH_UP):
		if not _can_play():
			_stalled += 1
			break
		_stalled = 0
		_play()
	_pay_when_reached()
	if saves != null and frame >= _next_check:
		_next_check = frame + CHECKPOINT_FRAMES
		_checkpoint()


func _can_play() -> bool:
	for span in _spans:
		if frame < span.from or (span.final >= 0 and frame >= span.final):
			continue
		if mini(span.known, span.placed) <= frame and _stalled < STALL_FRAMES:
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
	for s in DungeonRun.MAX_PARTY:
		if _places[s].has(frame):
			game.put(s, _places[s][frame])
		_places[s].erase(frame - 1)
	frame += 1
	for e in game.runner.events:
		if e.type == "room_cleared":
			_next_check = mini(_next_check, frame)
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
	# The seat is not sat in until the frame it starts at has been played.
	if span.cheating or frame <= span.from:
		return
	var xp: int = game.runner.xp_of(span.seat) - span.paid_xp
	if xp <= 0:
		return
	span.paid_xp += xp
	var who: Dictionary = span.who
	state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, xp, 0, state.xp_tenths(kingdom, who.account), state.renown_percent(kingdom, who.account)))


func _pay_gold(span: Dictionary, gold: int) -> void:
	if span.cheating or gold <= 0:
		return
	var who: Dictionary = span.who
	state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, 0, gold))


## A trusting referee: player `from` says what their game made so far: the XP
## of their kills (all of it, the referee pays the part not paid yet), the
## dungeon's gold and whether it is cleared. The gold is paid once, on a clear.
func report(from: int, kill_xp: int, gold: int, cleared: bool, boss := false, in_time := false) -> void:
	var span := _span_of(from)
	if not trusting or not valid or span.is_empty() or span.cheating:
		return
	span["boss"] = boss
	span["in_time"] = in_time
	if cleared and not self.cleared:
		self.cleared = true
		boss_cleared = boss
		_persist()
	var who: Dictionary = span.who
	var xp := maxi(kill_xp, 0) - int(span.paid_xp)
	if xp > 0:
		span.paid_xp += xp
		state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, xp, 0, state.xp_tenths(kingdom, who.account), state.renown_percent(kingdom, who.account)))
	span["cleared"] = cleared
	if cleared and gold > 0 and not span.get("gold_paid", false):
		span["gold_paid"] = true
		state.grant(who.account, func(v): DungeonRewards.grant(v, who.slot, 0, gold))


## Player `from` asks to break their end chest.
func chest(from: int, claimed_boss := false, claimed_xp := 0, claimed_boss_id: StringName = &"", claimed_in_time := false, claimed_clear_ticks := 0) -> void:
	var span := _span_of(from)
	if not valid or span.is_empty():
		# The player waits for an answer: never leave them hanging.
		_send.call(from, "CHEST|{}")
		return
	var side: int = span.seat
	var boss := claimed_boss
	var xp := maxi(claimed_xp, 0)
	span["boss_id"] = claimed_boss_id
	span["in_time"] = claimed_in_time
	if trusting:
		# The Deep's weekly board takes the time the player's game reports (on the owner's netcode: the host's clock).
		span["clear_ticks"] = maxi(claimed_clear_ticks, 0)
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
		span["boss_id"] = runner.boss_unit_id()
		span["in_time"] = runner.cleared_in_time()
		span["clear_ticks"] = runner.clear_ticks
	_pay_chest(span, xp, boss, from)


## A cleared dungeon's chest nobody opened (the player left or lost their
## connection first) is opened for them as they go, so it is never lost. A
## trusting referee only: a copying one has the game, which keeps the chest.
func _open_forgotten_chest(span: Dictionary) -> void:
	if span.cheating or span.chest_done or not span.get("cleared", false):
		return
	if span.get("boss", false) and StringName(span.get("boss_id", &"")) == &"":
		# Nobody said which boss it was: the seed knows (one boss per seed, the same everywhere).
		span["boss_id"] = _boss_of_seed()
	_pay_chest(span, -1, span.get("boss", false), -1)


## The unit id of the boss in this dungeon's boss room, from the seed (empty when there is none).
func _boss_of_seed() -> StringName:
	var map := run.make_map()
	if map == null:
		return &""
	for s in map.spawns:
		if s.rank == &"boss" and s.room == map.boss_room:
			return s.unit
	return &""


## Pays the chest of `span` into its account: `xp` (-1: what the chest is worth
## to the character in the account), the gear in the Armory. The answer goes to
## player `to` (-1: nobody, they are gone).
func _pay_chest(span: Dictionary, xp: int, boss: bool, to: int) -> void:
	var got := grant_chest(state, span.who.merged({"name": _names[span.seat]}), span.seat, {"level": run.level, "monster_level": run.monster_level,
		"seed": run.seed_value, "theme": run.theme.id,
		"kingdom": kingdom, "boss_id": span.get("boss_id", &""), "in_time": span.get("in_time", false), "clear_ticks": int(span.get("clear_ticks", 0))}, boss, xp)
	if got.opened.is_empty():
		# Nothing was paid (no character to pay): the chest stays unopened, it is
		# never marked as taken.
		if to >= 0:
			_send.call(to, "CHEST|{}")
		return
	span.chest_done = true
	if int(got.get("weekly", 0)) > 0 and kingdom != "":
		# This week's Depth cleared in time: the Kingdom's board takes the character's best time of the week.
		if state.kingdoms.post_time(kingdom, DeepRules.this_week(), str(_names[span.seat]), int(got.weekly), DeepRules.CONFIG.board_size):
			state._save()
	xp = got.xp
	span.paid_xp += xp if not trusting else 0
	_member_opened(span.who)
	if to < 0:
		return
	var opened: Dictionary = got.opened
	var sold := []
	if not opened.is_empty():
		for k in opened.loot.gear.size():
			if opened.loot.gear[k] in opened.result.sold:
				sold.append(k)
	_send.call(to, "CHEST|" + JSON.stringify({"xp": xp, "levels": maxi(int(got.levels), 0), "sold": sold,
		"gold": int(opened.result.gold) if not opened.is_empty() else 0, "boss": boss,
		"misses": int(opened.get("misses", 0)), "deep_first": bool(got.get("deep_first", false))}))


## Pays the end chest in seat `seat` into the vault of `who` ({account, slot}):
## the chest's XP (`xp`, -1: what it is worth to the character in the account)
## and its loot. `setup`: {level, monster_level, seed}, and `gear_level` when the
## monsters whose level sets the gear's tier are not `monster_level`'s (a land, a Survivor run). Returns {xp,
## levels, opened}. The account need not be online.
static func grant_chest(server_state: ServerState, who: Dictionary, seat: int, setup: Dictionary, boss: bool,
		xp := -1) -> Dictionary:
	var got := [{}, xp]
	server_state.grant(who.account, func(v):
		var slot := slot_of(v, who)
		if got[1] < 0:
			got[1] = XpRules.chest_xp(DungeonRewards.XP_CONFIG, setup.monster_level, setup.level,
					DungeonRewards.level_of(v, slot))
		var levels := DungeonRewards.grant(v, slot, got[1], 0, server_state.xp_tenths(str(setup.get("kingdom", "")), int(who.account)), server_state.renown_percent(str(setup.get("kingdom", "")), int(who.account)))
		var depth: int = DungeonRun.DEEP.depth_of(int(setup.monster_level)) if setup.has("theme") else 0
		var deep := {"depth": 0, "first": false, "weekly": 0}
		if depth > 0:
			# The Deep: the clear is written on the character (a Depth it has not opened pays as a plain boss floor).
			deep = DungeonRewards.deep_clear(v, slot, depth, bool(setup.get("in_time", false)), int(setup.get("seed", 0)),
				int(setup.get("week", DeepRules.this_week())), int(setup.get("clear_ticks", 0)))
		elif setup.has("theme"):
			DungeonRewards.record_clear(v, slot, setup.theme, setup.level)
		# The passive tree (Delver): the ranks the server keeps for this member in this Kingdom, never a device's.
		var perks := {}
		var code := str(setup.get("kingdom", ""))
		if code != "" and setup.has("theme"):
			perks = PassiveEffects.dungeon_perks(server_state.ranks_of(code, int(who.account)), deep.depth > 0)
		elif setup.has("perks"):
			# An Open World or Survivor chest: the keeper read the Kingdom's ranks on the server (Wanderer, Survivor).
			perks = setup.perks
		got[0] = {"levels": levels, "deep_first": deep.first, "weekly": deep.weekly, "opened": DungeonRewards.chest(v, slot, seat, setup.level, int(setup.get("gear_level", setup.monster_level)),
				setup.seed, boss, DungeonRewards.fighters_guarding(setup.get("theme", &""), setup.level),
				StringName(setup.get("boss_id", &"")), setup.get("boss_kills", []), bool(setup.get("survivors", false)),
				deep.depth, deep.first, perks)})
	if setup.has("theme"):
		# The dungeon's end chest is the run's pay: the dish the member was fed with is used up (Trades step 2).
		server_state.use_fed(str(setup.get("kingdom", "")), int(who.account))
	return {"xp": got[1], "levels": got[0].get("levels", 0), "opened": got[0].get("opened", {}), "deep_first": got[0].get("deep_first", false),
		"weekly": got[0].get("weekly", 0)}


## The slot of the vault `vault` that `who` ({slot, name}) plays: their slot, or
## the one with the character of their name when that slot has changed hands.
static func slot_of(vault: Dictionary, who: Dictionary) -> int:
	var slots: Array = vault.roster.get("slots", [])
	var slot := int(who.get("slot", -1))
	var name := str(who.get("name", ""))
	if slot >= 0 and slot < slots.size() and slots[slot] is Dictionary and (name == "" or str(slots[slot].get("name", "")) == name):
		return slot
	for k in slots.size():
		if slots[k] is Dictionary and name != "" and str(slots[k].get("name", "")) == name:
			return k
	return slot


## Writes down that the member of `who` has had their chest, and ends the dungeon
## when it was the last one.
func _member_opened(who: Dictionary) -> void:
	for m in members:
		if m.account == int(who.get("account", 0)) and m.slot == int(who.get("slot", -1)):
			m.opened = true
	if chests_all_opened():
		_forget()
	else:
		_persist()


## Keeps the live dungeon's record (members, won) with the game, when there is one.
func _persist() -> void:
	if saves == null or not trusting or not valid or over:
		return
	if _kept.is_empty():
		if not cleared:
			return
		# Won before a checkpoint reached the server: still kept, with no game to enter.
		if save_id == 0:
			save_id = saves.new_id()
		_kept = {"id": save_id, "setup": _setup, "names": _names, "frame": 0, "text": "", "credit": _credits()}
	_kept.members = members
	_kept.cleared = cleared
	_kept.boss = boss_cleared
	saves.put(_kept)


## A trusting referee: the game of player `from` at frame `at`, as text, and the
## XP of each seat's kills in it (`seat_xp`). Kept for the party to continue.
## "-" instead of a text: the dungeon is cleared or lost, nothing to continue.
func keep(from: int, at: int, seat_xp: Array, text: String) -> void:
	var span := _span_of(from)
	if saves == null or not trusting or not valid or span.is_empty() or span.cheating or over:
		return
	if text == "-":
		# Lost (a game that cleared the dungeon sends its game like any other).
		if not cleared:
			_forget()
		return
	if text.length() > MAX_KEPT_TEXT or at < MIN_SAVE_FRAMES:
		return
	if save_id == 0:
		save_id = saves.new_id()
	for k in _kept_xp.size():
		_kept_xp[k] = int(seat_xp[k]) if k < seat_xp.size() else 0
	_kept = {"id": save_id, "setup": _setup, "names": _names, "frame": at, "text": text, "credit": _credits()}
	_kept.members = members
	_kept.cleared = cleared
	_kept.boss = boss_cleared
	saves.put(_kept)


## The XP paid beyond what the kept game holds, per seat: the kills made after
## the checkpoint (what a seat's span has been paid, less the kills the
## checkpoint holds).
func _credits() -> Array:
	var out := _credit.duplicate()
	for span in _spans:
		out[span.seat] = maxi(int(span.paid_xp) - _kept_xp[span.seat], 0)
	return out


func _forget() -> void:
	over = true
	if save_id > 0:
		saves.remove(save_id)
		_kept = {}


## Keeps the game as a copying referee has it: the XP of its kills is paid
## first. Not when the dungeon is over, or hardly begun.
func _checkpoint() -> void:
	if saves == null or not valid or game == null or game.runner.finished or game.runner.failed or frame < MIN_SAVE_FRAMES:
		return
	for span in _spans:
		if span.final < 0:
			_pay_xp(span)
	if save_id == 0:
		save_id = saves.new_id()
	saves.put({"id": save_id, "setup": _setup, "names": _names, "frame": frame,
		"text": game.checkpoint(game.save()), "credit": [0, 0, 0, 0]})


## The descent is over for the server's referee (everyone left, or the room
## closed): a dungeon that was cleared or lost is not kept; one that is, is, as
## it stands, for the party to continue.
func retire() -> void:
	if saves == null or not valid:
		return
	if trusting:
		# A player who went after the clear has had their chest opened (and the
		# dungeon ends with the last one); the rest of it waits for the others.
		for span in _spans:
			_open_forgotten_chest(span)
		if not over and not _kept.is_empty():
			_kept.credit = _credits()
		_persist()
		return
	if game.runner.finished or game.runner.failed:
		_forget()
		return
	_checkpoint()


## Closes the Kingdom's live dungeon `entry` (a DungeonSaves entry) at the
## Gatekeeper: when it was won, every member who hasn't opened their chest gets it
## opened for them into their Armory (online or not), then it is dropped. Returns
## how many chests were paid. Nobody may be down there (the Gateway checks).
static func close_live(server_state: ServerState, kept_games: DungeonSaves, entry: Dictionary) -> int:
	var paid := 0
	if entry.get("cleared", false):
		var setup: Dictionary = entry.setup
		var rolled := {"level": int(setup.level), "monster_level": int(setup.monster_level),
			"seed": int(setup.seed), "theme": DungeonRun.THEMES[int(setup.theme)].id}
		for m in entry.get("members", []):
			# A deleted account has nobody to pay.
			if not m.opened and int(m.account) > 0 and server_state.accounts.accounts.has(int(m.account)):
				if not grant_chest(server_state, m, int(m.seat), rolled, bool(entry.get("boss", false))).opened.is_empty():
					paid += 1
	kept_games.remove(int(entry.id))
	return paid


## Whether this referee follows a kept game (the Gatekeeper doesn't offer it
## while the party is down there).
func keeps(id: int) -> bool:
	return save_id > 0 and save_id == id
