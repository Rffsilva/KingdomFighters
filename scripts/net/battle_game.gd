class_name BattleGame
extends RefCounted
## An online siege as one deterministic game the PartySession can save and step (docs/design/battles.md, Online lanes):
## the field's CombatSim, the players' fighters (one to three, each leading a lane) and the BattleRunner with the
## Kingdom's army, the gate and the attackers. It has the shape of WorldGame: every player's game builds the same one
## from the same setup, the same kit (the castle's effects the server sent) and the same characters, so it is the same
## everywhere (integers only). There is no late joining: the seats are fixed at the start, a player who leaves lies
## down at the frame their inputs end at (`get_up_at`) and their lane holds under its soldiers.
##
## Seat 0 is the player who pressed Defend (the middle lane), then the party in order (the left and right lanes). A
## seat with no player has no fighter: its lane keeps its sworn fighter (AI) or no leader. Fighter slot `k` of the
## sim is the k-th seated player; the soldiers and the attackers come after, as in a solo siege.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BATTLE: BattleConfig = preload("res://data/battles/battle_config.tres")
const SWORN_AI: AiProfile = preload("res://data/ai/versus.tres")
const SEATS := 3
## A run's `theme` in a descent setup that stands for a siege (the dungeons are the indexes of DungeonRun.THEMES, 101 is
## Survivors, 102 the Open World).
const SIEGE_KIND := 103
## Where a seat nobody sits in parks its fighter (pixels, party netcode).
const AWAY_PX := 9000

var battle: BattleConfig
var sim: CombatSim
var runner: BattleRunner
var seed_value := 1
var threat := 1
## "defend" or "attack" (the kit's `mode`; a kit with none is a defence, as every kit sent before attacks was).
var mode: StringName = BattleRunner.MODE_DEFEND
## A territory's defence (the kit's `outpost`, see outpost_of); empty for the castle's.
var outpost := {}
## Seat -> the fighter slot of its player, -1 for a seat nobody sits in.
var slot_of: Array[int] = [-1, -1, -1]
## Seat -> whether the player is still in the siege.
var seated: Array[bool] = [false, false, false]
## Tick -> [seat] of the players who are gone from that tick on. Not part of the saved state: a game that goes back
## plays them again.
var _gone := {}
var _gone_now: Array[int] = []
var events: Array[Dictionary] = []
## Party netcode (OwnerSession): this machine's seat (-1: the rollback netcode or a solo game).
var owner_own := -1
## The fighter objects the host last told about, by slot (a new object is a new soldier), and the note counter.
var _ids := {}
var _slot_ver := {}
var _slot_count := 0
var _order_notes: Array = []
var _order_sent := 0
var _order_sent_at := -1000
var _empty: FighterStats


## `sheets`: each seat's character (null leaves a seat empty). `kit`: what the server sent with the start (see
## ServerState.siege_kit): {army, gate, bonus, archers, sworn: [codes], walls, tower}; an attack adds mode: "attack" and defender: {race, threat,
## level, soldiers, leaders: [codes], walls, watchtower} (see defender_of). `config`: a siege config of
## its own (tests); the Kingdom's by default.
func _init(siege_seed: int, siege_threat: int, race: StringName, sheets: Array, kit: Dictionary, config: BattleConfig = null,
		own_seat := -1) -> void:
	battle = config if config != null else BATTLE
	seed_value = siege_seed
	threat = clampi(siege_threat, 1, battle.max_threat)
	var raw_outpost: Variant = kit.get("outpost", null)
	if raw_outpost is Dictionary and not raw_outpost.is_empty():
		threat = clampi(int(raw_outpost.get("threat", threat)), 1, battle.max_threat)
	sim = CombatSim.new(BattleRunner.sim_config(CONFIG, battle), seed_value)
	sim.cache_stats = true
	owner_own = own_seat
	var players: Array[int] = []
	var names: Array[String] = []
	var in_seat: Array = []
	for seat in SEATS:
		if seat < sheets.size() and sheets[seat] != null:
			var sheet: CharacterSheet = sheets[seat]
			names.append(sheet.name)
			var stats := WorldGame.stats_of(sheet)
			stats.replica = own_seat >= 0 and seat != own_seat
			slot_of[seat] = sim.add_fighter(stats, Vector2i.ZERO, 2)
			players.append(slot_of[seat])
			seated[seat] = true
			in_seat.append(true)
		elif own_seat >= 0:
			# Where the owner decides every seat has a fighter (the seats are the first slots): this one lies parked.
			slot_of[seat] = sim.add_fighter(_empty_seat(), Vector2i(AWAY_PX, AWAY_PX), 2)
			_stand_down(slot_of[seat])
			players.append(slot_of[seat])
			in_seat.append(false)
	mode = mode_of(kit)
	var defender := defender_of(kit) if mode == BattleRunner.MODE_ATTACK else {}
	outpost = outpost_of(kit, names) if mode == BattleRunner.MODE_DEFEND else {}
	var castle_names := names.duplicate()
	if outpost.has("governor_name"):
		castle_names.append(str(outpost.governor_name))
	runner = BattleRunner.new(battle, sim, seed_value, threat, kit_army(kit), players, race, castle_of(kit, castle_names), mode, defender,
		outpost, in_seat if own_seat >= 0 else [])
	threat = runner.threat
	if own_seat >= 0:
		seated = runner.seated
		sim.owner_net = true
		sim.owner_lead_ticks = OwnerSession.DEFAULT_LEAD
		sim.owner_host_fights = true
		sim.owner_host_target = runner.gate
	for i in range(SEATS, sim.fighters.size()):
		_ids[i] = sim.fighters[i].get_instance_id()


## The mode a kit asks for: attack when it says so, a defence otherwise.
static func mode_of(kit: Dictionary) -> StringName:
	return BattleRunner.MODE_ATTACK if str(kit.get("mode", "")) == "attack" else BattleRunner.MODE_DEFEND


## The defender's kit for the runner from an attack kit's `defender` ({race, threat, level, soldiers: {kind: n},
## leaders: [sworn codes], walls, watchtower}): the fields as sent, and the leaders built as AI fighters.
static func defender_of(kit: Dictionary) -> Dictionary:
	var raw: Variant = kit.get("defender", {})
	var d: Dictionary = raw if raw is Dictionary else {}
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var leaders: Array = []
	var codes: Variant = d.get("leaders", [])
	if codes is Array:
		for code in codes:
			if leaders.size() >= 3:
				break
			var sheet := CharacterSheet.from_code(str(code), rules)
			if sheet == null:
				continue
			var stats := WorldGame.stats_of(sheet)
			stats.ai = SWORN_AI
			leaders.append(stats)
	var out := {"race": str(d.get("race", "")), "walls": int(d.get("walls", 0)), "watchtower": int(d.get("watchtower", 0)),
		"leader_stats": leaders}
	if d.has("threat"):
		out["threat"] = int(d.threat)
	if d.has("level"):
		out["level"] = int(d.level)
	var soldiers: Variant = d.get("soldiers", null)
	if soldiers is Dictionary and not soldiers.is_empty():
		var mix := {}
		for kind in soldiers:
			mix[str(kind)] = int(soldiers[kind])
		out["soldiers"] = mix
	return out


## The outpost kit for the runner from a kit's `outpost` ({territory, threat, race, level, soldiers, fort, garrison,
## governor: a sworn fighter's code or ""}): the numbers as sent and the governor built as an AI leader (unless a player
## of this siege is that fighter). Empty when the kit has none: the castle's defence.
static func outpost_of(kit: Dictionary, player_names: Array[String] = []) -> Dictionary:
	var raw: Variant = kit.get("outpost", null)
	if not raw is Dictionary or raw.is_empty():
		return {}
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var governor: Array = []
	var governor_name := ""
	var code := str(raw.get("governor", ""))
	if code != "":
		var sheet := CharacterSheet.from_code(code, rules)
		if sheet != null:
			governor_name = sheet.name
		if sheet != null and not sheet.name in player_names:
			var stats := WorldGame.stats_of(sheet)
			stats.ai = SWORN_AI
			governor.append(stats)
	return {"governor_name": governor_name, "territory": int(raw.get("territory", -1)), "threat": int(raw.get("threat", 1)), "race": str(raw.get("race", "")),
		"level": int(raw.get("level", 0)), "soldiers": int(raw.get("soldiers", 0)), "fort": int(raw.get("fort", 0)),
		"garrison": int(raw.get("garrison", 0)), "governor_stats": governor}


static func kit_army(kit: Dictionary) -> Dictionary:
	var out := {}
	var army: Variant = kit.get("army", {})
	if army is Dictionary:
		for kind in army:
			out[str(kind)] = int(army[kind])
	return out


## The castle's part for the runner from a kit: the percentages and counts as sent, and the sworn fighters built as AI
## leaders (the ones whose names are not among the players').
static func castle_of(kit: Dictionary, player_names: Array[String]) -> Dictionary:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var list: Array = []
	var codes: Variant = kit.get("sworn", [])
	if codes is Array:
		for code in codes:
			var sheet := CharacterSheet.from_code(str(code), rules)
			if sheet == null or sheet.name in player_names:
				continue
			var stats := WorldGame.stats_of(sheet)
			stats.ai = SWORN_AI
			list.append(stats)
	return {"gate_percent": int(kit.get("gate", 100)), "level_bonus": int(kit.get("bonus", 0)),
		"wall_archers": int(kit.get("archers", 0)), "sworn": list, "kits": int(kit.get("kits", 0))}


## How many players the siege began with.
func player_count() -> int:
	return runner.players.size()


## The seat's index among the runner's players (its order and lane), -1 for an empty seat.
func player_index(seat: int) -> int:
	return runner.players.find(slot_of[seat]) if slot_of[seat] >= 0 else -1


## The lane the seat's player leads, -1 for an empty seat.
func lane_of(seat: int) -> int:
	var k := player_index(seat)
	return runner.player_lane[k] if k >= 0 else -1


## One tick: `inputs[seat]` is that seat's.
func step(inputs: Array[SimInput]) -> void:
	events.clear()
	_leavings()
	var by_slot: Array[SimInput] = []
	for k in runner.players.size():
		by_slot.append(SimInput.new())
	for seat in SEATS:
		if slot_of[seat] >= 0 and seat < inputs.size() and seated[seat]:
			by_slot[runner.players.find(slot_of[seat])] = inputs[seat]
	runner.step(by_slot)
	sim.step(by_slot)


## The player in `seat` is gone from tick `tick` on.
func get_up_at(tick: int, seat: int) -> void:
	if not _gone.has(tick):
		_gone[tick] = []
	if not seat in _gone[tick]:
		_gone[tick].append(seat)


func _leavings() -> void:
	if _gone.has(sim.tick):
		for seat in _gone[sim.tick]:
			if slot_of[seat] >= 0:
				seated[seat] = false
	# A player who is gone lies down for good: not a tombstone, so no one waits for them and nobody raises them.
	for seat in SEATS:
		if slot_of[seat] >= 0 and not seated[seat]:
			var f := sim.fighters[slot_of[seat]]
			f.health_milli = 0
			f.status = FighterState.Status.KO
			f.tombstone_hits_left = 0
			f.bones_ticks = 0


func is_seated(seat: int) -> bool:
	return seated[seat]


func place_of(seat: int) -> Vector3i:
	if slot_of[seat] < 0:
		return Vector3i.ZERO
	var f := sim.fighters[slot_of[seat]]
	return Vector3i(f.pos.x, f.pos.y, f.facing)


## Puts seat `seat`'s character where its own player's game had it (PartySession: a player's own character never
## rewinds).
func put(seat: int, place: Vector3i) -> void:
	if slot_of[seat] < 0:
		return
	var f := sim.fighters[slot_of[seat]]
	f.pos = Vector2i(place.x, place.y)
	f.facing = place.z


func step_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(sim.events)
	out.append_array(runner.events)
	out.append_array(events)
	return out


func save() -> Dictionary:
	return {"sim": sim.save_state(), "runner": runner.save(), "events": sim.events.duplicate(true),
		"seated": seated.duplicate()}


func load(state: Dictionary) -> void:
	sim.load_state(state.sim)
	runner.load(state.runner)
	seated.assign(state.seated)
	sim.events.clear()
	sim.events.append_array(state.get("events", []))


## Whether the siege is over for everybody (won or lost).
func over() -> bool:
	return runner.is_over()


## A number that is the same everywhere when the game's state is.
func checksum() -> int:
	return ("%s|%d|%s" % [sim.snapshot(), runner.checksum(), seated]).hash()


# --- The party where the owner decides (OwnerSession; docs/design/online-combat.md, docs/design/battles.md) ---
# The host decides what is shared: every soldier of both sides (its AI, its Health, what it does to another soldier),
# the lanes' goals, the gate, the orders taken, the clock, the waves, the end, the spoils and the losses. Each player's
# machine decides its own fighter and the hits it takes (a soldier's painted attack is played here from the host's
# start). An order a guest gives is a note to the host. The seats are fixed as in the rollback game: a siege cannot be
# joined once begun (WorldLink), but the game itself can seat a newcomer in a seat nobody held (`owner_join`).


## An empty seat's fighter: harmless, down, out of the way.
func _empty_seat() -> FighterStats:
	if _empty == null:
		_empty = WorldGame.BASE.duplicate()
		_empty.replica = true
		_empty.refill_on_ko = false
	return _empty


func _stand_down(slot: int) -> void:
	var f := sim.fighters[slot]
	f.health_milli = 0
	f.status = FighterState.Status.KO


## One tick, before the runner and the sim: this machine's own order. The host's runner takes it at its next step; a
## guest's goes to the host as a note (told again after a second if the host's state still shows another).
func owner_before_step(is_host: bool, own_seat: int, input: SimInput) -> void:
	events.clear()
	var o := input.order
	if o == BattleConfig.ORDER_NONE or own_seat < 0 or not seated[own_seat]:
		return
	var k := player_index(own_seat)
	if is_host:
		runner.give_order(k, o)
	elif o != runner.orders[k] and (o != _order_sent or sim.tick - _order_sent_at >= 60):
		_order_sent = o
		_order_sent_at = sim.tick
		_order_notes.append({"k": "order", "o": o})


## The host: nothing after the tick. A guest's gate is made whole again (the host decides its strength).
func owner_after_step(is_host: bool, _own_seat: int) -> void:
	if not is_host and not runner.is_over():
		runner.reset_gate()


## A number that changes when something the guests must hear about changed: the waves, the falls, the orders, the gate's
## strength in twentieths, who sits, the end.
func owner_world_signature() -> int:
	var r := runner
	var sig := r.kills * 7 + r._next * 3 + r._counted.size() * 5 + int(r.won) + 2 * int(r.lost) + 4 * int(r.final_push)
	sig = (sig * 5 + r.gate_milli * 20 / maxi(r.gate_max * 1000, 1)) & 0x3fffffff
	for k in r.orders.size():
		sig = (sig * 5 + r.orders[k] + 7 * int(r.seated[k])) & 0x3fffffff
	return sig


## What the host tells the guests: the runner's state (the clock, the waves, the orders, the gate, who fell) and, once the
## siege is over, the result every machine settles with.
func owner_world_state() -> Dictionary:
	return {"runner": runner.save(), "seated": seated.duplicate(), "result": runner.result() if runner.is_over() else {}}


## Takes the host's world state in. `seat_stats` is a Callable (seat) -> FighterStats (null for an unknown seat).
func owner_apply_world_state(w: Dictionary, own_seat: int, seat_stats: Callable) -> bool:
	owner_own = own_seat
	var sitting := {}
	for k in SEATS:
		if bool(w.seated[k]) and not seated[k]:
			var s: FighterStats = seat_stats.call(k)
			if s == null:
				return false
			sitting[k] = s
	for k in SEATS:
		if bool(w.seated[k]) == seated[k]:
			continue
		if w.seated[k]:
			_sit_owner(k, sitting[k])
		else:
			_lie_down(k)
	runner.load(w.runner)
	if not w.result.is_empty():
		runner.result_override = w.result
	return true


func _sit_owner(seat: int, stats: FighterStats) -> void:
	var s: FighterStats = stats.duplicate()
	s.replica = seat != owner_own
	s.team = BattleRunner.PLAYER_TEAM
	s.tombstone = true
	s.refill_on_ko = false
	var lane: int = runner.player_lane[seat]
	var spot: Vector2i = (runner.attack_spot_px(lane, 0) if runner.is_attack() else runner.hold_spot_px(lane, 0)) \
		- Vector2i(0, battle.rank_spacing_px * 2)
	sim.replace_fighter(slot_of[seat], s, spot, Facing.from_offset(0, (battle.gate_y_px if runner.is_attack() else battle.spawn_y_px) - spot.y))
	seated[seat] = true
	runner.down_ticks[seat] = 0


## A player who is gone lies down for good: not a tombstone, so no one waits for them and nobody raises them.
func _lie_down(seat: int) -> void:
	seated[seat] = false
	var f := sim.fighters[slot_of[seat]]
	f.health_milli = 0
	f.status = FighterState.Status.KO
	f.tombstone_hits_left = 0
	f.bones_ticks = 0
	runner.down_ticks[seat] = battle.tombstone_ticks


## The news of the game's own: this machine's order (guest), and each soldier the host made or replaced since the last
## time, with its recipe, so a guest can make it too.
func owner_drain_notes(is_host: bool) -> Array:
	var out: Array = _order_notes
	_order_notes = []
	for i in range(SEATS, sim.fighters.size()):
		var f := sim.fighters[i]
		var id := f.get_instance_id()
		if _ids.get(i, 0) == id:
			continue
		_ids[i] = id
		if not is_host:
			continue
		_slot_count += 1
		var recipe: Dictionary = runner.recipes.get(i, {})
		out.append({"k": "slot", "slot": i, "v": sim.tick * 8 + (_slot_count & 7), "recipe": recipe.duplicate(true),
			"x": f.pos.x / CombatSim.UNITS_PER_PX, "y": f.pos.y / CombatSim.UNITS_PER_PX, "facing": f.facing,
			"dormant": f.dormant, "ko": f.status == FighterState.Status.KO, "hp": f.health_milli})
	return out


## A note from another machine. Returns the fighter slots it made again (their old news is void), or null.
func owner_apply_note(from: int, n: Dictionary) -> Variant:
	if n.k == "order":
		if not sim.scripted_monsters and from >= 0 and from < SEATS and seated[from]:
			runner.give_order(from, int(n.o))
		return null
	if n.k != "slot":
		return null
	var slot: int = n.slot
	if _slot_ver.get(slot, -1) >= int(n.v):
		return [] as Array[int]
	_slot_ver[slot] = int(n.v)
	var stats: FighterStats = runner.stats_for(n.recipe) if not n.recipe.is_empty() else _empty_seat()
	while sim.fighters.size() < slot:
		var hole := sim.fighters[sim.add_fighter(_empty_seat(), Vector2i(AWAY_PX, AWAY_PX), 0)]
		hole.health_milli = 0
		hole.status = FighterState.Status.KO
		hole.dormant = true
		_ids[sim.fighters.size() - 1] = hole.get_instance_id()
	if sim.fighters.size() == slot:
		sim.add_fighter(stats, Vector2i(n.x, n.y), n.facing)
	else:
		sim.replace_fighter(slot, stats, Vector2i(n.x, n.y), n.facing)
	var f := sim.fighters[slot]
	f.dormant = n.dormant
	if n.ko:
		f.health_milli = 0
		f.status = FighterState.Status.KO
	else:
		f.health_milli = n.hp
	if n.recipe.is_empty():
		runner.recipes.erase(slot)
	else:
		runner.recipes[slot] = n.recipe
		if not runner.is_attack():
			runner._set_goal(f, runner.gate_front_px(int(n.recipe.lane)), -1)
	_ids[slot] = f.get_instance_id()
	return [slot] as Array[int]


## Seat `seat` is taken by `stats` from now on (a player who joined).
func owner_seat(seat: int, stats: FighterStats, own_seat: int) -> void:
	owner_own = own_seat
	_sit_owner(seat, stats)


func owner_unseat(seat: int) -> void:
	_lie_down(seat)


## The game as text for a player who joins (a game built from the same siege and the same seats, but for the newcomer's).
func owner_join_text() -> String:
	return StateCodec.pack({"sim": sim.save_state(), "runner": runner.save(), "seated": seated.duplicate()})


## Puts the host's game into this one; the soldiers it made since the start are made again from the runner's recipes.
func owner_join(text: String, own_seat: int, seat_stats: Callable) -> bool:
	owner_own = own_seat
	var blob := StateCodec.unpack(text)
	if blob.is_empty() or not blob.has("sim") or not blob.has("runner"):
		return false
	for k in SEATS:
		if bool(blob.seated[k]) and not seated[k]:
			var s: FighterStats = seat_stats.call(k)
			if s == null:
				return false
			_sit_owner(k, s)
	var saved: Dictionary = blob.sim
	var packed: Dictionary = StateCodec.fill(blob.runner, sim.rules, null)
	var recipes: Dictionary = packed.recipes
	var total: int = saved.fighters.size()
	for i in range(sim.fighters.size(), total):
		var stats: FighterStats = runner.stats_for(recipes[i]) if recipes.has(i) else _empty_seat()
		sim.add_fighter(stats, Vector2i.ZERO, 0)
	if sim.fighters.size() != total:
		return false
	runner.load(packed)
	sim.tick = saved.tick
	sim.rng_state = saved.rng_state
	sim.next_action_serial = saved.next_action_serial
	for i in total:
		var own: FighterStats = sim.fighters[i].stats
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
	for i in range(SEATS, sim.fighters.size()):
		_ids[i] = sim.fighters[i].get_instance_id()
	return true
