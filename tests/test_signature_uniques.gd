extends SceneTree
## Headless tests for the 16 signature Uniques (decided 2026-12-09, numbers Proposed; docs/design/weapon-customization.md,
## "Signature Uniques"): one function per weapon family proves its rule, and the bosses are never dragged, rooted or pulled.
## Run with:
##   godot --headless --path . --script res://tests/test_signature_uniques.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []
var _low := 0  # the lowest Stamina the user had in the last _run


func _init() -> void:
	_test_greatmaul()
	_test_staff()
	_test_wand()
	_test_galewing()
	_test_kestrel()
	_test_last_rite()
	_test_penitent()
	_test_halberd()
	_test_dawnbreaker()
	_test_spear()
	_test_gloamfrost()
	_test_kris()
	_test_codex()
	_test_litany()
	_test_wraps()
	_test_windreaper()
	_test_costs_and_data()
	if _failures.is_empty():
		print("test_signature_uniques: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _weapon(family: String) -> WeaponData:
	return load("res://data/weapons/%s/%s.tres" % [family, family]) as WeaponData


## A world: fighter 0 (team 1) holds the family's weapon at the origin facing east; `others` are
## {x, y, team (default 2), facing (default 4: toward the user), boss, hp, hurt (health left)}.
func _world(family: String, others: Array) -> CombatSim:
	var sim := CombatSim.new(CONFIG, 1)
	var p: FighterStats = PLAYER.duplicate()
	p.weapon = _weapon(family)
	p.team = 1
	p.max_health = 4000
	sim.add_fighter(p, Vector2i.ZERO, 0)
	for o in others:
		var d: FighterStats = DUMMY.duplicate()
		d.ai_attack_interval = 0
		d.max_health = o.get("hp", 4000)
		d.team = o.get("team", 2)
		d.refill_on_ko = false
		if o.get("boss", false):
			d.unit = UnitData.new()
			d.unit.category = UnitData.Category.BOSS
		sim.add_fighter(d, Vector2i(o.x, o.get("y", 0)), o.get("facing", 4))
		if o.has("hurt"):
			sim.fighters[sim.fighters.size() - 1].health_milli = o.hurt * 1000
	return sim


## Runs `ticks` ticks: Y pressed on the first, held (a player) for `held` ticks, or not at all (`held` 0: auto combat, the AI).
func _run(sim: CombatSim, ticks: int, held := 0, press := true) -> Array:
	var events := []
	_low = sim.fighters[0].stamina_milli
	for k in ticks:
		var a := SimInput.new()
		if k == 0 and press:
			a.unique = true
		a.defense_held = k < held
		var inputs: Array[SimInput] = [a]
		for _i in range(1, sim.fighters.size()):
			inputs.append(SimInput.new())
		sim.step(inputs)
		events.append_array(sim.events)
		_low = mini(_low, sim.fighters[0].stamina_milli)
	return events


## Health (x1000) fighter `j` has lost since it was at `before`.
func _lost(sim: CombatSim, j: int, before: int) -> int:
	return before - sim.fighters[j].health_milli


func _damage_to(events: Array, target: int) -> int:
	var total := 0
	for e in events:
		if e.type == "hit" and e.target == target:
			total += int(e.damage)
	return total


func _hits_on(events: Array, target: int) -> int:
	var n := 0
	for e in events:
		if e.type == "hit" and e.target == target:
			n += 1
	return n


func _zones(sim: CombatSim, id: StringName) -> int:
	var n := 0
	for p in sim.projectiles:
		if p.action.id == id:
			n += 1
	return n


func _test_greatmaul() -> void:
	var sim := _world("greatmaul", [{"x": 70}, {"x": 400}, {"x": 80, "y": 20, "boss": true}])
	_run(sim, 90)
	_check(_zones(sim, &"greatmaul_crack") == 1, "greatmaul: the hit leaves a crack zone (%d)" % _zones(sim, &"greatmaul_crack"))
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.id == &"slowed", "greatmaul: whoever stands on the crack is Slowed")
	_check(sim.fighters[2].status_effect == null, "greatmaul: an enemy off the crack is not")
	_run(sim, 260, 0, false)
	_check(_zones(sim, &"greatmaul_crack") == 0, "greatmaul: the crack is gone after 4 seconds")
	var allies := _world("greatmaul", [{"x": 70, "team": 1}])
	_run(allies, 90)
	_check(allies.fighters[1].status_effect == null, "greatmaul: an ally on the crack is not Slowed")


func _test_staff() -> void:
	var sim := _world("staff", [{"x": 100}])
	var user := sim.fighters[0]
	var events := _run(sim, 100, 90)
	var hits := _hits_on(events, 1)
	_check(hits >= 4, "staff: a held beam pulses (%d hits in 1.5 s held)" % hits)
	_check(user.stamina_milli < 70 * 1000, "staff: and drains Stamina (%d left)" % user.stamina_milli)
	var tap := _world("staff", [{"x": 100}])
	var tap_hits := _hits_on(_run(tap, 100, 1), 1)
	_check(tap_hits == 1, "staff: a tap is one pulse (%d)" % tap_hits)
	var empty := _world("staff", [{"x": 100}])
	empty.fighters[0].stamina_milli = 20 * 1000
	var full := _world("staff", [{"x": 100}])
	_run(empty, 110, 300)
	_run(full, 110, 300)
	_check(empty.fighters[0].status == FighterState.Status.FREE and full.fighters[0].status == FighterState.Status.ACTION, "staff: it ends when Stamina runs out, and goes on while there is some")
	var auto := _world("staff", [{"x": 100}])
	var auto_hits := _hits_on(_run(auto, 200, 0), 1)
	_check(auto_hits >= 3 and auto_hits <= 5, "staff: auto combat holds a fixed time (%d hits)" % auto_hits)


func _test_wand() -> void:
	var sim := _world("wand", [{"x": 80}, {"x": 140, "y": 40}, {"x": 140, "y": -40}, {"x": 200}, {"x": 200, "y": 80}, {"x": 260, "y": 120}])
	var events := _run(sim, 80)
	var hit := 0
	for j in range(1, 7):
		if _hits_on(events, j) > 0:
			hit += 1
	_check(hit == 5, "wand: the spark hits one and jumps to 4 more (%d enemies hit)" % hit)


func _test_galewing() -> void:
	var sim := _world("galewing_recurve", [{"x": 150}, {"x": 300}, {"x": 450}, {"x": 300, "y": 90}])
	var events := _run(sim, 80)
	_check(_hits_on(events, 1) == 1 and _hits_on(events, 2) == 1 and _hits_on(events, 3) == 1, "galewing: the arrow flies through every enemy in its line (%d %d %d)" % [_hits_on(events, 1), _hits_on(events, 2), _hits_on(events, 3)])
	_check(_hits_on(events, 4) == 0, "galewing: and misses the one off the line")


func _test_kestrel() -> void:
	var sim := _world("kestrel_knives", [{"x": 120}])
	var t := sim.fighters[1]
	var h0 := t.health_milli
	_run(sim, 60)
	var first := h0 - t.health_milli
	h0 = t.health_milli
	_check(t.knife_count == 1, "kestrel: the hit leaves a knife (%d)" % t.knife_count)
	_run(sim, 60, 0)
	var second := h0 - t.health_milli
	_check(absi(second * 100 / first - 125) <= 3, "kestrel: a stuck knife adds about 25%% (%d then %d)" % [first, second])
	_run(sim, 60)
	_run(sim, 60)
	_run(sim, 60)
	_check(t.knife_count == 3, "kestrel: up to 3 knives (%d)" % t.knife_count)
	_run(sim, 520, 0, false)
	_check(t.knife_count == 0, "kestrel: they wear off after 8 seconds")


func _test_last_rite() -> void:
	var sim := _world("last_rite_sceptre", [{"x": 130}, {"x": 130, "y": 30, "team": 1, "hurt": 1000}])
	var enemy_before := sim.fighters[1].health_milli
	var events := _run(sim, 120)
	_check(sim.fighters[1].health_milli < enemy_before, "last rite: the pillar hurts the enemy in it")
	_check(sim.fighters[2].health_milli > 1000000, "last rite: and heals the ally in it (%d)" % sim.fighters[2].health_milli)
	_check(_zones(sim, &"last_rite_pillar") == 1, "last rite: one pillar stands")
	_run(sim, 200, 0, false)
	_check(_zones(sim, &"last_rite_pillar") == 0, "last rite: for 3 seconds only")
	_check(events.size() > 0, "last rite: events")


func _test_penitent() -> void:
	var sim := _world("penitent_lash", [{"x": 100}, {"x": -150, "team": 1, "hurt": 1000}, {"x": 60, "y": 60, "team": 1, "hurt": 2000}])
	var before := sim.fighters[1].health_milli
	_run(sim, 60)
	var dealt := _lost(sim, 1, before)
	var healed := sim.fighters[2].health_milli - 1000000
	_check(dealt > 0 and healed > 0 and absi(healed - dealt / 2) <= dealt / 20, "penitent: half the damage heals the most hurt ally (%d dealt, %d healed)" % [dealt, healed])
	_check(sim.fighters[3].health_milli == 2000000, "penitent: only the most hurt")
	var alone := _world("penitent_lash", [{"x": 100}])
	alone.fighters[0].health_milli = 1000000
	_run(alone, 60)
	_check(alone.fighters[0].health_milli > 1000000, "penitent: the user is healed when nobody is hurt more")


func _test_halberd() -> void:
	var sim := _world("colosseum_halberd", [{"x": 120}, {"x": 400, "y": 300}, {"x": 120, "y": 30, "boss": true}])
	var start_x := sim.fighters[1].pos.x
	_run(sim, 40)
	var boss_start := sim.fighters[3].pos
	_run(sim, 40)
	_check(sim.fighters[1].pos.x > start_x + 4000, "halberd: the skewered enemy is dragged along the sweep (%d to %d)" % [start_x, sim.fighters[1].pos.x])
	var boss_only := _world("colosseum_halberd", [{"x": 120, "boss": true}])
	var carried := false
	for _k in 80:
		_run(boss_only, 1, 0, boss_only.fighters[0].status == FighterState.Status.FREE and _k == 0)
		carried = carried or not boss_only.fighters[0].carried.is_empty()
	_check(not carried, "halberd: a boss is never dragged")
	_check(boss_start != Vector2i.ZERO, "halberd: (setup)")


func _test_dawnbreaker() -> void:
	var sim := _world("dawnbreaker", [{"x": 100}])
	var events := _run(sim, 60)
	_check(_zones(sim, &"dawnbreaker_fire") == 4, "dawnbreaker: the cleave leaves a line of fire (%d zones)" % _zones(sim, &"dawnbreaker_fire"))
	var more := _hits_on(_run(sim, 120, 0, false), 1)
	_check(more >= 2, "dawnbreaker: the fire burns the enemy standing in it (%d ticks of it)" % more)
	_run(sim, 200, 0, false)
	_check(_zones(sim, &"dawnbreaker_fire") == 0, "dawnbreaker: and is gone after 4 seconds")
	_check(events.size() > 0, "dawnbreaker: events")


func _test_spear() -> void:
	var sim := _world("elderthorn_spear", [{"x": 60}, {"x": 160}, {"x": 700, "y": 400}])
	_run(sim, 90)
	var rooted := func(f: FighterState) -> bool: return f.status_effect != null and f.status_effect.id == &"pinned" and f.status_ticks > 0
	_check(rooted.call(sim.fighters[2]) and not rooted.call(sim.fighters[1]), "spear: the charge Roots the last enemy it reached, not the first")
	_check(not rooted.call(sim.fighters[3]), "spear: and not one it never reached")
	var boss := _world("elderthorn_spear", [{"x": 100, "boss": true}])
	_run(boss, 90)
	_check(boss.fighters[1].status_effect == null or boss.fighters[1].status_effect.id != &"pinned", "spear: a boss is never Rooted")


func _test_gloamfrost() -> void:
	var sim := _world("gloamfrost_spellblade", [{"x": 180, "facing": 4}])
	var events := _run(sim, 50)
	_check(sim.fighters[0].pos.x > sim.fighters[1].pos.x, "gloamfrost: the user appears behind the target (%d, %d)" % [sim.fighters[0].pos.x, sim.fighters[1].pos.x])
	_check(_hits_on(events, 1) >= 1, "gloamfrost: and cuts it")
	var far := _world("gloamfrost_spellblade", [{"x": 600}])
	_run(far, 50)
	_check(far.fighters[0].pos.x < 600 * 100 / 2, "gloamfrost: nobody in range, no blink")


func _test_kris() -> void:
	var facing_user := _world("rimeblood_kris", [{"x": 70, "facing": 4}])
	var away := _world("rimeblood_kris", [{"x": 70, "facing": 0}])
	var f0 := facing_user.fighters[1].health_milli
	var b0 := away.fighters[1].health_milli
	_run(facing_user, 40)
	_run(away, 40)
	var front := f0 - facing_user.fighters[1].health_milli
	var back := b0 - away.fighters[1].health_milli
	_check(front > 0 and absi(back - front * 2) <= front / 50, "kris: a back hit deals double (%d front, %d back)" % [front, back])


func _test_codex() -> void:
	var sim := _world("codex_of_ages", [{"x": 60, "team": 1}, {"x": 500, "team": 1}, {"x": 60, "y": 10}])
	var plain := sim.after_defense_milli(10000, sim.fighters[1])
	_run(sim, 40)
	var guarded := sim.after_defense_milli(10000, sim.fighters[1])
	_check(guarded * 100 / plain == 70, "codex: allies inside take 30%% less (%d to %d)" % [plain, guarded])
	_check(sim.after_defense_milli(10000, sim.fighters[2]) == plain, "codex: allies outside the pages do not")
	_check(sim.after_defense_milli(10000, sim.fighters[3]) == plain, "codex: enemies do not")
	_run(sim, 260, 0, false)
	_check(sim.after_defense_milli(10000, sim.fighters[1]) == plain, "codex: after 4 seconds the pages are gone")


func _test_litany() -> void:
	var damages := []
	var spent := []
	for held in [1, 100, 160]:
		var sim := _world("litany_scroll", [{"x": 120}])
		var before := sim.fighters[1].health_milli
		_run(sim, 260, held)
		damages.append(_lost(sim, 1, before))
		spent.append(100000 - _low)
	_check(damages[0] > 0 and damages[1] > damages[0] and damages[2] > damages[1], "litany: more verses, a stronger ray (%s)" % [damages])
	_check(absi(damages[1] * 1000 / damages[0] - 2200 * 1000 / 1600) <= 40, "litany: two verses are 2.2 against 1.6 (%s)" % [damages])
	_check(absi(damages[2] * 1000 / damages[0] - 2800 * 1000 / 1600) <= 40, "litany: three verses are 2.8 against 1.6 (%s)" % [damages])
	_check(spent[0] >= 14000 and spent[0] <= 16000 and spent[2] >= 44000 and spent[2] <= 46500, "litany: 15 to start and 15 a verse (%s)" % [spent])
	var auto := _world("litany_scroll", [{"x": 120}])
	var auto_before := auto.fighters[1].health_milli
	_run(auto, 300, 0)
	var auto_damage := _lost(auto, 1, auto_before)
	_check(absi(auto_damage - damages[2]) <= damages[2] / 20, "litany: auto combat holds a fixed time, to the full ray (%d)" % auto_damage)


func _test_wraps() -> void:
	var sim := _world("dawnfist_wraps", [{"x": 70}])
	var hits := _hits_on(_run(sim, 100, 90), 1)
	_check(hits >= 6, "wraps: keeps punching while Y is held (%d punches)" % hits)
	_check(sim.fighters[0].stamina_milli < 100 * 1000 - 10 * 1000 - 25 * 1000, "wraps: and drains 25 a second (%d left)" % sim.fighters[0].stamina_milli)
	var tap := _hits_on(_run(_world("dawnfist_wraps", [{"x": 70}]), 100, 1), 1)
	_check(tap == 1, "wraps: a tap is one punch (%d)" % tap)


func _test_windreaper() -> void:
	var sim := _world("windreaper", [{"x": 120}, {"x": 110, "y": 90}, {"x": 110, "y": -90}])
	var gaps := []
	for j in range(1, 4):
		gaps.append(sim.gap_px(sim.fighters[0], sim.fighters[j]))
	_run(sim, 80)
	for j in range(1, 4):
		_check(sim.gap_px(sim.fighters[0], sim.fighters[j]) < gaps[j - 1] - 20, "windreaper: enemy %d is pulled in (%d to %d)" % [j, gaps[j - 1], sim.gap_px(sim.fighters[0], sim.fighters[j])])
	var boss := _world("windreaper", [{"x": 130, "boss": true}])
	var boss_at := boss.fighters[1].pos
	_run(boss, 80)
	_check(boss.fighters[1].pos == boss_at, "windreaper: a boss is never pulled")


func _test_costs_and_data() -> void:
	var costs := {"greatmaul": 45, "staff": 15, "wand": 35, "galewing_recurve": 40, "kestrel_knives": 30, "last_rite_sceptre": 45,
		"penitent_lash": 35, "colosseum_halberd": 40, "dawnbreaker": 45, "elderthorn_spear": 40, "gloamfrost_spellblade": 40,
		"rimeblood_kris": 35, "codex_of_ages": 45, "litany_scroll": 15, "dawnfist_wraps": 10, "windreaper": 40}
	for family in costs:
		var u := _weapon(family).unique_action()
		_check(u.stamina_cost == costs[family], "%s: Stamina %d (%d)" % [family, costs[family], u.stamina_cost])
		_check(u.description != "", "%s: its rule has a plain sentence" % family)
	_check(_weapon("gloamfrost_spellblade").unique_action().display_name == "Blink Slash", "gloamfrost: the default Unique is Blink Slash")
