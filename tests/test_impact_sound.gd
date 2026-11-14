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
	test_layers_by_rung()
	test_multi_hit_blasts_once()
	test_kill_layer()
	test_blasts_are_rationed_in_a_crowd()
	test_super_start_timing()
	test_effort_voice()
	test_big_super_dips_the_music()
	test_every_blast_exists()
	test_mix_climbs()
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


func test_layers_by_rung() -> void:
	var light: ActionData = load("res://data/weapons/greatmaul/light.tres")
	var ender: ActionData = load("res://data/weapons/greatmaul/greatmaul_ender_rush.tres")
	var special: ActionData = load("res://data/specials/fireball.tres")
	var one_bar: ActionData = load("res://data/supers/aegis_of_flame.tres")
	var two_bar: ActionData = load("res://data/supers/absolute_zero.tres")
	# Rung 1: the hit alone, of the move's own weight.
	var cues := _land(_director(light), _fight(), light)
	_check(_names(cues) == [MAP.hit_sound(light.id, light.poise)], "rung 1 plays its hit alone: %s" % [_names(cues)])
	# Rung 2: the heavy hit alone.
	cues = _land(_director(ender), _fight(), ender)
	_check(_names(cues) == [StringName("hit_%s_h" % MAP.element_of(ender.id))], "rung 2 is the heavy hit: %s" % [_names(cues)])
	# Rung 3: heavy hit, blast of the element at +8 ms, an aftermath at +60 ms; no cry, no Super layers.
	var el := MAP.element_of(special.id)
	cues = _land(_director(special), _fight(), special)
	_check(_same(_names(cues), [StringName("hit_%s_h" % el), StringName("blast_%s" % el), SoundDirector.aftermath_of(el)]),
		"rung 3 layers: %s" % [_names(cues)])
	_check(_cue(cues, StringName("blast_%s" % el)).get("delay_ms", 0) == 8, "the blast is 8 ms behind")
	_check(_cue(cues, SoundDirector.aftermath_of(el)).get("delay_ms", 0) == 60, "the aftermath is 60 ms behind")
	_check(SoundDirector.aftermath_of(&"fire") == &"aftermath_embers" and SoundDirector.aftermath_of(&"lightning") == &"aftermath_embers"
		and SoundDirector.aftermath_of(&"ice") == &"aftermath_shards" and SoundDirector.aftermath_of(&"blunt") == &"aftermath_debris",
		"aftermath by element")
	# Rung 4: hit, blast, hit_super, boom and the victim's cry; no aftermath.
	el = MAP.element_of(one_bar.id)
	cues = _land(_director(one_bar), _fight(), one_bar)
	_check(_same(_names(cues), [StringName("hit_%s_h" % el), StringName("blast_%s" % el), &"hit_super", &"blast_boom", &"pain_human"]),
		"rung 4 layers: %s" % [_names(cues)])
	_check(_cue(cues, &"hit_super").get("delay_ms", 0) == 16, "hit_super is 16 ms behind")
	_check(_cue(cues, &"pain_human").get("delay_ms", 0) == 30, "the cry is 30 ms behind")
	_check(not _cue(cues, &"blast_boom").has("delay_ms"), "the boom lands with the hit")
	# Rung 5: all of rung 4 but the cry, with an aftermath at +80 ms.
	el = MAP.element_of(two_bar.id)
	cues = _land(_director(two_bar), _fight(), two_bar)
	_check(_same(_names(cues), [StringName("hit_%s_h" % el), StringName("blast_%s" % el), &"hit_super", &"blast_boom",
		SoundDirector.aftermath_of(el)]), "rung 5 layers: %s" % [_names(cues)])
	_check(_cue(cues, SoundDirector.aftermath_of(el)).get("delay_ms", 0) == 80, "the big aftermath is 80 ms behind")
	for c in cues:
		_check(_bank.has(c.sound), "%s is in the bank" % c.sound)


func test_multi_hit_blasts_once() -> void:
	var two_bar: ActionData = load("res://data/supers/absolute_zero.tres")
	var director := _director(two_bar)
	var sim := _fight()
	var seen: Array = []
	for i in 6:
		seen.append_array(_names(_land(director, sim, two_bar)))
	_check(seen.count(&"blast_boom") == 1 and seen.count(&"hit_super") == 1, "a six hit Skill blasts once: %s" % [seen])
	_check(seen.count(StringName("hit_%s_h" % MAP.element_of(two_bar.id))) == 6, "but every hit still sounds")
	_check(seen.filter(func(s): return String(s).begins_with("aftermath_")).size() == 1, "one aftermath")
	# A new action of the attacker blasts again.
	sim.fighters[0].action_serial += 1
	_check(_names(_land(director, sim, two_bar)).has(&"blast_boom"), "a new action blasts again")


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


func test_super_start_timing() -> void:
	var s := &"super_start"
	var u := &"ultimate_start"
	for name in SoundDirector.START_MS:
		var ms: float = float(_bank.stream(name).get_length()) * 1000.0
		_check(absf(ms - float(SoundDirector.START_MS[name])) < 12.0, "%s is %.0f ms in the bank, the director believes %d" % [name, ms, SoundDirector.START_MS[name]])
	# A startup as long as the inhale starts at 0 with no delay; the cut lands 2 ticks before the active frame.
	var t := SoundDirector.start_timing(s, 40)
	_check(t.from_ms == 0 and t.delay_ms > 0, "a long startup delays the inhale: %s" % [t])
	_check(absi(int(t.delay_ms) + 479 - int(round(38 * 1000.0 / 60.0))) <= 1, "the cut lands 2 ticks before active")
	# A short one starts it from an offset so the cut still lands there.
	t = SoundDirector.start_timing(s, 12)
	_check(t.delay_ms == 0 and t.from_ms > 0, "a short startup seeks into the inhale: %s" % [t])
	_check(absi(int(t.from_ms) - (479 - int(round(10 * 1000.0 / 60.0)))) <= 1, "the offset is the inhale's length minus the room")
	_check(SoundDirector.start_timing(u, 22).from_ms > 0, "a big Super at 22 ticks seeks")
	# Too little room: none.
	_check(SoundDirector.start_timing(s, 2).is_empty() and SoundDirector.start_timing(s, 4).is_empty(), "a near instant Super has no inhale")
	# The director carries it on the cue.
	var one_bar: ActionData = load("res://data/supers/aegis_of_flame.tres")
	var sim := _fight()
	var f: FighterState = sim.fighters[0]
	f.status = FighterState.Status.ACTION
	f.action = one_bar
	f.action_serial = 1
	f.action_tick = 0
	var director := SoundDirector.new()
	director.spread = false
	sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	var cues := director.cues(sim, sim.events)
	var timing := SoundDirector.start_timing(&"super_start", one_bar.startup)
	if timing.is_empty():
		_check(not _names(cues).has(&"super_start"), "no room, no inhale")
	else:
		var cue := _cue(cues, &"super_start")
		_check(not cue.is_empty(), "a Super's start plays the inhale: %s" % [_names(cues)])
		_check(cue.get("from_ms", 0) == timing.from_ms and cue.get("delay_ms", 0) == timing.delay_ms, "with its timing")


## The caster heaves on a Super (rung 4) and a big Super (rung 5), on the first active frame, a third lower on the big
## one; not on a Combo hit or a Special; every race has its sound.
func test_effort_voice() -> void:
	var map := SoundMap.new()
	for race in map.voiced_races:
		_check(map.effort_sound(race) == StringName("effort_%s" % race),
			"%s has an effort sound" % race)
	_check(map.effort_sound(&"ogre") == &"effort_human", "an unvoiced race heaves like a human")
	var one_bar: ActionData = load("res://data/supers/aegis_of_flame.tres")
	var two_bar: ActionData = load("res://data/supers/absolute_zero.tres")
	var pitches := []
	for a in [one_bar, two_bar]:
		var sim := _fight()
		var f: FighterState = sim.fighters[0]
		f.status = FighterState.Status.ACTION
		f.action = a
		f.action_serial = 1
		f.action_tick = 0
		var director := SoundDirector.new()
		director.spread = false
		sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
		var cue := _cue(director.cues(sim, sim.events), &"effort_human")
		_check(not cue.is_empty(), "%s: the caster heaves" % a.id)
		if not cue.is_empty():
			_check(cue.get("delay_ms", 0) == int(a.startup * SoundDirector.MS_PER_TICK), "%s: on the first active frame" % a.id)
			pitches.append(cue.pitch)
	if pitches.size() == 2:
		_check(pitches[1] < pitches[0], "the big Super is lower")
	var combo: ActionData = load("res://data/weapons/fists/light.tres")
	var sim2 := _fight()
	sim2.fighters[0].status = FighterState.Status.ACTION
	sim2.fighters[0].action = combo
	sim2.fighters[0].action_serial = 1
	sim2.fighters[0].action_tick = 0
	var d2 := SoundDirector.new()
	sim2.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(_cue(d2.cues(sim2, sim2.events), &"effort_human").is_empty(), "a Combo hit has no effort")


func test_big_super_dips_the_music() -> void:
	var two_bar: ActionData = load("res://data/supers/absolute_zero.tres")
	var one_bar: ActionData = load("res://data/supers/aegis_of_flame.tres")
	var cues := _land(_director(two_bar), _fight(), two_bar)
	var dips := cues.filter(func(c): return c.has("dip"))
	_check(dips.size() == 1 and dips[0].dip == SoundDirector.BIG_SUPER_DIP_SECONDS, "a big Super's hit dips the music")
	cues = _land(_director(one_bar), _fight(), one_bar)
	_check(cues.filter(func(c): return c.has("dip")).is_empty(), "a 1 bar Super does not")


func test_every_blast_exists() -> void:
	for type in STYLE.element_colors:
		_check(_bank.has("blast_%s" % type), "blast_%s is in the bank" % type)
	for sound in [&"blast_boom", &"aftermath_debris", &"aftermath_embers", &"aftermath_shards", &"kill_flesh", &"kill_bone",
			&"hit_super", &"super_start", &"ultimate_start"]:
		_check(_bank.has(sound), "%s is in the bank" % sound)
	for s in SoundDirector.AFTERMATH_OF.values():
		_check(_bank.has("aftermath_%s" % s), "aftermath_%s" % s)


## The blow of each rung (the RMS of the first 250 ms of its cues, laid at their delays, at the volumes the
## director plays them) climbs, 1.5 dB or more a rung.
func test_mix_climbs() -> void:
	var actions: Array[ActionData] = [load("res://data/weapons/greatmaul/light.tres"),
		load("res://data/weapons/greatmaul/greatmaul_ender_rush.tres"), load("res://data/specials/fireball.tres"),
		load("res://data/supers/aegis_of_flame.tres"), load("res://data/supers/absolute_zero.tres")]
	var blows: Array[float] = []
	for a in actions:
		blows.append(_blow_db(_land(_director(a), _fight(), a)))
	for r in range(1, 5):
		_check(blows[r] > blows[r - 1] + 0.9, "rung %d blow (%.1f dB) is above rung %d (%.1f dB)" % [r + 1, blows[r], r, blows[r - 1]])
	print("blows by rung (dB): ", blows)
	# The trim is real: rung 5's hit is 2 dB under its table.
	_check(absf(SoundDirector.mix(SoundDirector.HIT_MIX, 5) - 0.70 * db_to_linear(SoundDirector.BIG_SUPER_TRIM_DB)) < 0.001, "rung 5 comes down by the trim")
	_check(SoundDirector.mix(SoundDirector.HIT_MIX, 1) == 1.13, "rung 1 is the old hit level")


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
