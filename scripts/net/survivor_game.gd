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
func _init(sheets: Array, seed_value: int) -> void:
	_seed = seed_value
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = RUN_CONFIG.field_half_px
	config.arena_half_height = RUN_CONFIG.field_half_px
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
	run = SurvivorRun.new(RUN_CONFIG, sim, seed_value, slots, taken)


func _new_cards(sheet: CharacterSheet, seat: int) -> SurvivorCards:
	return SurvivorCards.new(sheet, RUN_CONFIG, _seed + 7919 * (seat + 1))


## The fighter a seat plays: what its cards gave, on the players' team.
func _stats_of(seat: int) -> FighterStats:
	var stats: FighterStats = cards[seat].stats()
	stats.replica = false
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
				run.pull_bonus[k] += RUN_CONFIG.magnet_step_px
			"heal":
				var f := sim.fighters[run.players[k]]
				if f.status != FighterState.Status.KO:
					sim.heal(f, f.max_health() * 10 * RUN_CONFIG.heal_percent)
			_:
				if cards[k].apply(card):
					run.set_player_stats(_stats_of(k), k)
		_dirty[k] = true
		run.card_picked(k)
		events.append({"type": "card", "seat": k, "card": card.title})


## Every seat with a run level to spend and no hand gets one.
func _deal_hands() -> void:
	for k in SEATS:
		if not run.seated[k] or run.waiting[k] <= 0 or not hands[k].is_empty() or cards[k] == null:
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
