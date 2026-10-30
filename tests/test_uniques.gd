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
		test_only_uniques_with_their_own_cone_have_one,
		test_reviewed_uniques,
		test_orbiting_censer_ends_in_a_front_swipe,
		test_combo_cancels_into_marked_uniques,
		test_a_unique_with_a_projectile_freezes_nobody,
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
		_check(u.gatling_slot != ActionData.GatlingSlot.NONE, "%s cancels on hit like a Combo" % u.display_name)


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


## The view draws the cone of a swing, so the sim must report one only for a
## Unique that sets its own cone (a thrust, a whip or a slam is not a fan).
func test_only_uniques_with_their_own_cone_have_one() -> void:
	var sim := CombatSim.new(CONFIG)
	for w in _families():
		var u: ActionData = w.unique
		_check((sim.cone_percent_of(u) > 0) == (u.cone_percent > 0), "%s's cone matches its data" % u.id)


func _unique(id: StringName) -> ActionData:
	for w in _families():
		if w.unique.id == id:
			return w.unique
	return null


## The 2026-10-27 review with Ricardo: Earthshaker is positive on hit, Colossus
## Crush pulls in and links, Rime Stab is -1 on block, Reaping Gale is one hit,
## the long thrusts and the whip keep a body wide enough for diagonals.
func test_reviewed_uniques() -> void:
	var earth := _unique(&"war_hammer_unique")
	_check(earth.hitstun == 40 and earth.hitstun > earth.recovery, "Earthshaker is positive on hit")
	var crush := _unique(&"greatmaul_unique")
	_check(crush.push_distance < 0, "Colossus Crush pulls the target in")
	_check(crush.move_distance > 0 and crush.hitstun > crush.recovery, "Colossus Crush moves forward and links")
	_check(crush.startup > crush.recovery, "Colossus Crush is slow to start, lighter to recover")
	var kris := _unique(&"rimeblood_kris_unique")
	_check(kris.blockstun - kris.recovery == -1, "Rime Stab is -1 on block")
	var gale := _unique(&"windreaper_unique")
	_check(gale.rehit_interval == 0 and gale.move_distance > 0 and gale.area_radius > 0, "Reaping Gale is one advancing swipe")
	for id in [&"colosseum_halberd_unique", &"spear_unique", &"elderthorn_spear_unique", &"penitent_lash_unique"]:
		var u := _unique(id)
		if u:
			_check(u.half_width >= 20, "%s is not a hairline box" % id)
	for id in [&"staff_unique", &"last_rite_sceptre_unique", &"codex_of_ages_unique"]:
		var u := _unique(id)
		_check(u.hitstun <= u.recovery, "%s is neutral or unsafe on hit (big area)" % id)
	var hurl := _unique(&"kestrel_knives_unique")
	var spark := _unique(&"wand_unique")
	_check(hurl.hitstun == 22 and spark.hitstun == 20, "Quick Hurl and Spark Burst combo only up close")
	var shot := _unique(&"galewing_recurve_unique")
	_check(shot.startup == 24 and shot.push_distance == 48, "Piercing Shot starts faster and pushes less")


func test_orbiting_censer_ends_in_a_front_swipe() -> void:
	var spin := _unique(&"censer_flail_unique")
	var swipe: ActionData = spin.next_action
	_check(swipe != null, "the spin chains into a swipe")
	if swipe == null:
		return
	_check(spin.area_radius > 0 and swipe.area_radius == 0 and swipe.cone_percent > 0, "all around, then a cone in front")
	_check(spin.hitstun > swipe.startup, "the spin holds a target in front long enough for the swipe")
	_check(spin.hitstun < swipe.hitstun, "behind you the stun is short, in front it is long")
	_check(swipe.stamina_cost == 0, "the swipe is free")
	var weapon: WeaponData = null
	for w in _families():
		if w.unique == spin:
			weapon = w
	var sim := _sim_with(weapon, 20)
	var before := sim.fighters[1].health_milli
	var reached := false
	for i in 120:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].unique = i == 0
		sim.step(inputs)
		if sim.fighters[0].action == swipe:
			reached = true
			break
	_check(reached, "the swipe starts when the spin ends")
	_press_unique(sim, swipe.total_frames() + 20)
	_check(sim.fighters[1].health_milli < before - 1, "the dummy in front is hit")


## Press the Combo; once its hit connected (or, on a whiff, 12 ticks in) hold
## the Unique for a few ticks, as a buffered press.
var _canceled := false
var _was_running := false


func _combo_then_unique(w: WeaponData, gap: int) -> CombatSim:
	_canceled = false
	_was_running = false
	var sim := _sim_with(w, gap)
	var f := sim.fighters[0]
	var held := -1
	for i in 60:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].normal = i == 0
		if held < 0 and ((f.contact and sim.in_chain_window(f)) or (gap > 100 and i == 12)):
			held = 0
		if held >= 0 and held < 20:
			inputs[0].unique = true
			held += 1
		var before := f.action
		sim.step(inputs)
		if f.action == w.unique:
			_canceled = before != null and before != w.unique and f.action_tick <= 1 and before.kind == ActionData.Kind.ATTACK \
				and sim.fighters[0].status == FighterState.Status.ACTION and _was_running
			break
		_was_running = f.status == FighterState.Status.ACTION
		if held >= 20:
			break
	return sim


## A Combo hit that connected cancels into a Unique marked `combo_cancel`
## (not into the others, and not on a whiff).
func test_combo_cancels_into_marked_uniques() -> void:
	var marked := 0
	for w in _families():
		var u := w.unique
		var sim := _combo_then_unique(w, 10)
		var canceled: bool = _canceled and sim.fighters[0].action == u
		if u.combo_cancel:
			marked += 1
		_check(canceled == u.combo_cancel,
			"%s: a Combo hit %s into it" % [u.display_name, "cancels" if u.combo_cancel else "does not cancel"])
	_check(marked == 12, "12 Uniques take a Combo cancel (got %d)" % marked)
	var hammer := _unique_weapon(&"war_hammer")
	_check(hammer != null, "found the war hammer")
	var whiff := _combo_then_unique(hammer, 400)
	_check(not _canceled, "a whiffed Combo does not cancel into the Unique")


func _unique_weapon(family: StringName) -> WeaponData:
	for w in _families():
		if w.id == family:
			return w
	return null


func test_a_unique_with_a_projectile_freezes_nobody() -> void:
	var w := _unique_weapon(&"dawnfist_wraps")
	_check(w != null and w.unique.projectile != null and w.unique.hitstop > 0, "Fist Flurry carries a projectile and a hitstop")
	var sim := _sim_with(w, 20)
	var hit := false
	for i in 80:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].unique = i == 0
		sim.step(inputs)
		hit = hit or sim.fighters[1].health_milli < sim.fighters[1].max_health() * 1000
		_check(sim.fighters[0].hitstop_ticks == 0, "Fist Flurry never freezes its user (tick %d)" % i)
		_check(sim.fighters[1].hitstop_ticks == 0, "Fist Flurry never freezes its target (tick %d)" % i)
	_check(hit, "Fist Flurry still hits")
