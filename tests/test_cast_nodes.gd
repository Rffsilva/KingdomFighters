extends SceneTree
## Headless tests for the cast time lever's two effects (2026-12-03, docs/design/skill-upgrades.md "Cast time as a
## lever"): `cast_time` +50 with `damage` +10 (the old Patient cast) and `instant` with `damage` -25 (the old Snap
## cast). Since the hand trees (2026-12-04) no tree has those two generated nodes (capstones such as Swift Light carry
## `instant` and `cast_time` in their own words), so the rules are tested on the fx. An instant has no cast bar and an
## Interrupt finds nothing to stop.
##   godot --headless --path . --script res://tests/test_cast_nodes.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const POOLS := "res://data/skill_pools.json"

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [test_a_cast_special_exists,
		test_patient_cast, test_snap_cast, test_snap_cast_has_no_bar_and_cannot_be_interrupted, test_a_patient_cast_still_can_be_interrupted]
	for t in tests:
		_current = str(t.get_method())
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append("%s: %s" % [_current, message])


## The Specials of the ten classes' pools that are CASTs.
func _casts() -> Array[ActionData]:
	var out: Array[ActionData] = []
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	for arch in pools:
		for path in pools[arch].special:
			var a: ActionData = load(path)
			if a.cast_shape == ActionData.CastShape.CAST:
				out.append(a)
	return out


## A Holy CAST with a hit and a cast time long enough to show (the sim's Cleric holds a Holy weapon).
func _spell() -> ActionData:
	for a in _casts():
		if a.damage > 0 and a.startup >= 40 and not a.no_hitbox and a.required_class == ActionData.WeaponClass.HOLY:
			return a
	return null


const FX := {
	"patient": {"cast_time": 50, "damage": 10},
	"snap": {"instant": true, "damage": -25},
}


func _only(skill: ActionData, id: String) -> ActionData:
	return SkillUpgrades.from_fx(skill, FX[id], [id])


func test_a_cast_special_exists() -> void:
	var casts := _casts()
	_check(casts.size() >= 40, "cast Specials exist (%d)" % casts.size())
	_check(_spell() != null, "a Holy cast with a hit and a long cast exists")


func test_patient_cast() -> void:
	var a := _spell()
	var b := _only(a, "patient")
	_check(b.cast_shape == ActionData.CastShape.CAST, "still a cast")
	_check(b.startup == (a.startup * 150 + 50) / 100, "50%% longer: %d to %d" % [a.startup, b.startup])
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(CLERIC.duplicate(), Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	var plain := sim.hit_damage_milli(f, a, false)
	var strong := sim.hit_damage_milli(f, b, false)
	var ref: ActionData = a.duplicate()
	ref.startup = b.startup
	ref.damage = SkillUpgrades._pct(a.damage, 10)
	_check(sim.cast_power_percent(b) > sim.cast_power_percent(a), "the longer cast is worth more")
	_check(strong > plain and strong == sim.hit_damage_milli(f, ref, false), "damage follows the cast power plus 10%%: %d, expected %d (plain %d)" % [strong, sim.hit_damage_milli(f, ref, false), plain])


func test_snap_cast() -> void:
	var a := _spell()
	var b := _only(a, "snap")
	_check(b.cast_shape == ActionData.CastShape.INSTANT, "instant")
	_check(b.startup <= int(SkillUpgrades.data().cast_snap_startup) and b.startup >= 1, "starts fast (%d)" % b.startup)
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(CLERIC.duplicate(), Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	var base := sim.hit_damage_milli(f, a, false)
	var snap := sim.hit_damage_milli(f, b, false)
	_check(snap > 0 and snap < base * 75 / 100, "damage below 75%% of the cast's: %d against %d" % [snap, base])


func _caster_sim(spell: ActionData, interrupter: ActionData = null) -> CombatSim:
	var caster: FighterStats = CLERIC.duplicate()
	spell = spell.duplicate()
	spell.mana_cost = 0
	spell.requires_spirit = 0
	var only: Array[ActionData] = [spell]
	caster.specials = only
	caster.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(caster, Vector2i(0, 0), 0)
	var foe: FighterStats = CLERIC.duplicate()
	foe.ai_attack_interval = 0
	var theirs: Array[ActionData] = []
	if interrupter:
		theirs.append(interrupter)
	foe.specials = theirs
	sim.add_fighter(foe, Vector2i(caster.body_radius + foe.body_radius + 10, 0), 4)
	return sim


func _interrupter() -> ActionData:
	var a := ActionData.new()
	a.id = &"test_interrupt"
	a.is_special = true
	a.startup = 2
	a.active = 3
	a.recovery = 10
	a.damage = 5
	a.area_radius = 400
	a.interrupts = true
	return a


func _step(sim: CombatSim, a: SimInput = null, b: SimInput = null) -> void:
	sim.step([a if a else SimInput.new(), b if b else SimInput.new()])


func _press() -> SimInput:
	var i := SimInput.new()
	i.special_1 = true
	return i


func _saw(sim: CombatSim, type: String) -> bool:
	for e in sim.events:
		if e.type == type:
			return true
	return false


func test_snap_cast_has_no_bar_and_cannot_be_interrupted() -> void:
	var snap := _only(_spell(), "snap")
	var sim := _caster_sim(snap, _interrupter())
	var f := sim.fighters[0]
	_step(sim, _press())
	_check(f.action != null and not sim.is_casting(f), "the Skill started with no cast bar")
	var seen := false
	for t in 40:
		_step(sim, null, _press() if t == 0 else null)
		seen = seen or _saw(sim, "interrupted")
		_check(not sim.is_casting(f), "never casting (tick %d)" % t)
	_check(not seen, "an Interrupt finds nothing to stop")


func test_a_patient_cast_still_can_be_interrupted() -> void:
	var patient := _only(_spell(), "patient")
	var sim := _caster_sim(patient, _interrupter())
	var f := sim.fighters[0]
	_step(sim, _press())
	_check(sim.is_casting(f), "casting")
	for i in 10:
		_step(sim)
	var seen := false
	for t in 6:
		_step(sim, null, _press() if t == 0 else null)
		seen = seen or _saw(sim, "interrupted")
	_check(seen, "the longer cast is interrupted as any")
