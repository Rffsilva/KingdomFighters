extends SceneTree
## Headless tests for the second and third signature Uniques (decided 2026-12-09 "Three signatures per weapon", numbers
## Proposed; docs/design/weapon-customization.md, "Signature Uniques"): one function per move proves its rule, and bosses are
## never moved. Run with:
##   godot --headless --path . --script res://tests/test_signature_uniques_2.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_arcane_lance()
	_test_arc_nova()
	_test_hex_bolt()
	_test_knife_dance()
	_test_judgment_bolt()
	_test_sunwheel()
	_test_radiant_rush()
	_test_titan_sweep()
	_test_codex_pull()
	_test_page_storm()
	_test_frost_fan()
	_test_shadow_lunge()
	_test_rapid_shot()
	_test_kick_away()
	_test_gale_blade()
	_test_reapers_hook()
	_test_judgment_crack()
	_test_data()
	if _failures.is_empty():
		print("test_signature_uniques_2: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


## A world: fighter 0 (team 1) holds `family`'s weapon with `unique_path` (a file under data/weapons/) as its Unique at
## the origin facing east; `others` are {x, y, team, facing, boss, hp, hurt}. `tweak` edits the duplicated Unique.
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


func _run(sim: CombatSim, ticks: int) -> Array:
	var events := []
	for k in ticks:
		var a := SimInput.new()
		a.unique = k == 0
		var inputs: Array[SimInput] = [a]
		for _i in range(1, sim.fighters.size()):
			inputs.append(SimInput.new())
		sim.step(inputs)
		events.append_array(sim.events)
	return events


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


func _test_arcane_lance() -> void:
	var near := _damage_to(_run(_world("staff", "staff/staff_unique_bolt", [{"x": 50}]), 90), 1)
	var far := _damage_to(_run(_world("staff", "staff/staff_unique_bolt", [{"x": 270}]), 90), 1)
	_check(near > 0 and far > near * 18 / 10, "arcane lance: the farther target takes much more (%d near, %d far)" % [near, far])


func _test_arc_nova() -> void:
	var sim := _world("wand", "wand/wand_unique_nova", [{"x": 60}, {"x": -60}, {"x": 0, "y": 60, "boss": true}])
	var boss_at := sim.fighters[3].pos
	_run(sim, 80)
	_check(sim.fighters[1].pos.x > 60 * CombatSim.UNITS_PER_PX + 20 * CombatSim.UNITS_PER_PX, "arc nova: the enemy in front is knocked back")
	_check(sim.fighters[2].pos.x < -60 * CombatSim.UNITS_PER_PX - 20 * CombatSim.UNITS_PER_PX, "arc nova: and the one behind, away from the Wizard")
	_check(sim.fighters[3].pos == boss_at, "arc nova: a boss is never moved")
	_check(sim.fighters[3].health_milli < 4000000, "arc nova: the boss is still hit")


func _mana_after(sim: CombatSim, ticks: int) -> int:
	sim.fighters[0].mana_milli = 0
	_run(sim, ticks)
	return sim.fighters[0].mana_milli


func _test_hex_bolt() -> void:
	var hit := _mana_after(_world("wand", "wand/wand_unique_bolt", [{"x": 120}]), 70)
	var plain := _mana_after(_world("wand", "wand/wand_unique_bolt", [{"x": 120}], func(u): u.sig_mana_back = 0), 70)
	_check(hit - plain == 15000, "hex bolt: a hit gives 15 Mana back (%d)" % (hit - plain))
	var miss := _mana_after(_world("wand", "wand/wand_unique_bolt", [{"x": 120, "y": 200}]), 70)
	var miss_plain := _mana_after(_world("wand", "wand/wand_unique_bolt", [{"x": 120, "y": 200}], func(u): u.sig_mana_back = 0), 70)
	_check(miss == miss_plain, "hex bolt: a miss gives nothing")


## `n` enemies on a ring of `r` px round the origin.
func _ring(n: int, r: int) -> Array:
	var out := []
	for k in n:
		var angle := TAU * k / n
		out.append({"x": int(cos(angle) * r), "y": int(sin(angle) * r)})
	return out


func _stamina_after(sim: CombatSim, ticks: int) -> int:
	sim.fighters[0].stamina_milli = sim.fighters[0].stamina_milli / 2
	_run(sim, ticks)
	return sim.fighters[0].stamina_milli


func _test_knife_dance() -> void:
	var three := [{"x": 60}, {"x": -60}, {"x": 0, "y": 60}]
	var with_refund := _stamina_after(_world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_cleave", three), 60)
	var without := _stamina_after(_world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_cleave", three, func(u): u.sig_hit_refund = 0), 60)
	_check(with_refund - without == 12000, "knife dance: each of 3 knives gives 4 Stamina back (%d)" % (with_refund - without))
	var eight := _ring(8, 70)
	var many := _stamina_after(_world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_cleave", eight), 60)
	var many_without := _stamina_after(_world("kestrel_knives", "kestrel_knives/kestrel_knives_unique_cleave", eight, func(u): u.sig_hit_refund = 0), 60)
	_check(many - many_without == 24000, "knife dance: at most 6 knives give Stamina back (%d)" % (many - many_without))


func _test_judgment_bolt() -> void:
	var full := _damage_to(_run(_world("last_rite_sceptre", "last_rite_sceptre/last_rite_sceptre_unique_volley", [{"x": 100}]), 80), 1)
	var low := _damage_to(_run(_world("last_rite_sceptre", "last_rite_sceptre/last_rite_sceptre_unique_volley", [{"x": 100, "hurt": 40}]), 80), 1)
	_check(full > 0 and low > full * 18 / 10 and low < full * 21 / 10, "judgment bolt: nearly double at near 0 Health (%d full, %d low)" % [full, low])


func _healed(enemies: Array, percent: int) -> int:
	var sim := _world("dawnbreaker", "dawnbreaker/dawnbreaker_unique_nova", enemies, func(u): u.sig_heal_percent = percent)
	sim.fighters[0].health_milli = 1000000
	_run(sim, 90)
	return sim.fighters[0].health_milli


func _test_sunwheel() -> void:
	var one := _healed(_ring(1, 60), 3) - _healed(_ring(1, 60), 0)
	var three := _healed(_ring(3, 60), 3) - _healed(_ring(3, 60), 0)
	var seven := _healed(_ring(7, 60), 3) - _healed(_ring(7, 60), 0)
	_check(one > 0 and three == one * 3, "sunwheel: each enemy hit heals the same (%d, %d)" % [one, three])
	_check(seven == one * 5, "sunwheel: at most 5 enemies heal (%d, %d)" % [one, seven])


func _test_radiant_rush() -> void:
	var sim := _world("dawnbreaker", "dawnbreaker/dawnbreaker_unique_lunge", [{"x": 60}, {"x": 130, "y": 10}, {"x": 400}])
	_run(sim, 50)
	_check(sim.fighters[1].taunt_ticks > 0 and sim.fighters[1].taunt_by == 0, "radiant rush: the first enemy passed is taunted")
	_check(sim.fighters[2].taunt_ticks > 0 and sim.fighters[2].taunt_by == 0, "radiant rush: and the second")
	_check(sim.fighters[3].taunt_ticks == 0, "radiant rush: one not passed is not")


func _test_titan_sweep() -> void:
	var alone := _damage_to(_run(_world("greatmaul", "greatmaul/greatmaul_unique_nova", [{"x": 60}]), 90), 1)
	var crowd := _damage_to(_run(_world("greatmaul", "greatmaul/greatmaul_unique_nova", [{"x": 60}, {"x": -60}, {"x": 0, "y": 60}, {"x": 0, "y": -60}]), 90), 1)
	_check(alone > 0 and crowd * 100 / alone >= 143 and crowd * 100 / alone <= 147, "titan sweep: +15%% per other enemy (%d alone, %d with 3 more)" % [alone, crowd])
	var many := _ring(8, 70)
	var cap := _damage_to(_run(_world("greatmaul", "greatmaul/greatmaul_unique_nova", many), 90), 1)
	_check(cap * 100 / alone >= 158 and cap * 100 / alone <= 162, "titan sweep: at most +60%% (%d)" % (cap * 100 / alone))


func _test_codex_pull() -> void:
	var sim := _world("codex_of_ages", "codex_of_ages/codex_of_ages_unique_hook", [{"x": 60}])
	var cast := ActionData.new()
	cast.id = &"test_cast"
	cast.cast_shape = ActionData.CastShape.CAST
	cast.startup = 200
	cast.active = 4
	cast.recovery = 10
	var t := sim.fighters[1]
	t.action = cast
	t.status = FighterState.Status.ACTION
	t.action_tick = 2
	var with_refund := _stamina_after(sim, 60)
	_check(not sim.is_casting(t) and t.status != FighterState.Status.ACTION, "codex pull: the target's cast is stopped")
	var plain := _world("codex_of_ages", "codex_of_ages/codex_of_ages_unique_hook", [{"x": 60}], func(u): u.sig_interrupt_refund = false)
	var t2 := plain.fighters[1]
	t2.action = cast
	t2.status = FighterState.Status.ACTION
	t2.action_tick = 2
	_check(with_refund - _stamina_after(plain, 60) == 30000, "codex pull: a stopped cast gives the Stamina back (%d)" % (with_refund - plain.fighters[0].stamina_milli))
	var idle := _world("codex_of_ages", "codex_of_ages/codex_of_ages_unique_hook", [{"x": 60}])
	var idle_plain := _world("codex_of_ages", "codex_of_ages/codex_of_ages_unique_hook", [{"x": 60}], func(u): u.sig_interrupt_refund = false)
	_check(_stamina_after(idle, 60) == _stamina_after(idle_plain, 60), "codex pull: nothing to stop, nothing back")


func _test_page_storm() -> void:
	var sim := _world("codex_of_ages", "codex_of_ages/codex_of_ages_unique_volley", [{"x": 200}])
	_run(sim, 40)
	var pages := 0
	for p in sim.projectiles:
		if p.action.projectile.motion == ProjectileData.Motion.ORBIT:
			pages += 1
	_check(pages == 3, "page storm: three pages orbit the Scholar (%d)" % pages)
	var events := _run(sim, 30)
	sim.fighters[1].pos = Vector2i(70 * CombatSim.UNITS_PER_PX, 0)
	events = _run(sim, 150)
	_check(_hits_on(events, 1) >= 2, "page storm: an enemy that comes near is cut (%d)" % _hits_on(events, 1))


func _test_frost_fan() -> void:
	var close := _hits_on(_run(_world("rimeblood_kris", "rimeblood_kris/rimeblood_kris_unique_volley", [{"x": 45}]), 60), 1)
	var far := _hits_on(_run(_world("rimeblood_kris", "rimeblood_kris/rimeblood_kris_unique_volley", [{"x": 300}]), 60), 1)
	_check(close >= 2 and close > far, "frost fan: more blades land on a close target (%d close, %d far)" % [close, far])


func _test_shadow_lunge() -> void:
	var kill := _world("rimeblood_kris", "rimeblood_kris/rimeblood_kris_unique_lunge", [{"x": 60, "hp": 30}])
	var plain := _world("rimeblood_kris", "rimeblood_kris/rimeblood_kris_unique_lunge", [{"x": 60, "hp": 30}], func(u): u.sig_kill_refund = false)
	var diff := _stamina_after(kill, 50) - _stamina_after(plain, 50)
	_check(kill.fighters[1].health_milli <= 0 and diff == 35000, "shadow lunge: a kill gives the Stamina back (%d)" % diff)
	var live := _world("rimeblood_kris", "rimeblood_kris/rimeblood_kris_unique_lunge", [{"x": 60}])
	var live_plain := _world("rimeblood_kris", "rimeblood_kris/rimeblood_kris_unique_lunge", [{"x": 60}], func(u): u.sig_kill_refund = false)
	_check(_stamina_after(live, 50) == _stamina_after(live_plain, 50), "shadow lunge: no kill, no refund")


func _test_rapid_shot() -> void:
	var sim := _world("galewing_recurve", "hunting_bow/galewing_recurve_unique_volley", [{"x": 160, "y": -40}, {"x": 170}, {"x": 160, "y": 40}, {"x": 175, "y": 80}])
	var events := _run(sim, 60)
	var hit := 0
	for j in range(1, 4):
		if _hits_on(events, j) == 1:
			hit += 1
	_check(hit == 3, "rapid shot: one arrow at each of the three nearest enemies (%d)" % hit)
	var lone := _damage_to(_run(_world("galewing_recurve", "hunting_bow/galewing_recurve_unique_volley", [{"x": 160}]), 60), 1)
	_check(lone > 0, "rapid shot: alone, the arrows go at the one enemy (%d)" % lone)


func _test_kick_away() -> void:
	var sim := _world("galewing_recurve", "hunting_bow/galewing_recurve_unique_repel", [{"x": 50}])
	_run(sim, 70)
	_check(sim.fighters[1].pos.x > 100 * CombatSim.UNITS_PER_PX, "kick away: the enemy is knocked back")
	_check(sim.fighters[0].pos.x < -40 * CombatSim.UNITS_PER_PX, "kick away: and the Ranger hops back the other way (%d)" % sim.fighters[0].pos.x)
	var boss := _world("galewing_recurve", "hunting_bow/galewing_recurve_unique_repel", [{"x": 50, "boss": true}])
	var boss_at := boss.fighters[1].pos
	_run(boss, 70)
	_check(boss.fighters[1].pos == boss_at and boss.fighters[1].health_milli < 4000000, "kick away: a boss is hit but never moved")


func _test_gale_blade() -> void:
	var sim := _world("windreaper", "windreaper/windreaper_unique_volley", [{"x": 150}, {"x": 700}])
	var events := _run(sim, 110)
	_check(_hits_on(events, 1) == 2, "gale blade: hits the enemy once out and once back (%d)" % _hits_on(events, 1))
	_check(_hits_on(events, 2) == 0, "gale blade: not one out of its reach")


func _test_reapers_hook() -> void:
	var sim := _world("windreaper", "windreaper/windreaper_unique_hook", [{"x": 100}, {"x": 400}])
	_run(sim, 60)
	_check(sim.fighters[1].reap_ticks > 0 and sim.fighters[2].reap_ticks == 0, "reaper's hook: the enemy it hit is marked")
	var before := sim.pickups.size()
	sim.hazard_hit(1, 99999)
	_check(sim.pickups.size() == before + 1 and sim.pickups[sim.pickups.size() - 1].kind == PickupState.Kind.HEALTH_POTION, "reaper's hook: a marked enemy that dies drops a Health orb")
	var late := _world("windreaper", "windreaper/windreaper_unique_hook", [{"x": 100}])
	_run(late, 60)
	for k in 260:
		late.step([SimInput.new()] as Array[SimInput] if false else _idle(late))
	var late_before := late.pickups.size()
	late.hazard_hit(1, 99999)
	_check(late.pickups.size() == late_before, "reaper's hook: after 4 seconds it drops nothing")
	var other := _world("windreaper", "windreaper/windreaper_unique_hook", [{"x": 400}])
	other.hazard_hit(1, 99999)
	_check(other.pickups.is_empty(), "reaper's hook: an enemy never hit drops nothing")


func _test_judgment_crack() -> void:
	var sim := _world("penitent_lash", "penitent_lash/penitent_lash_unique_impale", [{"x": 100, "y": 300}])
	var full := sim.fighters[0].health_milli
	var tenth := sim.fighters[0].max_health() * 100
	var stamina := sim.fighters[0].stamina_milli
	var events := _run(sim, 60)
	_check(full - sim.fighters[0].health_milli >= tenth * 8 / 10 and full - sim.fighters[0].health_milli <= tenth, "judgment crack: costs 10%% of max Health (%d, full %d, tenth %d)" % [full - sim.fighters[0].health_milli, full, tenth])
	_check(sim.fighters[0].stamina_milli >= stamina, "judgment crack: and no Stamina")
	var hits := _world("penitent_lash", "penitent_lash/penitent_lash_unique_impale", [{"x": 100}])
	_check(_damage_to(_run(hits, 60), 1) > 0, "judgment crack: and it hits")
	var weak := _world("penitent_lash", "penitent_lash/penitent_lash_unique_impale", [{"x": 100}])
	weak.fighters[0].health_milli = tenth / 2
	_run(weak, 60)
	_check(weak.fighters[1].health_milli == 4000000 and weak.fighters[0].health_milli >= tenth / 2, "judgment crack: cannot be used at or below 10%% Health (%d, %d)" % [weak.fighters[1].health_milli, weak.fighters[0].health_milli])


func _idle(sim: CombatSim) -> Array[SimInput]:
	var inputs: Array[SimInput] = []
	for _i in sim.fighters.size():
		inputs.append(SimInput.new())
	return inputs


func _test_data() -> void:
	var costs := {"staff/staff_unique_bolt": 35, "wand/wand_unique_nova": 35, "wand/wand_unique_bolt": 30,
		"kestrel_knives/kestrel_knives_unique_cleave": 35, "last_rite_sceptre/last_rite_sceptre_unique_volley": 40,
		"dawnbreaker/dawnbreaker_unique_nova": 40, "dawnbreaker/dawnbreaker_unique_lunge": 35, "greatmaul/greatmaul_unique_nova": 40,
		"codex_of_ages/codex_of_ages_unique_volley": 45, "codex_of_ages/codex_of_ages_unique_hook": 30,
		"rimeblood_kris/rimeblood_kris_unique_volley": 35, "rimeblood_kris/rimeblood_kris_unique_lunge": 35,
		"hunting_bow/galewing_recurve_unique_volley": 40, "hunting_bow/galewing_recurve_unique_repel": 30,
		"windreaper/windreaper_unique_volley": 35, "windreaper/windreaper_unique_hook": 35, "penitent_lash/penitent_lash_unique_impale": 0}
	for path in costs:
		var u := load("res://data/weapons/%s.tres" % path) as ActionData
		_check(u.stamina_cost == costs[path], "%s: Stamina %d (%d)" % [path, costs[path], u.stamina_cost])
		_check(u.description != "", "%s: its rule has a plain sentence" % path)
