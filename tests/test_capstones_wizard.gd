extends SceneTree
## Headless tests for the Wizard's Skill tree effects (docs/content/skill-tree-capstones-spec.md, "Wizard"): each fx key
## baked into the real Wizard Skill with SkillUpgrades.from_fx and played in the sim, and the Super ideas built into the
## Supers' files. Run with:
##   godot --headless --path . --script res://tests/test_capstones_wizard.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const SOUTH := 2
const EAST := 0

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_pierce,
		test_end_burst,
		test_launch_and_hunt,
		test_shield_burn,
		test_guard,
		test_count,
		test_swap_status,
		test_zone_long,
		test_no_trail_and_move,
		test_trail_nodes_and_grow,
		test_companion_at_end,
		test_chain_jump,
		test_line_zone,
		test_around,
		test_wall,
		test_start_burst,
		test_mirror,
		test_core_status,
		test_drift,
		test_single,
		test_steer,
		test_ring,
		test_relight,
		test_carry,
		test_freeze_and_shatter,
		test_hail,
		test_companion_at_spawn,
		test_sweep,
		test_split,
		test_twin,
		test_dive,
		test_steered_dragon,
		test_familiar_cap,
		test_rebuilt_from_baked_fx,
		test_runs_are_deterministic,
		test_every_tree_applies,
	]
	if Facing.from_offset(0, 1) != SOUTH or Facing.from_offset(1, 0) != EAST:
		_failures.append("SOUTH or EAST is not what Facing says")
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## The real Wizard Skill `id` (a Special, or a Super when `is_super`) with `fx` baked in, its weapon class and stat
## requirements lifted for the test.
func _skill(id: String, fx: Dictionary, is_super := false) -> ActionData:
	var dir := "res://data/supers/" if is_super else "res://data/specials/"
	var a := SkillUpgrades.from_fx(load(dir + id + ".tres"), fx)
	_lift(a)
	return a


func _lift(a: ActionData) -> void:
	for part in [a, a.trail_action, a.after_zone, a.line_zone, a.companion, a.next_action]:
		if part != null:
			part.required_class = ActionData.WeaponClass.NONE
			part.requires_intelligence = 0
	if a.next_action != null:
		_lift(a.next_action)


## Fighter 0 (team 1, at the origin) holds `skill` as Special 1, or as its Super; every row of `others` is [team, x px,
## y px, health percent] (fighter 1 on). Mana is free and the Super gauge full.
func _world(skill: ActionData, others: Array, is_super := false) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	if is_super:
		player.specials = [null, null]
		player.supers = [skill]
	else:
		player.specials = [skill, null]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = (PLAYER if row[0] == 1 else DUMMY).duplicate()
		stats.team = row[0]
		stats.health_regen = false
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[1], row[2]), 4)
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	return sim


## One tick: the Skill pressed at the ticks in `presses`, aiming SOUTH then; `steer` (a Callable of the tick) gives the
## held direction on the other ticks.
func _tick(sim: CombatSim, i: int, presses: Array, is_super := false, steer := Callable()) -> void:
	var p := SimInput.new()
	var pressing := presses.has(i)
	if is_super:
		p.super_move = pressing
	else:
		p.special_1 = pressing
	if pressing:
		p.move_dir = SOUTH
	elif steer.is_valid():
		p.move_dir = steer.call(i)
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


## Runs `ticks` ticks and returns every event with its tick.
func _play(sim: CombatSim, ticks: int, is_super := false, steer := Callable(), more: Array = []) -> Array:
	var presses: Array = [0]
	presses.append_array(more)
	var out := []
	for i in ticks:
		_tick(sim, i, presses, is_super, steer)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _hits_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == target:
			out.append(int(e.damage))
	return out


func _statuses_on(events: Array, target: int, id: StringName) -> int:
	var n := 0
	for e in events:
		if e.get("type", "") == "status" and e.get("target", -1) == target and e.get("status", &"") == id:
			n += 1
	return n


func test_pierce() -> void:
	var rows := [[2, 0, 110, 100], [2, 0, 230, 100]]
	var plain := _play(_world(_skill("arcane_bolt", {}), rows), 120)
	_check(not _hits_on(plain, 1).is_empty() and _hits_on(plain, 2).is_empty(), "the plain Bolt stops at the first enemy")
	var skill := _skill("arcane_bolt", {"pierce": true})
	_check(skill.projectile.pierce and skill.projectile.once_each, "pierce is baked")
	var events := _play(_world(skill, rows), 120)
	_check(_hits_on(events, 1).size() == 1 and _hits_on(events, 2).size() == 1, "the piercing Bolt hits each enemy in its line once (%s, %s)" % [_hits_on(events, 1), _hits_on(events, 2)])
	var wave := _skill("force_push", {"pierce": true, "span": 50})
	var wave_events := _play(_world(wave, rows), 160)
	_check(not _hits_on(wave_events, 2).is_empty(), "a Force Wave reaches the enemy behind the first")


func test_end_burst() -> void:
	var rows := [[2, 0, 110, 100], [2, 70, 110, 100]]
	var plain := _play(_world(_skill("arcane_bolt", {}), rows), 120)
	_check(_hits_on(plain, 2).is_empty(), "the plain Bolt does not splash")
	var skill := _skill("arcane_bolt", {"end_burst": 100, "end_radius": 80})
	_check(skill.expire_burst_percent == 100 and skill.end_burst_radius == 80, "end_burst is baked")
	var events := _play(_world(skill, rows), 120)
	_check(not _hits_on(events, 2).is_empty(), "the Bolt bursts on the enemy beside the one it hit")
	var sh := _skill("glacier_spikes", {"end_burst": 100, "end_radius": 90})
	_check(sh.expire_burst_percent == 100, "Shatter sets the same burst on the spikes")


func test_launch_and_hunt() -> void:
	var rows := [[2, 0, 220, 100]]
	var plain := _play(_world(_skill("ember_motes", {}), rows), 260)
	_check(_hits_on(plain, 1).is_empty(), "the plain motes only circle you, so a far enemy is not hit")
	var launched := _skill("ember_motes", {"launch": true, "damage": 300})
	_check(launched.projectile.motion == ProjectileData.Motion.SEEK and not launched.projectile.familiar, "the motes become seekers")
	var events := _play(_world(launched, rows), 260)
	_check(_hits_on(events, 1).size() == 3, "the three launched motes hit the far enemy once each (%s)" % [_hits_on(events, 1)])
	var sprites := _skill("ember_motes", {"hunt": true})
	_check(sprites.projectile.familiar and sprites.projectile.familiar_look == &"wisp", "Ember Sprites are familiars")
	var sevents := _play(_world(sprites, rows), 260)
	_check(_hits_on(sevents, 1).size() >= 3, "the sprites hunt the far enemy and keep hitting it (%d)" % _hits_on(sevents, 1).size())


func test_shield_burn() -> void:
	var skill := _skill("ember_motes", {"shield_burn": true})
	_check(skill.self_buff != null and skill.self_buff.thorns_status != null and skill.self_buff.thorns_status.id == &"burning", "the Fire Shield buff sets Burning on attackers")
	var sim := _world(skill, [[2, 0, 400, 100]])
	_play(sim, 100)
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.thorns_status != null, "the caster wears it once the cast ends")
	_check(_skill("ember_motes", {}).self_buff == null, "the plain motes have no shield")


func test_guard() -> void:
	var far := [[2, 0, 300, 100]]
	var near := [[2, 0, 100, 100]]
	var plain := _play(_world(_skill("spirit_owl", {}), far), 300)
	_check(not _hits_on(plain, 1).is_empty(), "the plain owl hunts a far enemy")
	var guard := _skill("spirit_owl", {"owl_guard": 140})
	_check(_hits_on(_play(_world(guard, far), 300), 1).is_empty(), "the watchful owl leaves a far enemy alone")
	_check(not _hits_on(_play(_world(guard, near), 300), 1).is_empty(), "and dives at one that comes close")


func test_count() -> void:
	var skill := _skill("spirit_owl", {"count": 2, "count_percent": 60})
	var sim := _world(skill, [[2, 0, 300, 100]])
	var base := _world(_skill("spirit_owl", {}), [[2, 0, 300, 100]])
	_play(sim, 90)
	_play(base, 90)
	var owls := sim.projectiles.filter(func(p): return p.action.projectile.familiar)
	var one := base.projectiles.filter(func(p): return p.action.projectile.familiar)
	_check(owls.size() == 2 and one.size() == 1, "two owls instead of one (%d, %d)" % [owls.size(), one.size()])
	if owls.size() == 2 and one.size() == 1:
		_check(owls[0].damage_milli * 100 / one[0].damage_milli >= 55 and owls[0].damage_milli * 100 / one[0].damage_milli <= 70, "each at about 60%% of the damage (%d vs %d)" % [owls[0].damage_milli, one[0].damage_milli])


func test_swap_status() -> void:
	var rows := [[2, 0, 200, 100]]
	var plain := _play(_world(_skill("spirit_owl", {}), rows), 300)
	_check(_statuses_on(plain, 1, &"slowed") == 0, "the plain owl Slows nobody")
	var frost := _skill("spirit_owl", {"set_status": "slowed"})
	_check(_statuses_on(_play(_world(frost, rows), 300), 1, &"slowed") >= 1, "the Frost Owl's dives Slow")
	var ground := _skill("frost_circle", {"swap_status": "chilled"})
	_check(ground.hit_status.id == &"chilled" and ground.hit_status.move_speed_percent > load("res://data/statuses/slowed.tres").move_speed_percent, "Frozen Ground swaps the Slow for a weaker chill")
	var wyrm := _skill("apocalypse_dragon", {"swap_status": "rooted"}, true)
	_check(wyrm.hit_status.rooted, "the Frost Wyrm's bites Root")


func test_zone_long() -> void:
	var rows := [[2, 0, 200, 100]]
	var plain := _play(_world(_skill("gravity_well", {}), rows), 400)
	var skill := _skill("gravity_well", {"zone_long": 100})
	_check(skill.projectile.lifetime == 240 and skill.projectile.max_hits == 12, "twice the time and hits")
	var events := _play(_world(skill, rows), 400)
	_check(_hits_on(events, 1).size() > _hits_on(plain, 1).size(), "the longer well hits more often (%d vs %d)" % [_hits_on(events, 1).size(), _hits_on(plain, 1).size()])


func test_no_trail_and_move() -> void:
	var plain := _world(_skill("flame_stride", {}), [])
	var blink := _world(_skill("flame_stride", {"no_trail": true, "move": 100}), [])
	_play(plain, 60)
	_play(blink, 60)
	var near_plain := _world(_skill("flame_stride", {}), [[2, 500, 500, 100]])
	var near_blink := _world(_skill("flame_stride", {"no_trail": true, "move": 100}), [[2, 500, 500, 100]])
	_play(near_plain, 25)
	_play(near_blink, 25)
	_check(blink.fighters[0].pos.y > plain.fighters[0].pos.y * 18 / 10, "the Blink goes about twice as far (%s vs %s)" % [blink.fighters[0].pos, plain.fighters[0].pos])
	_check(near_blink.projectiles.is_empty() and not near_plain.projectiles.is_empty(), "and leaves no fire")


func test_trail_nodes_and_grow() -> void:
	var skill := _skill("flame_stride", {"trail_damage": 50, "trail_span": 50, "trail_seconds": 100, "trail_grow_px": 30})
	var base: ActionData = load("res://data/specials/flame_stride.tres").trail_action
	var tile := skill.trail_action
	_check(tile.damage == base.damage * 3 / 2 and tile.projectile.radius == base.projectile.radius * 3 / 2, "the trail tile is stronger and wider")
	_check(tile.projectile.lifetime == base.projectile.lifetime * 2 and tile.projectile.grow_px_per_second == 30, "lasts longer and grows")
	_check(tile.baked_tile == "trail" and base.baked_tile == "", "the tile is named for a replica")
	# Wildfire: the same tile reaches a fighter 70 px away only once it has burned a while.
	var sim := _world(skill, [[2, 70, 0, 100]])
	var p := ProjectileState.new()
	p.action = tile
	p.pos = Vector2i(0, 0)
	p.ticks_left = tile.projectile.lifetime - 1
	var young := sim.projectile_touches(p, sim.fighters[1])
	p.ticks_left = tile.projectile.lifetime - 200
	var old := sim.projectile_touches(p, sim.fighters[1])
	_check(old and not young, "the carpet spreads as it burns (%s then %s)" % [young, old])


func test_companion_at_end() -> void:
	var fx := {"companion": true, "companion_at_end": true, "companion_look": "phoenix", "companion_damage": 12, "companion_seconds": 6, "companion_status": "burning"}
	var skill := _skill("flame_stride", fx)
	_check(skill.companion != null and skill.companion.projectile.familiar and skill.companion_at_end and skill.companion.baked_tile == "companion", "the elemental is a baked familiar tile")
	var sim := _world(skill, [[2, 250, 140, 100]])
	var events := _play(sim, 140)
	var fam := sim.projectiles.filter(func(p): return p.action == skill.companion)
	_check(fam.size() == 1, "it rises where the stride ends (%d)" % fam.size())
	_check(not _hits_on(events, 1).is_empty(), "and hunts the enemy off to the side")
	_check(_play(_world(_skill("flame_stride", {}), [[2, 250, 140, 100]]), 140).filter(func(e): return e.get("type", "") == "hit").is_empty(), "the plain stride does not")


func test_chain_jump() -> void:
	var rows := [[2, 0, 120, 100], [2, 100, 120, 100], [2, 200, 120, 100], [2, 600, 120, 100]]
	var plain := _play(_world(_skill("chain_lightning", {}), rows), 200)
	_check(_hits_on(plain, 2).is_empty(), "the plain bolt hits only along its line")
	var skill := _skill("chain_lightning", {"chain_jump": 3, "chain_falloff": 25})
	var events := _play(_world(skill, rows), 200)
	var a := _hits_on(events, 1)
	var b := _hits_on(events, 2)
	var c := _hits_on(events, 3)
	_check(a.size() == 1 and b.size() == 1 and c.size() == 1, "it hits the first, then jumps to the next two (%s %s %s)" % [a, b, c])
	if a.size() == 1 and b.size() == 1 and c.size() == 1:
		_check(b[0] < a[0] and c[0] < b[0], "each weaker than the one before (%d, %d, %d)" % [a[0], b[0], c[0]])
	_check(_hits_on(events, 4).is_empty(), "an enemy too far from the last is not reached")


func test_line_zone() -> void:
	var rows := [[2, 0, 100, 100], [2, 70, 260, 100]]
	var plain := _play(_world(_skill("chain_lightning", {}), rows), 300)
	_check(_hits_on(plain, 2).is_empty(), "the plain bolt misses an enemy off its line")
	var fx := {"line_zone": 3, "line_spacing": 130, "line_seconds": 3, "line_radius": 60, "line_status": "slowed", "line_damage": 30}
	var skill := _skill("chain_lightning", fx)
	_check(skill.line_zone != null and skill.line_zone_count == 3 and skill.line_zone.baked_tile == "line", "the line zone is a baked tile")
	var events := _play(_world(skill, rows), 300)
	_check(not _hits_on(events, 2).is_empty(), "the charged line hits an enemy standing off to its side")
	_check(_statuses_on(events, 2, &"slowed") >= 1, "and Slows it")


func test_around() -> void:
	var rows := [[2, 0, 60, 100], [2, 80, 0, 100], [2, -90, -40, 100]]
	var plain := _play(_world(_skill("force_push", {}), rows), 140)
	_check(_hits_on(plain, 2).is_empty() and _hits_on(plain, 3).is_empty(), "the plain Push only reaches forward")
	var skill := _skill("force_push", {"instant": true, "around": 130, "cooldown_cut": -100})
	_check(skill.projectile == null and skill.cooldown_ticks == 720 and skill.cast_shape == ActionData.CastShape.INSTANT, "Repel: no cast bar, an area, the cooldown doubled")
	var events := _play(_world(skill, rows), 140)
	_check(not _hits_on(events, 1).is_empty() and not _hits_on(events, 2).is_empty() and not _hits_on(events, 3).is_empty(), "it hits everyone around you")


func test_wall() -> void:
	var skill := _skill("glacier_spikes", {"wall": 80, "wall_seconds": 4})
	var sim := _world(skill, [])
	var plain := _world(_skill("glacier_spikes", {}), [])
	_play(sim, 200)
	_play(plain, 200)
	_check(sim.rubble_count() == 1 and plain.rubble_count() == 0, "the spikes leave a wall (%d heaps)" % sim.rubble_count())
	for i in 300:
		_tick(sim, 1000 + i, [])
	_check(sim.rubble_count() == 0, "that crumbles after its seconds")


func test_start_burst() -> void:
	var rows := [[2, 0, 60, 100], [2, -70, -40, 100]]
	var plain := _play(_world(_skill("blink_nova", {}), rows), 60)
	_check(_hits_on(plain, 2).is_empty(), "the plain nova bursts only where you land")
	var skill := _skill("blink_nova", {"start_burst": 100})
	var events := _play(_world(skill, rows), 60)
	_check(not _hits_on(events, 2).is_empty(), "the second burst hits what stood where you left")


func test_mirror() -> void:
	var skill := _skill("blink_nova", {"mirror": 3})
	_check(skill.mirror_ticks == 180, "three seconds")
	var sim := _world(skill, [])
	_play(sim, 20)
	_check(sim.fighters[0].decoy_ticks > 0 and sim.fighters[0].decoy_pos.length() < 100 * CombatSim.UNITS_PER_PX, "an image is left where you stood")
	# A monster aims at the image, not at you: a Brigand 300 px east walks toward the image at the origin
	# while you stand far to the south.
	var sim2 := CombatSim.new(CONFIG)
	var me: FighterStats = PLAYER.duplicate()
	me.team = 1
	sim2.add_fighter(me, Vector2i(0, 400), 4)
	var foe: FighterStats = BRIGAND.duplicate()
	foe.team = 2
	sim2.add_fighter(foe, Vector2i(300, 0), 4)
	sim2.fighters[0].decoy_ticks = 120
	sim2.fighters[0].decoy_pos = Vector2i(0, 0)
	for i in 30:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		sim2.step(inputs)
	var d := sim2.fighters[1].pos
	_check(d.x < 300 * CombatSim.UNITS_PER_PX - 20 * CombatSim.UNITS_PER_PX and absi(d.y) < 150 * CombatSim.UNITS_PER_PX, "the monster walks at the image, not at you (%s)" % [d])


func test_core_status() -> void:
	var rows := [[2, 0, 200, 100], [2, 90, 200, 100]]
	var plain := _play(_world(_skill("black_hole", {}), rows), 260)
	_check(_statuses_on(plain, 1, &"rooted") == 0, "the plain hole Roots nobody")
	var skill := _skill("black_hole", {"core_radius": 45, "core_status": "rooted"})
	var events := _play(_world(skill, rows), 260)
	_check(_statuses_on(events, 1, &"rooted") >= 1, "the one at the centre is Rooted")
	# (the hole draws its victims to the centre since bug batch 6, so the one at the edge is Rooted too once it
	# is drawn in: it is Rooted later than the one that stood in the core)
	var first := func(target: int) -> int:
		for i in events.size():
			var e: Dictionary = events[i]
			if e.get("type", "") == "status" and e.get("target", -1) == target and e.get("status", &"") == &"rooted":
				return i
		return events.size()
	_check(first.call(1) < first.call(2), "the one at the edge is not, until the hole has drawn it in")


func test_drift() -> void:
	var rows := [[2, 0, 150, 100], [2, 300, 150, 100]]
	var skill := _skill("gravity_well", {"drift": 70})
	var sim := _world(skill, rows)
	_play(sim, 100)
	var well: Array = sim.projectiles.filter(func(p): return p.action == skill)
	_check(well.size() == 1, "the well is out")
	if well.size() == 1:
		_check(well[0].pos.x > 0 or well[0].pos.y > 0, "and has moved off its spot (%s)" % [well[0].pos])
	var still := _world(_skill("gravity_well", {}), rows)
	_play(still, 100)
	var s2: Array = still.projectiles
	_check(s2.size() == 1 and s2[0].pos.x == 0, "the plain well stays where it fell (%s)" % [s2[0].pos if s2.size() == 1 else "gone"])


func test_single() -> void:
	var rows := [[2, 0, 120, 100], [2, 0, 260, 100]]
	var plain := _play(_world(_skill("prism_lance", {}), rows), 200)
	_check(not _hits_on(plain, 2).is_empty(), "the plain Lance pierces")
	var skill := _skill("prism_lance", {"single": true, "damage": 100})
	var events := _play(_world(skill, rows), 200)
	_check(_hits_on(events, 2).is_empty() and not _hits_on(events, 1).is_empty(), "the Focused Ray stops at the first")
	_check(_hits_on(events, 1)[0] > _hits_on(plain, 1)[0], "and hits harder")


func test_steer() -> void:
	var fire := _skill("fire_carpet", {}, true)
	_check(fire.steer, "the Fire Carpet is steerable by its file")
	var steer := func(i: int) -> int: return EAST if i > 6 else Facing.NONE
	var ridden := _world(fire, [], true)
	_play(ridden, 60, true, steer)
	var plain_skill := _skill("fire_carpet", {}, true)
	plain_skill.steer = false
	var straight := _world(plain_skill, [], true)
	_play(straight, 60, true, steer)
	_check(ridden.fighters[0].pos.x > 100 * CombatSim.UNITS_PER_PX and straight.fighters[0].pos.x < 20 * CombatSim.UNITS_PER_PX, "the stick turns the rider (%s vs %s)" % [ridden.fighters[0].pos, straight.fighters[0].pos])


func test_ring() -> void:
	var skill := _skill("fire_carpet", {"ring": 240, "ring_seconds": 5}, true)
	var sim := _world(skill, [], true)
	_play(sim, 80, true)
	_check(sim.rubble_count() == CONFIG.ring_heaps, "a ring of heaps closes at the end of the path (%d)" % sim.rubble_count())
	var plain := _world(_skill("fire_carpet", {}, true), [], true)
	_play(plain, 80, true)
	_check(plain.rubble_count() == 0, "the plain carpet leaves none")


func test_relight() -> void:
	var motes := _skill("ember_motes", {})
	var sim := _world(motes, [[2, 0, 400, 100]])
	var tile: ActionData = load("res://data/supers/fire_carpet.tres").trail_action
	_check(tile.projectile.relightable, "the carpet's zones can be lit again")
	var p := ProjectileState.new()
	p.owner = 0
	p.action = tile
	p.action_serial = -1
	p.pos = Vector2i(0, 200)
	p.ticks_left = 150
	p.hits_left = 1
	sim.projectiles.append(p)
	for i in 120:
		_tick(sim, i, [0])
	_check(p.ticks_left > 150 and p.hits_left > 1, "a burning Special lights the carpet again (%d ticks, %d hits)" % [p.ticks_left, p.hits_left])
	var cold := _world(_skill("arcane_bolt", {}), [[2, 0, 400, 100]])
	var q := ProjectileState.new()
	q.owner = 0
	q.action = tile
	q.action_serial = -1
	q.pos = Vector2i(0, 200)
	q.ticks_left = 150
	q.hits_left = 1
	cold.projectiles.append(q)
	for i in 120:
		_tick(cold, i, [0])
	_check(q.ticks_left <= 150, "a spell that does not burn leaves it be")


func test_carry() -> void:
	var owls := _skill("owl_parliament", {}, true)
	_check(owls.carry_ticks > 0, "the Parliament carries a spell by its file")
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [_skill("arcane_bolt", {}), null]
	player.supers = [owls]
	player.infinite_specials = true
	player.team = 1
	player.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i.ZERO, 4)
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	for i in 40:
		var p := SimInput.new()
		p.super_move = i == 0
		sim.step([p] as Array[SimInput])
	var bolts_before := sim.projectiles.filter(func(q): return not q.action.projectile.familiar).size()
	for i in 90:
		var p := SimInput.new()
		p.special_1 = i == 0
		p.move_dir = SOUTH if i == 0 else Facing.NONE
		sim.step([p] as Array[SimInput])
		var bolts := sim.projectiles.filter(func(q): return not q.action.projectile.familiar).size()
		if bolts >= 3:
			break
	var bolts_now := sim.projectiles.filter(func(q): return not q.action.projectile.familiar).size()
	_check(bolts_before == 0 and bolts_now == 3, "the next Special is cast three times, by you and by each owl (%d)" % bolts_now)
	_check(sim.fighters[0].carry_ticks == 0, "once")


func test_freeze_and_shatter() -> void:
	var rows := [[2, 0, 200, 100]]
	var sim := _world(_skill("blizzard", {}, true), rows, true)
	var events := _play(sim, 330, true)
	var freezes := events.filter(func(e): return e.get("type", "") == "freeze")
	_check(freezes.size() == 1, "whoever stayed three seconds freezes once (%d)" % freezes.size())
	_check(_statuses_on(events, 1, &"rooted") >= 1, "and is Rooted")
	var hits := _hits_on(events, 1)
	_check(hits.size() >= 2 and hits[-1] >= hits[0] * 2, "then shatters for a big hit at the end (%s)" % [hits])
	var empty := _world(_skill("blizzard", {}, true), [[2, 600, 0, 100]], true)
	_check(_play(empty, 330, true).filter(func(e): return e.get("type", "") == "freeze").is_empty(), "an enemy outside never freezes")


func test_hail() -> void:
	var skill := _skill("blizzard", {"hail": 60, "hail_interval": 30, "hail_radius": 70}, true)
	var rows := [[2, 0, 200, 100]]
	var events := _play(_world(skill, rows, true), 250, true)
	var plain := _play(_world(_skill("blizzard", {}, true), rows, true), 250, true)
	var stones := events.filter(func(e): return e.get("type", "") == "burst")
	var none := plain.filter(func(e): return e.get("type", "") == "burst")
	_check(stones.size() >= 3 and none.is_empty(), "stones fall in the storm (%d, plain %d)" % [stones.size(), none.size()])
	_check(_hits_on(events, 1).size() > _hits_on(plain, 1).size(), "and hit")


func test_companion_at_spawn() -> void:
	var fx := {"companion": true, "companion_look": "wisp", "companion_damage": 14, "companion_seconds": 5, "companion_radius": 30, "companion_speed": 140, "companion_status": "slowed"}
	var skill := _skill("blizzard", fx, true)
	var sim := _world(skill, [[2, 0, 200, 100]], true)
	_play(sim, 40, true)
	var golem := sim.projectiles.filter(func(p): return p.action == skill.companion)
	_check(golem.size() == 1, "the golem forms with the storm (%d)" % golem.size())
	if golem.size() == 1:
		_check(absi(golem[0].pos.y - 200 * CombatSim.UNITS_PER_PX) < 100 * CombatSim.UNITS_PER_PX, "in its eye (%s)" % [golem[0].pos])


func test_sweep() -> void:
	var beam := _skill("hyperbeam", {}, true)
	_check(beam.sweep_ticks > 0 and beam.trail_action != null and beam.recovery >= 60, "the beam is swept by its file")
	var steer := func(i: int) -> int: return EAST if i > 22 else Facing.NONE
	var sim := _world(beam, [], true)
	var seen := {}
	for i in 90:
		_tick(sim, i, [0], true, steer)
		for p in sim.projectiles:
			seen[p.facing] = true
	_check(seen.size() >= 2, "holding a direction turns the beam while it fires (%s)" % [seen.keys()])
	var fixed := _skill("hyperbeam", {}, true)
	fixed.sweep_ticks = 0
	var sim2 := _world(fixed, [], true)
	var seen2 := {}
	for i in 90:
		_tick(sim2, i, [0], true, steer)
		for p in sim2.projectiles:
			seen2[p.facing] = true
	_check(seen2.size() == 1, "and not without it")


func test_split() -> void:
	var rows := [[2, 0, 150, 100]]
	var skill := _skill("hyperbeam", {"split": 40}, true)
	var sim := _world(skill, rows, true)
	var kids := 0
	for i in 70:
		_tick(sim, i, [0], true)
		kids = maxi(kids, sim.projectiles.filter(func(p): return p.child).size())
	_check(kids == 2, "an enemy hit splits two thinner beams off (%d)" % kids)
	var plain := _world(_skill("hyperbeam", {}, true), rows, true)
	var none := 0
	for i in 70:
		_tick(plain, i, [0], true)
		none = maxi(none, plain.projectiles.filter(func(p): return p.child).size())
	_check(none == 0, "the plain beam splits nothing")


func test_twin() -> void:
	var skill := _skill("hyperbeam", {"twin": 220, "twin_percent": 60}, true)
	var sim := _world(skill, [], true)
	var base := _world(_skill("hyperbeam", {}, true), [], true)
	var most := 0
	var most_base := 0
	for i in 40:
		_tick(sim, i, [0], true)
		_tick(base, i, [0], true)
		most = maxi(most, sim.projectiles.size())
		most_base = maxi(most_base, base.projectiles.size())
	_check(most == most_base + 1, "a second beam from the image (%d vs %d)" % [most, most_base])


func test_dive() -> void:
	var skill := _skill("apocalypse_dragon", {"dive": true, "damage": 300}, true)
	_check(skill.projectile.rain_count == 7 and skill.projectile.burst_radius > 0 and not skill.projectile.familiar, "the dragon dives as a rain of bursts")
	var rows := [[2, 0, 150, 100]]
	var events := _play(_world(skill, rows, true), 120, true)
	var plain := _play(_world(_skill("apocalypse_dragon", {}, true), rows, true), 120, true)
	_check(not _hits_on(events, 1).is_empty(), "a strike falls on the enemy")
	if not _hits_on(events, 1).is_empty() and not _hits_on(plain, 1).is_empty():
		_check(_hits_on(events, 1)[0] > _hits_on(plain, 1)[0], "harder than a bite")


func test_steered_dragon() -> void:
	var dragon := _skill("apocalypse_dragon", {}, true)
	_check(dragon.projectile.steered, "the dragon can be ridden by its file")
	var steer := func(i: int) -> int: return EAST if i > 30 else Facing.NONE
	var sim := _world(dragon, [], true)
	_play(sim, 140, true, steer)
	var d := sim.projectiles.filter(func(p): return p.action == dragon)
	_check(d.size() == 1 and d[0].pos.x > 200 * CombatSim.UNITS_PER_PX, "held east, it flies east (%s)" % [d[0].pos if d.size() == 1 else "gone"])


func test_familiar_cap() -> void:
	var court := _skill("owl_parliament", {"count": 4, "count_percent": 50}, true)
	var sim := _world(court, [[2, 0, 300, 100]], true)
	_play(sim, 60, true)
	var owls := sim.projectiles.filter(func(p): return p.action.projectile.familiar and p.ticks_left > 1)
	_check(owls.size() == 4, "four owls stay out, not two (%d)" % owls.size())


func test_rebuilt_from_baked_fx() -> void:
	var fx := {"companion": true, "companion_at_end": true, "line_zone": 2, "trail_damage": 20, "pierce": true, "swap_status": "rooted"}
	var a := SkillUpgrades.from_fx(load("res://data/specials/flame_stride.tres"), fx)
	var b := SkillUpgrades.from_fx(load(a.baked_from), a.baked_fx)
	_check(b.companion != null and b.companion_at_end and b.line_zone != null and b.trail_action.damage == a.trail_action.damage, "a replica rebuilds the same Skill")
	_check(a.companion.baked_tile == "companion" and a.line_zone.baked_tile == "line" and a.trail_action.baked_tile == "trail", "every made tile is named")
	var rebuilt = StateCodec.fill(StateCodec._encode(a.companion, "action"), null, null)
	_check(rebuilt is ActionData and rebuilt.projectile != null and rebuilt.projectile.familiar, "the companion tile survives the state codec")


func test_runs_are_deterministic() -> void:
	var rows := [[2, 0, 150, 100], [2, 90, 180, 100]]
	var skill := _skill("blizzard", {"hail": 60}, true)
	var a := _world(skill, rows, true)
	var b := _world(skill, rows, true)
	_play(a, 200, true)
	_play(b, 200, true)
	_check(a.snapshot() == b.snapshot(), "two runs of a hail storm end the same")


## Every hand-built Wizard tree bakes without error and each capstone changes its Skill.
func test_every_tree_applies() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_pools.json"))
	var paths: Array = pools.wizard.special + ["res://data/supers/fire_carpet.tres", "res://data/supers/owl_parliament.tres",
		"res://data/supers/blizzard.tres", "res://data/supers/hyperbeam.tres", "res://data/supers/apocalypse_dragon.tres"]
	for path in paths:
		var skill: ActionData = load(path)
		_check(SkillUpgrades.has_tree(skill), "%s has a tree" % path)
		var caps := SkillUpgrades.capstones(skill)
		_check(caps.size() == 3, "%s has three capstones (%d)" % [path, caps.size()])
		_check(SkillUpgrades.default_capstone(skill) != "", "%s names a default capstone" % path)
		for n in caps:
			var baked := SkillUpgrades.from_fx(skill, n.fx)
			var plain := SkillUpgrades.from_fx(skill, {})
			_check(var_to_str(_fingerprint(baked)) != var_to_str(_fingerprint(plain)), "%s: capstone %s changes the Skill" % [path, n.id])


func _fingerprint(a: ActionData) -> Array:
	var out := [a.startup, a.damage, a.mana_cost, a.cooldown_ticks, a.cast_shape, a.area_radius, a.move_distance, a.push_distance,
		a.shots, a.chain_jump, a.expire_burst_percent, a.start_burst_percent, a.mirror_ticks, a.ring_px, a.hail_percent, a.split_percent,
		a.twin_px, a.charges, a.land_burst_percent, a.line_zone != null, a.companion != null, a.trail_action != null,
		a.self_buff != null and a.self_buff.thorns_status != null, a.self_buff.id if a.self_buff != null else &"", a.hit_status.id if a.hit_status != null else &""]
	if a.trail_action != null and a.trail_action.projectile != null:
		out.append([a.trail_action.damage, a.trail_action.projectile.radius, a.trail_action.projectile.lifetime, a.trail_action.projectile.grow_px_per_second])
	if a.projectile != null:
		var p := a.projectile
		out.append([p.motion, p.familiar, p.pierce, p.once_each, p.max_hits, p.lifetime, p.radius, p.orbit_count, p.seek_range, p.drift,
			p.core_radius, p.rubble_px, p.rain_count, p.burst_radius, p.speed, p.familiar_look])
	else:
		out.append("none")
	return out
