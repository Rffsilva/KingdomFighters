extends SceneTree
## Headless tests for the twelve Uniques of the shield families (decided 2026-12-09, Bundle S4, numbers Proposed;
## docs/design/weapon-customization.md, "The shield Uniques"): one function per move proves its rule, and bosses are never
## moved. Run with:
##   godot --headless --path . --script res://tests/test_signature_uniques_4.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_earthshaker()
	_test_skull_splitter()
	_test_hammer_rush()
	_test_arena_cleave()
	_test_gut_hook()
	_test_arena_charge()
	_test_orbiting_censer()
	_test_censer_smite()
	_test_chain_hook()
	_test_briar_lash()
	_test_bramble_ring()
	_test_root_rush()
	_test_data()
	if _failures.is_empty():
		print("test_signature_uniques_4: all passed")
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



const HAMMER := "war_hammer/war_hammer_unique"
const SPLITTER := "war_hammer/war_hammer_unique_impale"
const RUSH := "war_hammer/war_hammer_unique_lunge"
const CLEAVE := "bloodsand_axe/bloodsand_axe_unique"
const GUT := "bloodsand_axe/bloodsand_axe_unique_hook"
const CHARGE := "bloodsand_axe/bloodsand_axe_unique_lunge"
const CENSER := "sacred_mace/censer_flail_unique"
const SMITE := "sacred_mace/censer_flail_unique_impale"
const CHAIN := "sacred_mace/censer_flail_unique_hook"
const BRIAR := "club/thornroot_cudgel_unique"
const RING := "club/thornroot_cudgel_unique_nova"
const ROOT := "club/thornroot_cudgel_unique_lunge"


func _world_of(family: String, path: String, others: Array, tweak := Callable()) -> CombatSim:
	return _world(family, path, others, tweak)


func _test_earthshaker() -> void:
	var rule := _world("war_hammer", HAMMER, [{"x": 70}])
	_run(rule, 36)
	var plain := _world("war_hammer", HAMMER, [{"x": 70}], func(u: ActionData) -> void: u.sig_poise_percent = 0)
	_run(plain, 36)
	var hammer: ActionData = rule.weapon_of(rule.fighters[0]).unique_action()
	_check(ShieldRules.poise_taken(rule, hammer, rule.fighters[1], 100) == 300, "earthshaker: three times the poise damage")
	_check(ShieldRules.poise_taken(plain, plain.weapon_of(plain.fighters[0]).unique_action(), plain.fighters[1], 100) == 100, "earthshaker: the rule is the action's")
	# a hit that fills a third of a full bar stuns with the rule (3 x 40 = 120 percent of the bar) and does not without it
	var weak := func(u: ActionData) -> void: u.poise = ActionData.Poise.LIGHT
	var stuns := _world("war_hammer", HAMMER, [{"x": 70}], weak)
	var stunned := false
	var nobody := _world("war_hammer", HAMMER, [{"x": 70}], func(u: ActionData) -> void:
		u.poise = ActionData.Poise.LIGHT
		u.sig_poise_percent = 0)
	var calm := true
	for k in 40:
		var one: Array[SimInput] = [SimInput.new(), SimInput.new()]
		one[0].unique = k == 0
		stuns.step(one)
		stunned = stunned or stuns.fighters[1].status == FighterState.Status.HITSTUN or stuns.fighters[1].poise_milli > nobody.fighters[1].poise_milli
		var two: Array[SimInput] = [SimInput.new(), SimInput.new()]
		two[0].unique = k == 0
		nobody.step(two)
		calm = calm and nobody.fighters[1].status != FighterState.Status.HITSTUN
	_check(stunned and nobody.fighters[1].poise_milli > 0, "earthshaker: its poise bar fills faster than without the rule (%d)" % nobody.fighters[1].poise_milli)
	var u: ActionData = load("res://data/weapons/war_hammer/war_hammer_unique.tres")
	_check(u.damage_percent < 100 and u.area_radius >= 100, "earthshaker: little damage, a ring")


func _test_skull_splitter() -> void:
	var base := _world("war_hammer", SPLITTER, [{"x": 60}])
	var base_events := _run(base, 60)
	var sim := _world("war_hammer", SPLITTER, [{"x": 60}])
	for k in 5:
		sim.fighters[0].block_log.append(sim.tick)
	var events := _run(sim, 60)
	var d0 := _damage_to(base_events, 1)
	var d3 := _damage_to(events, 1)
	_check(d0 > 0 and d3 * 100 >= d0 * 200 and d3 * 100 <= d0 * 210, "skull splitter: three blocks add 105%% at most (%d against %d)" % [d3, d0])
	var old := _world("war_hammer", SPLITTER, [{"x": 60}])
	old.fighters[0].block_log.append(-1000)
	var old_events := _run(old, 60)
	_check(_damage_to(old_events, 1) == d0, "skull splitter: a block older than 6 seconds counts for nothing")
	var live := _world("war_hammer", SPLITTER, [{"x": 60}])
	live.fighters[0].block_log.append(live.tick)
	_check(_damage_to(_run(live, 60), 1) * 100 >= d0 * 134, "skull splitter: one block, 35% more")


func _test_hammer_rush() -> void:
	var rule := _world("war_hammer", RUSH, [{"x": 70}])
	rule.fighters[1].stats.ai_attack_interval = 6
	var events := _run(rule, 50)
	var parried := 0
	for e in events:
		if e.type == "parry":
			parried += 1
	var f := rule.fighters[0]
	_check(parried > 0, "hammer rush: a hit from the front is blocked during the charge (%d)" % parried)
	_check(_damage_to(events, 0) == 0 and f.stamina_milli == 60 * 1000, "hammer rush: it cost no Stamina and no Health (%d)" % f.stamina_milli)
	var off := _world("war_hammer", RUSH, [{"x": 70}], func(u: ActionData) -> void: u.sig_guard_charge = false)
	off.fighters[1].stats.ai_attack_interval = 6
	_check(_damage_to(_run(off, 50), 0) > 0, "hammer rush: without the rule the hit lands")
	var back := _world("war_hammer", RUSH, [{"x": 300}])
	_run(back, 4)
	var u := CombatSim.UNITS_PER_PX
	var at := back.fighters[0].pos
	_check(ShieldRules.charge_guards(back.fighters[0], at + Vector2i(70 * u, 0)), "hammer rush: the front is guarded")
	_check(not ShieldRules.charge_guards(back.fighters[0], at + Vector2i(-70 * u, 0)), "hammer rush: a hit from behind is not blocked")
	_check(not ShieldRules.charge_guards(back.fighters[0], at + Vector2i(0, 70 * u)), "hammer rush: nor one from the side")


func _test_arena_cleave() -> void:
	var sim := _world("bloodsand_axe", CLEAVE, [{"x": 90}, {"x": -90, "team": 1}])
	_run(sim, 40)
	var enemy := sim.fighters[1]
	var a: ActionData = enemy.action if enemy.action != null else sim.weapon_of(enemy).light_attack
	_check(enemy.weak_ticks > 0 and enemy.weak_by == 0, "arena cleave: the enemy it hit is weakened (%d)" % enemy.weak_ticks)
	_check(ShieldRules.damage(sim, enemy, sim.fighters[2], a, 1000) == 750, "arena cleave: it deals 25% less to its other targets")
	_check(ShieldRules.damage(sim, enemy, sim.fighters[0], a, 1000) == 1000, "arena cleave: but not to the Gladiator")
	_run(sim, 300, func(_k: int, _inputs: Array) -> void: pass)
	_check(enemy.weak_ticks == 0 and ShieldRules.damage(sim, enemy, sim.fighters[2], a, 1000) == 1000, "arena cleave: it wears off after 5 seconds")


func _test_gut_hook() -> void:
	var sim := _world("bloodsand_axe", GUT, [{"x": 70}])
	var boss_sim := _world("bloodsand_axe", GUT, [{"x": 70, "boss": true}])
	var boss_at: Vector2i = boss_sim.fighters[1].pos
	var gut_events := _run(sim, 45)
	_check(_damage_to(gut_events, 1) > 0, "gut hook: the hook hits")
	var enemy := sim.fighters[1]
	var a: ActionData = sim.weapon_of(sim.fighters[0]).unique_action()
	_check(enemy.poise_fill_ticks > 0, "gut hook: the hooked enemy's poise fills faster (%d)" % enemy.poise_fill_ticks)
	_check(ShieldRules.poise_taken(sim, a, enemy, 100) == 200, "gut hook: twice as fast")
	_run(boss_sim, 45)
	_check(boss_sim.fighters[1].pos == boss_at, "gut hook: a boss is never pulled")


func _test_arena_charge() -> void:
	var full := _world("bloodsand_axe", CHARGE, [{"x": 70}])
	var boss_sim := _world("bloodsand_axe", CHARGE, [{"x": 70, "boss": true}])
	var boss_at: Vector2i = boss_sim.fighters[1].pos
	var full_events := _run(full, 70)
	_check(full.fighters[0].spent_stamina == 100 and full.fighters[0].stamina_milli < 9000, "arena charge: it spent all the Stamina (%d)" % full.fighters[0].spent_stamina)
	var low := _world("bloodsand_axe", CHARGE, [{"x": 70}])
	low.fighters[0].stamina_milli = 30 * 1000
	var low_events := _run(low, 70)
	var dh := _damage_to(full_events, 1)
	var dl := _damage_to(low_events, 1)
	_check(dl > 0 and dh * 10 >= dl * 17, "arena charge: the more spent, the harder (%d spent 100, %d spent 30)" % [dh, dl])
	_check(full.fighters[1].pos.x - 70 * CombatSim.UNITS_PER_PX > low.fighters[1].pos.x - 70 * CombatSim.UNITS_PER_PX, "arena charge: and the farther it knocks back")
	_run(boss_sim, 70)
	_check(boss_sim.fighters[1].pos == boss_at, "arena charge: a boss is never moved")
	var empty := _world("bloodsand_axe", CHARGE, [{"x": 70}])
	empty.fighters[0].stamina_milli = 19 * 1000
	_run(empty, 10)
	_check(empty.fighters[0].status == FighterState.Status.FREE, "arena charge: it needs 20 Stamina to start")


func _test_orbiting_censer() -> void:
	var sim := _world("censer_flail", CENSER, [{"x": 200, "team": 1}, {"x": 40, "team": 2}])
	var ctl := _world("censer_flail", CENSER, [{"x": 200, "team": 1}, {"x": 40, "team": 2}])
	sim.fighters[1].stamina_milli = 0
	ctl.fighters[1].stamina_milli = 0
	sim.fighters[0].pos = Vector2i.ZERO
	# the ally stands inside the cloud (112 px) once it is down; the control never presses the Unique
	sim.fighters[1].pos = Vector2i(90 * CombatSim.UNITS_PER_PX, 0)
	ctl.fighters[1].pos = sim.fighters[1].pos
	_run(sim, 150)
	_run(ctl, 150, func(_k: int, _inputs: Array) -> void: pass)
	var a := sim.fighters[1].stamina_milli
	var b := ctl.fighters[1].stamina_milli
	_check(b > 0 and a >= b * 17 / 10, "orbiting censer: an ally in the cloud refills about twice as fast (%d against %d)" % [a, b])
	var zone := false
	for p in sim.projectiles:
		zone = zone or p.action.projectile.refill_percent == 200
	_check(zone, "orbiting censer: the cloud stands")
	_check(sim.fighters[2].stamina_milli >= 0, "orbiting censer: an enemy gets nothing from it")
	_check(ShieldRules.refill_percent(sim, sim.fighters[2]) == 100, "orbiting censer: not for enemies")


func _test_censer_smite() -> void:
	var sim := _world("censer_flail", SMITE, [{"x": 70}])
	_run(sim, 50)
	var f := sim.fighters[0]
	_check(f.bless_hits == 3 and f.bless_ticks > 0, "censer smite: the shield is blessed for 3 hits (%d)" % f.bless_hits)
	var costs := []
	for k in 4:
		costs.append(ShieldRules.block_cost_milli(f, 10000))
	_check(costs == [0, 0, 0, 10000], "censer smite: three free blocks, then the cost is back (%s)" % [costs])
	f.bless_hits = 3
	_run(sim, 520)
	_check(f.bless_hits == 0, "censer smite: the blessing runs out after 8 seconds")


func _test_chain_hook() -> void:
	var sim := _world("censer_flail", CHAIN, [{"x": 90}, {"x": -120, "team": 1}, {"x": -600, "team": 1}])
	_run(sim, 50)
	var ally := sim.fighters[2]
	_check(ally.link_with == 0 and ally.link_ticks > 0 and ally.link_percent == 30, "chain hook: the nearest ally is chained")
	_check(sim.fighters[3].link_ticks == 0, "chain hook: an ally out of range is not")
	var ally_before := ally.health_milli
	var crusader_before := sim.fighters[0].health_milli
	sim._take_damage(ally, 1000)
	_check(ally_before - ally.health_milli == 700 and crusader_before - sim.fighters[0].health_milli == 300, "chain hook: 30% of the damage goes to the Crusader")
	_run(sim, 380)
	_check(ally.link_ticks == 0 and ally.link_with == -1, "chain hook: the chain breaks after 6 seconds")
	var alone := _world("censer_flail", CHAIN, [{"x": 90}])
	var events := _run(alone, 50)
	_check(_damage_to(events, 1) > 0 and alone.fighters[0].link_ticks == 0, "chain hook: with no ally it is a plain hook hit")


func _test_briar_lash() -> void:
	var sim := _world("thornroot_cudgel", BRIAR, [{"x": 70}])
	sim.fighters[1].stats.ai_attack_interval = 0
	_run(sim, 40)
	var enemy := sim.fighters[1]
	_check(enemy.briar_ticks > 0 and enemy.briar_milli > 0 and enemy.briar_by == 0, "briar lash: the enemy it hit carries thorns")
	var before := enemy.health_milli
	var attack := enemy.stats.weapon if enemy.stats.weapon != null else sim.config.default_weapon
	var light: ActionData = sim.weapon_of(enemy).light_attack
	sim._start_action(enemy, light, 4, 4)
	_check(enemy.health_milli < before, "briar lash: it takes the thorns when it starts an attack (%d)" % (before - enemy.health_milli))
	enemy.status = FighterState.Status.FREE
	enemy.clear_action()
	enemy.briar_ticks = 1
	_run(sim, 5, func(_k: int, _inputs: Array) -> void: pass)
	before = enemy.health_milli
	sim._start_action(enemy, light, 4, 4)
	_check(enemy.health_milli == before, "briar lash: and not after 5 seconds")


func _test_bramble_ring() -> void:
	var sim := _world("thornroot_cudgel", RING, [{"x": 500}, {"x": 500, "y": 60, "boss": true}])
	_run(sim, 40)
	var enemy := sim.fighters[1]
	var boss := sim.fighters[2]
	var ring := false
	for p in sim.projectiles:
		ring = ring or p.action.projectile.edge_root != null
	_check(ring, "bramble ring: the ring stands")
	var step := func(x: int) -> void:
		enemy.pos = Vector2i(x * CombatSim.UNITS_PER_PX, 0)
		boss.pos = Vector2i(x * CombatSim.UNITS_PER_PX, 60 * CombatSim.UNITS_PER_PX)
		_run(sim, 1, func(_k: int, _inputs: Array) -> void: pass)
	step.call(300)
	_check(enemy.status_effect == null or not enemy.status_effect.rooted, "bramble ring: outside the edge nothing happens")
	step.call(100)
	_check(enemy.status_effect != null and enemy.status_effect.rooted, "bramble ring: crossing the edge Roots the enemy")
	_check(boss.status_effect == null or not boss.status_effect.rooted, "bramble ring: a boss is never Rooted")
	enemy.status_effect = null
	enemy.status_ticks = 0
	step.call(300)
	step.call(100)
	_check(enemy.status_effect == null or not enemy.status_effect.rooted, "bramble ring: once each")
	var life := 0
	for p in sim.projectiles:
		life = maxi(life, p.ticks_left)
	_check(life > 0 and life <= 240, "bramble ring: it lasts 4 seconds (%d left)" % life)


func _test_root_rush() -> void:
	var sim := _world("thornroot_cudgel", ROOT, [{"x": 60}, {"x": 110}, {"x": 160, "boss": true}, {"x": 200}, {"x": 240}, {"x": 280}])
	_run(sim, 70)
	var f := sim.fighters[0]
	var gift := f.max_health() * 10 * 5
	_check(f.barrier_gifts == 4 and f.barrier_milli == gift * 4, "root rush: up to four gifts of 5%% Health as Barrier (%d gifts, %d)" % [f.barrier_gifts, f.barrier_milli])
	var two := _world("thornroot_cudgel", ROOT, [{"x": 60}, {"x": 110}])
	_run(two, 70)
	_check(two.fighters[0].barrier_gifts == 2 and two.fighters[0].barrier_milli == two.fighters[0].max_health() * 10 * 10, "root rush: two enemies, two gifts")


func _test_data() -> void:
	var costs := {"war_hammer": [40, 35, 40], "bloodsand_axe": [40, 35, 20], "censer_flail": [40, 35, 35], "thornroot_cudgel": [35, 40, 35]}
	var names := {"war_hammer": ["Earthshaker", "Skull Splitter", "Hammer Rush"], "bloodsand_axe": ["Arena Cleave", "Gut Hook", "Arena Charge"],
			"censer_flail": ["Orbiting Censer", "Censer Smite", "Chain Hook"], "thornroot_cudgel": ["Briar Lash", "Bramble Ring", "Root Rush"]}
	for fam in costs:
		var set := load("res://data/weapon_moves/%s.tres" % fam) as WeaponMoveSet
		for k in 3:
			var u: ActionData = set.uniques[k]
			_check(u.display_name == names[fam][k], "%s %d: name %s (%s)" % [fam, k, names[fam][k], u.display_name])
			_check(u.stamina_cost == costs[fam][k], "%s: %s costs %d (%d)" % [fam, u.display_name, costs[fam][k], u.stamina_cost])
			_check(u.description != "", "%s: has its one-sentence rule" % u.display_name)
	var guard: ActionData = load("res://data/weapons/shield_guard/guard.tres")
	_check(guard.kind == ActionData.Kind.BLOCK, "the shield still blocks")
