extends SceneTree
## Headless tests for the last fifteen signature Uniques (decided 2026-12-09, Bundle S3b, numbers Proposed;
## docs/design/weapon-customization.md, "Signature Uniques"): one function per move proves its rule, and bosses are never
## moved. Run with:
##   godot --headless --path . --script res://tests/test_signature_uniques_3.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_ground_breaker()
	_test_gravity_well()
	_test_shadow_step()
	_test_consecrate()
	_test_lash_pull()
	_test_whirling_halberd()
	_test_halberd_hook()
	_test_thorn_burst()
	_test_javelin()
	_test_frost_nova()
	_test_gloam_dash()
	_test_verse_of_binding()
	_test_holy_word()
	_test_sun_palm()
	_test_dawn_step()
	_test_data()
	if _failures.is_empty():
		print("test_signature_uniques_3: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


## A world: fighter 0 (team 1, east) holds `family`'s weapon with `unique_path` (a file under data/weapons/) as its Unique;
## `others` are {x, y, team, facing, boss, hp, hurt}. `tweak` edits the duplicated Unique.
func _world(family: String, unique_path: String, others: Array, tweak := Callable()) -> CombatSim:
	var sim := CombatSim.new(CONFIG, 1)
	var p: FighterStats = PLAYER.duplicate()
	var w: WeaponData = (load("res://data/weapons/%s/%s.tres" % [family, family]) as WeaponData).duplicate()
	var u: ActionData = (load("res://data/weapons/%s.tres" % unique_path) as ActionData).duplicate()
	if tweak.is_valid():
		tweak.call(u)
	w.unique = u
	p.weapon = w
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


## Runs `ticks` ticks. `plan` (k, inputs) edits the inputs of tick k; the default presses the Unique on tick 0.
func _run(sim: CombatSim, ticks: int, plan := Callable()) -> Array:
	var events := []
	for k in ticks:
		var inputs: Array[SimInput] = []
		for _i in sim.fighters.size():
			inputs.append(SimInput.new())
		if plan.is_valid():
			plan.call(k, inputs)
		else:
			inputs[0].unique = k == 0
		sim.step(inputs)
		events.append_array(sim.events)
	return events


## A plan that presses Y on tick 0 and holds it for `hold` ticks (a tap: 1).
func _hold(hold: int) -> Callable:
	return func(k: int, inputs: Array) -> void:
		inputs[0].unique = k == 0
		inputs[0].defense_held = k < hold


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


func _lost(sim: CombatSim, j: int) -> int:
	return sim.fighters[j].max_health() * 1000 - sim.fighters[j].health_milli


func _dist_px(sim: CombatSim, a: int, b: int) -> int:
	var d := sim.fighters[a].pos - sim.fighters[b].pos
	return CombatSim.isqrt(d.x * d.x + d.y * d.y) / CombatSim.UNITS_PER_PX


func _test_ground_breaker() -> void:
	var path := "greatmaul/greatmaul_unique_cleave"
	var tap := _world("greatmaul", path, [{"x": 50}, {"x": 150, "y": 30}])
	var tap_events := _run(tap, 160, _hold(1))
	var held := _world("greatmaul", path, [{"x": 50}, {"x": 150, "y": 30}])
	var held_events := _run(held, 220, _hold(120))
	var auto := _world("greatmaul", path, [{"x": 50}])
	var auto_events := _run(auto, 200)
	var near_tap := _damage_to(tap_events, 1)
	var near_held := _damage_to(held_events, 1)
	var near_auto := _damage_to(auto_events, 1)
	_check(near_tap > 0 and near_held > near_tap * 16 / 10, "ground breaker: the full hold hits much harder (%d tap, %d held)" % [near_tap, near_held])
	_check(near_auto > near_tap and near_auto < near_held, "ground breaker: auto holds 1 second, between the two (%d)" % near_auto)
	_check(_damage_to(tap_events, 2) == 0 and _damage_to(held_events, 2) > 0, "ground breaker: only the hold reaches the far enemy (%d tap, %d held)" % [_damage_to(tap_events, 2), _damage_to(held_events, 2)])
	_check(held.fighters[0].stamina_milli >= 0, "ground breaker: costs only its Stamina")


func _test_gravity_well() -> void:
	var path := "staff/staff_unique_hook"
	var sim := _world("staff", path, [{"x": 150}, {"x": 150, "y": 85}, {"x": 150, "y": -60, "boss": true}])
	var boss_at := sim.fighters[3].pos
	var events := _run(sim, 150)
	_check(sim.fighters[2].pos.y < 62 * CombatSim.UNITS_PER_PX, "gravity well: the enemy off its centre is dragged toward it (%d)" % (sim.fighters[2].pos.y / CombatSim.UNITS_PER_PX))
	_check(sim.fighters[3].pos == boss_at, "gravity well: a boss is never dragged")
	_check(_damage_to(events, 2) > 0 and _damage_to(events, 3) > 0, "gravity well: it hurts a little (%d, %d)" % [_damage_to(events, 2), _damage_to(events, 3)])
	_run(sim, 180, func(_k, _i): pass)
	_check(sim.projectiles.is_empty(), "gravity well: it ends after 3 seconds (%s left)" % [sim.projectiles.map(func(q): return "%s %d" % [q.action.id, q.ticks_left])])


func _test_shadow_step() -> void:
	var sim := _world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_lunge", [{"x": 200}, {"x": 200, "y": 0, "boss": true, "facing": 4}])
	var sim2 := _world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_lunge", [{"x": 200}])
	_run(sim2, 70)
	_check(sim2.fighters[0].pos.x > 150 * CombatSim.UNITS_PER_PX and absi(sim2.fighters[1].pos.x) < 40 * CombatSim.UNITS_PER_PX, "shadow step: the knife's target and the Ranger swap places (%d, %d)" % [sim2.fighters[0].pos.x, sim2.fighters[1].pos.x])
	var boss := _world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_lunge", [{"x": 200, "boss": true}])
	var boss_at := boss.fighters[1].pos
	_run(boss, 70)
	_check(boss.fighters[1].pos == boss_at and boss.fighters[0].pos.x < 20 * CombatSim.UNITS_PER_PX, "shadow step: a boss is hit but never swapped")
	var miss := _world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_lunge", [{"x": 200, "y": 300}])
	_run(miss, 70)
	_check(miss.fighters[0].pos == Vector2i.ZERO, "shadow step: a miss swaps nothing")
	_check(sim.fighters.size() == 3, "shadow step: world built")


func _test_consecrate() -> void:
	var path := "last_rite_sceptre/last_rite_sceptre_unique_impale"
	var sim := _world("last_rite_sceptre", path, [{"x": 80, "team": 1}, {"x": 160, "team": 1}])
	_run(sim, 40)
	_check(sim.fighters[1].sig_ward_ticks > 300 and sim.fighters[2].sig_ward_ticks == 0 and sim.fighters[0].sig_ward_ticks == 0, "consecrate: the nearest ally is warded")
	var alone := _world("last_rite_sceptre", path, [{"x": 600, "team": 1}])
	_run(alone, 40)
	_check(alone.fighters[0].sig_ward_ticks > 300 and alone.fighters[1].sig_ward_ticks == 0, "consecrate: with no ally in range the Cleric is warded")
	# The enemy hits the warded ally: the first hit deals nothing, the second does.
	var hit := _world("last_rite_sceptre", path, [{"x": 80, "team": 1}, {"x": 105, "facing": 4}])
	var plan := func(k: int, inputs: Array) -> void:
		inputs[0].unique = k == 0
		inputs[2].normal = k > 40 and k % 60 == 0
	var events := _run(hit, 260, plan)
	var firsts := []
	for e in events:
		if e.type == "hit" and e.target == 1 and e.attacker == 2:
			firsts.append(int(e.damage))
	_check(firsts.size() >= 2 and firsts[0] == 0 and firsts[1] > 0, "consecrate: the first hit deals nothing, the next does (%s)" % [firsts])
	var late := _world("last_rite_sceptre", path, [{"x": 80, "team": 1}])
	_run(late, 40)
	late.fighters[1].sig_ward_ticks = 1
	_run(late, 3, func(_k, _i): pass)
	_check(late.fighters[1].sig_ward_ticks == 0, "consecrate: the ward ends after its time")


func _test_lash_pull() -> void:
	var path := "penitent_lash/penitent_lash_unique_hook"
	var sim := _world("penitent_lash", path, [{"x": 150, "team": 1, "hurt": 1000}, {"x": 120, "y": 30, "team": 1}, {"x": 140, "y": -40}])
	var foe_before := sim.fighters[3].pos
	_run(sim, 60)
	_check(_dist_px(sim, 0, 1) < 60, "lash pull: the most hurt ally is pulled to the Cleric's side (%d px)" % _dist_px(sim, 0, 1))
	_check(sim.fighters[2].pos.x > 100 * CombatSim.UNITS_PER_PX, "lash pull: the healthy ally stays")
	_check(sim.fighters[3].pos.x >= foe_before.x - 5 * CombatSim.UNITS_PER_PX, "lash pull: and so does the enemy")
	var foes := _world("penitent_lash", path, [{"x": 150, "team": 1}, {"x": 140, "y": 20}])
	_run(foes, 60)
	_check(_dist_px(foes, 0, 2) < 70 and _dist_px(foes, 0, 1) > 100, "lash pull: with no hurt ally an enemy is pulled (%d)" % _dist_px(foes, 0, 2))
	var boss := _world("penitent_lash", path, [{"x": 140, "boss": true}])
	var boss_at := boss.fighters[1].pos
	_run(boss, 60)
	_check(boss.fighters[1].pos == boss_at, "lash pull: a boss is never pulled")


func _test_whirling_halberd() -> void:
	var path := "colosseum_halberd/colosseum_halberd_unique_nova"
	var held := _world("colosseum_halberd", path, [{"x": 60}])
	var start := held.fighters[0].stamina_milli
	var events := _run(held, 130, _hold(100))
	_check(_hits_on(events, 1) >= 4, "whirling halberd: keeps hitting while Y is held (%d)" % _hits_on(events, 1))
	_check(start - held.fighters[0].stamina_milli > 40000, "whirling halberd: 25 Stamina a second (%d)" % ((start - held.fighters[0].stamina_milli) / 1000))
	var tap := _world("colosseum_halberd", path, [{"x": 60}])
	_check(_hits_on(_run(tap, 130, _hold(1)), 1) <= 2, "whirling halberd: a tap is one spin")
	var walk := _world("colosseum_halberd", path, [{"x": 400}])
	var walking := func(k: int, inputs: Array) -> void:
		inputs[0].unique = k == 0
		inputs[0].defense_held = k < 100
		inputs[0].move_dir = 2 if k > 40 else Facing.NONE
	_run(walk, 90, walking)
	var moved := walk.fighters[0].pos.y / CombatSim.UNITS_PER_PX
	var free := _world("colosseum_halberd", path, [{"x": 400}])
	_run(free, 50, func(k, inputs): inputs[0].move_dir = 2 if k > 0 else Facing.NONE)
	var full := free.fighters[0].pos.y / CombatSim.UNITS_PER_PX
	_check(moved > 5 and moved < full, "whirling halberd: walks while it spins, slower than free walking (%d, free %d in less time)" % [moved, full])


func _test_halberd_hook() -> void:
	var path := "colosseum_halberd/colosseum_halberd_unique_hook"
	var sim := _world("colosseum_halberd", path, [{"x": 90}, {"x": -150, "y": 20}, {"x": -400}])
	var events := _run(sim, 90)
	_check(sim.fighters[1].pos.x < -80 * CombatSim.UNITS_PER_PX, "halberd hook: the enemy is thrown behind the Gladiator (%d)" % (sim.fighters[1].pos.x / CombatSim.UNITS_PER_PX))
	_check(_damage_to(events, 2) > 0 and _damage_to(events, 3) == 0, "halberd hook: the enemy where it lands takes damage, one far away not (%d, %d)" % [_damage_to(events, 2), _damage_to(events, 3)])
	var boss := _world("colosseum_halberd", path, [{"x": 90, "boss": true}])
	var boss_at := boss.fighters[1].pos
	var boss_events := _run(boss, 90)
	_check(boss.fighters[1].pos == boss_at and _damage_to(boss_events, 1) > 0, "halberd hook: a boss is hit but never thrown")


func _test_thorn_burst() -> void:
	var path := "spear/elderthorn_spear_unique_nova"
	var sim := _world("elderthorn_spear", path, [{"x": 60}])
	_run(sim, 45)
	_check(sim.fighters[0].sig_thorn_ticks > 150, "thorn burst: the thorns are up for about 4 seconds (%d)" % sim.fighters[0].sig_thorn_ticks)
	var attacks := func(k: int, inputs: Array) -> void:
		inputs[1].normal = k % 40 == 0
	var thorns := 0
	var before := sim.fighters[1].health_milli
	for e in _run(sim, 100, attacks):
		if e.type == "thorns" and e.attacker == 1:
			thorns += 1
	_check(thorns >= 1 and sim.fighters[1].health_milli < before, "thorn burst: an enemy that hits the Druid takes thorn damage (%d)" % thorns)
	sim.fighters[0].sig_thorn_ticks = 0
	var after := 0
	for e in _run(sim, 100, attacks):
		if e.type == "thorns":
			after += 1
	_check(after == 0, "thorn burst: none once the 4 seconds are over")


func _test_javelin() -> void:
	var path := "spear/elderthorn_spear_unique_volley"
	var sim := _world("elderthorn_spear", path, [{"x": 220}])
	_run(sim, 50)
	var marker: ProjectileState = null
	for p in sim.projectiles:
		if p.action.projectile.marker:
			marker = p
	_check(marker != null, "javelin: the spear stays where it landed")
	if marker == null:
		return
	var at := marker.pos
	var stamina := sim.fighters[0].stamina_milli
	_run(sim, 30, func(k, inputs): inputs[0].unique = k == 0)
	_check((sim.fighters[0].pos - at).length() < 20 * CombatSim.UNITS_PER_PX, "javelin: pressing Y again leaps to the spear (%s, %s)" % [sim.fighters[0].pos, at])
	_check(sim.fighters[0].stamina_milli >= stamina - 1000, "javelin: the leap is free (%d)" % ((stamina - sim.fighters[0].stamina_milli) / 1000))
	var gone := true
	for p in sim.projectiles:
		if p.action.projectile.marker:
			gone = false
	_check(gone, "javelin: the spear is gone after the leap")
	var late := _world("elderthorn_spear", path, [{"x": 220}])
	_run(late, 50)
	_run(late, 340, func(_k, _i): pass)
	var still := false
	for p in late.projectiles:
		if p.action.projectile.marker:
			still = true
	_check(not still, "javelin: after 5 seconds the spear is gone")


func _combo_loss(tweak := Callable()) -> Array:
	var plan := func(k: int, inputs: Array) -> void:
		inputs[0].unique = k == 0
		inputs[0].normal = k == 50
	var sim := _world("gloamfrost_spellblade", "gloamfrost_spellblade/gloamfrost_spellblade_unique_nova", [{"x": 50}, {"x": -50}], tweak)
	_run(sim, 49, plan)
	var before := sim.fighters[1].health_milli
	var events := _run(sim, 12, func(k, inputs): inputs[0].normal = k == 1)
	return [before - sim.fighters[1].health_milli, sim, events]


func _test_frost_nova() -> void:
	var with_rule := _combo_loss()
	var without := _combo_loss(func(u): u.sig_shatter_percent = 0)
	var a: int = with_rule[0]
	var b: int = without[0]
	_check(b > 0 and a * 100 / b >= 155 and a * 100 / b <= 165, "frost nova: the next Combo hit on a Chilled enemy deals 60%% more (%d, %d)" % [a, b])
	var sim: CombatSim = with_rule[1]
	var shattered := false
	for e in with_rule[2]:
		if e.type == "shatter":
			shattered = true
	_check(shattered and (sim.fighters[1].status_effect == null or sim.fighters[1].status_effect.id != &"chilled"), "frost nova: and ends the Chill")
	_check(sim.fighters[2].status_effect != null and sim.fighters[2].status_effect.id == &"chilled", "frost nova: the other enemy is still Chilled")


func _test_gloam_dash() -> void:
	var path := "gloamfrost_spellblade/gloamfrost_spellblade_unique_lunge"
	var sim := _world("gloamfrost_spellblade", path, [{"x": 80}, {"x": 160}])
	var events := _run(sim, 120)
	var ticks := []
	var k := 0
	var sim2 := _world("gloamfrost_spellblade", path, [{"x": 80}, {"x": 160}])
	var cuts := 0
	for t in 120:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new(), SimInput.new()]
		inputs[0].unique = t == 0
		sim2.step(inputs)
		for e in sim2.events:
			if e.type == "hit" and e.target == 1:
				ticks.append(t)
		k += 1
	cuts = ticks.size()
	_check(_hits_on(events, 1) == 2 and _hits_on(events, 2) == 2, "gloam dash: each enemy passed is hit and cut again (%d, %d)" % [_hits_on(events, 1), _hits_on(events, 2)])
	_check(cuts == 2 and ticks[1] - ticks[0] >= 55 and ticks[1] - ticks[0] <= 65, "gloam dash: the cut comes 60 ticks later (%s)" % [ticks])
	var plain := _world("gloamfrost_spellblade", path, [{"x": 80}], func(u): u.sig_cut_ticks = 0)
	_check(_hits_on(_run(plain, 120), 1) == 1, "gloam dash: without the rule one hit")


func _test_verse_of_binding() -> void:
	var path := "litany_scroll/litany_scroll_unique_volley"
	var sim := _world("litany_scroll", path, [{"x": 200}, {"x": 200, "y": 150}, {"x": -600}])
	var events := _run(sim, 90)
	var plain := _world("litany_scroll", path, [{"x": 200}, {"x": 200, "y": 150}, {"x": -600}], func(u): u.sig_bind_ticks = 0)
	var plain_events := _run(plain, 90)
	_check(sim.fighters[1].sig_bind_with == 2 and sim.fighters[2].sig_bind_with == 1 and sim.fighters[3].sig_bind_with == -1, "verse of binding: the target and the nearest other enemy are bound")
	var a := _damage_to(events, 1)
	var b := _damage_to(events, 2)
	_check(a > 0 and b > 0 and b * 100 / a >= 36 and b * 100 / a <= 44, "verse of binding: 40%% of the damage to one hurts the other (%d, %d)" % [a, b])
	_check(a == _damage_to(plain_events, 1) and _damage_to(plain_events, 2) == 0, "verse of binding: it never loops back (%d, %d)" % [a, _damage_to(plain_events, 1)])
	_check(_damage_to(events, 3) == 0, "verse of binding: the far enemy is not bound")


func _test_holy_word() -> void:
	var path := "litany_scroll/litany_scroll_impale"
	path = "litany_scroll/litany_scroll_unique_impale"
	var sim := _world("litany_scroll", path, [{"x": 80, "team": 1}, {"x": -80, "team": 1}, {"x": 500, "team": 1}, {"x": 90, "facing": 4}])
	var slowed: BuffData = load("res://data/statuses/slowed.tres")
	var burning: BuffData = load("res://data/statuses/burning.tres")
	var rooted: BuffData = load("res://data/statuses/rooted.tres")
	sim.apply_status(sim.fighters[1], slowed)
	sim.apply_status(sim.fighters[2], rooted)
	sim.apply_status(sim.fighters[0], burning)
	sim.apply_status(sim.fighters[3], slowed)
	for j in 4:
		sim.fighters[j].health_milli = 2000000
	_run(sim, 40)
	_check(sim.fighters[1].status_effect == null and sim.fighters[2].status_effect == null and sim.fighters[0].status_effect == null, "holy word: Slowed, Rooted and Burning come off the allies and the Scholar")
	_check(sim.fighters[3].status_effect != null and sim.fighters[3].health_milli == 2000000, "holy word: an ally out of range keeps its Slowed")
	var heal := sim.fighters[1].health_milli - 2000000
	_check(heal >= 150000 and heal <= 170000, "holy word: 4%% of max Health each (%d)" % heal)
	var clean := _world("litany_scroll", path, [{"x": 80, "team": 1}])
	clean.fighters[1].health_milli = 2000000
	_run(clean, 40)
	_check(clean.fighters[1].health_milli == 2000000, "holy word: nothing to remove, nothing healed")


func _test_sun_palm() -> void:
	var path := "dawnfist_wraps/dawnfist_wraps_unique_impale"
	var sim := _world("dawnfist_wraps", path, [{"x": 40}, {"x": 130, "facing": 4}])
	var base := _world("dawnfist_wraps", path, [{"x": 40}, {"x": 130, "facing": 4}], func(u): u.sig_crash_percent = 0)
	_run(sim, 70)
	_run(base, 70)
	_check(_lost(sim, 1) > _lost(base, 1) and _lost(sim, 2) > _lost(base, 2) and _lost(base, 2) == 0, "sun palm: the enemy it knocks into another and the other take bonus damage (%d, %d)" % [_lost(sim, 1) - _lost(base, 1), _lost(sim, 2)])
	var hw := CONFIG.arena_half_width * CombatSim.UNITS_PER_PX
	var wall := _world("dawnfist_wraps", path, [{"x": 40}])
	var wall_base := _world("dawnfist_wraps", path, [{"x": 40}], func(u): u.sig_crash_percent = 0)
	for w in [wall, wall_base]:
		w.fighters[0].pos = Vector2i(hw - 60 * CombatSim.UNITS_PER_PX, 0)
		w.fighters[1].pos = Vector2i(hw - 20 * CombatSim.UNITS_PER_PX, 0)
	_run(wall, 70)
	_run(wall_base, 70)
	_check(_lost(wall, 1) > _lost(wall_base, 1), "sun palm: an enemy knocked into a wall takes bonus damage (%d)" % (_lost(wall, 1) - _lost(wall_base, 1)))
	var open := _world("dawnfist_wraps", path, [{"x": 40}])
	var open_base := _world("dawnfist_wraps", path, [{"x": 40}], func(u): u.sig_crash_percent = 0)
	_run(open, 70)
	_run(open_base, 70)
	_check(_lost(open, 1) == _lost(open_base, 1), "sun palm: in the open there is no bonus")
	var boss := _world("dawnfist_wraps", path, [{"x": 60, "boss": true}])
	var boss_at := boss.fighters[1].pos
	_run(boss, 70)
	_check((boss.fighters[1].pos - boss_at).length() < 3 * CombatSim.UNITS_PER_PX and boss.fighters[1].sig_crash_ticks == 0, "sun palm: a boss is never knocked back (%s)" % (boss.fighters[1].pos - boss_at))


func _test_dawn_step() -> void:
	var path := "dawnfist_wraps/dawnfist_wraps_unique_lunge"
	var sim := _world("dawnfist_wraps", path, [{"x": 900}])
	var plan := func(k: int, inputs: Array) -> void:
		inputs[0].unique = k == 0 or k == 22 or k == 44 or k == 66
	var serials := []
	for k in 80:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		plan.call(k, inputs)
		sim.step(inputs)
		if serials.is_empty() or serials[serials.size() - 1] != sim.fighters[0].action_serial:
			serials.append(sim.fighters[0].action_serial)
	_check(sim.fighters[0].sig_chain == 3, "dawn step: three steps in a row (%d)" % sim.fighters[0].sig_chain)
	_check(sim.fighters[0].pos.x > 400 * CombatSim.UNITS_PER_PX, "dawn step: each step carries the Monk (%d)" % (sim.fighters[0].pos.x / CombatSim.UNITS_PER_PX))
	var started := 0
	for k in 80:
		pass
	started = serials.size()
	_check(started == 3, "dawn step: the fourth press within the same chain does not cancel the third (%d)" % started)
	var cost := _world("dawnfist_wraps", path, [{"x": 900}])
	var before := cost.fighters[0].stamina_milli
	_run(cost, 1)
	_check(before - cost.fighters[0].stamina_milli >= 11000 and before - cost.fighters[0].stamina_milli <= 13000, "dawn step: 12 Stamina a step (%d)" % ((before - cost.fighters[0].stamina_milli) / 1000))
	var late := _world("dawnfist_wraps", path, [{"x": 900}])
	_run(late, 200, func(k, inputs): inputs[0].unique = k == 0 or k == 150)
	_check(late.fighters[0].sig_chain == 1, "dawn step: a press after 90 ticks starts a new chain (%d)" % late.fighters[0].sig_chain)


func _test_data() -> void:
	var costs := {"greatmaul/greatmaul_unique_cleave": 40, "staff/staff_unique_hook": 45, "kestrel_knives/kestrel_knives_unique_lunge": 35,
		"last_rite_sceptre/last_rite_sceptre_unique_impale": 45, "penitent_lash/penitent_lash_unique_hook": 30,
		"colosseum_halberd/colosseum_halberd_unique_nova": 15, "colosseum_halberd/colosseum_halberd_unique_hook": 40,
		"spear/elderthorn_spear_unique_nova": 40, "spear/elderthorn_spear_unique_volley": 35,
		"gloamfrost_spellblade/gloamfrost_spellblade_unique_nova": 40, "gloamfrost_spellblade/gloamfrost_spellblade_unique_lunge": 35,
		"litany_scroll/litany_scroll_unique_volley": 40, "litany_scroll/litany_scroll_unique_impale": 35,
		"dawnfist_wraps/dawnfist_wraps_unique_impale": 35, "dawnfist_wraps/dawnfist_wraps_unique_lunge": 12}
	for path in costs:
		var u := load("res://data/weapons/%s.tres" % path) as ActionData
		_check(u.stamina_cost == costs[path], "%s: Stamina %d (%d)" % [path, costs[path], u.stamina_cost])
		_check(u.description != "", "%s: its rule has a plain sentence" % path)
