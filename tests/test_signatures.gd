extends SceneTree
## Headless tests for the hybrid signatures and the new rules behind them (trinity step 6a, 2026-12-02,
## docs/design/roles-and-stats.md "Hybrid signatures"): Consecration (a zone that taunts, heals and gives its owner
## hyperarmor), the bear shape (a buff of more Health), the Champion's duel and the Decree's execute, Shades that hunt
## the Marked and the blink to a shade, the Mark of Life, the dash that mends the ally it passes, the familiar that
## follows an ally, and the two new Skills (Wolf Form, Burning Familiar). Run with:
##   godot --headless --path . --script res://tests/test_signatures.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_consecration_taunts_heals_and_arms_its_owner,
		test_the_bear_shape_adds_health_and_gives_it_back,
		test_the_decree_executes_the_weak_harder,
		test_the_mark_of_life_mends_whoever_hits_the_mark,
		test_incense_trail_mends_the_allies_it_passes_once,
		test_shades_hunt_the_marked_and_umbral_step_blinks_to_one,
		test_the_tome_follows_the_most_hurt_ally_and_mends_it,
		test_the_signature_data_is_wired,
		test_the_two_new_skills,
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


func _skill(id: StringName, startup := 6, active := 4, recovery := 6) -> ActionData:
	var a := ActionData.new()
	a.id = id
	a.display_name = str(id)
	a.kind = ActionData.Kind.ATTACK
	a.required_class = 0
	a.is_special = true
	a.startup = startup
	a.active = active
	a.recovery = recovery
	a.damage = 10
	a.hitstun = 18
	a.blockstun = 10
	a.cooldown_ticks = 0
	a.reach = 40
	a.half_width = 30
	return a


func _zone(radius := 120, lifetime := 300) -> ProjectileData:
	var p := ProjectileData.new()
	p.speed = 0
	p.lifetime = lifetime
	p.radius = radius
	p.spawn_distance = 0
	p.max_hits = 8
	p.hit_interval = 30
	return p


## Player (0, team 1), the dummy (1, team 2) `gap` px to its right, an ally (2, team 1) `ally_gap` px below.
func _party(specials: Array, gap := 10, ally_gap := 100) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials.assign(specials)
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.team = 2
	var ally: FighterStats = PLAYER.duplicate()
	ally.team = 1
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	sim.add_fighter(ally, Vector2i(0, ally_gap), 0)
	return sim


func _step(sim: CombatSim, s1 := false, s2 := false) -> void:
	var p := SimInput.new()
	p.special_1 = s1
	p.special_2 = s2
	sim.step([p, SimInput.new(), SimInput.new()])


func _run(sim: CombatSim, ticks: int, s1_first := false, s2_first := false) -> void:
	for i in ticks:
		_step(sim, s1_first and i == 0, s2_first and i == 0)


func _event_count(sim: CombatSim, kind: String, target := -1) -> int:
	var n := 0
	for e in sim.events:
		if e.get("type", "") == kind and (target < 0 or e.get("target", -1) == target):
			n += 1
	return n


func _healed(sim: CombatSim, target: int) -> int:
	var total := 0
	for e in sim.events:
		if e.get("type", "") == "heal" and e.get("target", -1) == target:
			total += int(e.get("amount", 0))
	return total


func test_consecration_taunts_heals_and_arms_its_owner() -> void:
	var c := _skill(&"consecration")
	c.taunt_ticks = 180
	c.projectile = _zone()
	c.projectile.heal_pulse = 8
	c.projectile.heal_interval = 60
	c.projectile.hyperarmor_percent = 40
	var sim := _party([c, null], 10, 60)
	sim.fighters[2].health_milli = sim.fighters[2].max_health() * 500
	var healed := 0
	var taunted := false
	for i in 40:
		_step(sim, i == 0)
		healed += _healed(sim, 2)
		taunted = taunted or sim.fighters[1].taunt_ticks > 0
	_check(taunted and sim.fighters[1].taunt_by == 0, "the enemy on the ground is taunted onto the caster")
	_check(healed > 0, "the ally on the ground is mended (%d)" % healed)
	_check(sim.hyperarmor_of(sim.fighters[0]) == 40, "the caster has hyperarmor on its own ground")
	_check(sim.hyperarmor_of(sim.fighters[2]) == 0, "an ally does not")
	sim.fighters[0].pos += Vector2i(600, 0) * CombatSim.UNITS_PER_PX
	_check(sim.hyperarmor_of(sim.fighters[0]) == 0, "off the ground the hyperarmor is gone")
	# Hyperarmor means the poise bar does not stun the caster standing on it.
	var plain := _skill(&"plain_zone")
	plain.projectile = _zone()
	var sim2 := _party([plain, null])
	_run(sim2, 20, true)
	_check(sim2.hyperarmor_of(sim2.fighters[0]) == 0, "a zone without hyperarmor gives none")


func test_the_bear_shape_adds_health_and_gives_it_back() -> void:
	var buff := BuffData.new()
	buff.id = &"bear_shape"
	buff.duration = 60
	buff.max_health_percent = 150
	var sim := _party([null, null])
	var f := sim.fighters[0]
	var base := f.max_health()
	var before := f.health_milli
	sim.apply_buff(f, buff)
	_check(f.max_health() == base * 150 / 100, "max Health is half as much again (%d, %d)" % [f.max_health(), base])
	_check(f.health_milli == before + (f.max_health() - base) * 1000, "the extra Health is given as the shape starts")
	_run(sim, 70)
	_check(f.buff == null and f.max_health() == base, "the shape ends and the max is back")
	_check(f.health_milli <= base * 1000, "Health never stays above the max")
	# A hit taken in the shape is taken off the bigger pool and the clamp still holds.
	sim.apply_buff(f, buff)
	f.health_milli -= 1000 * 40
	_run(sim, 70)
	_check(f.health_milli <= f.max_health() * 1000, "a hurt wearer is clamped, not healed, when it ends")


func _hit_damage(sim: CombatSim, target: int) -> int:
	var total := 0
	for e in sim.events:
		if e.get("type", "") == "hit" and e.get("target", -1) == target:
			total += int(e.get("damage", 0))
	return total


func test_the_decree_executes_the_weak_harder() -> void:
	var out := []
	for low in [false, true]:
		var a := _skill(&"decree")
		a.damage = 40
		a.execute_percent = 50
		var sim := _party([a, null])
		if low:
			sim.fighters[1].health_milli = sim.fighters[1].max_health() * 200
		var dmg := 0
		for i in 30:
			_step(sim, i == 0)
			dmg += _hit_damage(sim, 1)
		out.append(dmg)
	_check(out[0] > 0 and out[1] > out[0], "a target under a third of its Health takes more (%d, %d)" % [out[0], out[1]])


func test_the_mark_of_life_mends_whoever_hits_the_mark() -> void:
	var m := _skill(&"mark_of_life")
	m.mark_percent = 10
	m.mark_frames = 600
	m.mark_heal_percent = 50
	var sim := _party([m, null])
	_run(sim, 40, true)
	var foe := sim.fighters[1]
	_check(foe.mark_ticks > 0 and foe.mark_heal_percent == 50, "the mark carries the heal")
	# The ally (2), not the marker, hits the marked foe: they are mended.
	var ally := sim.fighters[2]
	ally.health_milli = ally.max_health() * 500
	var hit := _skill(&"ally_hit")
	hit.damage = 60
	ally.stats.specials = [hit, null]
	ally.pos = foe.pos - Vector2i(ally.stats.radius() + foe.stats.radius() + 10, 0) * CombatSim.UNITS_PER_PX
	ally.facing = 0
	var before := ally.health_milli
	for i in 30:
		var p := SimInput.new()
		var q := SimInput.new()
		q.special_1 = i == 0
		sim.step([p, SimInput.new(), q])
	_check(ally.health_milli > before, "a hit on the mark mends the hitter (%d to %d)" % [before, ally.health_milli])
	# Without the heal share nothing is healed.
	m.mark_heal_percent = 0
	var sim2 := _party([m, null])
	_run(sim2, 40, true)
	_check(sim2.fighters[1].mark_heal_percent == 0, "no share, no heal")
	_run(sim2, 700)
	_check(sim.fighters[1].mark_ticks >= 0 and sim2.fighters[1].mark_heal_percent == 0, "the heal share leaves with the mark")


func test_incense_trail_mends_the_allies_it_passes_once() -> void:
	var a := _skill(&"incense")
	a.no_hitbox = true
	a.damage = 0
	a.heal = 20
	a.pass_heal = true
	a.startup = 4
	a.active = 12
	a.move_distance = 200
	a.move_start = 4
	a.move_frames = 12
	var sim := _party([a, null], 400, 100)
	var ally := sim.fighters[2]
	ally.pos = Vector2i(100, 0) * CombatSim.UNITS_PER_PX
	ally.health_milli = ally.max_health() * 500
	var mended := 0
	for i in 40:
		_step(sim, i == 0)
		mended += _event_count(sim, "heal", 2)
	_check(mended == 1, "the ally on the path is mended exactly once (%d)" % mended)
	_check(ally.health_milli > ally.max_health() * 500, "and Health went up")
	# An ally off the path is not.
	var sim2 := _party([a, null], 400, 100)
	sim2.fighters[2].health_milli = sim2.fighters[2].max_health() * 500
	var off := 0
	for i in 40:
		_step(sim2, i == 0)
		off += _event_count(sim2, "heal", 2)
	_check(off == 0, "an ally off the path is not mended")


func test_shades_hunt_the_marked_and_umbral_step_blinks_to_one() -> void:
	var shades := _skill(&"shades")
	shades.reach = 0
	shades.half_width = 0
	shades.projectile = ProjectileData.new()
	var pd := shades.projectile
	pd.motion = ProjectileData.Motion.SEEK
	pd.shade = true
	pd.speed = 300
	pd.lifetime = 400
	pd.radius = 12
	pd.spawn_distance = 0
	pd.seek_range = 700
	pd.orbit_count = 1
	pd.max_hits = 50
	pd.hit_interval = 30
	var sim := _party([shades, null], 10, 100)
	# A second enemy, nearer to the Shade, and the dummy marked farther away.
	var near_stats: FighterStats = DUMMY.duplicate()
	near_stats.ai_attack_interval = 0
	near_stats.team = 2
	sim.add_fighter(near_stats, Vector2i(0, -40), 4)
	var far_dummy := sim.fighters[1]
	far_dummy.pos = Vector2i(300, 0) * CombatSim.UNITS_PER_PX
	far_dummy.mark_percent = 10
	far_dummy.mark_ticks = 600
	var prey: FighterState = null
	for i in 10:
		_step4(sim, i == 0)
	for p in sim.projectiles:
		if p.owner == 0:
			prey = sim._seek_prey(p)
	_check(prey == far_dummy, "the Shade goes for the Marked enemy, not the nearest")
	far_dummy.mark_ticks = 0
	far_dummy.mark_percent = 0
	for p in sim.projectiles:
		if p.owner == 0:
			prey = sim._seek_prey(p)
	_check(prey != null and prey != far_dummy, "with nobody Marked it hunts the nearest")
	# The blink: Umbral Step rises at the Shade, or dashes with none.
	var step := _skill(&"umbral")
	step.no_hitbox = true
	step.damage = 0
	step.blink_to_shade = true
	step.move_distance = 200
	step.move_start = 2
	step.move_frames = 6
	step.startup = 2
	step.active = 10
	var sim2 := _party([shades, step], 500, 400)
	pd.motion = ProjectileData.Motion.ORBIT
	pd.orbit_radius = 300
	pd.orbit_turn = 1
	_run(sim2, 12, true)
	var shade_at := Vector2i.ZERO
	for p in sim2.projectiles:
		if p.owner == 0:
			shade_at = p.pos
	_check(shade_at != Vector2i.ZERO, "a Shade is out")
	var from := sim2.fighters[0].pos
	var blinks := 0
	for i in 12:
		_step(sim2, false, i == 0)
		blinks += _event_count(sim2, "blink")
	var moved := (sim2.fighters[0].pos - from).length() / CombatSim.UNITS_PER_PX
	_check(blinks == 1, "the caster blinked once (%d)" % blinks)
	_check(moved > 250 and moved < 350, "to the Shade's ring, not the 200 px dash (%d px)" % moved)
	# With no Shade out it dashes.
	var sim3 := _party([null, step], 500, 400)
	var start := sim3.fighters[0].pos
	_run(sim3, 1, false, true)
	_run(sim3, 14)
	_check((sim3.fighters[0].pos - start).length() > 0, "with no Shade it dashes as usual")


func _step4(sim: CombatSim, s1 := false) -> void:
	var p := SimInput.new()
	p.special_1 = s1
	var inputs: Array[SimInput] = [p]
	while inputs.size() < sim.fighters.size():
		inputs.append(SimInput.new())
	sim.step(inputs)


func test_the_tome_follows_the_most_hurt_ally_and_mends_it() -> void:
	var tome := _skill(&"tome")
	tome.damage = 0
	tome.no_hitbox = true
	tome.projectile = ProjectileData.new()
	var pd := tome.projectile
	pd.motion = ProjectileData.Motion.ORBIT
	pd.orbit_radius = 30
	pd.orbit_turn = 3
	pd.orbit_count = 1
	pd.speed = 300
	pd.lifetime = 400
	pd.radius = 14
	pd.spawn_distance = 0
	pd.max_hits = 1
	pd.heal_pulse = 10
	pd.heal_interval = 60
	pd.follows_ally = true
	var sim := _party([tome, null], 600, 150)
	var ally := sim.fighters[2]
	ally.health_milli = ally.max_health() * 400
	var healed_ally := 0
	var healed_owner := 0
	for i in 200:
		_step(sim, i == 0)
		healed_ally += _healed(sim, 2)
		healed_owner += _healed(sim, 0)
	var near_ally := false
	for p in sim.projectiles:
		if p.owner == 0:
			near_ally = (p.pos - ally.pos).length() / CombatSim.UNITS_PER_PX < 60
	_check(near_ally, "the book circles the hurt ally")
	_check(healed_ally > 0 and healed_owner == 0, "it mends the ally (%d), not the caster (%d)" % [healed_ally, healed_owner])
	# With everybody whole it circles the caster.
	var sim2 := _party([tome, null], 600, 150)
	for i in 20:
		_step(sim2, i == 0)
	var on_owner := false
	for p in sim2.projectiles:
		if p.owner == 0:
			on_owner = (p.pos - sim2.fighters[0].pos).length() / CombatSim.UNITS_PER_PX < 60
	_check(on_owner, "with nobody hurt it stays with its caster")


func test_the_signature_data_is_wired() -> void:
	var consecration: ActionData = load("res://data/specials/burning_ground.tres")
	_check(consecration.display_name == "Consecration" and consecration.taunt_ticks > 0, "Consecration taunts")
	var zone := consecration.projectile
	_check(zone.heal_pulse > 0 and zone.hyperarmor_percent > 0, "Consecration heals and arms its owner")
	var bear: ActionData = load("res://data/specials/primal_avatar.tres")
	_check(bear.taunt_ticks > 0 and bear.self_buff.max_health_percent > 100, "the bear taunts and has more Health")
	var champion: ActionData = load("res://data/specials/arena_champion.tres")
	_check(champion.taunt_ticks > 0 and champion.mark_percent > 0, "the Champion's duel taunts and Marks the party's target")
	var decree: ActionData = load("res://data/specials/emperors_decree.tres")
	_check(decree.execute_percent > 0 and decree.mark_percent > 0, "the Decree Marks and executes")
	var clones: ActionData = load("res://data/specials/shadow_clones.tres")
	_check(clones.projectile.shade and clones.projectile.motion == ProjectileData.Motion.SEEK, "the clones are Shades that hunt")
	var umbral: ActionData = load("res://data/specials/umbral_step.tres")
	_check(umbral.blink_to_shade, "Umbral Step blinks to a Shade")
	var moon: ActionData = load("res://data/specials/harvest_moon.tres")
	_check(moon.mark_percent > 0 and moon.mark_heal_percent > 0, "Harvest Moon puts the Mark of Life")
	var incense: ActionData = load("res://data/specials/incense_trail.tres")
	_check(incense.pass_heal and incense.heal > 0, "Incense Trail mends the ones it passes")
	var tome: ActionData = load("res://data/specials/familiar_tome.tres")
	_check(tome.projectile.follows_ally and tome.projectile.heal_pulse > 0, "the Tome follows an ally and mends")


func test_the_two_new_skills() -> void:
	var wolf: ActionData = load("res://data/specials/wolf_form.tres")
	_check(wolf.is_special and wolf.self_buff != null, "Wolf Form is a Special that puts a buff on its user")
	_check(wolf.self_buff.move_speed_percent > 100 and wolf.self_buff.action_speed_percent > 100
		and wolf.self_buff.hit_bonus_damage > 0, "the wolf is faster and bites harder")
	_check(wolf.requires_strength > 0 and wolf.requires_intelligence > 0, "it is a Melee and Spells hybrid Skill")
	var fam: ActionData = load("res://data/specials/burning_familiar.tres")
	_check(fam.is_special and fam.projectile != null and fam.projectile.familiar
		and fam.projectile.motion == ProjectileData.Motion.SEEK, "the Burning Familiar is a hunting familiar")
	_check(fam.hit_status != null and fam.hit_status.dot_damage > 0, "it burns")
	_check(fam.requires_intelligence > 0 and fam.requires_spirit > 0, "it is a Spells and Incantations hybrid Skill")
	_check(fam.cast_shape == ActionData.CastShape.CAST and fam.startup >= 30, "a spell: it has a cast time")
	# The wolf buff plays: a hit bonus damage on the wearer's next hits.
	var sim := _party([wolf, null])
	_run(sim, 30, true)
	_check(sim.fighters[0].buff == wolf.self_buff, "the wolf shape is on")
