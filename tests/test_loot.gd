extends SceneTree
## Headless tests for what drops on the floor: potions and gold coins
## (docs/design/loot-drops.md). Run with:
##   godot --headless --path . --script res://tests/test_loot.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const GRUNT: UnitData = preload("res://data/units/grunt.tres")
const CHAMPION: UnitData = preload("res://data/units/champion.tres")
const ELITE: UnitData = preload("res://data/units/elite.tres")
const FIGHTER: UnitData = preload("res://data/units/fighter.tres")
const GOBLIN: RaceData = preload("res://data/races/goblin.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_baseline_numbers()
	_test_nothing_drops_without_a_loot_config()
	_test_a_dummy_with_no_unit_drops_nothing()
	_test_potion_chance_follows_the_unit()
	_test_stats_can_always_drop_potions()
	_test_potion_kinds_follow_the_split()
	_test_mini_boss_coin_burst()
	_test_coins_are_taken_after_the_toss()
	_test_gold_goes_to_one_shared_pool()
	_test_health_potion_heals_a_quarter()
	_test_full_health_leaves_the_potion()
	_test_mana_potion_restores_mana()
	_test_potions_disappear()
	_test_coins_stay()
	_test_floor_holds_a_few_potions()
	_test_soldiers_dont_pick_up()
	_test_drops_never_land_in_walls()
	_test_replay_is_deterministic()
	_test_save_and_load_state()
	if _failures.is_empty():
		print("test_loot: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## A sim with the player at index 0 and a standing dummy with `unit` at 1.
func _sim(unit: UnitData = null, drop_coins := 0, coin_value := 0, drop_potions := 0, rng_seed := 1) -> CombatSim:
	var sim := CombatSim.new(CONFIG, rng_seed)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(-300, 0), 0)
	var dummy: FighterStats = DUMMY.with_race(null, unit)
	dummy.ai_attack_interval = 0
	dummy.refill_on_ko = false
	dummy.drop_coins = drop_coins
	dummy.coin_value = coin_value
	dummy.drop_potions = drop_potions
	sim.add_fighter(dummy, Vector2i(100, 0), 4)
	return sim


func _kill(sim: CombatSim) -> void:
	sim.events.clear()
	sim.fighters[1].status = FighterState.Status.FREE
	sim.fighters[1].health_milli = 0
	sim._check_ko(sim.fighters[1], 1)


func _idle(sim: CombatSim, ticks: int) -> void:
	for t in ticks:
		sim.step([])


## Puts the player on top of pickup `p` and steps once.
func _walk_onto(sim: CombatSim, p: PickupState) -> void:
	sim.fighters[0].pos = p.pos
	sim.step([])


func _count(sim: CombatSim, kind: PickupState.Kind) -> int:
	var n := 0
	for p in sim.pickups:
		if p.kind == kind:
			n += 1
	return n


func _potions(sim: CombatSim) -> int:
	return _count(sim, PickupState.Kind.HEALTH_POTION) + _count(sim, PickupState.Kind.RECALL_POTION)


func _test_baseline_numbers() -> void:
	var loot := CONFIG.loot
	_check(loot != null, "the sim config has a loot config")
	_check(GRUNT.potion_drop_percent == 8 and CHAMPION.potion_drop_percent == 20
		and ELITE.potion_drop_percent == 50 and FIGHTER.potion_drop_percent == 100,
		"potion chances are 8 / 20 / 50 / 100 percent by unit type")
	_check(loot.health_potion_percent == 60 and loot.health_restore_percent == 25 and loot.mana_restore_percent == 40,
		"potions: 60% Health, restoring 25% Health or 40% Mana")
	_check(loot.potion_life_ticks == 1800 and loot.potion_blink_ticks == 360 and loot.max_floor_potions == 8,
		"potions last 30 s, blink for 6 s, and 8 fit on the floor")


func _test_nothing_drops_without_a_loot_config() -> void:
	var config: SimConfig = CONFIG.duplicate()
	config.loot = null
	var sim := CombatSim.new(config, 1)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(-300, 0), 0)
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.refill_on_ko = false
	dummy.drop_coins = 10
	dummy.drop_potions = 2
	sim.add_fighter(dummy, Vector2i(100, 0), 4)
	_kill(sim)
	_check(sim.pickups.is_empty(), "no loot config, no drops")


func _test_a_dummy_with_no_unit_drops_nothing() -> void:
	var sim := _sim()
	_kill(sim)
	_check(sim.pickups.is_empty() and sim.events.filter(func(e): return e.type == "drop").is_empty(),
		"a fighter with no unit and no drop stats drops nothing")


func _test_potion_chance_follows_the_unit() -> void:
	var fighters := 0
	var grunts := 0
	for s in 200:
		var sim := _sim(FIGHTER, 0, 0, 0, s + 1)
		_kill(sim)
		fighters += _potions(sim)
		var sim2 := _sim(GRUNT, 0, 0, 0, s + 1)
		_kill(sim2)
		grunts += _potions(sim2)
	_check(fighters == 200, "a Fighter always drops a potion (%d of 200)" % fighters)
	_check(grunts > 0 and grunts < 40, "a Grunt drops a potion about 8%% of the time (%d of 200)" % grunts)


func _test_stats_can_always_drop_potions() -> void:
	var sim := _sim(null, 0, 0, 2)
	_kill(sim)
	_check(_potions(sim) == 2, "drop_potions 2 drops two potions")
	_check(sim.events.filter(func(e): return e.type == "drop" and e.kind == &"potion").size() == 2,
		"each potion reports a drop event")


func _test_potion_kinds_follow_the_split() -> void:
	var health := 0
	var mana := 0
	for s in 300:
		var sim := _sim(null, 0, 0, 1, s + 1)
		_kill(sim)
		health += _count(sim, PickupState.Kind.HEALTH_POTION)
		mana += _count(sim, PickupState.Kind.RECALL_POTION)
	_check(health + mana == 300 and health > mana and mana > 0 and health > 150 and health < 220,
		"about 60%% of potions are Health (%d Health, %d Mana)" % [health, mana])


func _test_mini_boss_coin_burst() -> void:
	var sim := _sim(null, 10, 8, 2)
	_kill(sim)
	_check(_count(sim, PickupState.Kind.GOLD) == 10, "a mini-boss drops its 10 coins")
	var burst := sim.events.filter(func(e): return e.type == "drop" and e.kind == &"gold")
	_check(burst.size() == 1 and burst[0].coins == 10, "the burst is one drop event with the coin count")
	var worth := 0
	var far := false
	for p in sim.pickups:
		if p.kind == PickupState.Kind.GOLD:
			worth += p.value
			var d := (p.pos - sim.fighters[1].pos) / CombatSim.UNITS_PER_PX
			far = far or absi(d.x) > CONFIG.loot.coin_scatter_px or absi(d.y) > CONFIG.loot.coin_scatter_px
	_check(worth == 80, "10 coins worth 8 each are 80 gold (%d)" % worth)
	_check(not far, "coins land within the scatter distance")
	_check(_potions(sim) == 2, "a mini-boss also drops its 2 potions")


func _test_coins_are_taken_after_the_toss() -> void:
	var sim := _sim(null, 3, 5)
	_kill(sim)
	var coin: PickupState = sim.pickups[0]
	_walk_onto(sim, coin)
	_check(sim.gold == 0, "a coin still in the air can't be taken")
	sim.fighters[0].pos = Vector2i(-50000, 0)
	_idle(sim, CONFIG.loot.coin_ready_ticks)
	var before := sim.pickups.size()
	_walk_onto(sim, coin)
	_check(sim.pickups.size() == before - 1 and sim.gold == 5, "a landed coin is taken by walking over it")
	var taken := sim.events.filter(func(e): return e.type == "pickup" and e.kind == &"gold")
	_check(taken.size() == 1 and taken[0].target == 0 and taken[0].amount == 5, "taking a coin reports a pickup event")


func _test_gold_goes_to_one_shared_pool() -> void:
	var sim := _sim(null, 4, 10)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(-300, 100), 0)
	_kill(sim)
	_idle(sim, CONFIG.loot.coin_ready_ticks)
	var coins := sim.pickups.duplicate()
	sim.fighters[0].pos = coins[0].pos
	sim.fighters[2].pos = coins[1].pos
	sim.step([])
	_check(sim.gold >= 20, "two players taking coins fill the same pool (%d)" % sim.gold)
	for p in sim.pickups.duplicate():
		sim.fighters[0].pos = p.pos
		sim.step([])
	_check(sim.gold == 40, "the whole burst is 4 x 10 gold (%d)" % sim.gold)


func _test_health_potion_heals_a_quarter() -> void:
	var sim := _sim(null, 0, 0, 1)
	_kill(sim)
	var potion: PickupState = sim.pickups[0]
	potion.kind = PickupState.Kind.HEALTH_POTION
	var player := sim.fighters[0]
	var max_milli := player.max_health() * 1000
	player.health_milli = max_milli / 2
	_idle(sim, CONFIG.loot.potion_ready_ticks)
	var hurt := player.health_milli
	_walk_onto(sim, potion)
	var gained := player.health_milli - hurt
	# A tick of regeneration may come with it.
	_check(gained >= max_milli * 25 / 100 and gained < max_milli * 26 / 100, "a Health potion heals 25%% of max Health (%d)" % gained)
	_check(sim.pickups.is_empty(), "the potion is gone once taken")
	var taken := sim.events.filter(func(e): return e.type == "pickup" and e.kind == &"health")
	_check(taken.size() == 1 and taken[0].amount == max_milli * 25 / 100 / 1000, "the pickup event says how much it healed")


func _test_full_health_leaves_the_potion() -> void:
	var sim := _sim(null, 0, 0, 1)
	_kill(sim)
	var potion: PickupState = sim.pickups[0]
	potion.kind = PickupState.Kind.HEALTH_POTION
	_idle(sim, CONFIG.loot.potion_ready_ticks)
	_walk_onto(sim, potion)
	_check(sim.pickups.size() == 1, "a Health potion waits while Health is full")
	sim.fighters[0].health_milli -= 10000
	_walk_onto(sim, potion)
	_check(sim.pickups.is_empty(), "and is taken once the player is hurt")


func _test_mana_potion_restores_mana() -> void:
	var sim := _sim(null, 0, 0, 1)
	_kill(sim)
	var potion: PickupState = sim.pickups[0]
	potion.kind = PickupState.Kind.RECALL_POTION
	var player := sim.fighters[0]
	var max_milli := player.max_mana() * 1000
	player.mana_milli = 0
	_idle(sim, CONFIG.loot.potion_ready_ticks)
	_walk_onto(sim, potion)
	_check(player.mana_milli >= max_milli * 40 / 100 and player.mana_milli < max_milli * 45 / 100,
		"a Mana potion gives 40%% of max Mana (%d of %d)" % [player.mana_milli, max_milli])
	var sim2 := _sim(null, 0, 0, 1)
	_kill(sim2)
	sim2.pickups[0].kind = PickupState.Kind.RECALL_POTION
	_idle(sim2, CONFIG.loot.potion_ready_ticks)
	_walk_onto(sim2, sim2.pickups[0])
	_check(sim2.pickups.size() == 1, "a Mana potion waits while Mana is full")


func _test_potions_disappear() -> void:
	var sim := _sim(null, 0, 0, 1)
	_kill(sim)
	sim.fighters[0].pos = Vector2i(-50000, 0)
	_idle(sim, CONFIG.loot.potion_life_ticks - 1)
	_check(sim.pickups.size() == 1, "a potion is still there just before its time is up")
	sim.step([])
	_check(sim.pickups.is_empty(), "a potion disappears after 20 seconds")


func _test_coins_stay() -> void:
	var sim := _sim(null, 2, 5)
	_kill(sim)
	_idle(sim, CONFIG.loot.potion_life_ticks * 3)
	_check(_count(sim, PickupState.Kind.GOLD) == 2, "coins never disappear")


func _test_floor_holds_a_few_potions() -> void:
	var sim := _sim(null, 0, 0, 1)
	var cap: int = CONFIG.loot.max_floor_potions
	for k in cap + 2:
		sim.fighters[1].stats.drop_potions = 1
		_kill(sim)
		sim.step([])
	_check(_potions(sim) == CONFIG.loot.max_floor_potions, "the floor holds %d potions at most (%d)" % [CONFIG.loot.max_floor_potions, _potions(sim)])
	_check(sim.pickups.size() == cap and sim.pickups[0].age > sim.pickups[cap - 1].age, "the oldest potion goes first")


func _test_soldiers_dont_pick_up() -> void:
	var sim := _sim(null, 0, 0, 1)
	var goblin: FighterStats = BRIGAND.with_race(GOBLIN, GRUNT)
	sim.add_fighter(goblin, Vector2i(-300, 200), 0)
	_kill(sim)
	var potion: PickupState = sim.pickups[0]
	potion.kind = PickupState.Kind.HEALTH_POTION
	sim.fighters[2].health_milli = 1000
	_idle(sim, CONFIG.loot.potion_ready_ticks)
	sim.fighters[0].pos = Vector2i(-50000, 0)
	sim.fighters[2].pos = potion.pos
	_check(sim.fighters[2].stats.ai != null, "the brigand soldier is computer-controlled")
	sim.step([])
	_check(sim.pickups.size() == 1, "a computer-controlled soldier standing on a potion leaves it")


## Coins and potions tossed next to walls, corners and thin gaps all land where
## a fighter can reach them: out of every wall.
func _test_drops_never_land_in_walls() -> void:
	var cfg: SimConfig = CONFIG.duplicate()
	cfg.walls = [Rect2i(-200, -100, 400, 40), Rect2i(-20, -60, 40, 200), Rect2i(100, 0, 60, 60), Rect2i(172, 0, 20, 60)]
	var sim := CombatSim.new(cfg, 3)
	var margin := 0
	var spots: Array[Vector2i] = [Vector2i(0, -120), Vector2i(-30, -50), Vector2i(130, 70), Vector2i(166, 30), Vector2i(0, 150)]
	var bad := 0
	for spot in spots:
		for n in 80:
			sim._add_pickup(PickupState.Kind.GOLD, spot * CombatSim.UNITS_PER_PX, 1, 60, 0, 0)
	for p in sim.pickups:
		var x := p.pos.x / CombatSim.UNITS_PER_PX
		var y := p.pos.y / CombatSim.UNITS_PER_PX
		for w in cfg.walls:
			if x > w.position.x - margin and x < w.end.x + margin and y > w.position.y - margin and y < w.end.y + margin:
				bad += 1
	_check(bad == 0, "%d drops landed inside a wall" % bad)


func _replay(rng_seed: int) -> String:
	var sim := _sim(GRUNT, 6, 7, 1, rng_seed)
	for t in 400:
		if t == 30:
			_kill(sim)
		if t > 60 and not sim.pickups.is_empty():
			sim.fighters[0].pos = sim.pickups[0].pos
		sim.step([])
	return sim.snapshot()


func _test_replay_is_deterministic() -> void:
	_check(_replay(5) == _replay(5), "the same match drops and picks up the same things")
	_check(_replay(5) != _replay(6), "another seed scatters the drops differently")


func _test_save_and_load_state() -> void:
	var sim := _sim(null, 5, 3, 2)
	_kill(sim)
	_idle(sim, 40)
	var saved := sim.save_state()
	var before := sim.snapshot()
	_walk_onto(sim, sim.pickups[0])
	sim.gold += 99
	sim.pickups.clear()
	sim.load_state(saved)
	_check(sim.snapshot() == before, "loading a saved state brings back the pickups and the gold")
	_check(sim.pickups.size() == 7, "all 5 coins and 2 potions are back (%d)" % sim.pickups.size())
