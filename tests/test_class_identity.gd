extends SceneTree
## Headless tests for the class identity uniques and Duration Skills
## (docs/design/class-identity.md, 2026-10-31): Hyperarmor, Mark, orbiting
## projectiles, familiars, carpets and party heals. Run with:
##   godot --headless --path . --script res://tests/test_class_identity.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_hyperarmor_goes_through_hits_at_half_damage,
		test_a_mark_makes_every_hostile_hit_harder,
		test_a_marking_skill_marks_and_marks_never_stack,
		test_orbs_circle_their_owner,
		test_orbs_follow_their_owner_and_hit,
		test_a_seeking_familiar_hunts_the_nearest_opponent,
		test_a_fighter_keeps_two_familiars_at_most,
		test_familiar_bites_add_a_tenth_of_the_poise,
		test_a_carpet_lays_tiles_along_the_way,
		test_orbs_are_deterministic_and_restore,
		test_a_party_heal_reaches_allies_in_range,
		test_a_healing_zone_pulses_and_strikes_nobody,
		test_only_their_stat_carries_the_uniques,
		test_hybrid_pools_lean_both_ways,
		test_the_ai_casts_orbit_and_seek_skills_from_their_ring,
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


## A Neutral Special that needs no weapon, cooldown or Stamina.
func _skill(id: StringName, startup := 10, active := 4, recovery := 10) -> ActionData:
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
	a.cooldown_ticks = 0
	return a


func _projectile(motion: int, lifetime := 300) -> ProjectileData:
	var p := ProjectileData.new()
	p.motion = motion
	p.speed = 300
	p.lifetime = lifetime
	p.radius = 14
	p.spawn_distance = 0
	p.max_hits = 20
	p.hit_interval = 20
	return p


## The player with `skill` on Special 1 and a dummy `gap` px to its right.
func _sim(skill: ActionData, gap := 10) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, null]
	player.infinite_specials = true
	player.infinite_dodges = true
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	return sim


func _press(sim: CombatSim, special := false, dummy_attacks := false) -> void:
	var p := SimInput.new()
	p.special_1 = special
	var d := SimInput.new()
	d.normal = dummy_attacks
	sim.step([p, d])


func _damage_to(sim: CombatSim, target: int) -> int:
	var total := 0
	for e in sim.events:
		if e.get("type", "") == "hit" and e.get("target", -1) == target:
			total += int(e.get("damage", 0))
	return total


func _owned(sim: CombatSim, owner: int) -> Array[ProjectileState]:
	var out: Array[ProjectileState] = []
	for p in sim.projectiles:
		if p.owner == owner:
			out.append(p)
	return out


# --- Hyperarmor ---

## The dummy hits the player while the player winds up a long Skill: without
## hyperarmor the Skill is cut, with 50% it goes on and the hit does half.
func _hit_during_windup(hyper: int) -> Dictionary:
	var slam := _skill(&"slow_slam", 60, 4, 20)
	slam.hyperarmor_percent = hyper
	var sim := _sim(slam)
	var damage := 0
	var still_in := true
	for i in 50:
		_press(sim, i == 0, i == 2)
		damage += _damage_to(sim, 0)
		if i > 2 and sim.fighters[0].action != slam:
			still_in = false
	return {"damage": damage, "still_in": still_in}


func test_hyperarmor_goes_through_hits_at_half_damage() -> void:
	var plain := _hit_during_windup(0)
	var armored := _hit_during_windup(50)
	_check(plain.damage > 0, "the dummy's hit lands (%d)" % plain.damage)
	_check(plain.still_in and armored.still_in, "no hit cuts a Skill any more (no flinch); hyperarmor is the damage cut")
	_check(armored.damage > 0 and armored.damage * 2 <= plain.damage + 1,
		"half the damage gets through (%d of %d)" % [armored.damage, plain.damage])


# --- Mark ---

## The player's Combo hit on the dummy, marked with `percent` or not.
func _combo_damage(percent: int) -> int:
	var sim := _sim(_skill(&"unused"))
	if percent > 0:
		sim.mark(sim.fighters[1], percent, 600)
	var damage := 0
	for i in 40:
		var p := SimInput.new()
		p.normal = i == 0
		sim.step([p, SimInput.new()])
		damage += _damage_to(sim, 1)
	return damage


func test_a_mark_makes_every_hostile_hit_harder() -> void:
	var plain := _combo_damage(0)
	var marked := _combo_damage(50)
	_check(plain > 0, "the Combo hits (%d)" % plain)
	_check(marked * 100 >= plain * 145, "a 50%% Mark adds about half (%d to %d)" % [plain, marked])


func test_a_marking_skill_marks_and_marks_never_stack() -> void:
	var shot := _skill(&"marking_shot")
	shot.reach = 90
	shot.half_width = 30
	shot.mark_percent = 20
	shot.mark_frames = 300
	var sim := _sim(shot)
	for i in 30:
		_press(sim, i == 0)
	var dummy := sim.fighters[1]
	_check(dummy.mark_percent == 20 and dummy.mark_ticks > 0, "the hit marks the dummy (%d%%, %d frames)" % [dummy.mark_percent, dummy.mark_ticks])
	sim.mark(dummy, 10, 900)
	_check(dummy.mark_percent == 20, "a weaker Mark doesn't replace a stronger one")
	sim.mark(dummy, 20, 900)
	_check(dummy.mark_percent == 20 and dummy.mark_ticks == 900, "an equal Mark only lasts longer, never stacks")
	for i in 901:
		_press(sim)
	_check(dummy.mark_ticks == 0 and dummy.mark_percent == 0, "the Mark wears off")


# --- Orbs and familiars ---

func _orb_skill(count := 3) -> ActionData:
	var orbs := _skill(&"swirling_orbs")
	orbs.projectile = _projectile(ProjectileData.Motion.ORBIT)
	orbs.projectile.orbit_count = count
	orbs.projectile.orbit_radius = 60
	orbs.projectile.orbit_turn = 1
	return orbs


func test_orbs_circle_their_owner() -> void:
	var sim := _sim(_orb_skill(), 400)
	for i in 12:
		_press(sim, i == 0)
	var orbs := _owned(sim, 0)
	_check(orbs.size() == 3, "three orbs fly out (%d)" % orbs.size())
	var angles := {}
	for p in orbs:
		var d := (p.pos - sim.fighters[0].pos) / CombatSim.UNITS_PER_PX
		var dist := CombatSim.isqrt(d.x * d.x + d.y * d.y)
		_check(absi(dist - 60) <= 2, "an orb circles at 60 px (%d)" % dist)
		angles[p.angle] = true
	_check(angles.size() == 3, "the orbs are spread around the owner")
	var before := orbs[0].angle
	for i in 5:
		_press(sim)
	_check(orbs[0].angle == posmod(before + 5, CombatSim.ORBIT_STEPS), "the orbs turn a step a frame")


func test_orbs_follow_their_owner_and_hit() -> void:
	var sim := _sim(_orb_skill(1), 20)
	var hits := 0
	for i in 200:
		_press(sim, i == 0)
		hits += _damage_to(sim, 1)
	_check(hits > 0, "an orb passing over the dummy hits it")
	_check(_owned(sim, 0).size() == 1, "the orb is still there after its first hits")
	sim.fighters[0].pos += Vector2i(200, 0) * CombatSim.UNITS_PER_PX
	_press(sim)
	var d := (_owned(sim, 0)[0].pos - sim.fighters[0].pos) / CombatSim.UNITS_PER_PX
	_check(CombatSim.isqrt(d.x * d.x + d.y * d.y) <= 62, "the orb stays with its owner when it moves")


func test_a_seeking_familiar_hunts_the_nearest_opponent() -> void:
	var wolf := _skill(&"spirit_wolf")
	wolf.projectile = _projectile(ProjectileData.Motion.SEEK, 600)
	wolf.projectile.familiar = true
	wolf.projectile.familiar_look = &"wolf"
	wolf.projectile.seek_range = 500
	var sim := _sim(wolf, 250)
	var hits := 0
	for i in 120:
		_press(sim, i == 0)
		hits += _damage_to(sim, 1)
	_check(hits > 0, "the familiar reaches the dummy and bites it")
	var p := _owned(sim, 0)[0]
	var d := (p.pos - sim.fighters[1].pos) / CombatSim.UNITS_PER_PX
	_check(CombatSim.isqrt(d.x * d.x + d.y * d.y) <= 40, "the familiar stays on its prey")


func test_a_fighter_keeps_two_familiars_at_most() -> void:
	var owl := _skill(&"spirit_owl", 5, 2, 5)
	owl.projectile = _projectile(ProjectileData.Motion.ORBIT, 2000)
	owl.projectile.familiar = true
	var sim := _sim(owl, 400)
	for cast in 3:
		for i in 30:
			_press(sim, i == 0)
	_check(_owned(sim, 0).size() == CONFIG.familiars_per_player,
		"%d familiars at most (%d)" % [CONFIG.familiars_per_player, _owned(sim, 0).size()])


func test_familiar_bites_add_a_tenth_of_the_poise() -> void:
	var poises: Array[int] = []
	for familiar in [false, true]:
		var wolf := _skill(&"spirit_wolf")
		wolf.projectile = _projectile(ProjectileData.Motion.SEEK, 600)
		wolf.projectile.familiar = familiar
		wolf.projectile.seek_range = 500
		var sim := _sim(wolf, 250)
		var first := 0
		for i in 120:
			_press(sim, i == 0)
			if _damage_to(sim, 1) > 0:
				first = sim.fighters[1].poise_milli
				break
		poises.append(first)
	_check(poises[0] > 0, "a plain seeking projectile fills the poise bar")
	_check(poises[1] * 100 <= poises[0] * CONFIG.familiar_poise_percent + 99,
		"a familiar adds only %d%% of the poise (%d vs %d)" % [CONFIG.familiar_poise_percent, poises[1], poises[0]])


func test_a_carpet_lays_tiles_along_the_way() -> void:
	var tile := _skill(&"fire_tile")
	tile.projectile = _projectile(ProjectileData.Motion.STRAIGHT, 180)
	tile.projectile.speed = 0
	var carpet := _skill(&"fire_carpet", 8, 30, 10)
	carpet.no_hitbox = true
	carpet.move_distance = 150
	carpet.move_start = 8
	carpet.move_frames = 30
	carpet.trail_action = tile
	carpet.trail_interval = 10
	var sim := _sim(carpet, 400)
	for i in 45:
		_press(sim, i == 0)
	var tiles := _owned(sim, 0)
	_check(tiles.size() == 3, "a tile every 10 of 30 active frames (%d)" % tiles.size())
	if tiles.size() == 3:
		_check(tiles[0].pos != tiles[2].pos, "the tiles lie along the path")


func test_orbs_are_deterministic_and_restore() -> void:
	var a := _sim(_orb_skill(), 30)
	var b := _sim(_orb_skill(), 30)
	for i in 90:
		_press(a, i == 0)
		_press(b, i == 0)
	_check(a.snapshot() == b.snapshot(), "two runs give the same state")
	var saved := a.save_state()
	var at := a.snapshot()
	for i in 30:
		_press(a)
	a.load_state(saved)
	_check(a.snapshot() == at, "a saved state with orbs restores exactly")


# --- Heals ---

## The player (team 1), a teammate `ally_gap` px away, and an enemy dummy
## (team 2) close by, everyone at half Health.
func _party(skill: ActionData, ally_gap: int) -> CombatSim:
	var sim := _sim(skill, 10)
	sim.fighters[0].stats.team = 1
	sim.fighters[1].stats.team = 2
	var ally: FighterStats = PLAYER.duplicate()
	ally.team = 1
	sim.add_fighter(ally, Vector2i(0, ally_gap), 0)
	for f in sim.fighters:
		f.health_milli = f.max_health() * 500
	return sim


func _press3(sim: CombatSim, special := false) -> void:
	var p := SimInput.new()
	p.special_1 = special
	sim.step([p, SimInput.new(), SimInput.new()])


func _healed(sim: CombatSim, target: int) -> int:
	var total := 0
	for e in sim.events:
		if e.get("type", "") == "heal" and e.get("target", -1) == target:
			total += int(e.get("amount", 0))
	return total


func test_a_party_heal_reaches_allies_in_range() -> void:
	var prayer := _skill(&"prayer_of_mending")
	prayer.no_hitbox = true
	prayer.damage = 0
	prayer.heal = 20
	prayer.heal_radius = 150
	for gap in [100, 400]:
		var sim := _party(prayer, gap)
		var healed := [0, 0, 0]
		for i in 30:
			_press3(sim, i == 0)
			for k in 3:
				healed[k] += _healed(sim, k)
		_check(healed[0] > 0, "the caster is healed")
		_check(healed[1] == 0, "the enemy is never healed")
		if gap == 100:
			_check(healed[2] == healed[0], "an ally in range is healed as much (%d, %d)" % [healed[2], healed[0]])
		else:
			_check(healed[2] == 0, "an ally out of range is not healed")
	# Without a radius the heal is the caster's alone.
	prayer.heal_radius = 0
	var sim := _party(prayer, 100)
	var ally := 0
	for i in 30:
		_press3(sim, i == 0)
		ally += _healed(sim, 2)
	_check(ally == 0, "a self heal reaches no ally")


func test_a_healing_zone_pulses_and_strikes_nobody() -> void:
	var circle := _skill(&"hallowed_ground")
	circle.damage = 0
	circle.projectile = _projectile(ProjectileData.Motion.STRAIGHT, 200)
	circle.projectile.speed = 0
	circle.projectile.radius = 160
	circle.projectile.heal_pulse = 5
	circle.projectile.heal_interval = 60
	var sim := _party(circle, 100)
	var enemy_health := sim.fighters[1].health_milli
	var pulses := 0
	var hits := 0
	for i in 230:
		_press3(sim, i == 0)
		hits += _damage_to(sim, 1)
		for e in sim.events:
			if e.get("type", "") == "heal" and e.get("target", -1) == 2:
				pulses += 1
	_check(pulses >= 3, "the zone heals the ally every second it lasts (%d)" % pulses)
	_check(hits == 0 and sim.fighters[1].health_milli >= enemy_health, "the zone never strikes the enemy")
	_check(_owned(sim, 0).is_empty(), "the zone ends with its lifetime")


## Class identity: Heal needs Spirit, Hyperarmor Strength, the Mark Dexterity and
## Familiars Intelligence, on every stage of every Skill (follow-ups and carpet tiles too).
func test_only_their_stat_carries_the_uniques() -> void:
	var catalog: TrainingCatalog = load("res://data/training_catalog.tres")
	var all: Array[ActionData] = []
	all.append_array(catalog.specials)
	all.append_array(catalog.supers)
	var checked := 0
	for skill in all:
		var stages: Array[ActionData] = []
		var todo: Array[ActionData] = [skill]
		while not todo.is_empty():
			var a: ActionData = todo.pop_back()
			if a == null or stages.has(a):
				continue
			stages.append(a)
			todo.append(a.next_action)
			todo.append(a.trail_action)
		for a in stages:
			checked += 1
			var name := "%s (%s)" % [skill.display_name, a.id]
			if a.heal > 0 or (a.projectile != null and a.projectile.heal_pulse > 0):
				# A two-part Skill (hybrid classes) or one with a trail asks for Spirit through its second part.
				var needs_spirit := skill.requires_spirit > 0
				for pair in skill.requirements():
					needs_spirit = needs_spirit or pair[0] == "Spirit"
				_check(needs_spirit, "%s heals without needing Spirit" % name)
			if a.hyperarmor_percent > 0:
				_check(skill.requires_strength > 0, "%s has Hyperarmor without needing Strength" % name)
			if a.mark_percent > 0:
				_check(skill.requires_dexterity > 0, "%s Marks without needing Dexterity" % name)
			if a.projectile != null and a.projectile.familiar:
				_check(skill.requires_intelligence > 0, "%s calls a Familiar without needing Intelligence" % name)
	_check(checked > 300, "every Skill stage checked (%d)" % checked)


## A hybrid's pool leans both ways: plenty of Skills need only one parent's stat, so
## investing in a stat skews the offers, and a few balanced ones need both.
func test_hybrid_pools_lean_both_ways() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_pools.json"))
	var parents := {"gladiator": ["strength", "dexterity"], "crusader": ["strength", "spirit"],
		"druid": ["strength", "intelligence"], "assassin": ["intelligence", "dexterity"],
		"scholar": ["intelligence", "spirit"], "monk": ["dexterity", "spirit"]}
	for arch in parents:
		var counts := {"a": 0, "b": 0, "both": 0}
		var total := 0
		for kind in pools[arch]:
			for path in pools[arch][kind]:
				var s: ActionData = load(path)
				var a: int = s.get("requires_" + parents[arch][0])
				var b: int = s.get("requires_" + parents[arch][1])
				total += 1
				if a > 0 and b > 0:
					counts["both"] += 1
				elif a > 0:
					counts["a"] += 1
				elif b > 0:
					counts["b"] += 1
		for side in ["a", "b"]:
			_check(counts[side] * 100 >= total * 30, "%s: %d of %d Skills need only %s" % [arch, counts[side], total,
				parents[arch][0 if side == "a" else 1]])
		_check(counts["both"] > 0 and counts["both"] * 100 <= total * 35, "%s: %d balanced Skills of %d" % [arch, counts["both"], total])


## The enemy AI casts an orbiting or seeking Skill when the opponent is near its ring or seek range, not
## from speed x lifetime away (a straight shot's reach); a data override wins.
func test_the_ai_casts_orbit_and_seek_skills_from_their_ring() -> void:
	var seek := ProjectileData.new()
	seek.motion = ProjectileData.Motion.SEEK
	seek.speed = 360
	seek.lifetime = 480
	seek.radius = 14
	seek.orbit_radius = 60
	seek.seek_range = 420
	var orbit := ProjectileData.new()
	orbit.motion = ProjectileData.Motion.ORBIT
	orbit.speed = 360
	orbit.lifetime = 480
	orbit.radius = 14
	orbit.orbit_radius = 60
	var straight := ProjectileData.new()
	straight.speed = 360
	straight.lifetime = 480
	var a := ActionData.new()
	a.projectile = seek
	_check(EnemyAi.reach_of(a) == 60 + 420 + 14, "a seeker is cast from its ring plus its seek range")
	a.projectile = orbit
	_check(EnemyAi.reach_of(a) == 60 + 14, "an orbiter is cast when the opponent is in its ring")
	a.projectile = straight
	_check(EnemyAi.reach_of(a) > 2000, "a straight shot still reaches speed x lifetime")
	seek.ai_cast_range = 300
	a.projectile = seek
	_check(EnemyAi.reach_of(a) == 300, "ai_cast_range overrides it")
	var worst := 0
	for path in ["res://data/supers/raven_storm_projectile.tres", "res://data/supers/owl_parliament_court_projectile.tres",
			"res://data/supers/call_of_the_pack_projectile.tres"]:
		var shot: ProjectileData = load(path)
		a.projectile = shot
		worst = maxi(worst, EnemyAi.reach_of(a))
	_check(worst < 1000, "familiar Supers are cast from under 1000 px (%d)" % worst)
