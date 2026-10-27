extends SceneTree
## Headless tests for the Unique attacks (combat rework stage 5): one per
## weapon family, shared by its tiers, an attack that costs Stamina only.
## Run with: godot --headless --path . --script res://tests/test_uniques.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []


func _init() -> void:
	var tests: Array[Callable] = [
		test_every_family_has_its_own_unique,
		test_tiers_share_the_families_unique,
		test_uniques_are_stamina_attacks,
		test_each_unique_hits_a_dummy_in_front,
		test_unique_button_plays_the_unique,
		test_each_unique_has_its_own_motion,
		test_melee_normals_and_uniques_have_a_cone,
	]
	for t in tests:
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


## The 20 main hand families: the tier 2 weapon of each, found by its tier.
func _families() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for w in CATALOG.weapons:
		if w.tier == 2 and not w.is_off_hand() and w.unique != null and not w.soldier_unit:
			out.append(w)
	return out


func test_every_family_has_its_own_unique() -> void:
	var families := _families()
	_check(families.size() == 20, "20 weapon families have a Unique (got %d)" % families.size())
	var seen := {}
	for w in families:
		var u := w.unique
		_check(u != w.heavy_attack and u.id != w.heavy_attack.id, "%s: the Unique is not its heavy" % w.display_name)
		_check(not seen.has(u.id) and not seen.has(u.display_name), "%s: a Unique no other family has" % w.display_name)
		seen[u.id] = true
		seen[u.display_name] = true


func test_tiers_share_the_families_unique() -> void:
	for w in CATALOG.weapons:
		if w.is_off_hand() or w.soldier_unit or w.tier == 2 or w.id == &"fists":
			continue
		if w.family_id() == w.id:
			continue
		var base: WeaponData = null
		for other in CATALOG.weapons:
			if other.id == w.family_id():
				base = other
		if base and base.unique:
			_check(w.unique == base.unique, "%s shares %s's Unique" % [w.display_name, base.display_name])


func test_uniques_are_stamina_attacks() -> void:
	for w in _families():
		var u := w.unique
		_check(u.kind == ActionData.Kind.ATTACK, "%s is an attack" % u.display_name)
		_check(u.stamina_cost > 0 and u.mana_cost == 0 and u.super_cost == 0 and not u.is_special,
			"%s costs Stamina only" % u.display_name)
		_check(u.gatling_slot != ActionData.GatlingSlot.NONE, "%s cancels on hit like a Normal" % u.display_name)


func _sim_with(w: WeaponData, gap: int) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = w
	player.off_hand = null
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	var d := player.body_radius + dummy.body_radius + gap
	sim.add_fighter(dummy, Vector2i(d, 0), 4)
	return sim


func _press_unique(sim: CombatSim, ticks: int) -> void:
	for i in ticks:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].unique = i == 0
		sim.step(inputs)


func test_each_unique_hits_a_dummy_in_front() -> void:
	for w in _families():
		var u := w.unique
		var sim := _sim_with(w, 20)
		var before := sim.fighters[1].health_milli
		_press_unique(sim, u.startup + u.active + u.recovery + 40)
		_check(sim.fighters[1].health_milli < before, "%s hits a dummy 20 px away" % u.display_name)


func test_unique_button_plays_the_unique() -> void:
	for w in _families():
		var sim := _sim_with(w, 20)
		_press_unique(sim, 1)
		_check(sim.fighters[0].action == w.unique, "%s: Y starts %s" % [w.display_name, w.unique.display_name])


func _unused() -> void:
	pass


## No Unique borrows its family heavy's arm motion any more.
func test_each_unique_has_its_own_motion() -> void:
	var rig: Resource = load("res://art/human/rig.tres")
	for w in _families():
		var id: String = w.unique.id
		var motion: String = rig.attack_motions.get(StringName(id), "")
		_check(motion == "unique_" + id.trim_suffix("_unique"), "%s has its own motion (%s)" % [id, motion])
		_check(rig.motions.has(motion), "%s's motion exists" % id)


## The view draws the cone of a melee swing, so the sim must report one for a
## melee Unique (or one that sets its own cone), and none for the other projectile or area ones.
func test_melee_normals_and_uniques_have_a_cone() -> void:
	var sim := CombatSim.new(CONFIG)
	for w in _families():
		var u: ActionData = w.unique
		var melee := u.area_radius <= 0 and u.projectile == null
		_check((sim.cone_percent_of(u) > 0) == (melee or u.cone_percent > 0), "%s's cone matches its shape" % u.id)
