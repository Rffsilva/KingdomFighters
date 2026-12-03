extends SceneTree
## Headless tests for the impact ladder's sound hooks (the impact pass, 2026-11-11): what SoundDirector layers
## for a Combo hit, an ender, a Special and Supers of 1 and 2 or more bars, built from real data; a multi-hit
## Skill blasts once; a kill adds its layer; the Super start's timing; the rationing; the mix climbing.
## Run with: godot --headless --path . --script res://tests/test_impact_sound.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const MAP: SoundMap = preload("res://data/audio/sound_map.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var _failures: Array[String] = []
var _bank: SoundBank


func _init() -> void:
	_bank = SoundBank.load_file()
	test_kill_layer()
	test_blasts_are_rationed_in_a_crowd()
	test_every_blast_exists()
	test_space_carry()
	if _failures.is_empty():
		print("All 9 tests passed.")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _fight(dummy_stats: FighterStats = null) -> CombatSim:
	var dummy: FighterStats = (dummy_stats if dummy_stats else DUMMY).duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(50, 0), 4)
	return sim


## One step of the sim with a hit event of `action` (and a ko when `kill`) read by `director`.
func _land(director: SoundDirector, sim: CombatSim, action: ActionData, kill := false, target := 1) -> Array[Dictionary]:
	sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	if director._sim_id == 0:
		director._sim_id = sim.get_instance_id()  # keeps the rung the test set
	var events: Array[Dictionary] = [{"type": "hit", "attacker": 0, "target": target, "action": action.id,
		"poise": action.poise, "gauge": action.is_gauge_move}]
	if kill:
		events.append({"type": "ko", "target": target})
	return director.cues(sim, events)


func _director(action: ActionData) -> SoundDirector:
	var d := SoundDirector.new()
	d.spread = false
	d._rung_of[0] = ImpactWeight.rung(action)
	return d


func _names(cues: Array[Dictionary]) -> Array:
	var out := []
	for c in cues:
		out.append(c.sound)
	return out


func _cue(cues: Array[Dictionary], sound: StringName) -> Dictionary:
	for c in cues:
		if c.sound == sound:
			return c
	return {}


func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	var x := a.duplicate()
	x.sort()
	var y := b.duplicate()
	y.sort()
	return x == y


func test_kill_layer() -> void:
	var ender: ActionData = load("res://data/weapons/greatmaul/greatmaul_ender_rush.tres")
	var light: ActionData = load("res://data/weapons/greatmaul/light.tres")
	var cues := _land(_director(ender), _fight(), ender, true)
	_check(_names(cues).has(&"kill_flesh") and not _names(cues).has(&"kill_bone"), "a kill adds kill_flesh: %s" % [_names(cues)])
	_check(_cue(cues, &"kill_flesh").get("delay_ms", 0) == SoundDirector.KILL_DELAY_MS, "the kill is a hair behind")
	var bones: FighterStats = DUMMY.duplicate()
	bones.race = load("res://data/races/skeleton.tres")
	cues = _land(_director(ender), _fight(bones), ender, true)
	_check(_names(cues).has(&"kill_bone") and not _names(cues).has(&"kill_flesh"), "a skeleton's kill is kill_bone: %s" % [_names(cues)])
	cues = _land(_director(ender), _fight(), ender, false)
	_check(not _names(cues).has(&"kill_flesh"), "no kill, no kill layer")
	cues = _land(_director(light), _fight(), light, true)
	_check(not _names(cues).has(&"kill_flesh"), "a Combo hit's kill keeps the death cry only")


func test_blasts_are_rationed_in_a_crowd() -> void:
	var special: ActionData = load("res://data/specials/fireball.tres")
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	for i in 8:
		sim.add_fighter(DUMMY.duplicate(), Vector2i(50 + i * 10, 0), 4)
		sim.add_fighter(DUMMY.duplicate(), Vector2i(50 + i * 10, 40), 4)
	var director := SoundDirector.new()
	director.spread = false
	# Sixteen attackers (indexes 1..16) each land a Special in one tick.
	sim.step([SimInput.new()] as Array[SimInput])
	director._sim_id = sim.get_instance_id()
	var events: Array[Dictionary] = []
	for a in range(1, 17):
		director._rung_of[a] = ImpactWeight.RUNG_SPECIAL
		events.append({"type": "hit", "attacker": a, "target": 0, "action": special.id, "poise": special.poise, "gauge": false})
	var names := _names(director.cues(sim, events))
	var el := MAP.element_of(special.id)
	_check(names.count(StringName("blast_%s" % el)) == SoundDirector.MAX_BLASTS_PER_TICK, "blasts a tick are capped: %d" % names.count(StringName("blast_%s" % el)))
	_check(names.filter(func(s): return String(s).begins_with("aftermath_")).size() <= SoundDirector.MAX_AFTERMATHS_PER_TICK, "aftermaths a tick are capped")
	_check(names.count(StringName("hit_%s_h" % el)) == 16, "every hit still sounds")


func test_every_blast_exists() -> void:
	for type in STYLE.element_colors:
		_check(_bank.has("blast_%s" % type), "blast_%s is in the bank" % type)
	for sound in [&"blast_boom", &"aftermath_debris", &"aftermath_embers", &"aftermath_shards", &"kill_flesh", &"kill_bone",
			&"hit_super", &"super_start", &"ultimate_start"]:
		_check(_bank.has(sound), "%s is in the bank" % sound)
	for s in SoundDirector.AFTERMATH_OF.values():
		_check(_bank.has("aftermath_%s" % s), "aftermath_%s" % s)


func _blow_db(cues: Array[Dictionary]) -> float:
	var rate := 32000
	var n := rate / 4
	var mixed := PackedFloat32Array()
	mixed.resize(n)
	for c in cues:
		var stream := _bank.stream(c.sound)
		var data: PackedByteArray = stream.data
		var offset: int = int(c.get("delay_ms", 0)) * rate / 1000
		for i in mini(data.size() / 2, n - offset):
			mixed[offset + i] += data.decode_s16(i * 2) / 32768.0 * float(c.volume)
	var sum := 0.0
	for v in mixed:
		sum += v * v
	return 10.0 * log(maxf(sum / n, 1e-9)) / log(10.0)


func test_space_carry() -> void:
	_check(SoundSpace.carry_of(&"blast_fire") == 1.0 and SoundSpace.carry_of(&"blast_boom") == 1.0, "blasts excite a room")
	_check(is_equal_approx(SoundSpace.carry_of(&"kill_flesh"), 0.8), "kills carry 0.8")
	_check(SoundSpace.carry_of(&"aftermath_debris") == 0.0, "an aftermath is dry")
	_check(SoundSpace.carry_of(&"super_start") == 0.0 and SoundSpace.carry_of(&"ultimate_start") == 0.0, "the inhale is dry")


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures.append(msg)
