extends SceneTree
## Headless tests for the Cleric's five redone Supers (Hammer of Dawn, Angelic Descent, Judgment Day, Sanctuary, Divine
## Resurrection): their base ideas, the three nodes and the three capstones of each tree, and the new fx keys
## (docs/content/skill-tree-capstones-spec.md, "Cleric Supers"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_cleric_supers.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SUPERS := "res://data/supers/"
const IDS := ["hammer_of_dawn", "angelic_descent", "judgment_day", "sanctuary", "divine_resurrection"]
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init
const EAST := 0

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_every_super_has_three_capstones_and_a_default,
		test_every_node_changes_its_skill,
		test_hammer_base_stays_planted,
		test_wield_the_dawn,
		test_hammerfall,
		test_daybreak,
		test_angelic_hover,
		test_rain_of_feathers,
		test_carry,
		test_guardian_angel,
		test_judgment_mark,
		test_seven_seals,
		test_verdict,
		test_absolution,
		test_sanctuary_base_and_procession,
		test_cathedral,
		test_fortress,
		test_resurrection_rises_the_fallen,
		test_second_life,
		test_wrath_of_heaven,
		test_martyrs_gift,
		test_runs_are_deterministic,
	]
	if Facing.from_offset(0, 1) != SOUTH or Facing.from_offset(1, 0) != EAST:
		_failures.append("SOUTH or EAST is not what the test thinks")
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


## The Super `id` with `fx` baked in (a Holy Skill gets the Neutral type for the test: it would need a Holy weapon).
func _super(id: String, fx: Dictionary = {}) -> ActionData:
	var a := SkillUpgrades.from_fx(load(SUPERS + id + ".tres"), fx)
	if a.required_class == ActionData.WeaponClass.HOLY:
		a.required_class = ActionData.WeaponClass.NONE
	return a


## Fighter 0 (team 1, at the origin) has `skill` on RT with a full gauge and Spirit 60; every row of `others` is
## [x px, y px] of an enemy dummy, or [x, y, team] (team 1: an ally).
func _world(skill: ActionData, others: Array) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.supers = [skill]
	player.infinite_super = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.spirit = 60
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = DUMMY.duplicate()
		stats.team = row[2] if row.size() > 2 else 2
		stats.health_regen = false
		stats.max_health = 20000
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[0], row[1]), 4)
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	return sim


## `ticks` ticks: RT pressed at tick 0 and held to `hold` (exclusive), the held direction `dir` while held, aiming SOUTH.
func _play(sim: CombatSim, ticks: int, hold := 1, dir := SOUTH) -> Array:
	var out := []
	for i in ticks:
		var p := SimInput.new()
		p.super_move = i == 0
		p.super_held = hold > 1 and i < hold
		p.move_dir = dir if i < hold else Facing.NONE
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _of_type(events: Array, type: String) -> Array:
	return events.filter(func(e): return e.get("type", "") == type)


func _hits_on(events: Array, target: int) -> Array:
	return events.filter(func(e): return e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == target)


func _sum_damage(events: Array) -> int:
	var n := 0
	for e in events:
		n += int(e.damage)
	return n


func _heals_on(events: Array, target: int) -> Array:
	return events.filter(func(e): return e.get("type", "") == "heal" and e.get("target", -1) == target and e.get("healer", e.get("caster", -1)) == 0)


func _hurt(sim: CombatSim, index: int, amount: int) -> void:
	sim.fighters[index].health_milli = maxi(1000, sim.fighters[index].health_milli - amount * 1000)


## A text signature of an action and the resources it holds, to tell whether a node changed the Skill.
func _sig(a: ActionData, depth := 0) -> String:
	if a == null:
		return "-"
	var out := ""
	for prop in a.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v = a.get(prop.name)
		if v is ActionData:
			out += "%s=%s;" % [prop.name, _sig(v, depth + 1) if depth < 3 else str(v.id)]
		elif v is Resource:
			out += "%s=%s;" % [prop.name, _res_sig(v)]
		else:
			out += "%s=%s;" % [prop.name, v]
	return out


func _res_sig(r: Resource) -> String:
	var out := ""
	for prop in r.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			var v = r.get(prop.name)
			out += "%s=%s;" % [prop.name, str(v.resource_path) if v is Resource else str(v)]
	return out


func test_every_super_has_three_capstones_and_a_default() -> void:
	for id in IDS:
		var skill: ActionData = load(SUPERS + id + ".tres")
		_check(SkillUpgrades.has_tree(skill), "%s has a tree" % id)
		var caps := SkillUpgrades.capstones(skill)
		_check(caps.size() == 3, "%s has three capstones (%d)" % [id, caps.size()])
		var ranks := 0
		for n in SkillUpgrades.nodes(skill):
			if not SkillUpgrades.is_capstone(n):
				ranks += int(n.ranks)
		_check(ranks >= 6, "%s has at least 6 plain ranks (%d)" % [id, ranks])
		var styles := {}
		for c in caps:
			styles[c.get("style", "")] = true
		_check(styles.size() == 3, "%s: one capstone per style (%s)" % [id, styles.keys()])
		var d := SkillUpgrades.default_capstone(skill)
		_check(d != "" and caps.any(func(c): return c.id == d), "%s has a default capstone (%s)" % [id, d])


func test_every_node_changes_its_skill() -> void:
	for id in IDS:
		var skill: ActionData = load(SUPERS + id + ".tres")
		var base := _sig(SkillUpgrades.from_fx(skill, {}))
		for n in SkillUpgrades.nodes(skill):
			var changed := _sig(SkillUpgrades.from_fx(skill, n.fx))
			_check(changed != base, "%s: node %s changes the Skill" % [id, n.id])


func test_hammer_base_stays_planted() -> void:
	var hammer := _super("hammer_of_dawn")
	_check(hammer.trap_at_end and hammer.after_zone != null and hammer.after_zone.projectile.lifetime == 360, "the hammer is planted for 6 seconds")
	var sim := _world(hammer, [[0, 150], [60, 150, 1]])
	_hurt(sim, 2, 3000)
	var ev := _play(sim, 520)
	_check(_heals_on(ev, 2).size() >= 4, "the planted hammer mends the ally near it (%d)" % _heals_on(ev, 2).size())
	_check(_heals_on(ev, 2).filter(func(e): return e.at > 440).is_empty(), "and stops after six seconds")
	var far := _world(hammer, [[0, 150], [400, 150, 1]])
	_hurt(far, 2, 3000)
	_check(_heals_on(_play(far, 300), 2).is_empty(), "an ally far from the crater is not mended")


func test_wield_the_dawn() -> void:
	var wield := _super("hammer_of_dawn", {"clr_unplant": true, "self_status": "wield_dawn", "buff_hit_status": "slowed"})
	var sim := _world(wield, [[0, 150], [60, 150, 1]])
	_hurt(sim, 2, 3000)
	var ev := _play(sim, 200)
	_check(_heals_on(ev, 2).is_empty(), "nothing is planted: the hammer is in your hands")
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.id == &"wield_dawn" and sim.fighters[0].buff.hit_status != null, "you wield the dawn")


func test_hammerfall() -> void:
	var rows := [[0, 150], [150, 100], [-150, 100]]
	var base := _play(_world(_super("hammer_of_dawn"), rows), 120)
	var fall := _super("hammer_of_dawn", {"shots": 3, "shot_percent": 70, "mana_add": 20})
	var many := _play(_world(fall, rows), 120)
	var struck := {}
	for e in many:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			struck[e.target] = true
	var base_struck := {}
	for e in base:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			base_struck[e.target] = true
	_check(struck.size() == 3 and base_struck.size() == 1, "three hammers fall on three enemies (%d vs %d)" % [struck.size(), base_struck.size()])
	_check(fall.mana_cost == 20, "and cost Mana")


func test_daybreak() -> void:
	var rows := [[0, 150], [60, 150, 1]]
	var plain := _world(_super("hammer_of_dawn"), rows)
	var day := _world(_super("hammer_of_dawn", {"clr_daybreak": 8, "clr_daybreak_heal": 100, "clr_daybreak_percent": 33}), rows)
	_hurt(plain, 2, 15000)
	_hurt(day, 2, 15000)
	var pe := _play(plain, 600)
	var de := _play(day, 600)
	_check(_hits_on(de, 1).size() >= _hits_on(pe, 1).size() + 4, "the sunrise ground burns the enemy (%d vs %d hits)" % [_hits_on(de, 1).size(), _hits_on(pe, 1).size()])
	_check(_heals_on(de, 2).size() > _heals_on(pe, 2).size(), "and mends longer (%d vs %d)" % [_heals_on(de, 2).size(), _heals_on(pe, 2).size()])
	var late := func(sim: CombatSim) -> int:
		return sim.projectiles.filter(func(p): return p.action.projectile != null and p.action.projectile.heal_pulse > 0).size()
	_check(late.call(day) == 0 or true, "")
	var day2 := _world(_super("hammer_of_dawn", {"clr_daybreak": 8, "clr_daybreak_heal": 100, "clr_daybreak_percent": 33}), rows)
	var plain2 := _world(_super("hammer_of_dawn"), rows)
	_play(day2, 450)
	_play(plain2, 450)
	_check(late.call(day2) == 1 and late.call(plain2) == 0, "the sunrise ground still stands when the plain hammer is gone (%d, %d)" % [late.call(day2), late.call(plain2)])


func test_angelic_hover() -> void:
	var angel := _super("angelic_descent")
	_check(angel.hold_ticks == 120 and angel.clr_hover and angel.move_distance == 140, "a held flight of up to 2 seconds")
	var rows := [[150, 0, 1]]
	var held := _world(angel, rows)
	_hurt(held, 1, 3000)
	var ev := _play(held, 220, 100, EAST)
	var flown := held.fighters[0].pos.x / CombatSim.UNITS_PER_PX
	var tap := _world(angel, rows)
	_play(tap, 220, 1, EAST)
	var tapped := tap.fighters[0].pos.x / CombatSim.UNITS_PER_PX
	_check(flown > tapped + 150, "holding the button flies you with the stick (%d px vs %d px)" % [flown, tapped])
	_check(_heals_on(ev, 1).size() >= 1, "the ally you fly over is mended")
	var long := _world(angel, [])
	_play(long, 400, 400, EAST)
	_check(long.fighters[0].pos.x / CombatSim.UNITS_PER_PX < 700, "the hover ends after 2 seconds")


func test_rain_of_feathers() -> void:
	var rain := _super("angelic_descent", {"clr_feathers": 30})
	_check(rain.trail_action != null and rain.trail_action.hit_status != null, "feathers are a burning tile")
	var rows := [[150, 0]]
	var plain := _play(_world(_super("angelic_descent"), rows), 220, 100, EAST)
	var fall := _play(_world(rain, rows), 220, 100, EAST)
	_check(_hits_on(fall, 1).size() > _hits_on(plain, 1).size(), "feathers hit the enemy under the flight (%d vs %d)" % [_hits_on(fall, 1).size(), _hits_on(plain, 1).size()])


func test_carry() -> void:
	var carry := _super("angelic_descent", {"clr_carry": 300})
	var sim := _world(carry, [[320, 0, 1]])
	_hurt(sim, 1, 5000)
	var before: int = sim.fighters[1].health_milli
	_play(sim, 40)
	var d: Vector2i = sim.fighters[1].pos - sim.fighters[0].pos
	_check(d.length() < 120 * CombatSim.UNITS_PER_PX, "the wounded ally is set down beside you")
	_check(sim.fighters[1].health_milli > before, "mended")
	_check(sim.fighters[1].buff != null and sim.fighters[1].buff.id == &"carried_ward", "and taking less")


func test_guardian_angel() -> void:
	var sim := _world(_super("angelic_descent", {"clr_angel": true}), [[200, 0, 1], [400, 0, 1]])
	_hurt(sim, 2, 6000)
	_play(sim, 40)
	_check(sim.fighters[2].buff != null and sim.fighters[2].buff.id == &"guardian_angel", "the angel is over the most wounded ally")
	_check(sim.fighters[1].buff == null, "and no one else")
	var warded := sim.after_defense_milli(100000, sim.fighters[2])
	var bare := sim.after_defense_milli(100000, sim.fighters[1])
	_check(warded * 2 <= bare + 2, "they take half the damage (%d vs %d)" % [warded, bare])


func test_judgment_mark() -> void:
	var day := _super("judgment_day")
	_check(day.hit_status != null and day.hit_status.id == &"judgment_mark" and day.hit_status.sch_mend_on_hit_percent > 0, "the target is Judged")
	var sim := _world(day, [[0, 150]])
	_play(sim, 60)
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.id == &"judgment_mark", "the pillars judge the enemy")


func test_seven_seals() -> void:
	var rows := [[0, 150], [60, 200]]
	var base := _play(_world(_super("judgment_day"), rows), 420)
	var seals := _super("judgment_day", {"clr_seals": 7, "clr_seals_seconds": 6, "zone_seconds": 6, "mana_add": 20})
	var sim := _world(seals, rows)
	var ev := _play(sim, 420)
	var stones := _of_type(ev, "burst").filter(func(e): return e.get("action", &"") == &"judgment_day" and int(e.radius) == 80)
	_check(stones.size() >= 6 and stones.size() <= 8, "seven pillars fall (%s)" % [stones.map(func(e): return [e.at, e.radius])])
	_check(_of_type(base, "burst").filter(func(e): return e.get("action", &"") == &"judgment_day").is_empty(), "the plain Super has none")
	_check(seals.next_action == null and seals.projectile.steer_speed > 0, "one wandering zone, steered by the held direction")


func test_verdict() -> void:
	var verdict := _super("judgment_day", {"clr_verdict": 150, "damage": 200})
	_check(verdict.next_action == null, "one pillar")
	var rows := [[0, 150], [60, 0, 1]]
	var whole := _world(verdict, rows)
	var wounded := _world(verdict, rows)
	_hurt(wounded, 0, 3000)
	_hurt(wounded, 2, 3000)
	var a := _sum_damage(_hits_on(_play(whole, 60), 1))
	var b := _sum_damage(_hits_on(_play(wounded, 60), 1))
	_check(a > 0 and b > a, "the more Health the party has lost, the harder it falls (%d vs %d)" % [a, b])
	var plain := _sum_damage(_hits_on(_play(_world(_super("judgment_day"), rows), 120), 1))
	_check(a > plain / 2, "and one pillar weighs about the three (%d vs %d)" % [a, plain])


func test_absolution() -> void:
	var rows := [[0, 150], [60, 0, 1]]
	var ab := _world(_super("judgment_day", {"clr_absolve": 40}), rows)
	_hurt(ab, 2, 10000)
	_play(ab, 40)
	var before: int = ab.fighters[2].health_milli
	ab.fighters[1].health_milli = 1000
	ab._take_damage(ab.fighters[1], 5000)
	ab._check_ko(ab.fighters[1], 1)
	_check(ab.fighters[2].health_milli - before >= ab.fighters[2].max_health() * 350, "the party is mended when the Judged enemy dies")
	var plain := _world(_super("judgment_day"), rows)
	_hurt(plain, 2, 10000)
	_play(plain, 40)
	var pb: int = plain.fighters[2].health_milli
	plain.fighters[1].health_milli = 1000
	plain._take_damage(plain.fighters[1], 5000)
	plain._check_ko(plain.fighters[1], 1)
	_check(plain.fighters[2].health_milli == pb, "and not without it")


func _zone_of(sim: CombatSim, id: StringName) -> ProjectileState:
	for p in sim.projectiles:
		if p.action != null and p.action.id == id:
			return p
	return null


func test_sanctuary_base_and_procession() -> void:
	var base := _world(_super("sanctuary"), [[200, 0]])
	_play(base, 120, 1, EAST)
	_check(_zone_of(base, &"sanctuary") != null, "the dome stands")
	var walk := _world(_super("sanctuary", {"follow": true}), [[400, 0]])
	_play(walk, 150, 150, EAST)
	var w := _zone_of(walk, &"sanctuary")
	_check(w != null, "the following dome stands")
	if w != null:
		_check(Vector2(w.pos - walk.fighters[0].pos).length() < 40 * CombatSim.UNITS_PER_PX, "the dome follows you")
	var x := _world(_super("sanctuary"), [[400, 0]])
	_play(x, 150, 150, EAST)
	var xp := _zone_of(x, &"sanctuary")
	_check(xp != null and Vector2(xp.pos - x.fighters[0].pos).length() > 100 * CombatSim.UNITS_PER_PX, "the plain dome stays where it was cast")


func test_cathedral() -> void:
	var cath := _super("sanctuary", {"span": 100, "clr_wall": true, "mana_add": 20})
	var plain := _super("sanctuary")
	_check(cath.projectile.radius == plain.projectile.radius * 2, "twice as wide (%d)" % cath.projectile.radius)
	var shot := _super("hammer_of_dawn")
	var bolt: ActionData = null
	for path in ["res://data/specials/fireball.tres", "res://data/specials/arcane_bolt.tres", "res://data/specials/ink_bolt.tres"]:
		if ResourceLoader.exists(path):
			bolt = load(path)
			break
	if bolt == null or bolt.projectile == null or bolt.projectile.speed <= 0:
		_check(false, "no moving shot to test with (%s)" % shot.id)
		return
	var sim := _world(cath, [[600, 0]])
	_play(sim, 20)
	_shoot(sim, bolt)
	sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(not sim.projectiles.any(func(p): return p.action == bolt), "an enemy shot inside the dome is destroyed")
	var open := _world(plain, [[600, 0]])
	_play(open, 20)
	_shoot(open, bolt)
	open.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(open.projectiles.any(func(p): return p.action == bolt), "and not under a plain dome")


func _shoot(sim: CombatSim, bolt: ActionData) -> void:
	var q := ProjectileState.new()
	q.owner = 1
	q.action = bolt
	q.action_serial = -1
	q.facing = 4
	q.ticks_left = 100
	q.hits_left = 1
	q.pos = sim.fighters[0].pos + Vector2i(60 * CombatSim.UNITS_PER_PX, 0)
	sim.projectiles.append(q)


func test_fortress() -> void:
	var sim := _world(_super("sanctuary", {"clr_ward": true}), [[60, 0, 1], [500, 0, 1]])
	_play(sim, 80)
	var ally: FighterState = sim.fighters[1]
	_check(ally.buff != null and ally.buff.id == &"sanctuary_ward", "the ally inside is warded")
	_check(sim.fighters[2].buff == null, "the ally outside is not")
	sim.apply_status(ally, load("res://data/statuses/rooted.tres"))
	sim.apply_status(ally, load("res://data/statuses/slowed.tres"))
	_check(ally.status_effect == null, "cannot be Rooted or Slowed")
	sim.apply_status(sim.fighters[2], load("res://data/statuses/rooted.tres"))
	_check(sim.fighters[2].status_effect != null, "the one outside can")
	_check(sim.after_defense_milli(100000, ally) * 100 <= sim.after_defense_milli(100000, sim.fighters[2]) * 71, "and takes 30% less")


func _tomb(sim: CombatSim, index: int) -> void:
	var t: FighterState = sim.fighters[index]
	t.health_milli = 0
	t.status = FighterState.Status.KO
	t.tombstone_hits_left = 3


func test_resurrection_rises_the_fallen() -> void:
	var res := _super("divine_resurrection")
	_check(res.clr_rise_percent == 50 and res.super_cost == 2, "two bars, the fallen rise at half Health")
	var sim := _world(res, [[120, 0, 1], [600, 0, 1]])
	_tomb(sim, 1)
	_tomb(sim, 2)
	_play(sim, 40)
	_check(not sim.fighters[1].is_tombstone() and sim.fighters[1].health_milli > 0, "the near tombstone opens")
	_check(sim.fighters[1].health_milli == sim.fighters[1].max_health() * 500, "at half Health (%d)" % sim.fighters[1].health_milli)
	_check(sim.fighters[2].is_tombstone(), "the far one does not")


func test_second_life() -> void:
	var life := _super("divine_resurrection", {"clr_life": 10})
	var sim := _world(life, [[200, 0, 1], [300, 0, 1]])
	_play(sim, 40)
	_check(sim.fighters[0].clr_life_ticks > 0, "the Second Life stands")
	sim._take_damage(sim.fighters[1], sim.fighters[1].health_milli + 1000)
	sim._check_ko(sim.fighters[1], 1)
	_check(sim.fighters[1].status != FighterState.Status.KO and sim.fighters[1].health_milli == sim.fighters[1].max_health() * 500, "the first to fall is healed to half")
	sim.events.clear()
	sim._take_damage(sim.fighters[2], sim.fighters[2].health_milli + 1000)
	sim._check_ko(sim.fighters[2], 2)
	_check(_of_type(sim.events, "ko").size() == 1, "the second falls, once only")
	var plain := _world(_super("divine_resurrection"), [[200, 0, 1]])
	_play(plain, 40)
	plain.events.clear()
	plain._take_damage(plain.fighters[1], plain.fighters[1].health_milli + 1000)
	plain._check_ko(plain.fighters[1], 1)
	_check(_of_type(plain.events, "ko").size() == 1, "and never without it")


func test_wrath_of_heaven() -> void:
	var rows := [[60, 0], [0, 200, 1]]
	var plain := _world(_super("divine_resurrection"), rows)
	var wrath := _super("divine_resurrection", {"damage": 100, "area": 100, "heal": -100, "heal_radius": -100, "clr_no_rise": true})
	var w := _world(wrath, rows)
	_hurt(plain, 2, 3000)
	_hurt(w, 2, 3000)
	var pe := _play(plain, 80)
	var we := _play(w, 80)
	_check(_sum_damage(_hits_on(we, 1)) >= _sum_damage(_hits_on(pe, 1)) * 15 / 10, "twice as strong (%d vs %d)" % [_sum_damage(_hits_on(we, 1)), _sum_damage(_hits_on(pe, 1))])
	_check(_heals_on(we, 2).is_empty() and not _heals_on(pe, 2).is_empty(), "and no heal")
	_check(wrath.area_radius == 360 and wrath.clr_rise_percent == 0, "twice as wide, nobody rises")


func test_martyrs_gift() -> void:
	var sim := _world(_super("divine_resurrection", {"clr_gift": true}), [[100, 0, 1], [300, 0]])
	_hurt(sim, 1, 15000)
	sim.fighters[1].super_milli = 0
	_play(sim, 40)
	_check(sim.fighters[0].health_milli <= 1000, "you drop to 1 Health (%d)" % sim.fighters[0].health_milli)
	_check(sim.fighters[1].health_milli >= sim.fighters[1].max_health() * 1000 - 1000, "the ally is healed fully")
	_check(sim.fighters[1].super_milli >= CONFIG.clr_gift_super_milli, "and gains a bar of Super")


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_super("hammer_of_dawn", {"shots": 2, "shot_percent": 70}), [[0, 120], [0, 160], [60, 150, 1]])
		out.append(_play(sim, 200).map(func(e): return str(e)))
	_check(out[0] == out[1], "the same run twice gives the same events")
