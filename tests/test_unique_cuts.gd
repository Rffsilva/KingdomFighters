extends SceneTree
## Headless tests for the boss uniques by play style (docs/content/gear-sets-uniques-spec.md, step 5): every armor
## unique carries a cut of its class, no weapon unique does, the texts lost their stale words, and each changed or
## reworked effect plays in the sim. Run with:
##   godot --headless --path . --script res://tests/test_unique_cuts.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const STALE: Array[String] = ["stagger", "parry", "stamina", "invulnerable", "ultimate", "gives no counter"]

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_every_armor_unique_has_a_cut_of_its_class,
		test_texts_have_no_stale_words,
		test_siegebreaker_ram_turns_the_enemy_on_you,
		test_chainhook_turns_the_enemy_on_you,
		test_ash_contract_mends_the_weakest_ally,
		test_rockhide_after_a_control_skill,
		test_cinder_quills_on_a_marked_target,
		test_wyrmwing_drops_a_snare,
		test_dirge_counts_familiars,
		test_forgelord_heat_loses_half,
		test_passing_bell,
		test_axel_loses_half_and_a_throw_keeps_them,
		test_slick_slips_the_first_hitter_once,
		test_black_veil_shade_takes_the_hit,
		test_venom_hex_lifts_a_status,
		test_cairn_stones_on_the_ally,
		test_new_state_is_in_the_snapshot_and_copies,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_unique_cuts: all %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _sim(foes := 1, allies := 0) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 2000
	config.arena_half_height = 2000
	config.loot = null
	var sim := CombatSim.new(config, 3)
	var player: FighterStats = PLAYER.duplicate()
	player.team = 1
	player.max_health = 100000
	player.strength = 100
	player.dexterity = 100
	player.intelligence = 100
	player.spirit = 100
	sim.add_fighter(player, Vector2i(0, 0), 0)
	for k in foes:
		var d: FighterStats = DUMMY.duplicate()
		d.team = 2
		d.max_health = 100000
		sim.add_fighter(d, Vector2i(150 + 40 * k, 0), 4)
	for k in allies:
		var d: FighterStats = DUMMY.duplicate()
		d.team = 1
		d.max_health = 1000
		sim.add_fighter(d, Vector2i(-100 - 40 * k, 0), 4)
	for f in sim.fighters:
		f.health_milli = f.max_health() * 1000
	return sim


func _wear(sim: CombatSim, slot: String, id: StringName) -> void:
	var me := sim.fighters[0]
	me.stats.set(slot, Uniques.TABLE.of_id(id).piece)
	me.unique_mask = Uniques.mask_of(me.stats)


func _top_threat(t: FighterState) -> int:
	var top := 0
	for v in t.threat:
		top = maxi(top, v)
	return top


func test_every_armor_unique_has_a_cut_of_its_class() -> void:
	var armor := 0
	for u in Uniques.TABLE.uniques:
		var piece = u.piece
		if piece is WeaponData:
			_check(not "cut" in piece, "%s is a weapon and carries no cut" % u.id)
			continue
		armor += 1
		var c := GearCuts.TABLE.of(piece.cut)
		_check(c != null, "%s has a cut (%s)" % [u.id, piece.cut])
		if c != null:
			_check(c.archetype == u.archetype, "%s's cut %s belongs to %s" % [u.id, piece.cut, u.archetype])
	_check(armor >= 37, "the armor uniques are all covered (%d)" % armor)


func test_texts_have_no_stale_words() -> void:
	for u in Uniques.TABLE.uniques:
		var text := u.plain().to_lower()
		for w in STALE:
			_check(text.find(w) < 0, "%s's text has the stale word '%s'" % [u.id, w])


func test_siegebreaker_ram_turns_the_enemy_on_you() -> void:
	var sim := _sim(1)
	_wear(sim, "pants", &"siegebreaker_greaves")
	var foe := sim.fighters[1]
	foe.threat = [0, 50000]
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
	_check(rammed, "the ram lands")
	_check(foe.threat[0] > 50000, "the rammed enemy's threat on you passes its top")


func test_chainhook_turns_the_enemy_on_you() -> void:
	var sim := _sim(1)
	_wear(sim, "weapon", &"wardens_chainhook")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	foe.threat = [0, 40000]
	var w := sim.weapon_of(me)
	me.action_serial = 5
	sim._heat_and_hook(me, 0, foe, w.unique)
	_check(foe.threat[0] > 40000, "the hooked enemy turns on you")


func test_ash_contract_mends_the_weakest_ally() -> void:
	var sim := _sim(1, 2)
	_wear(sim, "gloves", &"ash_contract_gloves")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var a1 := sim.fighters[2]
	var a2 := sim.fighters[3]
	me.health_milli = me.max_health() * 500
	a1.health_milli = 500000
	a2.health_milli = 100000
	var hit: ActionData = sim.weapon_of(me).light_attack
	for k in Uniques.value(me.stats, Uniques.COLLECT, 0):
		sim._collect(me, 0, foe, hit)
	_check(a2.health_milli > 100000, "the weakest ally mends")
	_check(a1.health_milli == 500000, "the other ally does not")


func test_rockhide_after_a_control_skill() -> void:
	var sim := _sim(1)
	_wear(sim, "pants", &"boulderchin_rockhide_greaves")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var bare := sim.after_defense_milli(10000, me)
	var plain := ActionData.new()
	plain.is_special = true
	UniqueRules.on_hit(sim, me, 0, foe, plain)
	_check(me.unique_rock_ticks == 0, "a Special with no cooldown gives no Rockhide")
	var control := ActionData.new()
	control.is_special = true
	control.cooldown_ticks = 120
	UniqueRules.on_hit(sim, me, 0, foe, control)
	_check(me.unique_rock_ticks == 4 * CombatSim.TICKS_PER_SECOND, "a control Skill that hits gives Rockhide for 4 s")
	_check(sim.after_defense_milli(10000, me) == bare * 80 / 100, "Rockhide takes 20% off")
	me.unique_rock_ticks = 1
	sim._apply_uniques()
	_check(sim.after_defense_milli(10000, me) == bare, "it runs out")


func test_cinder_quills_on_a_marked_target() -> void:
	var sim := _sim(1)
	_wear(sim, "gloves", &"cinder_quill_gloves")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var hit: ActionData = sim.weapon_of(me).light_attack
	UniqueRules.on_hit(sim, me, 0, foe, hit)
	_check(foe.status_effect == null, "no Mark, no quill")
	sim.mark(foe, 10, 120)
	UniqueRules.on_hit(sim, me, 0, foe, hit)
	_check(foe.status_effect != null and foe.status_effect.id == &"burning", "the Marked target is set alight, no roll")


func test_wyrmwing_drops_a_snare() -> void:
	var sim := _sim(1)
	_wear(sim, "chest", &"wyrmwing_mantle")
	var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
	inputs[0].dodge = true
	inputs[0].move_dir = 4
	var found := false
	for k in 12:
		sim.step(inputs)
		inputs[0].dodge = false
		for p in sim.projectiles:
			if p.action == UniqueRules.SNARE:
				found = true
	_check(found, "a Dodge leaves a snare")
	_check(sim.fighters[0].airborne_ticks == 0, "and the wearer is not airborne")


func test_dirge_counts_familiars() -> void:
	var sim := _sim(1)
	_wear(sim, "helm", &"choirmasters_mantle")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var sp := ActionData.new()
	sp.is_special = true
	sp.damage = 10
	var owl_action := ActionData.new()
	owl_action.projectile = ProjectileData.new()
	owl_action.projectile.familiar = true
	var hp := foe.health_milli
	UniqueRules.on_hit(sim, me, 0, foe, sp)
	_check(foe.health_milli == hp, "no familiar, no extra")
	for k in 2:
		var owl := ProjectileState.new()
		owl.owner = 0
		owl.action = owl_action
		owl.ticks_left = 100
		sim.projectiles.append(owl)
	_check(UniqueRules.familiars_of(sim, 0) == 2, "two familiars counted")
	UniqueRules.on_hit(sim, me, 0, foe, sp)
	var two := hp - foe.health_milli
	_check(two > 0, "two familiars make the Special hit harder")
	sim.projectiles.pop_back()
	foe.health_milli = hp
	UniqueRules.on_hit(sim, me, 0, foe, sp)
	_check(hp - foe.health_milli < two, "one familiar gives less")


func test_forgelord_heat_loses_half() -> void:
	var sim := _sim(1)
	_wear(sim, "weapon", &"forgelords_hammer")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	foe.pos = Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	foe.facing = Facing.from_offset(-1, 0)
	foe.stats.strength = 100
	foe.stats.weapon = load("res://data/weapons/bloodsand_axe/imperator_axe.tres")
	me.heat = 4
	var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
	inputs[1].normal = true
	var hit := false
	for k in 200:
		sim.step(inputs)
		if me.health_milli < me.max_health() * 1000:
			hit = true
			break
	_check(hit, "the dummy hit the wearer")
	_check(me.heat == 2, "a hit taken loses half the Heat (%d)" % me.heat)


func test_passing_bell() -> void:
	var sim := _sim(1, 1)
	_wear(sim, "gloves", &"knells_tolling_gauntlets")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var ally := sim.fighters[2]
	foe.pos = ally.pos + Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	ally.health_milli = ally.max_health() * 800
	sim._mend(me, ally, 1000)
	_check(foe.status_effect == null, "an ally over 30% Health rings nothing")
	ally.health_milli = ally.max_health() * 200
	sim._mend(me, ally, 1000)
	_check(foe.status_effect != null and foe.status_effect.id == &"slowed", "healing an ally under 30% slows the enemy near them")
	foe.status_effect = null
	ally.health_milli = ally.max_health() * 200
	sim._mend(me, ally, 1000)
	_check(foe.status_effect == null, "the bell rests")
	me.unique_bell_rest = 1
	sim._apply_uniques()
	_check(me.unique_bell_rest == 0, "and rings again after its rest")


func test_axel_loses_half_and_a_throw_keeps_them() -> void:
	var sim := _sim(1)
	_wear(sim, "pants", &"axels_reforged_greaves")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var hit: ActionData = sim.weapon_of(me).light_attack
	for k in 4:
		sim._demon_field_uniques(me, 0, foe, hit)
	_check(me.reforge_stacks == 4, "four hits, four stacks")
	var thrown := ActionData.new()
	thrown.is_special = true
	thrown.projectile = ProjectileData.new()
	var hp := foe.health_milli
	sim._demon_field_uniques(me, 0, foe, thrown)
	_check(me.reforge_stacks == 5 and foe.health_milli == hp, "a thrown hit adds a stack without extra damage")
	sim._demon_field_wearer_hit(foe, me, hit, true)
	_check(me.reforge_stacks == 2, "a hit taken loses half the stacks (%d)" % me.reforge_stacks)


func test_slick_slips_the_first_hitter_once() -> void:
	var sim := _sim(2)
	_wear(sim, "pants", &"greasetooth_slick_apron")
	var me := sim.fighters[0]
	var f1 := sim.fighters[1]
	var f2 := sim.fighters[2]
	var hit: ActionData = sim.weapon_of(f1).light_attack
	sim._troll_wearer_hit(f1, me, hit, false)
	_check(f1.status_effect == null, "a projectile does not slip anyone")
	sim._troll_wearer_hit(f1, me, hit, true)
	_check(f1.status_effect != null and f1.status_effect.id == &"slowed", "the first melee hitter slips, no roll")
	sim._troll_wearer_hit(f2, me, hit, true)
	_check(f2.status_effect == null, "the second one does not: it rests")
	var mine: ActionData = sim.weapon_of(me).light_attack
	var hp2 := f2.health_milli
	UniqueRules.on_hit(sim, me, 0, f2, mine)
	_check(f2.health_milli == hp2, "a hit on another enemy gets no bonus")
	var hp1 := f1.health_milli
	UniqueRules.on_hit(sim, me, 0, f1, mine)
	_check(f1.health_milli < hp1, "the next hit on the slipped enemy deals more")
	hp1 = f1.health_milli
	UniqueRules.on_hit(sim, me, 0, f1, mine)
	_check(f1.health_milli == hp1, "once")


func test_black_veil_shade_takes_the_hit() -> void:
	var sim := _sim(1)
	_wear(sim, "chest", &"veil_of_the_hollow_queen")
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	_check(sim._black_veil(me, foe, 10000) == 10000, "no Shade, the hit lands")
	var action := ActionData.new()
	action.projectile = ProjectileData.new()
	action.projectile.shade = true
	var shade := ProjectileState.new()
	shade.owner = 0
	shade.action = action
	shade.ticks_left = 100
	sim.projectiles.append(shade)
	_check(sim._black_veil(me, foe, 10000) == 0, "a Shade takes it")
	_check(shade.ticks_left == 0, "and fades")


func test_venom_hex_lifts_a_status() -> void:
	var sim := _sim(1, 1)
	_wear(sim, "chest", &"priests_venom_vestment")
	var me := sim.fighters[0]
	var ally := sim.fighters[2]
	ally.health_milli = 10000
	ally.status_effect = load("res://data/statuses/poisoned.tres")
	ally.status_ticks = 300
	me.mana_milli = 0
	sim._mend(me, ally, 1000)
	_check(ally.status_effect == null, "the heal lifts the status")
	_check(me.mana_milli > 0, "and gives Mana back")
	ally.status_effect = load("res://data/statuses/poisoned.tres")
	ally.status_ticks = 300
	me.mana_milli = 0
	sim._mend(me, ally, 1000)
	_check(ally.status_effect != null and me.mana_milli == 0, "the next heal waits for the rest")


func test_cairn_stones_on_the_ally() -> void:
	var sim := _sim(1, 1)
	_wear(sim, "gloves", &"cairn_gauntlets")
	var me := sim.fighters[0]
	var ally := sim.fighters[2]
	ally.health_milli = 10000
	var bare := sim.after_defense_milli(10000, ally)
	sim._mend(me, ally, 1000)
	_check(ally.cairn_stones == 1 and sim.after_defense_milli(10000, ally) < bare, "a heal stacks a stone that cuts damage")


func test_new_state_is_in_the_snapshot_and_copies() -> void:
	var sim := _sim(1)
	var f := sim.fighters[0]
	var plain := f.snapshot()
	f.unique_rock_ticks = 7
	_check(f.snapshot() != plain, "Rockhide is in the checksum")
	f.unique_rock_ticks = 0
	f.unique_slip_target = 1
	_check(f.snapshot() != plain, "Slick's target is in the checksum")
	f.unique_slip_target = -1
	f.unique_bell_rest = 3
	f.unique_stone_percent = 4
	var copy := FighterState.new(f.stats)
	StateUtil.write(copy, StateUtil.read(f))
	_check(copy.unique_bell_rest == 3 and copy.unique_stone_percent == 4, "StateUtil copies the new fields")
