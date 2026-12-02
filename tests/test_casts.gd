extends SceneTree
## Headless tests for cast times and Interrupt (online combat, step 3, 2026-12-02): a CAST's startup is the cast
## time (walk at half speed, a dodge cancels it and gives the cooldown back), a CHANNEL stands still (a dodge ends
## it, the cooldown stays), damage never interrupts, an Interrupt hit or a Stun ends a cast and locks the Skill, a
## boss's action is never interruptible, and the generator is idempotent.
##   godot --headless --path . --script res://tests/test_casts.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const SHARD: ActionData = preload("res://data/specials/lumen_shard.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_numbers,
		test_walk_at_half_speed_in_a_cast,
		test_a_dodge_cancels_a_cast_and_keeps_the_cooldown,
		test_damage_does_not_interrupt,
		test_an_interrupt_ends_a_cast_and_locks_it,
		test_a_stun_interrupts,
		test_a_boss_cast_is_not_interruptible,
		test_a_channel_stands_still,
		test_the_data,
		test_the_generator_is_idempotent,
		test_a_cast_hits_harder_the_longer_it_takes,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## A cast of 60 frames (or a channel, 20 + 40) with a 100 frame cooldown, from the Lumen Shard.
func _spell(shape: int) -> ActionData:
	var a: ActionData = SHARD.duplicate()
	a.cast_shape = shape
	a.startup = 60 if shape == ActionData.CastShape.CAST else 20
	a.active = 40 if shape == ActionData.CastShape.CHANNEL else a.active
	a.cooldown_ticks = 100
	return a


## A quick Skill that interrupts, hitting everyone near.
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


## Fighter 0 casts `spell`; fighter 1 (a Cleric holding `skill`, if any) stands next to it.
func _sim(spell: ActionData, skill: ActionData = null) -> CombatSim:
	var caster: FighterStats = CLERIC.duplicate()
	var only: Array[ActionData] = [spell]
	caster.specials = only
	caster.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(caster, Vector2i(0, 0), 0)
	var foe: FighterStats = CLERIC.duplicate()
	foe.ai_attack_interval = 0
	var theirs: Array[ActionData] = []
	if skill:
		theirs.append(skill)
	foe.specials = theirs
	sim.add_fighter(foe, Vector2i(caster.body_radius + foe.body_radius + 10, 0), 4)
	return sim


func _step(sim: CombatSim, a: SimInput = null, b: SimInput = null) -> void:
	sim.step([a if a else SimInput.new(), b if b else SimInput.new()])


func _cast_press() -> SimInput:
	var i := SimInput.new()
	i.special_1 = true
	return i


func _has(sim: CombatSim, type: String) -> bool:
	for e in sim.events:
		if e.type == type:
			return true
	return false


func test_the_numbers() -> void:
	_check(CONFIG.cast_walk_percent == 50 and CONFIG.interrupt_lock_frames == 180, "the numbers")


func test_walk_at_half_speed_in_a_cast() -> void:
	var walk := SimInput.new()
	walk.move_dir = 0
	var free := _sim(_spell(ActionData.CastShape.CAST))
	var start := free.fighters[0].pos.x
	for i in 20:
		_step(free, walk)
	var free_dx := free.fighters[0].pos.x - start
	var sim := _sim(_spell(ActionData.CastShape.CAST))
	var f := sim.fighters[0]
	var press := _cast_press()
	press.move_dir = 0
	_step(sim, press)
	_check(sim.is_casting(f), "the cast started")
	start = f.pos.x
	for i in 20:
		_step(sim, walk)
	var dx := f.pos.x - start
	_check(sim.is_casting(f), "still casting")
	_check(free_dx > 0 and abs(dx * 2 - free_dx) * 10 <= free_dx, "half speed (%d against %d)" % [dx, free_dx])


func test_a_dodge_cancels_a_cast_and_keeps_the_cooldown() -> void:
	var sim := _sim(_spell(ActionData.CastShape.CAST))
	var f := sim.fighters[0]
	_step(sim, _cast_press())
	_check(f.special_cd[0] > 0, "the cooldown started")
	for i in 10:
		_step(sim)
	var d := SimInput.new()
	d.dodge = true
	d.move_dir = 0
	_step(sim, d)
	_check(f.action != null and f.action.kind == ActionData.Kind.DODGE, "the dodge came out")
	_check(f.special_cd[0] == 0, "the cooldown is given back (%d)" % f.special_cd[0])


func test_damage_does_not_interrupt() -> void:
	var sim := _sim(_spell(ActionData.CastShape.CAST))
	var f := sim.fighters[0]
	_step(sim, _cast_press())
	var hurt := false
	var hit := SimInput.new()
	for t in 40:
		hit.normal = t % 12 == 0
		_step(sim, null, hit)
		if f.health_milli < f.max_health() * 1000:
			hurt = true
	_check(hurt, "the caster took damage")
	_check(sim.is_casting(f) and f.action == f.specials()[0], "and is still casting")
	_check(not _has(sim, "interrupted"), "no interrupted event")


func test_an_interrupt_ends_a_cast_and_locks_it() -> void:
	var sim := _sim(_spell(ActionData.CastShape.CAST), _interrupter())
	var f := sim.fighters[0]
	_step(sim, _cast_press())
	for i in 10:
		_step(sim)
	var press := SimInput.new()
	press.special_1 = true
	var seen := false
	for t in 6:
		_step(sim, null, press if t == 0 else null)
		seen = seen or _has(sim, "interrupted")
	_check(seen, "the interrupted event fired")
	_check(f.action == null and f.status == FighterState.Status.FREE, "the cast ended")
	_check(f.special_cd[0] >= CONFIG.interrupt_lock_frames - 6 and f.special_cd[0] <= CONFIG.interrupt_lock_frames,
		"the Skill is locked 180 frames (%d)" % f.special_cd[0])
	_check(sim.special_cooling(f, f.specials()[0]), "and cooling")


func test_a_stun_interrupts() -> void:
	var sim := _sim(_spell(ActionData.CastShape.CAST))
	var f := sim.fighters[0]
	_step(sim, _cast_press())
	for i in 5:
		_step(sim)
	_check(sim._stun(f, 0), "stunned")
	_check(_has(sim, "interrupted"), "the stun interrupted the cast")
	_check(f.special_cd[0] >= CONFIG.interrupt_lock_frames - 6, "and locked it (%d)" % f.special_cd[0])


func test_a_boss_cast_is_not_interruptible() -> void:
	var spell := _spell(ActionData.CastShape.CAST)
	spell.interruptible = false
	var sim := _sim(spell, _interrupter())
	var f := sim.fighters[0]
	_step(sim, _cast_press())
	for i in 10:
		_step(sim)
	var press := SimInput.new()
	press.special_1 = true
	for t in 6:
		_step(sim, null, press if t == 0 else null)
	_check(sim.is_casting(f), "the cast goes on")
	_check(not _has(sim, "interrupted"), "no interrupted event")
	var boss: ActionData = load("res://data/bosses/lich/" + _first_action("res://data/bosses/lich/"))
	_check(not boss.interruptible, "boss data is not interruptible (%s)" % boss.id)


func _first_action(dir: String) -> String:
	for n in DirAccess.get_files_at(dir):
		if n.ends_with(".tres") and load(dir + n) is ActionData:
			return n
	return ""


func test_a_channel_stands_still() -> void:
	var spell := _spell(ActionData.CastShape.CHANNEL)
	var sim := _sim(spell)
	var f := sim.fighters[0]
	var press := _cast_press()
	press.move_dir = 0
	_step(sim, press)
	var start := f.pos
	var walk := SimInput.new()
	walk.move_dir = 0
	for i in 30:
		_step(sim, walk)
	_check(f.pos == start and sim.is_channeling(f), "no walking in a channel")
	var d := SimInput.new()
	d.dodge = true
	d.move_dir = 0
	_step(sim, d)
	_check(f.action.kind == ActionData.Kind.DODGE, "a dodge ends it")
	_check(f.special_cd[0] > 0, "and the cooldown stays spent (%d)" % f.special_cd[0])


func test_the_data() -> void:
	var arcane: ActionData = load("res://data/specials/arcane_bolt.tres")
	_check(arcane.cast_shape == ActionData.CastShape.CAST and arcane.startup >= 30, "a spell is a CAST")
	var interrupts := 0
	var casts := 0
	for n in DirAccess.get_files_at("res://data/specials/"):
		if n.ends_with(".tres"):
			var a := load("res://data/specials/" + n) as ActionData
			if a and a.interrupts:
				interrupts += 1
				_check(a.cast_shape == ActionData.CastShape.INSTANT, "%s stays instant" % a.id)
			if a and a.cast_shape == ActionData.CastShape.CAST:
				casts += 1
				_check(a.startup >= 30 and a.startup <= 150 or a.startup > 150, "%s has a cast time" % a.id)
	_check(interrupts == 10, "ten Interrupt Skills (%d)" % interrupts)
	_check(casts > 20, "casts exist (%d)" % casts)


func test_the_generator_is_idempotent() -> void:
	var out: Array = []
	var code := OS.execute("python3", ["tools/gen_cast_shapes.py", "--table", "/tmp/cast_table_test.md"], out)
	_check(code == 0 and str(out[0]).begins_with("changed 0 files (+0 boss)"), "a re-run changes nothing (%s)" % str(out).left(80))


## A cast hits harder the longer it takes (2026-12-02): +cast_power_percent_per_second per second of cast time,
## on damage and on healing; an INSTANT of the same startup is unchanged.
func test_a_cast_hits_harder_the_longer_it_takes() -> void:
	_check(CONFIG.cast_power_percent_per_second == 25, "25% a second")
	var sim := _sim(_spell(ActionData.CastShape.CAST))
	var f := sim.fighters[0]
	var cast: ActionData = SHARD.duplicate()
	cast.cast_shape = ActionData.CastShape.CAST
	cast.startup = 120
	var instant: ActionData = cast.duplicate()
	instant.cast_shape = ActionData.CastShape.INSTANT
	_check(sim.cast_power_percent(cast) == 150, "a 2 s cast is worth 150%%, got %d" % sim.cast_power_percent(cast))
	_check(sim.cast_power_percent(instant) == 100, "an instant is worth 100%")
	var plain := sim.hit_damage_milli(f, instant, false)
	var strong := sim.hit_damage_milli(f, cast, false)
	_check(plain > 0 and absi(strong * 100 - plain * 150) <= plain, "damage x1.5: %d against %d" % [strong, plain])
	var heal_plain := sim.skill_heal_milli(f, instant, 10)
	var heal_strong := sim.skill_heal_milli(f, cast, 10)
	_check(heal_plain > 0 and absi(heal_strong * 100 - heal_plain * 150) <= heal_plain, "healing x1.5: %d against %d" % [heal_strong, heal_plain])
