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


## `sheets`: each seat's character (null leaves a seat empty). `kit`: what the server sent with the start (see
## ServerState.siege_kit): {army, gate, bonus, archers, sworn: [codes], walls, tower}; an attack adds mode: "attack" and defender: {race, threat,
## level, soldiers, leaders: [codes], walls, watchtower} (see defender_of). `config`: a siege config of
## its own (tests); the Kingdom's by default.
func _init(siege_seed: int, siege_threat: int, race: StringName, sheets: Array, kit: Dictionary, config: BattleConfig = null) -> void:
	battle = config if config != null else BATTLE
	seed_value = siege_seed
	threat = clampi(siege_threat, 1, battle.max_threat)
	var raw_outpost: Variant = kit.get("outpost", null)
	if raw_outpost is Dictionary and not raw_outpost.is_empty():
		threat = clampi(int(raw_outpost.get("threat", threat)), 1, battle.max_threat)
	sim = CombatSim.new(BattleRunner.sim_config(CONFIG, battle), seed_value)
	sim.cache_stats = true
	var players: Array[int] = []
	var names: Array[String] = []
	for seat in SEATS:
		if seat < sheets.size() and sheets[seat] != null:
			var sheet: CharacterSheet = sheets[seat]
			names.append(sheet.name)
			slot_of[seat] = sim.add_fighter(WorldGame.stats_of(sheet), Vector2i.ZERO, 2)
			players.append(slot_of[seat])
			seated[seat] = true
	mode = mode_of(kit)
	var defender := defender_of(kit) if mode == BattleRunner.MODE_ATTACK else {}
	outpost = outpost_of(kit, names) if mode == BattleRunner.MODE_DEFEND else {}
	var castle_names := names.duplicate()
	if outpost.has("governor_name"):
		castle_names.append(str(outpost.governor_name))
	runner = BattleRunner.new(battle, sim, seed_value, threat, kit_army(kit), players, race, castle_of(kit, castle_names), mode, defender,
		outpost)
	threat = runner.threat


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
		"wall_archers": int(kit.get("archers", 0)), "sworn": list}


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
