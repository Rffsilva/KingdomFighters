class_name SurvivorGame
extends RefCounted
## An online Survivors party as one deterministic game the PartySession can
## save, load and step (docs/design/survivors.md, Online): the field's
## CombatSim with the four seats' fighters and the horde, the SurvivorRun that
## sends it, and every seated player's cards (SurvivorCards). It has the shape
## of DungeonGame: seats that players sit in and get up from at a
## given tick, a game that can be handed to a newcomer as text and kept as a
## checkpoint. Every player's game builds the same one from the same seed and
## the same characters (integers only).
##
## Fighter `seat` of the sim is the player of that seat; the horde comes after
## the four. The game never pauses for a run level: a seat with a card to pick
## has a hand of 3, and its player picks one with the `pick` of their input (a
## press, so the whole party's games choose alike) while the fight goes on.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const RUN_CONFIG: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
## A run's `theme` in a descent setup that stands for a Survivors party (the
## dungeons are the indexes of DungeonRun.THEMES; 100 was the retired wave Arena's).
const SURVIVOR_KIND := 101
## What a won run sends the server as its "rounds" (SURVIVE|...): the chest is a boss
## chest and its roll's seed is shifted by it.
const WON_ROUNDS := 3
const SEATS := DungeonRun.MAX_PARTY
const START_FACING := 2
## Pixels between two seats at the start, in a row across the field's middle.
const START_STEP := 70
## Where an empty seat's fighter waits (far outside the field, replica, harmless).
const AWAY_PX := 8000
## How long a hand may wait before its first card is picked for the player.
const PICK_TICKS := 900

var sim: CombatSim
var run: SurvivorRun
## Frames this game was stepped (sim.tick stands still while the cards are up):
## the seats' arrivals and departures are scheduled on it.
var frame := 0
## Per seat: ticks left before the hand picks its first card.
var pick_left: Array[int] = []
## Each seat's cards and the hand it chooses from now (empty: none).
var cards: Array = []
var hands: Array = []
## Where a newcomer appears when nobody stands (a saved game's rally spot).
var rally := Vector2i(-1, -1)
## Events of this game's own (a card picked) for the scene.
var events: Array[Dictionary] = []
var _seed := 1
## The run's numbers (RUN_CONFIG; a test may give a shorter run).
var cfg: SurvivorConfig
## `run` under the name OwnerSession knows a game's runner by.
var runner: SurvivorRun
## Party netcode (OwnerSession): this machine's seat (-1: the rollback netcode or a solo game), whether a hand holds the
## fight as it does in the rollback party (Ricardo, 2026-11-04: nobody's fight moves while any seated player holds a
## hand, 15 seconds at most; each machine pauses itself when it hears of a hand), and the shape of the world state.
var owner_own := -1
var owner_pause := true
var owner_light_states := true
var _hand_open: Array[bool] = [false, false, false, false]
var _hand_ver := {}
var _hand_serial := 0
var _hand_told := false
var _slot_ver := {}
var _card_notes: Array = []
var _card_serial := 0
var _card_ver := {}
var _empty: Array[FighterStats] = []
## Per seat: the cards' state changed since it was last saved or loaded, the
## data and unique number of the state saved last, and the number of the state
## the live cards equal while they are not dirty (this machine's own numbers:
## they only tell a saved state from the one the game holds).
var _dirty: Array[bool] = []
var _saved_data: Array[Dictionary] = []
var _saved_id: Array[int] = []
var _cur_id: Array[int] = []
var _next_id := 1
## Tick -> {seat: CharacterSheet} of the players who sit down at that tick, and
## tick -> [seat] of the ones who get up. Not part of the saved state: a game
## that goes back plays them again.
var _sits := {}
var _gets_up := {}


## `sheets`: each player's character in party order (they take the first
## seats); fewer than 4 leaves seats empty.
func _init(sheets: Array, seed_value: int, own_seat := -1, run_config: SurvivorConfig = null) -> void:
	_seed = seed_value
	owner_own = own_seat
	cfg = run_config if run_config != null else RUN_CONFIG
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = cfg.field_half_px
	config.arena_half_height = cfg.field_half_px
	sim = CombatSim.new(config, seed_value)
	sim.cache_stats = true
	var slots: Array[int] = []
	var taken: Array[bool] = []
	for i in SEATS:
		_empty.append(_empty_seat())
		cards.append(null)
		hands.append([])
		pick_left.append(0)
		_dirty.append(true)
		_saved_data.append({})
		_saved_id.append(0)
		_cur_id.append(0)
		if i < sheets.size() and sheets[i] != null:
			cards[i] = _new_cards(sheets[i], i)
			slots.append(sim.add_fighter(_stats_of(i), _start_of(i, sheets.size()), START_FACING))
			taken.append(true)
		else:
			slots.append(sim.add_fighter(_empty[i], _away(), START_FACING))
			taken.append(false)
	run = SurvivorRun.new(cfg, sim, seed_value, slots, taken)
	runner = run


func _new_cards(sheet: CharacterSheet, seat: int) -> SurvivorCards:
	return SurvivorCards.new(sheet, cfg, _seed + 7919 * (seat + 1))


## The fighter a seat plays: what its cards gave, on the players' team.
func _stats_of(seat: int) -> FighterStats:
	var stats: FighterStats = cards[seat].stats()
	stats.replica = owner_own >= 0 and seat != owner_own
	stats.refill_on_ko = false
	stats.team = SurvivorRun.PLAYER_TEAM
	return stats


## The place of player `i` of `n` at the start: a row across the middle.
static func _start_of(i: int, n: int) -> Vector2i:
	return Vector2i((2 * i - (n - 1)) * START_STEP / 2, 0)


## Stats for a seat nobody sits in: harmless, on the players' team.
func _empty_seat() -> FighterStats:
	var stats := BASE.duplicate()
	stats.replica = true
	stats.refill_on_ko = false
	stats.team = SurvivorRun.PLAYER_TEAM
	return stats


func _away() -> Vector2i:
	return Vector2i(AWAY_PX, AWAY_PX)


## One tick: `inputs[i]` is seat i's.
func step(inputs: Array[SimInput]) -> void:
	events.clear()
	_seat_changes()
	_pick_cards(inputs)
	_time_out_hands()
	if waiting_for_cards():
		# The fight waits for the hands: nothing moves, nothing is reported twice.
		sim.events.clear()
		run.events.clear()
		_deal_hands()
		frame += 1
		return
	run.step()
	_deal_hands()
	sim.step(inputs)
	frame += 1


## Whether the fight waits for a hand to be picked.
func waiting_for_cards() -> bool:
	if owner_own >= 0:
		return owner_paused()
	for k in SEATS:
		if run.seated[k] and not hands[k].is_empty():
			return true
	return false


## A hand that waited PICK_TICKS picks its first card.
func _time_out_hands() -> void:
	var inputs: Array[SimInput] = []
	var any := false
	for k in SEATS:
		var input := SimInput.new()
		if run.seated[k] and not hands[k].is_empty():
			pick_left[k] -= 1
			if pick_left[k] <= 0:
				input.pick = 1
				any = true
		inputs.append(input)
	if any:
		_pick_cards(inputs)


## Where seat `seat`'s character stands and faces: (x, y in sim units, facing).
func place_of(seat: int) -> Vector3i:
	var f := sim.fighters[run.players[seat]]
	return Vector3i(f.pos.x, f.pos.y, f.facing)


## Puts seat `seat`'s character where its own player's game had it
## (PartySession: a player's own character never rewinds).
func put(seat: int, place: Vector3i) -> void:
	var f := sim.fighters[run.players[seat]]
	f.pos = Vector2i(place.x, place.y)
	f.facing = place.z


## What the last step made: the sim's events, the run's and this game's own.
func step_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(sim.events)
	out.append_array(run.events)
	out.append_array(events)
	return out


## Whether the run is over for everybody (won or the party fell).
func over() -> bool:
	return run.won or run.fell


## Whether somebody sits in `seat`.
func is_seated(seat: int) -> bool:
	return run.seated[seat]


## The seats' fighter slots somebody sits in.
func seated_players() -> Array[int]:
	var out: Array[int] = []
	for k in SEATS:
		if run.seated[k]:
			out.append(run.players[k])
	return out


## The Character XP a seated player earned so far: the kills' XP shared by the party.
func seat_xp() -> int:
	return run.xp / run.party_size()


# --- Cards ---

## A seat's player picked card `input.pick` of their hand.
func _pick_cards(inputs: Array[SimInput]) -> void:
	for k in SEATS:
		if not run.seated[k] or hands[k].is_empty() or k >= inputs.size() or inputs[k] == null:
			continue
		var pick := inputs[k].pick
		if pick < 1 or pick > hands[k].size():
			continue
		var card: Dictionary = hands[k][pick - 1]
		hands[k] = []
		match card.kind:
			"magnet":
				run.pull_bonus[k] += cfg.magnet_step_px
			"heal":
				var f := sim.fighters[run.players[k]]
				if f.status != FighterState.Status.KO:
					sim.heal(f, f.max_health() * 10 * cfg.heal_percent)
			_:
				if cards[k].apply(card):
					run.set_player_stats(_stats_of(k), k)
		_dirty[k] = true
		run.card_picked(k)
		events.append({"type": "card", "seat": k, "card": card.title})
		if owner_own == k:
			_card_serial += 1
			_card_notes.append({"k": "card", "seat": k, "v": _card_serial, "data": cards[k].save(), "pull": run.pull_bonus[k]})


## Every seat with a run level to spend and no hand gets one.
func _deal_hands(only := -1) -> void:
	for k in SEATS:
		if (only >= 0 and k != only) or not run.seated[k] or run.waiting[k] <= 0 or not hands[k].is_empty() or cards[k] == null:
			continue
		var f := sim.fighters[run.players[k]]
		var hand: Array = cards[k].draw(run.pull_bonus[k], f.health_milli * 100 / maxi(f.max_health() * 1000, 1))
		_dirty[k] = true
		if hand.is_empty():
			run.card_picked(k)
		else:
			hands[k] = hand
			pick_left[k] = PICK_TICKS


# --- What the PartySession needs ---

func save() -> Dictionary:
	var card_states: Array = []
	for k in SEATS:
		if cards[k] == null:
			card_states.append({})
			continue
		if _dirty[k]:
			_saved_data[k] = cards[k].save()
			_saved_id[k] = _next_id
			_next_id += 1
			_dirty[k] = false
			_cur_id[k] = _saved_id[k]
		card_states.append({"id": _saved_id[k], "data": _saved_data[k]})
	var hand_states: Array = []
	for k in SEATS:
		var one: Array = []
		for c in hands[k]:
			one.append(SurvivorCards.card_to_dict(c))
		hand_states.append(one)
	return {"sim": sim.save_state(), "run": run.save(), "cards": card_states, "hands": hand_states,
		"frame": frame, "pick_left": pick_left.duplicate()}


func load(state: Dictionary) -> void:
	sim.load_state(state.sim)
	_load_waits(state)
	run.load(state.run)
	for k in SEATS:
		var one: Dictionary = state.cards[k]
		if one.is_empty() or not run.seated[k]:
			if cards[k] != null or sim.fighters[run.players[k]].stats != _empty[k]:
				sim.fighters[run.players[k]].stats = _empty[k]
			cards[k] = null
		elif cards[k] == null or _dirty[k] or one.id != _cur_id[k]:
			if cards[k] == null:
				cards[k] = _new_cards(CharacterSheet.from_dict(one.data.sheet), k)
			cards[k].load(one.data)
			_cur_id[k] = one.id
			_saved_id[k] = one.id
			_saved_data[k] = one.data
			_dirty[k] = false
			sim.fighters[run.players[k]].stats = _stats_of(k)
		hands[k] = state.hands[k].map(func(d): return SurvivorCards.card_from_dict(d))
	_restat_monsters()
	events.clear()


## The frame count and the hands' timers (a state from before them: the tick).
func _load_waits(state: Dictionary) -> void:
	frame = int(state.get("frame", state.sim.tick))
	var left: Array = state.get("pick_left", [])
	for k in SEATS:
		pick_left[k] = int(left[k]) if k < left.size() else PICK_TICKS


## The horde's slots take the stats their recipes describe (a slot reused
## after the saved frame held another monster then).
func _restat_monsters() -> void:
	for i in range(SEATS, sim.fighters.size()):
		if run.recipes.has(i):
			var want := run.stats_for(run.recipes[i])
			if sim.fighters[i].stats != want:
				sim.fighters[i].stats = want


## A number that is the same everywhere when the game's state is.
func checksum() -> int:
	var parts := "%s|%d|%d" % [sim.snapshot(), run.checksum(), frame]
	for k in SEATS:
		if cards[k] != null:
			parts += "|%d:%d:%d:%d" % [cards[k].rng.state, cards[k].empowered.hash(), hands[k].size(), cards[k].sheet.stats.hash()]
	return parts.hash()


# --- Players who sit down and get up ---

## The player `sheet` sits in `seat` from tick `tick` on.
func sit_at(tick: int, seat: int, sheet: CharacterSheet) -> void:
	if not _sits.has(tick):
		_sits[tick] = {}
	_sits[tick][seat] = sheet


## Takes back `seat`'s arrival at `tick` (it didn't happen after all).
func cancel_sit(tick: int, seat: int) -> void:
	if _sits.has(tick):
		_sits[tick].erase(seat)


## The player in `seat` is gone from tick `tick` on.
func get_up_at(tick: int, seat: int) -> void:
	if not _gets_up.has(tick):
		_gets_up[tick] = []
	if not seat in _gets_up[tick]:
		_gets_up[tick].append(seat)


## Applies what is due at this tick: the ones leaving first, then the ones
## arriving, each in seat order, so every game does the same.
func _seat_changes() -> void:
	var tick := frame
	if _gets_up.has(tick):
		var seats: Array = _gets_up[tick]
		seats.sort()
		for seat in seats:
			_vacate(seat)
	if _sits.has(tick):
		var seats: Array = _sits[tick].keys()
		seats.sort()
		for seat in seats:
			_sit(seat, _sits[tick][seat])


func _vacate(seat: int) -> void:
	var fighter := sim.fighters[run.players[seat]]
	var blank := FighterState.new(_empty[seat], sim.rules)
	blank.pos = _away() * CombatSim.UNITS_PER_PX
	blank.facing = START_FACING
	StateUtil.write(fighter, StateUtil.read(blank))
	fighter.stats = _empty[seat]
	run.seated[seat] = false
	run.waiting[seat] = 0
	cards[seat] = null
	hands[seat] = []
	_hand_open[seat] = false
	_dirty[seat] = true


func _sit(seat: int, sheet: CharacterSheet) -> void:
	var fighter := sim.fighters[run.players[seat]]
	cards[seat] = _new_cards(sheet, seat)
	var fresh := FighterState.new(_stats_of(seat), sim.rules)
	fresh.pos = _arrival(seat) * CombatSim.UNITS_PER_PX
	fresh.facing = START_FACING
	StateUtil.write(fighter, StateUtil.read(fresh))
	fighter.stats = fresh.stats
	run.seated[seat] = true
	run.waiting[seat] = 0
	run.pull_bonus[seat] = 0
	hands[seat] = []
	_dirty[seat] = true


## Where a newcomer in `seat` appears: beside the first fighter still standing,
## else in the middle of the field.
func _arrival(seat: int) -> Vector2i:
	for p in seated_players():
		if p != run.players[seat] and sim.fighters[p].status != FighterState.Status.KO:
			return sim.fighters[p].pos / CombatSim.UNITS_PER_PX + Vector2i(START_STEP * (seat + 1) / 2, 0)
	if rally.x >= 0:
		return rally
	return Vector2i.ZERO


# --- Handing the game to a newcomer ---

## The saved state `saved` (what `save()` made) as text for a player who joins.
func pack(saved: Dictionary) -> String:
	return StateCodec.pack(saved)


## The game as it stands, as text to keep (a saved run the party can
## continue): like `pack`, marked as a checkpoint, with the spot the party
## stood at so the ones who come back start there.
func checkpoint(saved: Dictionary) -> String:
	var blob := saved.duplicate()
	blob["checkpoint"] = true
	blob["rally"] = party_spot()
	return StateCodec.pack(blob)


## Where the first fighter in a seat who still stands is now (pixels), or (-1, -1).
func party_spot() -> Vector2i:
	for p in seated_players():
		if sim.fighters[p].status != FighterState.Status.KO:
			return sim.fighters[p].pos / CombatSim.UNITS_PER_PX
	return Vector2i(-1, -1)


## Puts the game of `text` (from `pack`) into this one, which was built from the
## same setup: the horde is made again from the run's recipes. Returns false
## when the text doesn't fit.
func unpack(text: String) -> bool:
	var blob := StateCodec.unpack(text)
	if blob.is_empty() or not blob.has("sim") or not blob.has("run"):
		return false
	var saved: Dictionary = blob.sim
	var run_state: Dictionary = StateCodec.fill(blob.run, sim.rules, null)
	run.load(run_state)
	var total: int = saved.fighters.size()
	for i in range(sim.fighters.size(), total):
		if not run.recipes.has(i):
			return false
		sim.add_fighter(run.stats_for(run.recipes[i]), Vector2i.ZERO, 0)
	if sim.fighters.size() != total:
		return false
	for k in SEATS:
		var one: Dictionary = blob.cards[k]
		if one.is_empty() or not run.seated[k]:
			cards[k] = null
		else:
			var data: Dictionary = StateCodec.fill(one.data, sim.rules, null)
			cards[k] = _new_cards(CharacterSheet.from_dict(data.sheet), k)
			cards[k].load(data)
		hands[k] = blob.hands[k].map(func(d): return SurvivorCards.card_from_dict(StateCodec.fill(d, sim.rules, null)))
		_dirty[k] = true
	sim.tick = saved.tick
	_load_waits(blob)
	sim.rng_state = saved.rng_state
	sim.next_action_serial = saved.next_action_serial
	for i in total:
		var own: FighterStats = sim.fighters[i].stats
		if i < SEATS:
			own = _stats_of(i) if cards[i] != null else _empty[i]
			sim.fighters[i].stats = own
		StateCodec.write(sim.fighters[i], StateCodec.fill(saved.fighters[i], sim.rules, own))
	sim.projectiles.clear()
	for entry in saved.projectiles:
		var p := ProjectileState.new()
		StateCodec.write(p, StateCodec.fill(entry, sim.rules, null))
		sim.projectiles.append(p)
	sim.pickups.clear()
	for entry in saved.pickups:
		var p := PickupState.new()
		StateCodec.write(p, StateCodec.fill(entry, sim.rules, null))
		sim.pickups.append(p)
	sim.gold = saved.gold
	sim.events.clear()
	if blob.get("checkpoint", false):
		# A kept game: whoever sat in it is gone, the ones who come back sit down again.
		for seat in SEATS:
			if run.seated[seat]:
				_vacate(seat)
		rally = blob.get("rally", Vector2i(-1, -1))
	return true


# --- The party where the owner decides (OwnerSession; docs/design/online-combat.md, docs/design/survivors.md) ---
# The host decides what is shared: the horde (spawns, AI, Health), the shards on the ground, the clock, the run levels,
# the act's bosses, the end. Each player's machine decides its own fighter, the hits it takes, its own hand of cards and
# the card it picks. A hand holds the party as it does in the rollback one (Ricardo, 2026-11-04): a machine whose player
# holds a hand tells the others (a note), and every machine stands still while any seated player holds one; a hand left
# alone 15 seconds (`PICK_TICKS`) picks its first card, and a player who leaves frees the seat and with it the hold. The
# monsters' spawns and the shards that drop travel as notes (reliable, small); the counters and the act as a light world
# state; the recipes of every monster as the whole one.

## Where a slot waits that a guest made only to keep the numbers of the host's.
const PLACEHOLDER_AT := Vector2i(90000, 90000)


## One tick, before the runner and the sim: this machine's own hand (a pick, the wait, a new hand).
func owner_before_step(_is_host: bool, own_seat: int, input: SimInput) -> void:
	events.clear()
	if own_seat < 0 or not run.seated[own_seat] or cards[own_seat] == null:
		_hand_note(own_seat, false)
		return
	var picks: Array[SimInput] = []
	for k in SEATS:
		picks.append(input if k == own_seat else null)
	if not hands[own_seat].is_empty():
		pick_left[own_seat] -= 1
		if pick_left[own_seat] <= 0 and input.pick < 1:
			var timed := SimInput.new()
			timed.pick = 1
			picks[own_seat] = timed
	_pick_cards(picks)
	_deal_hands(own_seat)
	_hand_note(own_seat, not hands[own_seat].is_empty())


## Tells the others when this player's hand opens or closes (they pause while it is open).
func _hand_note(seat: int, open: bool) -> void:
	if open == _hand_told:
		return
	_hand_told = open
	_hand_serial += 1
	_card_notes.append({"k": "hand", "seat": seat, "open": open, "v": _hand_serial})


## Whether the fight stands still on this machine: a seated player holds a hand (this one's own, or one it was told of).
func owner_paused() -> bool:
	if not owner_pause:
		return false
	for k in SEATS:
		if not run.seated[k]:
			continue
		if k == owner_own:
			if not hands[k].is_empty():
				return true
		elif _hand_open[k]:
			return true
	return false


func owner_after_step(_is_host: bool, _own_seat: int) -> void:
	pass


## A number that changes when something the guests must hear about changed: not the counters (they ride the beat).
func owner_world_signature() -> int:
	var sig := 1
	for k in SEATS:
		sig = (sig * 3 + (1 if run.seated[k] else 0)) & 0x3fffffff
	return (sig * 31 + run.run_level * 7 + run.act * 3 + run.bosses_killed * 5 + (1 if run.won else 0) + (2 if run.fell else 0)) & 0x3fffffff


## What the host tells the guests: the run's counters and who sits (light), and with `full` every monster's recipe and
## the shards on the ground.
func owner_world_state(full := true) -> Dictionary:
	var w := {"run": {"tick": run.tick, "act": run.act, "kills": run.kills, "shards": run.shards, "run_level": run.run_level,
		"xp": run.xp, "bosses_killed": run.bosses_killed, "boss_kills": run.boss_kills.duplicate(), "top_level": run.top_level,
		"won": run.won, "fell": run.fell, "last_boss": run.last_boss, "rng": run._rng, "base_level": run._base_level},
		"seated": run.seated.duplicate(), "full": full}
	if full:
		w["recipes"] = run.recipes.duplicate(true)
		w["ko_at"] = run._ko_at.duplicate()
		w["counted"] = run._counted.duplicate()
		w["shard_pos"] = run.shard_pos.duplicate()
		w["shard_value"] = run.shard_value.duplicate()
	return w


## Takes the host's world state in. `seat_stats` is a Callable (seat) -> CharacterSheet. False when it does not fit.
func owner_apply_world_state(w: Dictionary, own_seat: int, seat_stats: Callable) -> bool:
	owner_own = own_seat
	var sheets := {}
	for k in SEATS:
		if w.seated[k] and not run.seated[k]:
			var sheet: CharacterSheet = seat_stats.call(k)
			if sheet == null:
				return false
			sheets[k] = sheet
	for k in SEATS:
		var sits: bool = w.seated[k]
		if sits == run.seated[k]:
			continue
		if sits:
			_sit(k, sheets[k])
		else:
			_vacate(k)
	var r: Dictionary = w.run
	var gained: int = int(r.run_level) - run.run_level
	if gained > 0 and own_seat >= 0 and run.seated[own_seat]:
		run.waiting[own_seat] += gained
	run.tick = r.tick
	run.act = r.act
	run.kills = r.kills
	run.shards = r.shards
	run.run_level = r.run_level
	run.xp = r.xp
	run.bosses_killed = r.bosses_killed
	run.boss_kills.assign(r.boss_kills)
	run.top_level = r.top_level
	run.won = r.won
	run.fell = r.fell
	run.last_boss = r.last_boss
	run._rng = r.rng
	run._base_level = r.base_level
	if w.get("full", false):
		run.recipes = w.recipes.duplicate(true)
		run._ko_at = w.ko_at.duplicate()
		run._counted = w.counted.duplicate()
		run.shard_pos.assign(w.shard_pos)
		run.shard_value.assign(w.shard_value)
	for e in w.get("events", []):
		if e.type == "revive" and e.seat == own_seat:
			_stand_up_own(own_seat)
	return true


## The act's end: this player's fallen fighter gets up beside a teammate who stands (the host's `_revive_fallen`).
func _stand_up_own(seat: int) -> void:
	var f := sim.fighters[run.players[seat]]
	if f.status != FighterState.Status.KO:
		return
	var mate := run.nearest_player(f.pos)
	var at := sim.fighters[mate].pos / CombatSim.UNITS_PER_PX + Vector2i(60 * (seat + 1), 0) if mate != run.players[seat] else Vector2i.ZERO
	sim.replace_fighter(run.players[seat], f.stats, at, f.facing)


## What this machine tells the others now: the host's spawns and shards, anybody's card pick.
func owner_drain_notes(is_host: bool) -> Array:
	var out: Array = []
	if is_host:
		out.append_array(run.spawn_log)
		out.append_array(run.shard_log)
	run.spawn_log.clear()
	run.shard_log.clear()
	out.append_array(_card_notes)
	_card_notes = []
	return out


## A note from another machine. Returns the fighter slots it made again (their old news is void), or null.
func owner_apply_note(from: int, n: Dictionary) -> Variant:
	match n.k:
		"spawn":
			return _apply_spawn(n)
		"shard":
			run.log_party = false
			run._drop_shard(Vector2i(n.x, n.y), n.v)
			run.log_party = true
		"card":
			_apply_card(from, n)
		"hand":
			if n.seat == from and n.seat != owner_own and _hand_ver.get(from, 0) < int(n.v):
				_hand_ver[from] = int(n.v)
				_hand_open[from] = n.open
	return null


func _apply_spawn(n: Dictionary) -> Array[int]:
	var slot: int = n.slot
	if _slot_ver.get(slot, -1) >= int(n.v):
		return [] as Array[int]
	_slot_ver[slot] = int(n.v)
	var stats := run.stats_for(n.recipe)
	while sim.fighters.size() < slot:
		var hole := sim.fighters[sim.add_fighter(stats, PLACEHOLDER_AT, 0)]
		hole.health_milli = 0
		hole.status = FighterState.Status.KO
		hole.dormant = true
	if sim.fighters.size() == slot:
		sim.add_fighter(stats, Vector2i(n.x, n.y), n.facing)
	else:
		sim.replace_fighter(slot, stats, Vector2i(n.x, n.y), n.facing)
	sim.fighters[slot].dormant = false
	run.recipes[slot] = n.recipe
	run._counted.erase(slot)
	run._ko_at.erase(slot)
	run.top_level = maxi(run.top_level, int(n.recipe.level))
	return [slot] as Array[int]


## Another player's card pick: their picture here has the same cards (Health, Skills, Magnet for the host's shards).
func _apply_card(from: int, n: Dictionary) -> void:
	var seat: int = n.seat
	if seat != from or seat == owner_own or not run.seated[seat] or cards[seat] == null:
		return
	if _card_ver.get(seat, 0) >= int(n.v):
		return
	_card_ver[seat] = int(n.v)
	cards[seat].load(n.data)
	run.pull_bonus[seat] = n.pull
	var f := sim.fighters[run.players[seat]]
	f.stats = _stats_of(seat)
	_dirty[seat] = true


## Seat `seat` is taken by `sheet` from now on (a player who joined).
func owner_seat(seat: int, sheet: CharacterSheet, own_seat: int) -> void:
	owner_own = own_seat
	_sit(seat, sheet)


func owner_unseat(seat: int) -> void:
	_vacate(seat)


## The game as text for a player who joins.
func owner_join_text() -> String:
	return pack(save())


## Puts the host's game into this one (built from the same setup); `own_seat` is this machine's.
func owner_join(text: String, own_seat: int, _seat_stats: Callable) -> bool:
	owner_own = own_seat
	return unpack(text)
