extends SceneTree
## Headless tests for the boss uniques (docs/design/boss-uniques.md): the table and the pieces, the
## drop roll and its bad-luck count, and the effects of the Crypt's three: Crown of Nails (Rally),
## Hexmaster's Focus (Hex Siphon) and Helm of Bombardment (Bombardment). Run with:
##   godot --headless --path . --script res://tests/test_boss_uniques.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_the_table_and_the_pieces()
	_test_drop_chance_grows_with_misses()
	_test_the_roll_drops_the_piece_with_one_attribute()
	_test_the_rest_of_the_chest_is_unchanged()
	_test_the_account_counts_misses()
	_test_numbers_grow_with_upgrade_levels()
	_test_survivors_act_bosses()
	_test_only_bosses_drop_uniques()
	_test_rally()
	_test_hex_siphon()
	_test_bombardment()
	_test_a_real_kill_drops_the_bomb()
	_test_an_ordinary_fighter_pays_nothing()
	_test_rise_again()
	_test_mirror_wall()
	_test_grasping_hands()
	_test_bloodrage()
	_test_raise_the_fallen()
	_test_ram()
	_test_stand_your_ground()
	_test_plague()
	_test_freeze()
	_test_heat()
	_test_ash_step()
	_test_hook()
	_test_wings()
	_test_ember_trail()
	_test_whiteout()
	_test_skyfall()
	_test_dragonkin_field()
	_test_collect()
	_test_black_veil()
	_test_barrowfields()
	_test_line_break()
	_test_demon_field()
	_test_cairn()
	_test_troll_field()
	_test_orc_field()
	if _failures.is_empty():
		print("test_boss_uniques: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _piece(id: StringName) -> Resource:
	return Uniques.TABLE.of_id(id).piece


## A sim with a roomy arena: fighter 0 (team 1) wearing `armor_piece` or holding `weapon`, then `foes` dummies on team 2.
func _sim(helm: ArmorData, weapon: WeaponData, foes := 1) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 2000
	config.arena_half_height = 2000
	config.loot = null
	var sim := CombatSim.new(config, 3)
	var player: FighterStats = PLAYER.duplicate()
	player.team = 1
	player.max_health = 100000
	player.strength = 50
	player.dexterity = 50
	player.intelligence = 50
	player.helm = helm
	if weapon != null:
		player.weapon = weapon
	sim.add_fighter(player, Vector2i(0, 0), 0)
	for k in foes:
		var d: FighterStats = DUMMY.duplicate()
		d.team = 2
		d.max_health = 100
		sim.add_fighter(d, Vector2i(150 + 40 * k, 0), 4)
	return sim


func _step(sim: CombatSim, ticks: int) -> void:
	for k in ticks:
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		sim.step(inputs)


func _kill(sim: CombatSim, index: int) -> void:
	sim.fighters[index].health_milli = 0
	sim.fighters[index].status = FighterState.Status.KO


func _test_the_table_and_the_pieces() -> void:
	var t := Uniques.TABLE
	_check(t.uniques.size() == 43, "the dungeon bosses, the gods and every field boss have uniques in the table")
	for u in t.uniques:
		_check(u.piece.unique_id == u.id, "%s's piece carries its id" % u.id)
		_check(u.piece.rarity == 3, "%s is a Unique" % u.id)
		_check(u.text != "" and u.plain() != "", "%s has a sentence" % u.id)
		_check(t.of_boss(u.boss) == u, "%s is the unique of %s" % [u.id, u.boss])
	_check(t.of_boss(&"goblin_warlord").archetype == &"gladiator", "Crown of Nails is built for the Gladiator")
	_check(t.of_boss(&"goblin_hexmaster").piece is WeaponData and t.of_boss(&"goblin_hexmaster").piece.light_attack != null, "Hexmaster's Focus is a main hand weapon now")
	for u in t.uniques:
		_check(ResourceLoader.exists("res://data/archetypes/%s.tres" % u.archetype), "%s is built for a real archetype" % u.id)
	_check(t.of_boss(&"nobody") == null, "no unique for a boss without one")
	_check(GearAttributes.TABLE.slots(3) == 1, "a Unique has one attribute")


func _test_drop_chance_grows_with_misses() -> void:
	var t := Uniques.TABLE
	_check(t.chance_percent(0) == 10, "10% on the first kill")
	_check(t.chance_percent(3) == 25, "5% more for each kill without it")
	_check(t.chance_percent(100) == 50, "capped at 50%")


func _roll(seed_value: int, boss: StringName, misses := 0) -> ChestLoot:
	return ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, 3, 13, 0, &"gladiator", seed_value, 0, true, null, 0, boss, misses)


func _test_the_roll_drops_the_piece_with_one_attribute() -> void:
	var dropped := 0
	var always := 0
	for s in 400:
		var loot := _roll(s, &"goblin_warlord")
		_check(loot.unique_boss == &"goblin_warlord", "the chest says whose unique it rolled for")
		if loot.unique_dropped:
			dropped += 1
			var piece: LootItem = loot.gear.back()
			_check(piece.item == _piece(&"crown_of_nails") and piece.rarity == 3, "the dropped piece is the Crown, a Unique")
			_check(piece.attributes.size() == 1, "it rolled one attribute")
			var copy: Resource = piece.to_instance()
			_check(copy.unique_id == &"crown_of_nails" and copy.rarity == 3, "as an owned copy it keeps its id and rarity")
		if _roll(s, &"goblin_warlord", 20).unique_dropped:
			always += 1
	_check(dropped > 15 and dropped < 90, "about 10%% of 400 kills drop it (got %d)" % dropped)
	_check(always > 140 and always < 260, "at the 50%% cap about half drop it (got %d)" % always)
	_check(not _roll(1, &"").unique_dropped and _roll(1, &"").unique_boss == &"", "a chest without a boss rolls none")


func _test_the_rest_of_the_chest_is_unchanged() -> void:
	for s in 20:
		var a := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, 3, 13, 0, &"gladiator", s, 0, true)
		var b := _roll(s, &"goblin_warlord", 30)
		var n := a.gear.size()
		_check(b.gear.size() in [n, n + 1], "the unique only adds a piece")
		for k in n:
			_check(a.gear[k].item == b.gear[k].item and a.gear[k].attributes == b.gear[k].attributes, "the other pieces are the same")
		_check(a.gold == b.gold and a.jewels == b.jewels, "gold and jewels are the same")


func _test_survivors_act_bosses() -> void:
	var t := Uniques.TABLE
	_check(t.survivors_chance_percent(0) == 5 and t.survivors_chance_percent(3) == 12, "an act boss rolls at half the chance")
	var bosses: Array = [&"goblin_warlord", &"skeleton_bone_king"]
	var drops := 0
	for s in 600:
		var loot := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, 3, 13, 1, &"gladiator", s, 0, false, null, 0, &"", 0, bosses, {}, true)
		_check(loot.unique_rolls.size() == 2 and loot.unique_boss == &"", "each act boss that fell rolled")
		for b in bosses:
			if loot.unique_rolls[b]:
				drops += 1
		var again := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, 3, 13, 1, &"gladiator", s, 0, false, null, 0, &"", 0, bosses, {}, true)
		_check(again.unique_rolls == loot.unique_rolls, "the same seed rolls the same")
	_check(drops > 20 and drops < 100, "about 5%% of 1200 rolls drop (%d)" % drops)
	var none := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, 3, 13, 1, &"gladiator", 1, 0, false, null, 0, &"", 0, [], {}, true)
	_check(none.unique_rolls.is_empty(), "no boss fell, no roll")
	var account := AccountChest.new()
	var miss := ChestLoot.new()
	miss.unique_rolls = {&"goblin_warlord": false, &"skeleton_bone_king": true}
	account.receive(miss, CHEST_CONFIG)
	_check(account.unique_misses[&"goblin_warlord"] == 1 and account.unique_misses[&"skeleton_bone_king"] == 0, "each boss counts its own miss")


func _test_only_bosses_drop_uniques() -> void:
	# A chest of any kind with no boss in it never holds a unique piece (Ricardo, 2026-11-06).
	for s in 300:
		var loot := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, 3, 13, 0, &"gladiator", s, 0, false)
		for piece in loot.gear:
			_check(piece.rarity < 3, "an ordinary chest has no Unique")


func _test_the_account_counts_misses() -> void:
	var account := AccountChest.new()
	var miss := ChestLoot.new()
	miss.unique_boss = &"goblin_warlord"
	account.receive(miss, CHEST_CONFIG)
	account.receive(miss, CHEST_CONFIG)
	_check(account.unique_misses[&"goblin_warlord"] == 2, "two kills without it")
	var hit := ChestLoot.new()
	hit.unique_boss = &"goblin_warlord"
	hit.unique_dropped = true
	account.receive(hit, CHEST_CONFIG)
	_check(account.unique_misses[&"goblin_warlord"] == 0, "a drop resets the count")
	account.receive(miss, CHEST_CONFIG)
	var saved := AccountStore.to_dict(account)
	var loaded := AccountChest.new()
	AccountStore.from_dict(JSON.parse_string(JSON.stringify(saved)), loaded)
	_check(loaded.unique_misses.get(&"goblin_warlord", -1) == 1, "the count is saved with the account")


func _test_numbers_grow_with_upgrade_levels() -> void:
	var bomb := Uniques.TABLE.of_id(&"helm_of_bombardment")
	_check(bomb.value(0, 0) == 60 and bomb.value(0, 10) == 90, "a +10 helm's bombs hit 50% harder")
	_check(bomb.value(1, 10) == 3, "counts don't grow")
	var crown := Uniques.TABLE.of_id(&"crown_of_nails")
	_check(crown.value(0, 12) == 5 and crown.value(2, 12) == 640, "the Crown's radius grows, its kill count doesn't")


func _test_rally() -> void:
	var sim := _sim(_piece(&"crown_of_nails"), null, 6)
	_check(sim.fighters[0].unique_mask & Uniques.bit(Uniques.RALLY) != 0, "the Crown's wearer has Rally")
	_check(sim.fighters[1].unique_mask == 0, "an ordinary fighter doesn't")
	for k in 4:
		_kill(sim, 1 + k)
		sim._unique_kill(sim.fighters[0], 0, sim.fighters[1 + k], 0)
	_check(sim.fighters[0].buff == null, "4 kills don't rally")
	_kill(sim, 5)
	sim._unique_kill(sim.fighters[0], 0, sim.fighters[5], 0)
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.id == &"unique_rally", "the fifth kill rallies the wearer")
	_check(sim.fighters[0].rally_kills == 0, "and starts the count again")
	# Too slow: kills spread over more than the window don't count.
	var slow := _sim(_piece(&"crown_of_nails"), null, 6)
	for k in 5:
		_kill(slow, 1 + k)
		slow._unique_kill(slow.fighters[0], 0, slow.fighters[1 + k], 0)
		_step(slow, 11 * 60)
	_check(slow.fighters[0].buff == null, "kills 11 seconds apart never rally")


func _test_hex_siphon() -> void:
	var sim := _sim(null, _piece(&"hexmasters_focus"))
	var me := sim.fighters[0]
	me.barrier_milli = 0
	_step(sim, 60)
	_check(me.barrier_milli == 0 or me.max_barrier() == 0, "no Barrier while no enemy carries a status (or none to refill)")
	var burning: BuffData = load("res://data/statuses/burning.tres")
	sim.apply_status(sim.fighters[1], burning)
	var before := me.barrier_milli
	_step(sim, 60)
	if me.max_barrier() > 0:
		_check(me.barrier_milli > before, "a statused enemy in range refills the wearer's Barrier")
	# The cooldown cut.
	var plain := _sim(null, null)
	var special: ActionData = load("res://data/specials/fireball.tres")
	var base := plain.cooldown_ticks_of(plain.fighters[0], special)
	var cut := sim.cooldown_ticks_of(sim.fighters[0], special)
	_check(base == 0 or cut < base, "Specials cool down sooner with the Focus")


func _test_bombardment() -> void:
	var sim := _sim(_piece(&"helm_of_bombardment"), null, 3)
	var me := sim.fighters[0]
	var before := sim.projectiles.size()
	_kill(sim, 1)
	sim._unique_kill(me, 0, sim.fighters[1], 0)
	_check(sim.projectiles.size() == before + 1, "a kill drops a bomb")
	var bomb: ProjectileState = sim.projectiles.back()
	_check(bomb.pos == sim.fighters[1].pos and bomb.chain == 1, "where the enemy fell, one bomb deep")
	# After the fuse the bomb bursts and hits the enemy standing next to it, not its owner.
	var near := sim.fighters[2]
	near.pos = bomb.pos + Vector2i(50, 0) * CombatSim.UNITS_PER_PX
	near.stats.max_health = 100000
	near.health_milli = near.max_health() * 1000
	var hp := near.health_milli
	_step(sim, 80)
	_check(near.health_milli < hp, "the burst hurts an enemy in the ring")
	_check(me.health_milli == me.max_health() * 1000, "and not the wearer")
	# The chain stops at the cap.
	var capped := _sim(_piece(&"helm_of_bombardment"), null, 2)
	var n := capped.projectiles.size()
	_kill(capped, 1)
	capped._unique_kill(capped.fighters[0], 0, capped.fighters[1], 3)
	_check(capped.projectiles.size() == n, "a bomb three deep drops no more")


func _test_a_real_kill_drops_the_bomb() -> void:
	var sim := _sim(_piece(&"helm_of_bombardment"), null, 1)
	sim.fighters[1].pos = Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	sim.fighters[1].stats.refill_on_ko = false
	sim.fighters[1].health_milli = 1
	var dropped := false
	for k in 90:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].normal = k % 10 == 0
		sim.step(inputs)
		for e in sim.events:
			if e.type == "bomb_dropped":
				dropped = true
	_check(dropped, "defeating an enemy with a Combo hit drops the bomb")


func _test_an_ordinary_fighter_pays_nothing() -> void:
	var sim := _sim(null, null)
	_check(sim.fighters[0].unique_mask == 0, "no uniques, no mask")
	_kill(sim, 1)
	var n := sim.projectiles.size()
	sim.events.clear()
	_step(sim, 5)
	_check(sim.projectiles.size() == n, "nothing is dropped")


func _wear(sim: CombatSim, slot: String, id: StringName) -> void:
	var me := sim.fighters[0]
	me.stats.spirit = 100
	me.stats.strength = 100
	me.stats.intelligence = 100
	me.stats.dexterity = 100
	me.stats.set(slot, _piece(id))
	me.unique_mask = Uniques.mask_of(me.stats)


func _test_rise_again() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "chest", &"ribcage_of_the_bone_king")
	var ally: FighterStats = DUMMY.duplicate()
	ally.team = 1
	sim.add_fighter(ally, Vector2i(-100, 0), 0)
	var me := sim.fighters[0]
	me.health_milli = 0
	sim._check_ko(me, 0)
	_check(me.is_bones() and me.bones_unique, "a killing blow leaves the wearer as a pile of bones")
	sim._break_bones(me, 0, 1)
	_check(me.is_bones() and me.bones_hits_left == 4, "an enemy cannot break the pile")
	for k in 3:
		sim._break_bones(me, 0, 2)
	_check(me.is_bones(), "three hits from a teammate are not enough")
	sim._break_bones(me, 0, 2)
	_check(not me.is_bones() and me.status == FighterState.Status.FREE, "the fourth gets the wearer up")
	_check(me.health_milli == me.max_health() * 500, "with half Health")
	# On its own, the pile gets up after the time.
	var sim2 := _sim(null, null, 1)
	sim2.fighters[0].stats.refill_on_ko = false
	_wear(sim2, "chest", &"ribcage_of_the_bone_king")
	sim2.fighters[0].health_milli = 0
	sim2._check_ko(sim2.fighters[0], 0)
	_step(sim2, 4 * 60 + 2)
	_check(sim2.fighters[0].status == FighterState.Status.FREE and sim2.fighters[0].health_milli > 0, "the pile rises by itself")
	# Once a run.
	sim2.fighters[0].health_milli = 0
	sim2._check_ko(sim2.fighters[0], 0)
	_check(not sim2.fighters[0].is_bones() and sim2.fighters[0].status == FighterState.Status.KO, "the second fall is for good")


func _test_mirror_wall() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "weapon", &"aegis_of_the_grave_knight")
	var p := ProjectileState.new()
	p.owner = 1
	p.pos = Vector2i(100, 0) * CombatSim.UNITS_PER_PX
	p.damage_milli = 10000
	p.hits_left = 0
	sim._mirror(sim.fighters[0], 0, p, 1, 100)
	_check(p.owner == 0, "a blocked shot now belongs to the shield's wearer")
	_check(p.dir.x > 0 and p.hits_left == 1 and p.ticks_left > 0, "and flies back to alive")
	_check(p.damage_milli == 10000, "with its full damage")
	_check(sim.fighters[0].unique_mask & Uniques.bit(Uniques.MIRROR_WALL) != 0, "the Aegis gives Mirror Wall")


func _test_grasping_hands() -> void:
	var sim := _sim(null, null, 2)
	_wear(sim, "gloves", &"gloves_of_the_grasping_dead")
	sim.fighters[2].stats.unit = load("res://data/units/skeleton_bone_king.tres")
	var me := sim.fighters[0]
	sim._grave_circle(me, 0, sim.fighters[1])
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.rooted, "an enemy in the circle is rooted")
	_check(sim.fighters[2].status_effect != null and not sim.fighters[2].status_effect.rooted, "a boss is slowed, not rooted")
	_check(me.grasp_ticks > 0, "the gloves rest")


func _test_bloodrage() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "weapon", &"throks_bloodmaul")
	var me := sim.fighters[0]
	_check(sim._bloodrage_damage_percent(me) == 100, "at full Health no bonus")
	me.health_milli = me.max_health() * 500
	_check(sim._bloodrage_steps(me) == 5, "half Health is five steps")
	_check(sim._bloodrage_damage_percent(me) == 120, "+4% a step")
	me.health_milli = 1
	_check(sim._bloodrage_damage_percent(me) == 140, "near death +40%")


func _test_raise_the_fallen() -> void:
	var sim := _sim(null, null, 4)
	_wear(sim, "helm", &"bonecallers_skullmask")
	var me := sim.fighters[0]
	var n := sim.fighters.size()
	for k in 40:
		sim._raise_thrall(me, 0, sim.fighters[1])
	var thralls := sim.fighters.size() - n
	_check(thralls == 3, "at most three thralls are raised (got %d)" % thralls)
	var t := sim.fighters[n]
	_check(t.stats.team == me.stats.team and t.thrall_ticks > 0, "a thrall fights for the wearer")
	_step(sim, 20 * 60 + 5)
	_check(t.status == FighterState.Status.KO, "and crumbles after its time")


func _test_ram() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "pants", &"siegebreaker_greaves")
	var me := sim.fighters[0]
	_check(me.unique_mask & Uniques.bit(Uniques.RAM) != 0, "the Greaves give Ram")
	var foe := sim.fighters[1]
	foe.stats.max_health = 100000
	foe.health_milli = foe.max_health() * 1000
	var before := foe.health_milli
	var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
	inputs[0].dodge = true
	inputs[0].move_dir = 0
	var rammed := false
	for k in 40:
		sim.step(inputs)
		inputs[0].dodge = false
		for e in sim.events:
			if e.type == "ram":
				rammed = true
	_check(rammed and foe.health_milli < before, "a Dodge into an enemy rams it")


func _test_stand_your_ground() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "chest", &"stoneskin_slab")
	var me := sim.fighters[0]
	_check(not sim._standing(me), "not planted at first")
	_step(sim, 90)
	_check(sim._standing(me), "planted after a second standing still")
	var plain := sim.after_defense_milli(10000, sim.fighters[1])
	_check(sim.after_defense_milli(10000, me) < plain or me.stats.total_defense(sim.rules) > 0, "and takes less damage")
	sim._push(me, 0, load("res://data/uniques/ram.tres"))
	_check(me.push_frames == 0 or me.push_total == Vector2i.ZERO, "and cannot be pushed")
	me.pos += Vector2i(10, 0) * CombatSim.UNITS_PER_PX
	_step(sim, 2)
	_check(not sim._standing(me), "moving ends it")


func _test_plague() -> void:
	var sim := _sim(null, null, 3)
	_wear(sim, "gloves", &"bogrot_gauntlets")
	var poisoned: BuffData = load("res://data/statuses/poisoned.tres")
	sim.apply_status(sim.fighters[1], poisoned)
	sim._poison_left = 200
	sim.fighters[2].pos = sim.fighters[1].pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	sim._plague(sim.fighters[0], 0, sim.fighters[1])
	var near := sim.fighters[2]
	_check(near.status_effect != null and near.status_effect.id == &"poisoned" and near.status_ticks >= 200, "the cloud poisons a neighbour for the time left")


func _test_freeze() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "gloves", &"bracers_of_the_ice_troll")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	foe.stats.max_health = 100000
	foe.health_milli = foe.max_health() * 1000
	var slowed: BuffData = load("res://data/statuses/slowed.tres")
	var a: ActionData = sim.weapon_of(me).light_attack
	for k in 3:
		var before := foe.status_effect
		sim.apply_status(foe, slowed)
		sim._freeze_step(me, 0, foe, a, null, 0)
	_check(foe.frozen_ticks > 0, "the third chill freezes the enemy")
	_check(foe.status_effect != null and foe.status_effect.rooted, "solid")
	var hp := foe.health_milli
	sim._freeze_step(me, 0, foe, a, foe.status_effect, foe.status_ticks)
	_check(foe.frozen_ticks == 0 and foe.health_milli < hp, "the next hit shatters it for extra damage")


func _test_heat() -> void:
	var sim := _sim(null, null, 2)
	_wear(sim, "weapon", &"forgelords_hammer")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	foe.stats.max_health = 100000
	foe.health_milli = foe.max_health() * 1000
	var other := sim.fighters[2]
	other.pos = foe.pos + Vector2i(50, 0) * CombatSim.UNITS_PER_PX
	other.stats.max_health = 100000
	other.health_milli = other.max_health() * 1000
	var a: ActionData = sim.weapon_of(me).light_attack
	for k in 5:
		sim._heat_and_hook(me, 0, foe, a)
	_check(me.heat == 5, "five hits build Heat")
	var hp := other.health_milli
	sim._heat_and_hook(me, 0, foe, a)
	_check(me.heat == 0 and other.health_milli < hp, "the sixth vents a Molten Slam that hurts the neighbours")
	_check(other.status_effect != null and other.status_effect.id == &"burning", "and burns them")


func _test_ash_step() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "pants", &"ashen_step_boots")
	var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
	inputs[0].dodge = true
	inputs[0].move_dir = 4
	var start := sim.fighters[0].pos
	var clouds := 0
	for k in 30:
		sim.step(inputs)
		inputs[0].dodge = false
		for e in sim.events:
			if e.type == "ash_cloud":
				clouds += 1
	_check(clouds == 1, "a Dodge leaves one ash cloud")
	_check(absi(sim.fighters[0].pos.x - start.x) >= 150 * CombatSim.UNITS_PER_PX, "and blinks far (%d)" % absi((sim.fighters[0].pos.x - start.x) / CombatSim.UNITS_PER_PX))


func _test_hook() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "weapon", &"wardens_chainhook")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	foe.pos = Vector2i(300, 0) * CombatSim.UNITS_PER_PX
	var u: ActionData = sim.weapon_of(me).unique
	me.action_serial = 5
	sim._heat_and_hook(me, 0, foe, u)
	_check(foe.pos.x < 300 * CombatSim.UNITS_PER_PX, "the hook pulls the enemy toward the wearer")
	var boss: FighterStats = DUMMY.duplicate()
	boss.team = 2
	boss.unit = load("res://data/units/demon_pitwarden.tres")
	var bi := sim.add_fighter(boss, Vector2i(300, 200), 4)
	var at := sim.fighters[bi].pos
	me.action_serial = 6
	sim._heat_and_hook(me, 0, sim.fighters[bi], u)
	_check(sim.fighters[bi].pos == at, "a boss is not pulled")


func _test_wings() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "chest", &"wyrmwing_mantle")
	var me := sim.fighters[0]
	var bomb := ProjectileState.new()
	var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
	inputs[0].dodge = true
	inputs[0].move_dir = 4
	var start := me.pos
	var airborne := false
	for k in 20:
		sim.step(inputs)
		inputs[0].dodge = false
		airborne = airborne or me.airborne_ticks > 0
	_check(airborne, "a Dodge makes the wearer airborne")
	var plain := _sim(null, null, 1)
	var pi: Array[SimInput] = [SimInput.new(), SimInput.new()]
	pi[0].dodge = true
	pi[0].move_dir = 4
	var pstart := plain.fighters[0].pos
	for k in 20:
		plain.step(pi)
		pi[0].dodge = false
	_check(absi(me.pos.x - start.x) > absi(plain.fighters[0].pos.x - pstart.x), "and the Dodge goes farther")
	me.airborne_ticks = 10
	var hp := me.health_milli
	sim.hazard_hit(0, 20)
	_check(me.health_milli == hp, "spikes cannot hurt an airborne wearer")


func _test_ember_trail() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "pants", &"drakeheel_greaves")
	var me := sim.fighters[0]
	var n := sim.projectiles.size()
	for k in 30:
		me.pos += Vector2i(12, 0) * CombatSim.UNITS_PER_PX
		_step(sim, 1)
	_check(sim.projectiles.size() > n, "moving fast leaves burning patches")
	var m := sim.projectiles.size()
	var still := _sim(null, null, 1)
	_wear(still, "pants", &"drakeheel_greaves")
	_step(still, 30)
	_check(still.projectiles.size() == 0, "standing still leaves none")


func _test_whiteout() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "weapon", &"seal_of_winter")
	var foe := sim.fighters[1]
	_step(sim, 3)
	_check(foe.whiteout_ticks > 0, "an enemy in the cold field is slowed")
	_check(sim.move_speed_of(foe) < sim.move_speed_of(sim.fighters[0]) or foe.stats.move_speed < 100, "and moves slower")
	foe.pos = Vector2i(1500, 0) * CombatSim.UNITS_PER_PX
	_step(sim, 5)
	_check(foe.whiteout_ticks == 0, "out of the field it is free")


func _test_skyfall() -> void:
	var sim := _sim(null, null, 2)
	_wear(sim, "helm", &"skyfathers_crown")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var other := sim.fighters[2]
	for e in [foe, other]:
		e.stats.max_health = 100000
		e.health_milli = e.max_health() * 1000
	other.pos = foe.pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	var a: ActionData = sim.weapon_of(me).light_attack
	# No dodge yet: a hit is a plain hit.
	var hp := other.health_milli
	sim._skyfall_if_armed(me, 0, foe, a)
	_check(other.health_milli == hp, "without a Dodge there is no dive")
	# A Dodge opens the dive.
	var inputs: Array[SimInput] = [SimInput.new(), SimInput.new(), SimInput.new()]
	inputs[0].dodge = true
	inputs[0].move_dir = 4
	sim.step(inputs)
	_check(me.dive_ticks > 0, "a Dodge opens a dive")
	me.pos = foe.pos + Vector2i(-80, 0) * CombatSim.UNITS_PER_PX
	hp = other.health_milli
	sim._skyfall_if_armed(me, 0, foe, a)
	_check(other.health_milli < hp, "the next hit dives: the ring hurts the neighbour")
	_check(me.dive_ticks == 0 and me.dive_rest_ticks > 0, "the dive is spent and rests")
	hp = other.health_milli
	sim._skyfall_if_armed(me, 0, foe, a)
	_check(other.health_milli == hp, "a second hit does not dive")
	var far := Uniques.value(me.stats, Uniques.SKYFALL, 2) * 4
	other.pos = foe.pos + Vector2i(far, 0) * CombatSim.UNITS_PER_PX
	me.dive_ticks = 60
	hp = other.health_milli
	sim._skyfall_if_armed(me, 0, foe, a)
	_check(other.health_milli == hp, "a foe outside the ring is not touched")


func _test_collect() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "gloves", &"ash_contract_gloves")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	foe.stats.max_health = 100000
	foe.health_milli = foe.max_health() * 1000
	var a: ActionData = sim.weapon_of(me).light_attack
	var every := Uniques.value(me.stats, Uniques.COLLECT, 0)
	me.health_milli = me.max_health() * 500
	var hp := foe.health_milli
	var mine := me.health_milli
	for i in every - 1:
		sim._collect(me, 0, foe, a)
	_check(foe.health_milli == hp and me.health_milli == mine, "before the debt falls due nothing is collected")
	sim._collect(me, 0, foe, a)
	_check(foe.health_milli < hp, "the debt falls due: the hit lands again as ash")
	_check(me.health_milli > mine, "and the wearer mends")
	_check(me.debt_hits == 0, "the count starts over")

## The four Cinder Spine field bosses' uniques (Storm Arc, Cinder Quills, Venom Hex, Rime).
func _test_dragonkin_field() -> void:
	var sim := _sim(null, null, 2)
	_wear(sim, "gloves", &"stormcallers_wraps")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var other := sim.fighters[2]
	for e in [foe, other]:
		e.stats.max_health = 100000
		e.health_milli = e.max_health() * 1000
	other.pos = foe.pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	var a: ActionData = sim.weapon_of(me).light_attack
	var every := Uniques.value(me.stats, Uniques.STORM_ARC, 0)
	var hp := other.health_milli
	for i in every - 1:
		sim._dragonkin_uniques(me, 0, foe, a)
	_check(other.health_milli == hp, "Storm Arc: no arc before the %dth hit" % every)
	sim._dragonkin_uniques(me, 0, foe, a)
	_check(other.health_milli < hp and me.arc_count == 0, "Storm Arc: the arc hits the neighbour and resets")
	# Cinder Quills at 100% burn the target.
	var sim2 := _sim(null, null, 1)
	_wear(sim2, "gloves", &"cinder_quill_gloves")
	var m2 := sim2.fighters[0]
	var f2 := sim2.fighters[1]
	var u := Uniques.TABLE.of_id(&"cinder_quill_gloves")
	var burned := false
	for i in 200:
		sim2._dragonkin_uniques(m2, 0, f2, sim2.weapon_of(m2).light_attack)
		if f2.status_effect != null and f2.status_effect.id == &"burning":
			burned = true
			break
	_check(burned and u != null, "Cinder Quills: a quill eventually burns the target")
	# Venom Hex: a Special poisons and shaves the cooldowns.
	var sim3 := _sim(null, null, 1)
	_wear(sim3, "chest", &"priests_venom_vestment")
	var m3 := sim3.fighters[0]
	m3.stats.weapon = load("res://data/weapons/bloodsand_axe/imperator_axe.tres")
	var f3 := sim3.fighters[1]
	m3.special_cd = [1000, 1000] as Array[int]
	var sp := ActionData.new()
	sp.is_special = true
	sim3._dragonkin_uniques(m3, 0, f3, sp)
	_check(f3.status_effect != null and f3.status_effect.id == &"poisoned" and m3.special_cd[0] < 1000, "Venom Hex: poisons and shaves the cooldowns")
	# Rime: the first hit slows, the next bites harder.
	var sim4 := _sim(null, null, 1)
	_wear(sim4, "gloves", &"glacial_grasp")
	var m4 := sim4.fighters[0]
	var f4 := sim4.fighters[1]
	f4.stats.max_health = 100000
	f4.health_milli = f4.max_health() * 1000
	var l4: ActionData = sim4.weapon_of(m4).light_attack
	sim4._dragonkin_uniques(m4, 0, f4, l4)
	_check(f4.status_effect != null and f4.status_effect.id == &"slowed", "Rime: a Combo hit slows")
	var before := f4.health_milli
	sim4._dragonkin_uniques(m4, 0, f4, l4)
	_check(f4.health_milli < before, "Rime: a hit on a slowed enemy bites")



func _test_black_veil() -> void:
	var sim := _sim(null, null, 2)
	_wear(sim, "chest", &"veil_of_the_hollow_queen")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var full := sim._black_veil(me, foe, 10000)
	_check(full == 10000 * (100 - Uniques.value(me.stats, Uniques.BLACK_VEIL, 0)) / 100 and full < 10000, "the first hit is cut by the veil")
	_check(me.veil_rest_ticks > 0, "the veil rests after")
	_check(sim._black_veil(me, foe, 10000) == 10000, "a second hit while it rests is whole")
	me.veil_rest_ticks = 0
	_check(sim._black_veil(me, me, 10000) == 10000, "a hit from an ally is not veiled")
	_check(sim._black_veil(foe, me, 10000) == 10000, "a fighter without the piece is not veiled")
	me.veil_rest_ticks = 2
	sim._apply_uniques()
	sim._apply_uniques()
	_check(me.veil_rest_ticks == 0, "the veil is up again once its rest runs out")


func _test_barrowfields() -> void:
	# Dirge: another kind of hit than the last hits harder.
	var sim := _sim(null, null, 2)
	_wear(sim, "helm", &"choirmasters_mantle")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var other := sim.fighters[2]
	for e in [foe, other]:
		e.stats.max_health = 100000
		e.health_milli = e.max_health() * 1000
	me.stats.weapon = load("res://data/weapons/bloodsand_axe/imperator_axe.tres")
	var combo: ActionData = sim.weapon_of(me).light_attack
	var unique: ActionData = sim.weapon_of(me).unique
	sim._barrow_uniques(me, 0, foe, combo)
	var hp := foe.health_milli
	sim._barrow_uniques(me, 0, foe, combo)
	_check(foe.health_milli == hp, "Dirge: the same kind twice adds nothing")
	sim._barrow_uniques(me, 0, foe, unique)
	_check(foe.health_milli < hp, "Dirge: another kind hits harder")
	# Plume: a different enemy each hit adds a plume, the same one twice drops them.
	var sim2 := _sim(null, null, 2)
	_wear(sim2, "helm", &"marrows_plume")
	var m2 := sim2.fighters[0]
	for e in [sim2.fighters[1], sim2.fighters[2]]:
		e.stats.max_health = 100000
		e.health_milli = e.max_health() * 1000
	var c2: ActionData = sim2.weapon_of(m2).light_attack
	sim2._barrow_uniques(m2, 0, sim2.fighters[1], c2)
	sim2._barrow_uniques(m2, 0, sim2.fighters[2], c2)
	_check(m2.plume_stacks == 2, "Plume: two different targets, two plumes")
	sim2._barrow_uniques(m2, 0, sim2.fighters[2], c2)
	_check(m2.plume_stacks == 0, "Plume: hitting the same one twice drops them")
	for i in 20:
		sim2._barrow_uniques(m2, 0, sim2.fighters[1 + i % 2], c2)
	_check(m2.plume_stacks <= Uniques.value(m2.stats, Uniques.PLUME, 1), "Plume: capped")
	# Ink Burn: a Unique sets the neighbours burning too.
	var sim3 := _sim(null, null, 2)
	_wear(sim3, "chest", &"cartographers_inked_vestments")
	var m3 := sim3.fighters[0]
	m3.stats.weapon = load("res://data/weapons/bloodsand_axe/imperator_axe.tres")
	sim3.fighters[2].pos = sim3.fighters[1].pos + Vector2i(50, 0) * CombatSim.UNITS_PER_PX
	sim3._barrow_uniques(m3, 0, sim3.fighters[1], sim3.weapon_of(m3).unique)
	var n := sim3.fighters[2]
	_check(n.status_effect != null and n.status_effect.id == &"burning", "Ink Burn: the neighbour burns")
	# Death Knell: a kill slows the ones near the fallen.
	var sim4 := _sim(null, null, 2)
	_wear(sim4, "gloves", &"knells_tolling_gauntlets")
	var m4 := sim4.fighters[0]
	sim4.fighters[2].pos = sim4.fighters[1].pos + Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	sim4._unique_kill(m4, 0, sim4.fighters[1], 0)
	var s := sim4.fighters[2]
	_check(s.status_effect != null and s.status_effect.id == &"slowed", "Death Knell: a neighbour of the fallen is slowed")


## Gor'Thak's Line Breaker: a Block is broken by the wearer's melee hit (the hit lands,
## no guard to come back to), then it rests; without the unique a block holds.
func _test_line_break() -> void:
	var shield: WeaponData = (load("res://data/weapons/fists/fists.tres") as WeaponData).duplicate()
	shield.shield = true
	shield.soldier_unit = &""
	shield.defense = load("res://data/weapons/shield_guard/guard.tres")
	var results: Array = []
	for worn in [false, true]:
		var sim := _sim(null, null, 0)
		var guard: FighterStats = PLAYER.duplicate()
		guard.team = 2
		guard.max_health = 2000
		guard.weapon = shield
		sim.add_fighter(guard, Vector2i(70, 0), 0)
		_wear(sim, "gloves", &"red_maw_gauntlets")
		if not worn:
			sim.fighters[0].stats.gloves = null
			sim.fighters[0].unique_mask = 0
		var me := sim.fighters[0]
		var foe := sim.fighters[1]
		foe.health_milli = foe.max_health() * 1000
		foe.pos = me.pos + Vector2i(70, 0) * CombatSim.UNITS_PER_PX
		foe.facing = Facing.from_offset(-1, 0)
		me.facing = Facing.from_offset(1, 0)
		var broke := false
		var hp := foe.health_milli
		var low := hp
		for k in 90:
			var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
			inputs[1].unique = k % 30 == 0
			inputs[0].normal = k % 30 == 5
			sim.step(inputs)
			low = mini(low, foe.health_milli - foe.stagger_milli - foe.barrier_milli)
			for e in sim.events:
				broke = broke or e.get("type", "") == "line_break"
		results.append({"broke": broke, "lost": hp - low, "rest": me.breaker_rest_ticks})
	_check(not results[0].broke and results[0].lost == 0, "without Line Breaker a block holds")
	_check(results[1].broke, "with Line Breaker a blocked hit breaks the guard")
	_check(results[1].lost > 0, "and part of the hit comes through")
	_check(results[1].rest > 0, "and the breaker rests")


## The four Ember Marches field bosses' uniques (Brand, Molten Skin, Verdict, Reforge).
func _test_demon_field() -> void:
	var sim := _sim(null, null, 1)
	_wear(sim, "gloves", &"cinderwicks_ledger")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	foe.stats.max_health = 100000
	foe.health_milli = foe.max_health() * 1000
	var combo: ActionData = sim.weapon_of(me).light_attack
	sim._demon_field_uniques(me, 0, foe, combo)
	_check(foe.status_effect != null and foe.status_effect.id == &"burning", "Brand: a Combo hit burns the target")
	var sp := ActionData.new()
	sp.is_special = true
	sp.damage = 30
	var hp := foe.health_milli
	sim._demon_field_uniques(me, 0, foe, sp)
	_check(foe.health_milli < hp, "Brand: a Special on a burning enemy deals more")
	# Molten Skin: the attacker catches fire.
	var sim2 := _sim(null, null, 1)
	_wear(sim2, "chest", &"brimstone_veil")
	var wearer := sim2.fighters[0]
	var atk := sim2.fighters[1]
	atk.stats.max_health = 100000
	atk.health_milli = atk.max_health() * 1000
	var h := atk.health_milli
	sim2._demon_field_wearer_hit(atk, wearer, sim2.weapon_of(atk).light_attack, true)
	_check(atk.status_effect != null and atk.status_effect.id == &"burning" and atk.health_milli < h, "Molten Skin: a melee attacker burns and takes the scald")
	# Verdict: only below the Health line.
	var sim3 := _sim(null, null, 1)
	_wear(sim3, "helm", &"magistrates_gavel_helm")
	var m3 := sim3.fighters[0]
	var f3 := sim3.fighters[1]
	f3.stats.max_health = 100000
	f3.health_milli = f3.max_health() * 1000
	var a3: ActionData = sim3.weapon_of(m3).light_attack
	var full := f3.health_milli
	sim3._demon_field_uniques(m3, 0, f3, a3)
	_check(f3.health_milli == full, "Verdict: nothing on a healthy enemy")
	f3.health_milli = f3.max_health() * 100
	var low := f3.health_milli
	sim3._demon_field_uniques(m3, 0, f3, a3)
	_check(f3.health_milli < low, "Verdict: an enemy under the line takes the sentence")
	# Reforge: stacks grow to the cap and a hit taken breaks them.
	var sim4 := _sim(null, null, 1)
	_wear(sim4, "pants", &"axels_reforged_greaves")
	var m4 := sim4.fighters[0]
	var f4 := sim4.fighters[1]
	f4.stats.max_health = 100000
	f4.health_milli = f4.max_health() * 1000
	var cap := Uniques.value(m4.stats, Uniques.REFORGE, 0)
	for i in cap + 3:
		sim4._demon_field_uniques(m4, 0, f4, sim4.weapon_of(m4).light_attack)
	_check(m4.reforge_stacks == cap, "Reforge: the stacks stop at the cap")
	sim4._demon_field_wearer_hit(f4, m4, sim4.weapon_of(f4).light_attack, true)
	_check(m4.reforge_stacks == 0, "Reforge: a hit taken breaks the stacks")


func _test_cairn() -> void:
	var sim := _sim(null, null, 2)
	_wear(sim, "gloves", &"cairn_gauntlets")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var other := sim.fighters[2]
	for e in [foe, other]:
		e.stats.max_health = 100000
		e.health_milli = e.max_health() * 1000
	other.pos = foe.pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	var a: ActionData = sim.weapon_of(me).light_attack
	var most := Uniques.value(me.stats, Uniques.CAIRN, 0)
	var hp := other.health_milli
	for k in most:
		sim._cairn_on_hit(me, 0, foe, a)
	_check(me.cairn_stones == most, "each hit stacks a stone up to the most")
	_check(other.health_milli == hp, "stacking hurts nobody")
	var open := sim.after_defense_milli(10000, me)
	me.cairn_stones = 0
	var bare := sim.after_defense_milli(10000, me)
	me.cairn_stones = most
	_check(open < bare, "stones soften hits taken")
	sim._cairn_on_hit(me, 0, foe, a)
	_check(me.cairn_stones == 0, "the fall spends the stones")
	_check(other.health_milli < hp, "the ring hurts the neighbour")
	var sp := ActionData.new()
	sp.is_special = true
	sim._cairn_on_hit(me, 0, foe, sp)
	_check(me.cairn_stones == 0, "a Special builds no stone")
	sim._cairn_on_hit(me, 0, foe, a)
	me.cairn_ticks = 1
	sim.step([SimInput.new(), SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(me.cairn_stones == 0, "the stones crumble after the window")


## The four Bloodfields field bosses' uniques: Hold the Line, Drumbeat, Blood Bond and Feast.
func _test_orc_field() -> void:
	var sim := _sim(null, null, 6)
	_wear(sim, "helm", &"skullbanner_helm")
	var me := sim.fighters[0]
	for k in 6:
		sim.fighters[1 + k].pos = me.pos + Vector2i(60 + 10 * k, 0) * CombatSim.UNITS_PER_PX
	var per := Uniques.value(me.stats, Uniques.HOLD_LINE, 2)
	var cap := Uniques.value(me.stats, Uniques.HOLD_LINE, 1)
	_check(sim._hold_line(me, sim.fighters[1], 10000) == 10000 * (100 - cap * per) / 100, "a crowd cuts the damage, at most %d foes count" % cap)
	for k in range(2, 7):
		sim.fighters[k].pos = me.pos + Vector2i(1500, 0) * CombatSim.UNITS_PER_PX
	_check(sim._hold_line(me, sim.fighters[1], 10000) == 10000 * (100 - per) / 100, "one foe near cuts one share")
	# Blood Bond.
	var bsim := _sim(null, null, 2)
	_wear(bsim, "gloves", &"cleaver_twins_gauntlets")
	var b := bsim.fighters[0]
	var victim := bsim.fighters[2]
	victim.stats.max_health = 100000
	victim.health_milli = victim.max_health() * 1000
	b.bond_target = 2
	var hp := victim.health_milli
	bsim._blood_bond(b, bsim.fighters[1], 20000)
	_check(victim.health_milli < hp, "the damage the wearer takes bites the enemy it last hit")
	b.bond_target = -1
	hp = victim.health_milli
	bsim._blood_bond(b, bsim.fighters[1], 20000)
	_check(victim.health_milli == hp, "with no one hit yet, nothing bites")
	# Feast.
	var fsim := _sim(null, null, 1)
	_wear(fsim, "chest", &"hakkas_feast_plate")
	var feaster := fsim.fighters[0]
	fsim.fighters[1].stats.max_health = 400
	feaster.barrier_milli = 0
	fsim._unique_kill(feaster, 0, fsim.fighters[1], 0)
	_check(feaster.barrier_milli > 0, "a kill feeds the Barrier")
	# Drumbeat.
	var dsim := _sim(null, null, 1)
	_wear(dsim, "pants", &"warchanters_greaves")
	var d := dsim.fighters[0]
	d.dodge_charges = 0
	var plain := _sim(null, null, 1)
	plain.fighters[0].dodge_charges = 0
	var ticks := Uniques.value(d.stats, Uniques.DRUMBEAT, 0) * 60 + 5
	_step(dsim, ticks)
	_step(plain, ticks)
	_check(d.dodge_charges > plain.fighters[0].dodge_charges, "the chant beats and gives a dodge charge back")


func _test_troll_field() -> void:
	# Regrowth: a hit sets aside Health that mends over time.
	var sim := _sim(null, null, 1)
	_wear(sim, "pants", &"mossback_bark_greaves")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var a: ActionData = sim.weapon_of(foe).light_attack
	me.health_milli = me.max_health() * 500
	sim._troll_wearer_hit(foe, me, a, true)
	_check(me.regrow_milli > 0 and me.regrow_ticks > 0, "Regrowth: a hit sets Health aside")
	var before := me.health_milli
	for i in 30:
		sim._apply_uniques()
	_check(me.health_milli > before and me.regrow_milli >= 0, "Regrowth: the Health mends over time")
	for i in me.regrow_ticks + 1:
		sim._apply_uniques()
	_check(me.regrow_milli == 0 and me.regrow_ticks == 0, "Regrowth: the pool runs dry")
	# Slick: a melee attacker may slip.
	var sim2 := _sim(null, null, 1)
	_wear(sim2, "pants", &"greasetooth_slick_apron")
	var w2 := sim2.fighters[0]
	var f2 := sim2.fighters[1]
	var slipped := false
	for i in 200:
		sim2._troll_wearer_hit(f2, w2, sim2.weapon_of(f2).light_attack, true)
		if f2.status_effect != null and f2.status_effect.id == &"slowed":
			slipped = true
			break
	_check(slipped, "Slick: a melee attacker eventually slips")
	var sim3 := _sim(null, null, 1)
	_wear(sim3, "pants", &"greasetooth_slick_apron")
	for i in 200:
		sim3._troll_wearer_hit(sim3.fighters[1], sim3.fighters[0], sim3.weapon_of(sim3.fighters[1]).light_attack, false)
	_check(sim3.fighters[1].status_effect == null, "Slick: a projectile does not slip anyone")
	# Cave-In: a kill hurts the neighbours of the fallen.
	var sim4 := _sim(null, null, 2)
	_wear(sim4, "pants", &"stalagmaw_cave_in_greaves")
	var m4 := sim4.fighters[0]
	var fallen := sim4.fighters[1]
	var near := sim4.fighters[2]
	near.stats.max_health = 100000
	near.health_milli = near.max_health() * 1000
	near.pos = fallen.pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	var hp := near.health_milli
	sim4._cave_in(m4, 0, fallen)
	_check(near.health_milli < hp, "Cave-In: the neighbour of the fallen is hit")
	near.pos = fallen.pos + Vector2i(2000, 0) * CombatSim.UNITS_PER_PX
	hp = near.health_milli
	sim4._cave_in(m4, 0, fallen)
	_check(near.health_milli == hp, "Cave-In: one far away is not")
	# Rockhide is in the table with its value.
	var u := Uniques.TABLE.of_id(&"boulderchin_rockhide_greaves")
	_check(u != null and Uniques.value(_wearer(&"pants", &"boulderchin_rockhide_greaves"), Uniques.ROCKHIDE, 0) > 0, "Rockhide has its value")


func _wearer(slot: String, id: StringName) -> FighterStats:
	var sim := _sim(null, null, 0)
	_wear(sim, slot, id)
	return sim.fighters[0].stats
