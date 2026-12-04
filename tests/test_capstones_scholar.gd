extends SceneTree
## Headless tests for the Scholar: its two-part hybrid Skills (Illuminated Bolt and Owl of Mercy: ActionData.part2 whose
## second part heals, `sch_mends`) and the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Scholar"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_scholar.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SUPERS_DIR := "res://data/supers/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_heals_not_hurts,
		test_part2_requirements_count,
		test_illuminated_bolt,
		test_owl_of_mercy,
		test_mend_targets,
		test_every_capstone_changes_its_skill,
		test_nurse,
		test_war_pulse_orbit,
		test_wander,
		test_fire_trail,
		test_twin,
		test_tile_mend_and_mend_hit,
		test_statuses,
		test_vigil,
		test_ally_heals_and_shots,
		test_owl_court,
		test_hymn_of_dawn,
		test_bullet_hell,
		test_last_rites,
		test_apocrypha,
		test_runs_are_deterministic,
	]
	if Facing.from_offset(0, 1) != SOUTH:
		_failures.append("SOUTH is not Facing.from_offset(0, 1)")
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


## The real Skill `id` with `fx` baked in. A Magic Skill gets the Neutral type for the test (it would need a Magic weapon
## in hand to start): it still scales by the Intelligence it requires.
func _skill(id: String, fx: Dictionary = {}) -> ActionData:
	var a := SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)
	if a.required_class == ActionData.WeaponClass.MAGIC or a.required_class == ActionData.WeaponClass.HOLY:
		a.required_class = ActionData.WeaponClass.NONE
	return a


## Fighter 0 (team 1, at the origin) has `skill` on Special 1 (and `second` on Special 2) with Intelligence `int_points`
## and Spirit `spirit_points`; every row of `others` is [x px, y px] of an enemy dummy, or [x, y, team] (team 1: an ally).
func _world(skill: ActionData, others: Array, int_points := 40, spirit_points := 40, second: ActionData = null) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, second]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.intelligence = int_points
	player.spirit = spirit_points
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
	return sim


## One tick: Special 1 pressed at the ticks in `presses`, Special 2 at `second`, the Combo at `normals`, aiming SOUTH.
func _tick(sim: CombatSim, i: int, presses: Array, normals := [], second := []) -> void:
	var p := SimInput.new()
	p.special_1 = presses.has(i)
	p.special_2 = second.has(i)
	p.normal = normals.has(i)
	p.move_dir = SOUTH if presses.has(i) or normals.has(i) or second.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _play(sim: CombatSim, ticks: int, normals := [], second := [], presses := [0]) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, presses, normals, second)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _hits_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == target:
			out.append(int(e.damage))
	return out


func _all_hits(events: Array) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			out.append(int(e.damage))
	return out


func _of_type(events: Array, type: String) -> Array:
	return events.filter(func(e): return e.get("type", "") == type)


## The heals (amounts) fighter 0's Skill gave to `target`.
func _heals_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "heal" and e.get("healer", -1) == 0 and e.get("target", -1) == target:
			out.append(int(e.amount))
	return out


func _sum(a: Array) -> int:
	var n := 0
	for x in a:
		n += int(x)
	return n


## The damage (milli) of one hit of `a` with the given stats.
func _damage(a: ActionData, int_points: int, spirit_points: int) -> int:
	var sim := _world(a, [], int_points, spirit_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


## The size (milli) of the second part's number, as the mend would heal it.
func _mend_number(a: ActionData, int_points: int, spirit_points: int) -> int:
	var sim := _world(a, [], int_points, spirit_points)
	return sim._part_damage_milli(sim.fighters[0], a, a.part2, false)


func test_part2_heals_not_hurts() -> void:
	for id in ["ink_bolt", "hunting_owl"]:
		var a := _skill(id)
		_check(a.part2 != null and a.part2.sch_mends, "%s has a second part that heals" % id)
		_check(a.part2.required_class == ActionData.WeaponClass.HOLY, "%s: the mend is Holy" % id)
		var base := _damage(a, 40, 40)
		_check(_damage(a, 40, 100) == base, "%s: Spirit does not grow the damage (the first part is pure Intelligence)" % id)
		_check(_damage(a, 100, 40) > base, "%s: Intelligence grows the damage" % id)
		var heal := _mend_number(a, 40, 40)
		_check(_mend_number(a, 40, 100) > heal and heal > 0, "%s: Spirit grows the mend" % id)
		_check(_mend_number(a, 100, 40) == heal, "%s: Intelligence does not grow the mend" % id)
		var plain := a.duplicate()
		plain.part2 = null
		_check(_damage(plain, 40, 40) == base, "%s: the mend adds nothing to the damage number" % id)


func test_part2_requirements_count() -> void:
	for id in ["ink_bolt", "hunting_owl"]:
		var a: ActionData = load(SPECIALS + id + ".tres")
		var names := a.requirements().map(func(r): return r[0])
		_check(names.has("Int") and names.has("Spirit"), "%s asks for Intelligence and Spirit (%s)" % [id, names])


func test_illuminated_bolt() -> void:
	# An enemy 120 px south, a wounded ally close to it, the user 0 px.
	var a := _skill("ink_bolt")
	var sim := _world(a, [[0, 120], [0, 160, 1]], 40, 40)
	sim.fighters[2].health_milli = 5000 * 1000
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	var before := sim.fighters[2].health_milli
	var ev := _play(sim, 60)
	_check(not _hits_on(ev, 1).is_empty(), "the ink hits the enemy")
	var slowed: bool = sim.fighters[1].status_effect != null
	_check(slowed, "the ink Slows the enemy")
	_check(_sum(_heals_on(ev, 2)) > 0 and sim.fighters[2].health_milli > before, "the light mends the ally nearest to the enemy")
	_check(_heals_on(ev, 0).is_empty(), "and not the user, who stands farther")
	var plain := a.duplicate()
	plain.part2 = null
	var sim2 := _world(plain, [[0, 120], [0, 160, 1]], 40, 40)
	sim2.fighters[2].health_milli = 5000 * 1000
	var ev2 := _play(sim2, 60)
	_check(_heals_on(ev2, 2).is_empty(), "without the second part nothing is mended")
	_check(_hits_on(ev, 1) == _hits_on(ev2, 1), "the damage is the same either way")


func test_owl_of_mercy() -> void:
	var a := _skill("hunting_owl")
	var sim := _world(a, [[0, 160]], 40, 40)
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	var before := sim.fighters[0].health_milli
	var ev := _play(sim, 220)
	var hits := _hits_on(ev, 1)
	var heals := _heals_on(ev, 0)
	_check(hits.size() >= 2, "the owl strikes more than once (%d)" % hits.size())
	_check(heals.size() == hits.size(), "each strike mends the user once (%d heals, %d strikes)" % [heals.size(), hits.size()])
	_check(sim.fighters[0].health_milli > before, "the user is healed")
	var plain := a.duplicate()
	plain.part2 = null
	var sim2 := _world(plain, [[0, 160]], 40, 40)
	sim2.fighters[0].health_milli = sim2.fighters[0].max_health() * 500
	_play(sim2, 220)
	_check(sim2.fighters[0].health_milli == before, "the plain owl mends nobody")


## `sch_mend_who` picks who is mended: 1 the user, 2 the most wounded ally, 3 every ally near the user, 4 every ally
## near the enemy.
func test_mend_targets() -> void:
	var rows := [[0, 200], [60, 220, 1], [-60, 230, 1], [400, 400, 1]]
	var seen := {}
	for who in [1, 2, 3, 4]:
		var a := _skill("ink_bolt")
		a.part2 = a.part2.duplicate()
		a.part2.sch_mend_who = who
		var sim := _world(a, rows, 40, 40)
		sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
		sim.fighters[2].health_milli = 3000 * 1000
		sim.fighters[3].health_milli = 9000 * 1000
		var ev := _play(sim, 60)
		seen[who] = [_sum(_heals_on(ev, 0)), _sum(_heals_on(ev, 2)), _sum(_heals_on(ev, 3)), _sum(_heals_on(ev, 4))]
	_check(seen[1][0] > 0 and seen[1][1] == 0 and seen[1][2] == 0, "who 1: only the user (%s)" % [seen[1]])
	_check(seen[2][1] > 0 and seen[2][0] == 0 and seen[2][2] == 0, "who 2: the most wounded ally (%s)" % [seen[2]])
	_check(seen[3][0] > 0 and seen[3][1] > 0 and seen[3][2] > 0 and seen[3][3] == 0, "who 3: every ally near the user (%s)" % [seen[3]])
	_check(seen[4][1] > 0 and seen[4][2] > 0 and seen[4][0] == 0 and seen[4][3] == 0, "who 4: allies near the enemy (%s)" % [seen[4]])


## The player's `skill` against enemies `rows`; every ally of the rows starts at a fifth of its Health.
func _wounded_world(skill: ActionData, rows: Array, int_points := 40, spirit_points := 40) -> CombatSim:
	var sim := _world(skill, rows, int_points, spirit_points)
	for k in range(1, sim.fighters.size()):
		if sim.fighters[k].stats.team == 1:
			sim.fighters[k].health_milli = 4000 * 1000
	return sim


## The most projectiles of fighter 0 satisfying `test` at any one moment over `ticks`.
func _most(sim: CombatSim, ticks: int, test: Callable, presses := [0]) -> int:
	var most := 0
	for i in ticks:
		_tick(sim, i, presses)
		var n := 0
		for p in sim.projectiles:
			if p.owner == 0 and test.call(p):
				n += 1
		most = maxi(most, n)
	return most


func _differs(a: Object, b: Object, depth: int) -> bool:
	if a == null or b == null:
		return a != b
	if depth > 3:
		return false
	for name in StateUtil.names_of(a):
		if name in ["baked_fx", "baked_nodes", "baked_from", "baked_tile"]:
			continue
		var x: Variant = a.get(name)
		var y: Variant = b.get(name)
		if x is Resource or y is Resource:
			if x == y:
				continue
			if x is Resource and y is Resource and x.resource_path != "" and x.resource_path == y.resource_path:
				continue
			if _differs(x, y, depth + 1):
				return true
		elif x is Array and y is Array:
			if x.size() != y.size():
				return true
		elif x != y:
			return true
	return false


## Every node of the Scholar's file changes its Skill in a way the data shows (never a capstone that does nothing).
func test_every_capstone_changes_its_skill() -> void:
	var file := FileAccess.open("res://tools/data/skill_trees/scholar.json", FileAccess.READ)
	if file == null:
		_check(false, "tools/data/skill_trees/scholar.json exists")
		return
	var json: Dictionary = JSON.parse_string(file.get_as_text())
	_check(json.trees.size() == 17, "12 Specials and 5 Supers (%d)" % json.trees.size())
	var pool: Dictionary = JSON.parse_string(FileAccess.open("res://data/skill_pools.json", FileAccess.READ).get_as_text())
	for path in json.trees:
		var tree: Dictionary = json.trees[path]
		_check(pool.scholar.special.has(path) or pool.scholar.super.has(path) or pool.scholar.ultimate.has(path), "%s is a Scholar Skill" % path.get_file())
		var skill: ActionData = load(path)
		var plain := SkillUpgrades.from_fx(skill, {})
		var caps := 0
		var plains := 0
		var ranks := 0
		var ids := []
		for n in tree.nodes:
			ids.append(n.id)
			_check(_differs(plain, SkillUpgrades.from_fx(skill, n.fx), 0), "%s / %s changes the Skill" % [path.get_file(), n.id])
			if n.get("capstone", false):
				caps += 1
			else:
				plains += 1
				ranks += int(n.ranks)
		var want := 3 if path.contains("/supers/") else 4
		_check(caps == 3 and plains == want, "%s has %d plain nodes and 3 capstones (%d, %d)" % [path.get_file(), want, plains, caps])
		_check(ranks >= (6 if path.contains("/supers/") else 10), "%s has enough ranks (%d)" % [path.get_file(), ranks])
		_check(ids.has(tree.default_capstone), "%s names a default capstone that exists" % path.get_file())


## A familiar that circles the most wounded ally mends them (Bookmark, Nurse Owl, Guardian Light).
func test_nurse() -> void:
	for id in ["page_wisp", "hunting_owl", "burning_familiar"]:
		var rows := [[0, 400], [220, 0, 1]]
		var plain := _wounded_world(_skill(id), rows)
		var nurse := _wounded_world(_skill(id, {"sch_nurse": 8}), rows)
		var a := _heals_on(_play(plain, 260), 2)
		var b := _heals_on(_play(nurse, 260), 2)
		_check(b.size() > a.size(), "%s: the nurse mends the ally (%d vs %d)" % [id, b.size(), a.size()])
		_check(nurse.fighters[2].health_milli > plain.fighters[2].health_milli, "%s: the ally is healthier" % id)


func test_war_pulse_orbit() -> void:
	var rows := [[0, 150], [150, 0, 1]]
	var base := _wounded_world(_skill("familiar_tome"), rows)
	var heals := _heals_on(_play(base, 300), 2)
	_check(heals.size() > 0, "the plain tome mends")
	var war := _wounded_world(_skill("familiar_tome", {"sch_war": true}), rows)
	var ev := _play(war, 300)
	_check(_heals_on(ev, 2).is_empty() and _heals_on(ev, 0).is_empty(), "the war tome mends nobody")
	_check(not _hits_on(ev, 1).is_empty(), "and hunts the enemy")
	var big := _wounded_world(_skill("familiar_tome", {"sch_pulse": 100}), rows)
	var more := _sum(_heals_on(_play(big, 300), 2))
	var one := _sum(heals)
	_check(more > one, "twice the pulse mends more (%d vs %d)" % [more, one])
	var wide := _skill("familiar_tome", {"sch_orbit": 60})
	_check(wide.projectile.orbit_radius == 128, "the circle is 60%% wider (%d)" % wide.projectile.orbit_radius)


func test_wander() -> void:
	var a := _skill("lexicon_storm", {"sch_wander": 140})
	_check(a.projectile.speed == 0 and a.projectile.steer_speed == 140 and not a.projectile.familiar, "the ring becomes a steered storm")
	var sim := _world(a, [[0, 200]], 61, 40)
	var x0 := -1
	var x1 := -1
	var hits := 0
	for i in 200:
		var p := SimInput.new()
		p.special_1 = i == 0
		p.move_dir = SOUTH if i == 0 else (Facing.from_offset(1, 0) if i > 110 else Facing.NONE)
		var inputs: Array[SimInput] = [p, SimInput.new()]
		sim.step(inputs)
		for e in sim.events:
			if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
				hits += 1
		for q in sim.projectiles:
			if q.owner == 0 and i == 112:
				x0 = q.pos.x
			if q.owner == 0 and i == 160:
				x1 = q.pos.x
	_check(hits > 0, "the storm cuts the enemy")
	_check(x0 != -1 and x1 > x0, "the held direction sends the storm east (%d to %d)" % [x0, x1])


func test_fire_trail() -> void:
	var rows := [[0, 300]]
	var plain := _world(_skill("burning_familiar"), rows)
	var fire := _world(_skill("burning_familiar", {"sch_fire_trail": 40}), rows)
	var is_fire := func(p): return str(p.action.id).ends_with("_fire")
	_check(_most(plain, 200, is_fire) == 0, "no fire without the capstone")
	_check(_most(fire, 200, is_fire) >= 2, "the familiar leaves patches of fire")


func test_twin() -> void:
	var rows := [[0, 400], [220, 0, 1]]
	var twin := _wounded_world(_skill("burning_familiar", {"sch_twin": 8}), rows)
	var is_fam := func(p): return p.action.projectile != null and p.action.projectile.familiar
	_check(_most(twin, 200, is_fam) == 2, "two familiars at once")
	var ev := _play(_wounded_world(_skill("burning_familiar", {"sch_twin": 8}), rows), 260)
	_check(_heals_on(ev, 2).size() > 0, "the second one mends the wounded ally")
	var plain := _wounded_world(_skill("burning_familiar"), rows)
	_check(_heals_on(_play(plain, 260), 2).is_empty(), "the plain familiar mends nobody")


func test_tile_mend_and_mend_hit() -> void:
	var rows := [[18, 70], [26, 72, 1]]
	var foot := _wounded_world(_skill("margin_notes", {"sch_tile_mend": 100}), rows)
	var ev := _play(foot, 120)
	_check(not _hits_on(ev, 1).is_empty(), "the glyph burns the enemy")
	_check(_heals_on(ev, 2).size() > 0, "and mends the ally nearest to it")
	var plain := _wounded_world(_skill("margin_notes"), rows)
	_check(_heals_on(_play(plain, 120), 2).is_empty(), "no mending without Footnotes")
	var hit := _wounded_world(_skill("ink_bolt", {"sch_no_mend": true, "sch_mend_hit": 100}), [[0, 120], [0, 160, 1]])
	_check(_heals_on(_play(hit, 60), 2).size() > 0, "a hit that mends the ally nearest the enemy")


func test_statuses() -> void:
	var gag: BuffData = load("res://data/statuses/sentenced_gagged.tres")
	var sentence: BuffData = load("res://data/statuses/sentenced.tres")
	var note: BuffData = load("res://data/statuses/annotated.tres")
	var marg: BuffData = load("res://data/statuses/marginalia.tres")
	var skill := _skill("ink_bolt")
	var sim := _world(skill, [[0, 120]])
	_check(sim.can_start(sim.fighters[0], skill), "a Skill can be started")
	sim.apply_status(sim.fighters[0], gag)
	_check(not sim.can_start(sim.fighters[0], skill), "not under the gagging sentence")
	var sim2 := _world(skill, [[0, 120]])
	sim2.apply_status(sim2.fighters[0], sentence)
	_check(sim2.can_start(sim2.fighters[0], skill), "the plain sentence gags nobody")
	var plain := _skill("ink_bolt", {"sch_no_mend": true})
	var base: int = _sum(_hits_on(_play(_world(plain, [[0, 120]]), 40), 1))
	var sentenced := _world(plain, [[0, 120]])
	sentenced.apply_status(sentenced.fighters[1], sentence)
	var more: int = _sum(_hits_on(_play(sentenced, 40), 1))
	_check(more > base, "a sentenced enemy takes more (%d vs %d)" % [more, base])
	# Familiars only for the annotation.
	var wisp := _skill("page_wisp")
	var w0 := _sum(_hits_on(_play(_world(wisp, [[0, 80]]), 200), 1))
	var noted := _world(wisp, [[0, 80]])
	noted.apply_status(noted.fighters[1], note)
	var w1 := _sum(_hits_on(_play(noted, 200), 1))
	_check(w1 > w0, "an annotated enemy takes more from a familiar (%d vs %d)" % [w1, w0])
	var annotated := _world(plain, [[0, 120]])
	annotated.apply_status(annotated.fighters[1], note)
	_check(_sum(_hits_on(_play(annotated, 40), 1)) == base, "but not from a bolt")
	# Marginalia mends whoever hits.
	var bare := _skill("ink_bolt", {"sch_no_mend": true, "sch_no_status": true})
	var hurt := _world(bare, [[0, 120]])
	hurt.fighters[0].health_milli = hurt.fighters[0].max_health() * 500
	hurt.apply_status(hurt.fighters[1], marg)
	var before := hurt.fighters[0].health_milli
	_play(hurt, 40)
	_check(hurt.fighters[0].health_milli > before, "whoever hits a Marginalia enemy is mended")
	var cold := _world(bare, [[0, 120]])
	cold.fighters[0].health_milli = cold.fighters[0].max_health() * 500
	_play(cold, 40)
	_check(cold.fighters[0].health_milli == before, "and nobody otherwise")


func test_vigil() -> void:
	var rows := [[0, 150]]
	var count := func(skill: ActionData) -> int:
		var sim := _world(skill, rows, 40, 59)
		var n := 0
		for i in 400:
			var p := SimInput.new()
			p.special_1 = i == 0
			p.special_1_held = i >= 60 and i < 330
			p.move_dir = SOUTH if i == 0 else Facing.NONE
			var inputs: Array[SimInput] = [p, SimInput.new()]
			sim.step(inputs)
			for e in sim.events:
				if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
					n += 1
		return n
	var a: int = count.call(_skill("cathedral_beam"))
	var b: int = count.call(_skill("cathedral_beam", {"sch_vigil": 100, "channel_mana": 12}))
	_check(b > a, "holding the button keeps firing the beam (%d vs %d hits)" % [b, a])


## ally_heal_percent, shots, heal_others_only: reused keys still mean what the Scholar's capstones need.
func test_ally_heals_and_shots() -> void:
	var rows := [[0, 160], [0, 100, 1]]
	var nave := _wounded_world(_skill("cathedral_beam", {"ally_heal_percent": 50}), rows, 40, 59)
	var ev := _play(nave, 160)
	_check(_heals_on(ev, 2).size() > 0, "the beam mends the ally it passes")
	var glass := _skill("cathedral_beam", {"shots": 3, "shot_fan": true, "shot_percent": 50, "mana_add": 15})
	_check(glass.shots == 3 and glass.mana_cost == 55, "stained glass: three rays for 15 more Mana")
	var kind := _wounded_world(_skill("page_wisp", {"ally_heal_percent": 200}), [[0, 400], [30, 30, 1]])
	_check(_heals_on(_play(kind, 120), 2).size() > 0, "the kind wisp mends an ally it passes")
	var seal := _wounded_world(_skill("sacred_seal", {"ally_heal_percent": 200}), [[0, 200], [30, 190, 1]], 40, 40)
	_check(_heals_on(_play(seal, 120), 2).size() > 0, "allies on the seal are mended")


## The real Super `id` with `fx` baked in (a Magic or Holy one gets the Neutral type, as _skill does).
func _super(id: String, fx: Dictionary = {}) -> ActionData:
	var a := SkillUpgrades.from_fx(load(SUPERS_DIR + id + ".tres"), fx)
	if a.required_class == ActionData.WeaponClass.MAGIC or a.required_class == ActionData.WeaponClass.HOLY:
		a.required_class = ActionData.WeaponClass.NONE
	return a


## Fighter 0 has `skill` on RT (full gauge) and `special` on Special 1. Rows of `others` as in _world.
func _super_world(skill: ActionData, others: Array, int_points := 40, spirit_points := 40, special: ActionData = null) -> CombatSim:
	var sim := _world(special, others, int_points, spirit_points)
	var stats := sim.fighters[0].stats
	stats.supers = [skill]
	stats.infinite_super = true
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	return sim


## `ticks` ticks: RT pressed at the ticks in `supers`, Special 1 at `specials`, both aiming SOUTH.
func _super_play(sim: CombatSim, ticks: int, supers := [0], specials := []) -> Array:
	var out := []
	for i in ticks:
		var p := SimInput.new()
		p.super_move = supers.has(i)
		p.special_1 = specials.has(i)
		p.move_dir = SOUTH if supers.has(i) or specials.has(i) else Facing.NONE
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _projectiles_of(sim: CombatSim, id_ends: String) -> int:
	var n := 0
	for p in sim.projectiles:
		if str(p.action.id).ends_with(id_ends):
			n += 1
	return n


func test_owl_court() -> void:
	var rows := [[0, 120], [150, 120], [-150, 120], [60, 10, 1]]
	var base := _super_world(_super("owl_parliament_court"), rows)
	_super_play(base, 200)
	_check(base.fighters[1].status_effect != null and base.fighters[1].status_effect.id == &"sentenced", "the owls pass sentence")
	var jury := _super_world(_super("owl_parliament_court", {"count": 3, "count_percent": 70, "sch_jury": true}), rows)
	var jev := _super_play(jury, 200)
	var jury_targets := {}
	for e in _of_type(jev, "hit"):
		if e.attacker == 0 and jury.fighters[e.target].stats.team == 2:
			jury_targets[e.target] = true
	_check(jury_targets.size() >= 2, "three owls sentence different enemies (%s)" % [jury_targets.keys()])
	var mercy := _super_world(_super("owl_parliament_court", {"sch_mend_hit": 50}), rows)
	mercy.fighters[4].health_milli = 4000 * 1000
	_check(_heals_on(_super_play(mercy, 200), 4).size() > 0, "Clemency: every strike mends the ally nearest")
	var gag := _super_world(_super("owl_parliament_court", {"swap_status": "sentenced_gagged"}), rows)
	_super_play(gag, 120)
	_check(gag.fighters[1].status_effect != null and gag.fighters[1].status_effect.sch_no_skills, "Order in Court gags the sentenced")


func test_hymn_of_dawn() -> void:
	var rows := [[0, 200], [60, 0, 1]]
	var hymn := _super("hymn_of_dawn")
	_check(hymn.sch_verses == 3, "three more verses")
	var base := _super_world(hymn, rows, 40, 60)
	var bev := _super_play(base, 260)
	var verses := _of_type(bev, "burst").filter(func(e): return e.get("owner", -1) == 0 and e.get("action", &"") == &"hymn_of_dawn")
	_check(verses.size() >= 3, "three verses after the first (%d)" % verses.size())
	var radii := verses.map(func(e): return int(e.radius))
	_check(radii.has(170) and radii.has(210) and radii.has(250), "each verse is 40 px wider (%s)" % [radii])
	var hits := _hits_on(bev, 1).size()
	_check(hits >= 2 and hits <= 3, "the enemy 200 px away is reached by the later verses only (%d)" % hits)
	var choir := _super_world(_super("hymn_of_dawn", {"sch_verses_add": 2, "sch_verse_grow_add": 40, "heal_radius": 100}), rows, 40, 60)
	var cev := _super_play(choir, 400)
	_check(_hits_on(cev, 1).size() > hits, "Choir sings more verses (%d vs %d hits)" % [_hits_on(cev, 1).size(), hits])
	var war := _super_world(_super("hymn_of_dawn", {"heal": -100, "sch_verse_percent": 40}), rows, 40, 60)
	var wev := _super_play(war, 260)
	_check(_sum(_hits_on(wev, 1)) > _sum(_hits_on(bev, 1)), "Battle Hymn hits harder")
	_check(_of_type(wev, "heal_wave").is_empty(), "and mends nobody")
	# Canon: a familiar far from the user sings the verses too.
	var rows2 := [[0, 330]]
	var plain := _super_world(hymn, rows2, 40, 60, _skill("burning_familiar"))
	var canon := _super_world(_super("hymn_of_dawn", {"sch_canon": 60}), rows2, 40, 60, _skill("burning_familiar"))
	var pa := _sum(_hits_on(_super_play(plain, 330, [90], [0]), 1))
	var ca := _sum(_hits_on(_super_play(canon, 330, [90], [0]), 1))
	_check(ca > pa, "the familiar sings too (%d vs %d)" % [ca, pa])


func test_bullet_hell() -> void:
	var rows := [[0, 400], [0, 160, 1]]
	var base := _super_world(_super("bullet_hell"), rows, 60, 40)
	_check(base.fighters[0].stats.supers[0].projectile.steer_speed > 0, "the stream can be steered")
	var shelter := _super_world(_super("bullet_hell", {"sch_shelter": 40}), rows, 60, 40)
	_super_play(base, 40)
	_super_play(shelter, 40)
	_check(shelter.hyperarmor_of(shelter.fighters[2]) == 40 and base.hyperarmor_of(base.fighters[2]) == 0, "Spell Card shelters an ally in the stream (%d vs %d)" % [shelter.hyperarmor_of(shelter.fighters[2]), base.hyperarmor_of(base.fighters[2])])
	var wide := _super("bullet_hell", {"span": 200, "zone_long": 50})
	_check(wide.projectile.radius == 360 and wide.projectile.lifetime == 270, "Danmaku: three times as wide, 50%% longer (%d, %d)" % [wide.projectile.radius, wide.projectile.lifetime])
	var graze := _super_world(_super("bullet_hell", {"ally_heal_percent": 150}), rows, 60, 40)
	graze.fighters[2].health_milli = 4000 * 1000
	_check(_heals_on(_super_play(graze, 60), 2).size() > 0, "Graze mends the ally in the stream")


func test_last_rites() -> void:
	var rows := [[0, 240], [60, 220, 1]]
	var rites := _super("last_rites")
	var weak := _super_world(rites, rows, 40, 60)
	weak.fighters[1].health_milli = 3000
	var ev := _super_play(weak, 120)
	_check(_of_type(ev, "ko").size() >= 1, "the enemy falls in the rites")
	_check(_of_type(ev, "spirit_rises").size() == 1, "and its spirit rises")
	var spirits := _super_world(rites, rows, 40, 60)
	spirits.fighters[1].health_milli = 3000
	var seen := 0
	for i in 150:
		var p := SimInput.new()
		p.super_move = i == 0
		p.move_dir = SOUTH if i == 0 else Facing.NONE
		var inputs: Array[SimInput] = [p, SimInput.new(), SimInput.new()]
		spirits.step(inputs)
		seen = maxi(seen, _projectiles_of(spirits, "last_rites_spirit"))
	_check(seen >= 1, "the spirit is a familiar of the user's (%d)" % seen)
	var calm_ev := _super_play(_super_world(rites, rows, 40, 60), 120)
	_check(_of_type(calm_ev, "spirit_rises").is_empty(), "nothing rises while the enemy lives")
	# Exorcism: more damage under half Health.
	var exo := _super("last_rites", {"sch_exorcism": 80})
	var hurt := _super_world(exo, rows, 40, 60)
	hurt.fighters[1].health_milli = 9000 * 1000
	var plain_hurt := _super_world(rites, rows, 40, 60)
	plain_hurt.fighters[1].health_milli = 9000 * 1000
	_check(_sum(_hits_on(_super_play(hurt, 120), 1)) > _sum(_hits_on(_super_play(plain_hurt, 120), 1)), "Exorcism hits a wounded target harder")
	var full := _sum(_hits_on(_super_play(_super_world(exo, rows, 40, 60), 120), 1))
	var full_plain := _sum(_hits_on(_super_play(_super_world(rites, rows, 40, 60), 120), 1))
	_check(full == full_plain, "and a healthy one the same")
	var vigil := _super_world(_super("last_rites", {"zone_seconds": 6, "zone_heal": 10}), rows, 40, 60)
	vigil.fighters[2].health_milli = 4000 * 1000
	var vev := _super_play(vigil, 300)
	_check(_heals_on(vev, 2).size() >= 3, "Vigil keeps mending the ally in the column (%d)" % _heals_on(vev, 2).size())


## The Skill `id` as the Scholar really casts it (its own damage kind: the sim wants a scroll in hand).
func _real(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)


func _scroll(sim: CombatSim) -> CombatSim:
	sim.fighters[0].stats.weapon = load("res://data/weapons/litany_scroll/litany_scroll.tres")
	return sim


func test_apocrypha() -> void:
	var book := _super("apocrypha")
	_check(book.super_cost == 2 and book.sch_book == 3, "two bars, three Specials written twice")
	var bolt := _real("ink_bolt", {"sch_no_mend": true, "sch_no_status": true})
	var rows := [[0, 150]]
	var is_bolt := func(e): return e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("action", &"") == &"ink_bolt"
	var with := _super_play(_scroll(_super_world(book, rows, 100, 20, bolt)), 330, [0], [100]).filter(is_bolt).map(func(e): return int(e.damage))
	var once_hits := _super_play(_scroll(_super_world(book, rows, 100, 20, bolt)), 330, [], [100]).filter(is_bolt).size()
	_check(once_hits == 1, "a Special is cast once with no book (%d)" % once_hits)
	_check(with.size() == 2, "under the book the Special is cast twice (%s)" % [with])
	if with.size() == 2:
		_check(with[1] < with[0], "the second cast is the hymn, from Spirit (%s)" % [with])
	var late := _scroll(_super_world(book, rows, 100, 20, bolt))
	var late_hits := _super_play(late, 2400, [0], [100, 1900]).filter(is_bolt).size()
	_check(late_hits == 3, "the book ends after its time (%d hits)" % late_hits)
	# Unwritten: the party's last 5 seconds of damage come back.
	var rows2 := [[0, 300], [40, 20, 1]]
	var unwritten := _super_world(_super("apocrypha", {"sch_unwritten": true}), rows2, 60, 60)
	unwritten._take_damage(unwritten.fighters[2], 3000 * 1000)
	var before: int = unwritten.fighters[2].health_milli
	_super_play(unwritten, 10)
	_check(unwritten.fighters[2].health_milli - before >= 2900 * 1000, "the damage of the last seconds is healed back (%d)" % [(unwritten.fighters[2].health_milli - before) / 1000])
	var plain_book := _super_world(_super("apocrypha"), rows2, 60, 60)
	plain_book._take_damage(plain_book.fighters[2], 3000 * 1000)
	var pb: int = plain_book.fighters[2].health_milli
	_super_play(plain_book, 10)
	_check(plain_book.fighters[2].health_milli == pb, "no healing without the capstone")
	# Book of the Dead: an enemy that dies in the circle rises.
	var dead := _super_world(_super("apocrypha", {"sch_rise": 8}), [[0, 180]], 60, 60)
	dead.fighters[1].health_milli = 3000
	_check(_of_type(_super_play(dead, 120), "spirit_rises").size() == 1, "a fallen enemy rises under the Book of the Dead")
	# Book of Life: a heal under the book burns.
	var psalm := _real("psalm_of_mending")
	var opening := _super("apocrypha", {"sch_book_burn": 60})
	opening.projectile = null  # only the book: its circle would shove the enemy away
	opening.damage = 0
	var life := _scroll(_super_world(opening, [[-60, -20]], 60, 60, psalm))
	var burns := _super_play(life, 240, [0], [100]).filter(func(e): return e.get("type", "") == "hit" and e.get("action", &"") == &"psalm_of_mending")
	_check(burns.size() >= 1, "a heal under the book burns the enemy next to the user")
	var bare := _super("apocrypha")
	bare.projectile = null
	bare.damage = 0
	var calm := _scroll(_super_world(bare, [[-60, -20]], 60, 60, psalm))
	var calm_burns := _super_play(calm, 240, [0], [100]).filter(func(e): return e.get("type", "") == "hit" and e.get("action", &"") == &"psalm_of_mending")
	_check(calm_burns.is_empty(), "and never without the capstone")


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_skill("ink_bolt"), [[0, 120], [0, 160, 1]], 40, 40)
		out.append(_play(sim, 60).map(func(e): return str(e)))
	_check(out[0] == out[1], "the same run twice gives the same events")
