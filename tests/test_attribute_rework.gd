extends SceneTree
## Headless tests for the gem rework (docs/design/equipment-and-loot.md, Gems
## and Crafting), whose effects are attributes now (2026-11-05): their effects
## and the chest's lean. Run with:
##   godot --headless --path . --script res://tests/test_attribute_rework.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const TABLE: AttributeTable = preload("res://data/attributes/attribute_table.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const WAND: WeaponData = preload("res://data/weapons/wand/wand.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const CHESTPLATE: ArmorData = preload("res://data/armor/leather/chest.tres")
const HELM: ArmorData = preload("res://data/armor/leather/helm.tres")
const E := AttributeData.Effect

var _failures: Array[String] = []


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	_test_table()
	_test_thorns_and_barbs()
	_test_status_gems()
	_test_hit_gems()
	_test_cost_gems()
	_test_body_gems()
	_test_block_and_status_time()
	_test_chest_lean()
	_test_drawn_sizes()
	if _failures.is_empty():
		print("test_attribute_rework: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _code(id: StringName, size: int) -> int:
	for k in TABLE.gems.size():
		if TABLE.gems[k].id == id:
			return TABLE.code(k, size)
	return -1


func _gemmed(item: Resource, ids_sizes: Array) -> Resource:
	var gems: Array[int] = []
	for pair in ids_sizes:
		gems.append(_code(pair[0], pair[1]))
	return GearInstance.make(item, 2, gems)


## The player (weapons `main` and `off`, armor `worn`) at 0 and a standing dummy
## 50 px east wearing `dummy_armor`.
func _sim(main: WeaponData, off: WeaponData = null, worn: Array = [], dummy_armor: Array = []) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	for piece in worn:
		player.set("helm" if piece.slot == ArmorData.Slot.HELM else "chest", piece)
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.refill_on_ko = false
	for piece in dummy_armor:
		dummy.set("helm" if piece.slot == ArmorData.Slot.HELM else "chest", piece)
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(50, 0), 4)
	return sim


func _press(sim: CombatSim, light := false, x := false) -> void:
	var input := SimInput.new()
	input.normal = light
	input.special_1 = x
	sim.step([input, SimInput.new()])


func _idle(sim: CombatSim, ticks: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _i in ticks:
		sim.step([SimInput.new(), SimInput.new()])
		events.append_array(sim.events)
	return events


func _test_table() -> void:
	_check(TABLE.slots_by_rarity == [0, 1, 2, 1], "Normal 0, Uncommon 1, Rare 2, Unique 1 attributes")
	for g in TABLE.gems:
		if g.face == AttributeData.Face.ARMOR:
			_check(g.description.begins_with("Add") or g.description.begins_with("Reduce")
				or g.description.begins_with("Increase"), "%s: armor gems Add, Reduce or Increase" % g.id)


func _thorns_armor(size: int) -> ArmorData:
	return _gemmed(CHESTPLATE, [[&"thorns", size]])


func _test_thorns_and_barbs() -> void:
	var sim := _sim(HAMMER, null, [], [_thorns_armor(2)])
	_press(sim, true)
	var thorns := 0
	for e in _idle(sim, 60):
		if e.type == "thorns":
			thorns += e.damage
	_check(sim.fighters[1].health_milli < sim.fighters[1].max_health() * 1000, "the hammer hit the thorny dummy")
	_check(thorns == 12 and sim.fighters[0].health_milli < sim.fighters[0].max_health() * 1000,
		"a large Thorns hurts the attacker by 12 (%d)" % thorns)
	# Barbs: the hit also deals a share of the wearer's own Thorns.
	var plain := _sim(HAMMER, null, [_thorns_armor(2)], [])
	var barbs := _sim(_gemmed(HAMMER, [[&"barbs", 2]]), null, [_thorns_armor(2)], [])
	for s in [plain, barbs]:
		_press(s, true)
		_idle(s, 60)
	var lost_plain: int = plain.fighters[1].max_health() * 1000 - plain.fighters[1].health_milli
	var lost_barbs: int = barbs.fighters[1].max_health() * 1000 - barbs.fighters[1].health_milli
	_check(lost_plain > 0 and lost_barbs - lost_plain == 12 * 1000, "a large Barbs adds all of a large Thorns to the hit (%d)" % (
		(lost_barbs - lost_plain) / 1000))
	var no_thorns := _sim(_gemmed(HAMMER, [[&"barbs", 2]]))
	var none := _sim(HAMMER)
	for s in [no_thorns, none]:
		_press(s, true)
		_idle(s, 60)
	_check(no_thorns.fighters[1].health_milli == none.fighters[1].health_milli, "Barbs does nothing without Thorns")


func _test_status_gems() -> void:
	var sim := _sim(_gemmed(HAMMER, [[&"rending", 2]]))
	var seen := 0
	for hit in 40:
		sim.fighters[1].health_milli = sim.fighters[1].max_health() * 1000
		sim.fighters[1].status_effect = null
		sim.fighters[1].status_ticks = 0
		_press(sim, true)
		for e in _idle(sim, 50):
			if e.type == "status" and e.status == &"bleeding":
				seen += 1
	_check(seen > 3 and seen < 25, "a large Rending (32%%) causes Bleeding on some hits (%d of 40)" % seen)
	var plain := _sim(HAMMER)
	var none := 0
	for hit in 40:
		_press(plain, true)
		for e in _idle(plain, 50):
			if e.type == "status":
				none += 1
	_check(none == 0, "without the gem no status is caused")


func _test_hit_gems() -> void:
	# Executioner: more damage to a target under 30% Health.
	var hurt := _sim(_gemmed(HAMMER, [[&"executioner", 2]]))
	var hurt_plain := _sim(HAMMER)
	for s in [hurt, hurt_plain]:
		s.fighters[1].health_milli = s.fighters[1].max_health() * 100
		_press(s, true)
		_idle(s, 60)
	var d_gem: int = hurt.fighters[1].max_health() * 100 - hurt.fighters[1].health_milli
	var d_plain: int = hurt_plain.fighters[1].max_health() * 100 - hurt_plain.fighters[1].health_milli
	_check(d_gem > d_plain, "Executioner hits a weakened target harder (%d vs %d)" % [d_gem, d_plain])
	var healthy := _sim(_gemmed(HAMMER, [[&"executioner", 2]]))
	var healthy_plain := _sim(HAMMER)
	for s in [healthy, healthy_plain]:
		_press(s, true)
		_idle(s, 60)
	_check(healthy.fighters[1].health_milli == healthy_plain.fighters[1].health_milli, "and leaves a healthy target alone")
	# Riposte: more damage for a moment after a parry.
	var rip := _sim(_gemmed(HAMMER, [[&"riposte", 2]]))
	var rip_plain := _sim(HAMMER)
	rip.fighters[0].riposte_ticks = 100
	for s in [rip, rip_plain]:
		_press(s, true)
		_idle(s, 60)
	_check(rip.fighters[1].health_milli < rip_plain.fighters[1].health_milli, "Riposte adds damage while the parry is fresh")
	# Breaker: more poise damage.
	var brk := _sim(_gemmed(HAMMER, [[&"breaker", 2]]))
	var brk_plain := _sim(HAMMER)
	for s in [brk, brk_plain]:
		_press(s, true)
		_idle(s, 25)
	_check(brk.fighters[1].poise_milli > brk_plain.fighters[1].poise_milli or brk.fighters[1].status == FighterState.Status.HITSTUN,
		"Breaker adds poise damage")
	# Momentum: a hit speeds the attacker up for a moment.
	var mo := _sim(_gemmed(HAMMER, [[&"momentum", 2]]))
	var mo_plain := _sim(HAMMER)
	var base_speed := mo.move_speed_of(mo.fighters[0])
	_press(mo, true)
	_idle(mo, 40)
	_check(mo.fighters[0].momentum_ticks > 0 and mo.move_speed_of(mo.fighters[0]) > base_speed, "Momentum speeds up after a hit")
	_press(mo_plain, true)
	_idle(mo_plain, 40)
	_check(mo_plain.fighters[0].momentum_ticks == 0, "and only with the gem")
	# Reach: a longer hitbox.
	var long_reach := _sim(_gemmed(HAMMER, [[&"reach", 2]]))
	var short_reach := _sim(HAMMER)
	for s in [long_reach, short_reach]:
		s.fighters[0].action = HAMMER.light_attack
	var tip_long: int = long_reach.hitbox_corners(long_reach.fighters[0])[1].x
	var tip_short: int = short_reach.hitbox_corners(short_reach.fighters[0])[1].x
	_check(tip_long - tip_short == 16 * CombatSim.UNITS_PER_PX, "a large Reach adds 16 px (%d)" % ((tip_long - tip_short) / CombatSim.UNITS_PER_PX))
	# Lifesteal heals from Skill damage too; an old Siphon Soul counts as a Lifesteal.
	var siphon := _sim(_gemmed(WAND, [[&"lifesteal", 2]]))
	var old_siphon := _sim(_gemmed(WAND, [[&"siphon_soul", 2]]))
	var siphon_plain := _sim(WAND)
	for s in [siphon, old_siphon, siphon_plain]:
		s.fighters[0].health_milli = 50000
		_press(s, false, true)
		_idle(s, 120)
	_check(siphon.fighters[0].health_milli > siphon_plain.fighters[0].health_milli, "Lifesteal heals from a Special that hits")
	_check(old_siphon.fighters[0].health_milli == siphon.fighters[0].health_milli, "an old Siphon Soul heals like a Lifesteal")
	_check(not GearAttributes.TABLE.kinds_of_face(AttributeData.Face.WEAPON).has(_kind(&"siphon_soul")), "Siphon Soul is no longer rolled or listed")
	# Soul Tap and Wellspring (the Mana gems) are retired: old ones count as Surge and Regrowth.
	_check(GearAttributes.TABLE.canonical(GearAttributes.TABLE.code(_kind(&"soul_tap"), 1)) == GearAttributes.TABLE.code(_kind(&"surge"), 1),
		"an old Soul Tap is a Surge of the same size")
	_check(GearAttributes.TABLE.canonical(GearAttributes.TABLE.code(_kind(&"wellspring"), 1)) == GearAttributes.TABLE.code(_kind(&"regrowth"), 1),
		"an old Wellspring is a Regrowth of the same size")
	# Reprisal: being hit fills the wearer's gauge.
	var rep := _sim(HAMMER, null, [], [_gemmed(CHESTPLATE, [[&"reprisal", 2]])])
	var rep_plain := _sim(HAMMER)
	for s in [rep, rep_plain]:
		_press(s, true)
		_idle(s, 60)
	_check(rep.fighters[1].super_milli > rep_plain.fighters[1].super_milli, "Reprisal fills the Super gauge of whoever is hit")


func _test_cost_gems() -> void:
	# Nimble: a flat cut to the Stamina a dash costs.
	var plain := _sim(HAMMER)
	var nimble := _sim(HAMMER, null, [_gemmed(CHESTPLATE, [[&"nimble", 2]])])
	var dash: ActionData = plain.fighters[0].stats.usable_dodge()
	var base: int = plain.stamina_cost_milli(plain.fighters[0], dash)
	var cut: int = nimble.stamina_cost_milli(nimble.fighters[0], dash)
	_check(base > 0 and cut == maxi(0, base - 4000), "a large Nimble reduces a dash by 4 Stamina (%d -> %d)" % [base, cut])
	# Quickcast: a Special plays faster.
	var slow := _sim(WAND)
	var fast := _sim(_gemmed(WAND, [[&"quickcast", 2], [&"quickcast", 2], [&"quickcast", 2]]))
	for s in [slow, fast]:
		_press(s, false, true)
		_idle(s, 8)
	_check(fast.fighters[0].action_tick > slow.fighters[0].action_tick, "Quickcast plays a Special faster")
	# Echo: a Special sometimes starts no cooldown.
	var echo := _sim(_gemmed(WAND, [[&"echo", 2], [&"echo", 2], [&"echo", 2]]))
	var free := 0
	for k in 20:
		echo.fighters[0].health_milli = 100000
		_press(echo, false, true)
		if echo.fighters[0].special_cd.max() == 0:
			free += 1
		_idle(echo, 120)
	_check(free > 0, "Echo makes some Specials free (%d of 20)" % free)


func _test_body_gems() -> void:
	var base := _sim(HAMMER)
	var worn := _sim(HAMMER, null, [_gemmed(CHESTPLATE, [[&"stamina_reservoir", 2], [&"recall", 2]]),
		_gemmed(HELM, [[&"stoic", 2], [&"regrowth", 2], [&"vitality", 0]])])
	var f := worn.fighters[0]
	var b := base.fighters[0]
	_check(f.max_stamina() >= b.max_stamina() + 40, "Stamina Reservoir adds max Stamina")
	var plain_cd := base.cooldown_ticks_of(b, FIREBALL)
	_check(worn.cooldown_ticks_of(f, FIREBALL) == plain_cd * 92 / 100, "Recall (8%) shortens a Special's cooldown")
	_check(GearAttributes.TABLE.canonical(GearAttributes.TABLE.code(_kind(&"ward"), 2)) == GearAttributes.TABLE.code(_kind(&"bulwark"), 2),
		"an old Ward gem is a Bulwark of the same size")
	_check(GearAttributes.TABLE.attribute_of(GearAttributes.TABLE.code(_kind(&"quickmend"), 0)).id == &"bulwark", "an old Quickmend is a Bulwark")
	_check(not GearAttributes.TABLE.kinds_of_face(AttributeData.Face.ARMOR).has(_kind(&"ward")), "Ward is no longer rolled or listed")
	_check(worn.poise_max_of(f) == base.poise_max_of(b), "an old Stoic gem leaves the poise bar alone")
	_check(f.stats.armor_attribute(AttributeData.Effect.ADD_MAX_POISE) == 0, "no worn gem adds to the poise bar")
	_check(not GearAttributes.TABLE.kinds_of_face(AttributeData.Face.ARMOR).has(_kind(&"stoic")), "Stoic is no longer rolled or listed")
	f.health_milli = 10000
	b.health_milli = 10000
	_idle(worn, 60)
	_idle(base, 60)
	_check(f.health_milli - b.health_milli >= 1900, "Regrowth adds 2 Health a second (%d)" % (f.health_milli - b.health_milli))


func _test_block_and_status_time() -> void:
	# Bastion in the off hand cuts what a blocked hit costs.
	var plain := _sim(HAMMER, SHIELD)
	var bastion := _sim(HAMMER, _gemmed(SHIELD, [[&"bastion", 2]]))
	for s in [plain, bastion]:
		s.fighters[0].stamina_milli = 100000
		s._pay_block_hit(s.fighters[0], 50000)
	var lost_plain: int = 100000 - plain.fighters[0].stamina_milli
	var lost_gem: int = 100000 - bastion.fighters[0].stamina_milli
	_check(lost_plain > 0 and lost_gem == lost_plain * 80 / 100, "a large Bastion cuts what a block costs by 20%% (%d -> %d)" % [lost_plain, lost_gem])
	# Steadfast shortens a status on the wearer.
	var burning: BuffData = preload("res://data/statuses/burning.tres")
	var steadfast := _sim(HAMMER, null, [_gemmed(CHESTPLATE, [[&"steadfast", 2]])])
	var normal := _sim(HAMMER)
	steadfast.apply_status(steadfast.fighters[0], burning)
	normal.apply_status(normal.fighters[0], burning)
	_check(normal.fighters[0].status_ticks - steadfast.fighters[0].status_ticks == 24, "a large Steadfast shortens a status by 24 frames")


func _skill_gems_dropped(stats: FighterStats) -> int:
	var config: ChestConfig = preload("res://data/loot/chest_config.tres")
	var pool: GearPool = preload("res://data/loot/gear_pool.tres")
	var total := 0
	for seed_value in 150:
		var loot := ChestRoller.roll(config, pool, 4, 30, 0, &"barbarian", seed_value + 1, 0, false, stats)
		for piece in loot.gear:
			for code in piece.gems:
				if TABLE.attribute_of(code).scope == AttributeData.Scope.SKILLS:
					total += 1
	return total


func _test_chest_lean() -> void:
	var caster: FighterStats = PLAYER.duplicate()
	caster.weapon = WAND
	var fighter: FighterStats = PLAYER.duplicate()
	fighter.weapon = HAMMER
	_check(_skill_gems_dropped(caster) > _skill_gems_dropped(fighter), "a caster's weapons lean toward Skill attributes")


## The view draws Wide Cast's bigger area and Reach's longer swing from the same
## numbers the hitbox uses.
func _test_drawn_sizes() -> void:
	var wide := _sim(_gemmed(WAND, [[&"wide_cast", 2]]))
	var plain := _sim(WAND)
	var nova: ActionData = load("res://data/specials/arcane_nova.tres")
	for s in [wide, plain]:
		s.fighters[0].action = nova
	_check(nova.area_radius > 0 and wide.area_radius_of(wide.fighters[0]) > plain.area_radius_of(plain.fighters[0]),
		"Wide Cast widens the drawn area")
	var reach := _sim(_gemmed(HAMMER, [[&"reach", 2]]))
	var reach_plain := _sim(HAMMER)
	_press(reach, true)
	_press(reach_plain, true)
	_check(reach.reach_attribute_of(reach.fighters[0]) > 0 and reach_plain.reach_attribute_of(reach_plain.fighters[0]) == 0,
		"Reach adds to the drawn swing")


func _kind(id: StringName) -> int:
	for k in GearAttributes.TABLE.gems.size():
		if GearAttributes.TABLE.gems[k].id == id:
			return k
	return -1
