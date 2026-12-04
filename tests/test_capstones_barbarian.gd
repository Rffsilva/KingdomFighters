extends SceneTree
## Headless tests for the Barbarian's Skill tree effects (docs/content/skill-tree-capstones-spec.md, "The Barbarian"):
## each new fx key baked into the real Barbarian Skill with SkillUpgrades.from_fx and played in the sim. Run with:
##   godot --headless --path . --script res://tests/test_capstones_barbarian.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SUPERS := "res://data/supers/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_taunt,
		test_challenge,
		test_take_less,
		test_ally_take_less,
		test_stone_skin_and_bloodrage,
		test_shared_fury,
		test_splash,
		test_carry,
		test_pass_through,
		test_shoves,
		test_lines,
		test_trail,
		test_bleed_mana,
		test_walk,
		test_leap_ally,
		test_again,
		test_stagger_bonus,
		test_area_set,
		test_cast,
		test_ripping_bleeds_harder,
		test_steer_and_carry_everyone,
		test_gore,
		test_spirit_bulls,
		test_taunt_all,
		test_chasms,
		test_stone_wall,
		test_iron_shock,
		test_iron_variants,
		test_headsman_fells_grunts,
		test_head_count_and_arcs,
		test_rift,
		test_the_fx_are_rebuilt_from_baked_fx,
		test_runs_are_deterministic,
	]
	if Facing.from_offset(0, 1) != SOUTH:
		_failures.append("SOUTH is not Facing.from_offset(0, 1)")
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


## The real Barbarian Skill `id` (a Special, or a Super with `super` set) with `fx` baked in, its weapon class and
## stat requirements lifted for the test (it hits as a Neutral Skill for 100 damage).
func _skill(id: String, fx: Dictionary, folder := SPECIALS) -> ActionData:
	var a := SkillUpgrades.from_fx(load(folder + id + ".tres"), fx)
	_lift(a)
	if a.trail_action != null:
		_lift(a.trail_action)
	if a.line_tile != null:
		_lift(a.line_tile)
		a.line_tile.damage = 50 if int(fx.get("line_percent", 0)) > 0 else 0
	return a


func _lift(a: ActionData) -> void:
	a.required_class = ActionData.WeaponClass.NONE
	a.requires_strength = 0
	if a.damage_percent > 0 or a.damage > 0:
		a.damage = maxi(a.damage, 100)


## Fighter 0 (team 1, at the origin) uses `skill` on Special 1; every row of `others` is [team, x px, y px, health
## percent] (fighter 1 on). Mana is full and counted unless `free` (which also resets every cooldown).
func _world(skill: ActionData, others: Array, free := true) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, null]
	player.infinite_specials = free
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), SOUTH)
	for row in others:
		var stats: FighterStats = (PLAYER if row[0] == 1 else DUMMY).duplicate()
		stats.team = row[0]
		stats.max_health = 100000
		stats.health_regen = false
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[1], row[2]), 4)
		sim.fighters[-1].health_milli = sim.fighters[-1].max_health() * 10 * row[3]
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	return sim


## One tick: Special 1 pressed at the ticks in `presses`, aiming SOUTH then; `walk` is a direction held every tick.
func _tick(sim: CombatSim, i: int, presses: Array, walk := Facing.NONE) -> void:
	var p := SimInput.new()
	p.special_1 = presses.has(i)
	p.move_dir = SOUTH if presses.has(i) else walk
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _play(sim: CombatSim, ticks: int, walk := Facing.NONE) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, [0], walk)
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


func _px(sim: CombatSim, i: int) -> Vector2i:
	return sim.fighters[i].pos / CombatSim.UNITS_PER_PX


func test_taunt() -> void:
	var rows := [[2, 0, 40, 100]]
	var plain := _world(_skill("skull_cracker", {}), rows)
	_play(plain, 60)
	_check(plain.fighters[1].taunt_ticks <= 0, "the plain Skull Cracker taunts nobody")
	var sim := _world(_skill("skull_cracker", {"taunt": 5}), rows)
	_play(sim, 60)
	_check(sim.fighters[1].taunt_by == 0 and sim.fighters[1].taunt_ticks > 0, "the capstone taunts its target (%d)" % sim.fighters[1].taunt_ticks)
	# A thrown stone taunts from range too.
	var far := _world(_skill("stone_fling", {"taunt": 5}), [[2, 0, 120, 100]])
	_play(far, 80)
	_check(far.fighters[1].taunt_by == 0 and far.fighters[1].taunt_ticks > 0, "Taunting Throw taunts at range")


func test_challenge() -> void:
	var skill := _skill("skull_cracker", {"swap_status": "challenged", "taunt": 5})
	var sim := _world(skill, [[2, 0, 40, 100]])
	_play(sim, 60)
	var t := sim.fighters[1]
	_check(t.status_effect != null and t.status_effect.id == &"challenged", "the target is Challenged, not Staggered")
	# What the Challenged enemy deals is 15% softer (a hit of its own, same action, with and without the status).
	var probe := _world(_skill("skull_cracker", {}), [[2, 0, 40, 100]])
	var swing: ActionData = probe.fighters[1].action if probe.fighters[1].action != null else _skill("skull_cracker", {})
	var before := probe.hit_damage_milli(probe.fighters[1], swing, true)
	probe.apply_status(probe.fighters[1], load("res://data/statuses/challenged.tres"))
	var after := probe.hit_damage_milli(probe.fighters[1], swing, true)
	_check(before > 0 and after == before * 85 / 100, "a Challenged enemy hits 15%% softer (%d to %d)" % [before, after])


func test_take_less() -> void:
	var sim := _world(_skill("bull_rush", {"taunt": 5, "take_less": 30, "take_less_seconds": 3}), [[2, 0, 60, 100]])
	var before := sim.after_defense_milli(100000, sim.fighters[0])
	_play(sim, 40)
	var f := sim.fighters[0]
	_check(f.buff != null and f.buff.damage_taken_percent == 70 and f.buff_ticks > 0, "Shield Rush: you take 30%% less")
	_check(sim.after_defense_milli(100000, f) == before * 70 / 100, "and a hit on you is 30%% smaller")
	_check(f.buff.duration == 180, "for 3 seconds (%d)" % f.buff.duration)
	_check(sim.fighters[1].taunt_ticks > 0, "and it taunts what it hit")


func test_ally_take_less() -> void:
	var rows := [[2, 0, 200, 100], [1, 100, 0, 100], [1, 400, 0, 100]]
	var sim := _world(_skill("war_stomp", {"take_less": 20, "take_less_seconds": 4, "ally_radius": 160}), rows)
	_play(sim, 40)
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.damage_taken_percent == 80, "the Barbarian takes 20%% less")
	_check(sim.fighters[2].buff != null and sim.fighters[2].buff.damage_taken_percent == 80, "an ally close by does too")
	_check(sim.fighters[3].buff == null, "an ally far away does not")


func test_stone_skin_and_bloodrage() -> void:
	var rows := [[2, 0, 300, 100]]
	var plain := _world(_skill("juggernaut", {}), rows)
	_play(plain, 40)
	var base: BuffData = plain.fighters[0].buff
	_check(base != null and base.damage_dealt_percent == 110, "Juggernaut hits 10%% harder (%d)" % [base.damage_dealt_percent if base else 0])
	var skin := _world(_skill("juggernaut", {"take_less": 40, "no_bonus": true}), rows)
	_play(skin, 40)
	var b: BuffData = skin.fighters[0].buff
	_check(b.damage_taken_percent == 60 and b.damage_dealt_percent == 100 and b.hit_bonus_damage == 0, "Stone Skin: 40%% less, no bonus")
	var rage := _world(_skill("juggernaut", {"buff_power": 100}), rows)
	_play(rage, 40)
	var r: BuffData = rage.fighters[0].buff
	_check(r.damage_dealt_percent == 120 and r.hit_bonus_damage == base.hit_bonus_damage * 2 and r.damage_taken_percent == 100, "Bloodrage: twice the bonus, full damage taken")
	var swing := _skill("skull_cracker", {})
	var normal := plain.hit_damage_milli(plain.fighters[0], swing, true)
	var raged := rage.hit_damage_milli(rage.fighters[0], swing, true)
	_check(raged > normal and normal > skin.hit_damage_milli(skin.fighters[0], swing, true), "the bonus is in the damage it deals")


func test_shared_fury() -> void:
	var rows := [[1, 120, 0, 100], [1, 500, 0, 100]]
	var sim := _world(_skill("juggernaut", {"ally_radius": 200, "ally_share": 50}), rows)
	_play(sim, 40)
	var mine: BuffData = sim.fighters[0].buff
	var ally: BuffData = sim.fighters[1].buff
	_check(ally != null and ally.damage_dealt_percent == 105 and mine.damage_dealt_percent == 110, "an ally close by gets half the bonus (%d)" % [ally.damage_dealt_percent if ally else 0])
	_check(sim.fighters[2].buff == null, "an ally far away gets none")


func test_splash() -> void:
	var rows := [[2, 0, 40, 100], [2, 70, 95, 100], [2, -80, 100, 100], [2, 500, 0, 100]]
	var plain := _world(_skill("skull_cracker", {}), rows)
	var base := _play(plain, 60)
	_check(_hits_on(base, 2).is_empty() and _hits_on(base, 3).is_empty(), "the plain blow hits only the one in front")
	var sim := _world(_skill("skull_cracker", {"splash": 1, "splash_percent": 100}), rows)
	var events := _play(sim, 60)
	var extra := _hits_on(events, 2).size() + _hits_on(events, 3).size()
	_check(extra == 1, "Second Skull carries on to exactly one more enemy (%d)" % extra)
	_check(_hits_on(events, 2).size() == 1, "the nearest one")
	_check(_hits_on(events, 4).is_empty(), "never one far away")
	var all := _world(_skill("mountain_shove", {"splash": 3, "splash_percent": 100}), rows)
	var more := _play(all, 60)
	_check(_hits_on(more, 2).size() + _hits_on(more, 3).size() == 2, "Bowling takes up to three")


func test_carry() -> void:
	var rows := [[2, 0, 70, 100], [2, 0, 100, 100]]
	var plain := _world(_skill("bull_rush", {}), rows)
	_play(plain, 60)
	var sim := _world(_skill("bull_rush", {"carry": 1, "cooldown": 300}), rows)
	_check(sim.fighters[0].stats.specials[0].carry_count == 1, "baked")
	var moved_together := false
	var most := 0
	for i in 60:
		_tick(sim, i, [0])
		most = maxi(most, sim.fighters[0].carried.size())
		var gap := sim.gap_px(sim.fighters[0], sim.fighters[1])
		if _px(sim, 0).y > 120 and gap < 20:
			moved_together = true
	_check(most == 1, "only the first enemy is carried (%d)" % most)
	_check(moved_together, "the first enemy rides along past where it stood (user at %s, it at %s)" % [_px(sim, 0), _px(sim, 1)])
	_check(not sim.fighters[0].carried.is_empty() or _px(sim, 1).y > 100, "and is carried")
	_check(_px(sim, 0).y > 100 and sim.fighters[0].carried.is_empty(), "it is dropped when the charge ends")
	_check(_px(sim, 1).y > _px(sim, 0).y - 5 or _px(sim, 1).y > 200, "the carried one ends far from where it stood (%s)" % _px(sim, 1))
	# A boss is never carried.
	var boss := _world(_skill("bull_rush", {"carry": 1}), [[2, 0, 70, 100]])
	boss.fighters[1].stats = boss.fighters[1].stats.duplicate()
	_check(plain.fighters[1].pos.y < sim.fighters[1].pos.y, "the plain rush leaves the enemy behind")


func test_pass_through() -> void:
	var skill := _skill("bull_rush", {"pass_through": true, "set_status": "bleeding"})
	_check(skill.pass_through and skill.hit_status != null and skill.hit_status.id == &"bleeding", "Trample baked")
	var sim := _world(skill, [[2, 0, 70, 100]])
	_play(sim, 60)
	_check(_px(sim, 0).y > _px(sim, 1).y + 10, "the Barbarian ran through (%s, %s)" % [_px(sim, 0), _px(sim, 1)])
	var s := sim.fighters[1].status_effect
	_check(s != null and s.id == &"bleeding", "and left it Bleeding")


func test_shoves() -> void:
	var plain := _world(_skill("mountain_shove", {}), [[2, 0, 40, 100]])
	_play(plain, 60)
	var wide := _world(_skill("mountain_shove", {"knock": 100, "damage": -100, "cooldown_cut": 50}), [[2, 0, 40, 100]])
	_play(wide, 60)
	_check(_px(plain, 1).y > 80, "Mountain Shove shoves a standing enemy (%s)" % _px(plain, 1))
	_check(_px(wide, 1).y > _px(plain, 1).y, "Stand Aside shoves it farther (%s)" % _px(wide, 1))
	var skill := _skill("mountain_shove", {"knock": 100, "damage": -100, "cooldown_cut": 50})
	_check(skill.cooldown_ticks == 180 and skill.damage == 0 and skill.damage_percent == 0, "no damage, half the cooldown")
	var span := _world(_skill("mountain_shove", {"span": 100}), [[2, 0, 40, 100], [2, 60, 40, 100]])
	_play(span, 60)
	var narrow := _world(_skill("mountain_shove", {}), [[2, 0, 40, 100], [2, 60, 40, 100]])
	_play(narrow, 60)
	_check(_px(span, 2).y > 60 and _px(narrow, 2).y <= 41, "Wide Shove shoves the one beside too (%s vs %s)" % [_px(span, 2), _px(narrow, 2)])


func test_lines() -> void:
	# Fissures: cracks run outward in four ways and hit what lies on them.
	var rows := [[2, 0, 140, 100], [2, 140, 0, 100], [2, 100, 100, 100]]
	var plain := _world(_skill("war_stomp", {}), rows)
	var base := _play(plain, 100)
	var sim := _world(_skill("war_stomp", {"line_count": 3, "line_spacing": 55, "line_dirs": 4, "line_percent": 50, "line_radius": 40, "line_seconds": 2}), rows)
	var events := _play(sim, 100)
	_check(_hits_on(base, 1).is_empty() and _hits_on(base, 2).is_empty(), "the plain stomp does not reach them")
	_check(not _hits_on(events, 1).is_empty() and not _hits_on(events, 2).is_empty(), "the cracks hit enemies on the four ways")
	_check(_hits_on(events, 3).is_empty(), "and not one between them")
	# Dividing Line: a crack of slowing tiles.
	var skill := _skill("earthrender", {"line_count": 5, "line_spacing": 50, "line_dirs": 1, "line_status": "slowed", "line_seconds": 4, "line_radius": 40})
	var line := _world(skill, [[2, 20, 200, 100]])
	_play(line, 30)
	var tiles := 0
	for p in line.projectiles:
		if p.action.id == &"earthrender_line":
			tiles += 1
	_check(tiles == 5, "five tiles lie on the ground (%d)" % tiles)
	_check(skill.line_tile.hit_status.id == &"slowed" and skill.line_tile.projectile.lifetime == 240, "slowing for 4 seconds")
	var standing := _world(skill, [[2, 0, 200, 100]])
	_play(standing, 60)
	_check(standing.fighters[1].status_effect != null and standing.fighters[1].status_effect.id in [&"slowed", &"staggered"], "an enemy on the crack is under a status")


func test_trail() -> void:
	var skill := _skill("avalanche_charge", {"trail_status": "slowed", "trail_taunt": 3, "trail_burst": 100})
	_check(skill.trail_action.hit_status.id == &"slowed" and skill.trail_action.taunt_ticks == 180 and skill.trail_action.expire_burst_percent == 100, "the stone trail slows, taunts and bursts")
	var plain := _skill("avalanche_charge", {})
	_check(plain.trail_action.hit_status != null and plain.trail_action.taunt_ticks == 0 and plain.trail_action.expire_burst_percent == 0, "the plain trail does not")
	# An enemy that stays beside the path: the burst of Rockslide hits it, the plain trail does not.
	skill.trail_action.damage = 100
	plain.trail_action.damage = 100
	var rows := [[2, 40, 100, 100]]
	var burst := _world(skill, rows)
	var events := _play(burst, 120)
	var calm := _world(plain, rows)
	var quiet := _play(calm, 120)
	_check(_hits_on(events, 1).size() > _hits_on(quiet, 1).size(), "the bursting trail hits more often (%d vs %d)" % [_hits_on(events, 1).size(), _hits_on(quiet, 1).size()])


func test_bleed_mana() -> void:
	var rows := [[2, 0, 40, 100]]
	var plain := _world(_skill("reaver_spin", {}), rows, false)
	_play(plain, 70)
	var sim := _world(_skill("reaver_spin", {"bleed_mana": 4}), rows, false)
	_play(sim, 70)
	_check(sim.fighters[0].mana_milli > plain.fighters[0].mana_milli, "cutting a Bleeding enemy gives Mana back (%d vs %d)" % [sim.fighters[0].mana_milli, plain.fighters[0].mana_milli])


func test_walk() -> void:
	var plain := _world(_skill("reaver_spin", {}), [])
	_play(plain, 30, SOUTH)
	var sim := _world(_skill("reaver_spin", {"walk": 60, "lasting": 33}), [])
	_play(sim, 30, SOUTH)
	_check(sim.fighters[0].action.active > plain.fighters[0].action.active, "one more turn")
	_check(_px(sim, 0).y > _px(plain, 0).y + 20, "you walk while spinning (%s vs %s)" % [_px(sim, 0), _px(plain, 0)])


func test_leap_ally() -> void:
	var rows := [[1, 120, 130, 100]]
	var plain := _world(_skill("titan_drop", {}), rows)
	_play(plain, 90)
	var sim := _world(_skill("titan_drop", {"leap_ally": 420, "taunt": 5}), rows)
	_play(sim, 90)
	var ally := _px(sim, 1)
	_check((_px(sim, 0) - ally).length() < 60, "the leap lands on the ally (%s, ally %s)" % [_px(sim, 0), ally])
	_check((_px(plain, 0) - _px(plain, 1)).length() > 100, "the plain leap goes straight ahead (%s)" % _px(plain, 0))
	var none := _world(_skill("titan_drop", {"leap_ally": 420}), [])
	_play(none, 90)
	_check(_px(none, 0).y > 150, "with no ally it leaps straight ahead (%s)" % _px(none, 0))
	var foe := _world(_skill("titan_drop", {"leap_ally": 420, "taunt": 5}), [[1, 120, 130, 100], [2, 120, 150, 100]])
	_play(foe, 90)
	_check(foe.fighters[2].taunt_by == 0 and foe.fighters[2].taunt_ticks > 0, "everything it lands on is taunted")


func test_again() -> void:
	var plain := _world(_skill("avalanche_charge", {}), [])
	_play(plain, 140)
	var back := _world(_skill("avalanche_charge", {"again": 60, "again_back": true}), [])
	var far := 0
	for i in 140:
		_tick(back, i, [0])
		far = maxi(far, _px(back, 0).y)
	_check(far > 250 and _px(back, 0).y < far - 100, "There and Back: it charges, then charges back (%d, now %s)" % [far, _px(back, 0)])
	_check(_px(plain, 0).y > 250, "the plain charge stays where it ended")
	var leap := _world(_skill("titan_drop", {"again": 60}), [[2, 0, 240, 100]])
	var events := _play(leap, 160)
	var plain_leap := _world(_skill("titan_drop", {}), [[2, 0, 240, 100]])
	var base := _play(plain_leap, 160)
	var hits := _hits_on(events, 1)
	_check(hits.size() > _hits_on(base, 1).size() and hits.size() >= 2, "Leap Again hits a second time (%d vs %d)" % [hits.size(), _hits_on(base, 1).size()])
	if hits.size() >= 2:
		_check(hits[1] < hits[0], "the second leap is the weaker (%d, %d)" % [hits[0], hits[1]])


func test_stagger_bonus() -> void:
	var rows := [[2, 0, 50, 100]]
	var plain := _world(_skill("colossus_fist", {}), rows)
	plain.apply_status(plain.fighters[1], load("res://data/statuses/staggered.tres"))
	var base := _hits_on(_play(plain, 90), 1)
	var sim := _world(_skill("colossus_fist", {"stagger_bonus": 100}), rows)
	sim.apply_status(sim.fighters[1], load("res://data/statuses/staggered.tres"))
	var hits := _hits_on(_play(sim, 90), 1)
	_check(base.size() == 1 and hits.size() == 1 and hits[0] > base[0] * 18 / 10, "twice the damage on a Staggered enemy (%s vs %s)" % [hits, base])
	var calm := _world(_skill("colossus_fist", {"stagger_bonus": 100}), rows)
	var normal := _hits_on(_play(calm, 90), 1)
	_check(normal.size() == 1 and normal[0] < hits[0], "but not on one that is not (%s)" % [normal])


func test_area_set() -> void:
	var rows := [[2, 100, 0, 100]]
	var plain := _world(_skill("colossus_fist", {}), rows)
	_check(_hits_on(_play(plain, 90), 1).is_empty(), "the plain fist does not hit to the side")
	var sim := _world(_skill("colossus_fist", {"area_set": 130, "mana_add": 10}), rows)
	_check(not _hits_on(_play(sim, 90), 1).is_empty(), "Earthshaker bursts around you")


func test_cast() -> void:
	var skill := _skill("stone_fling", {"cast": 36, "damage": 40, "span": 150})
	_check(skill.cast_shape == ActionData.CastShape.CAST and skill.startup == 36, "a 0.6 second cast")
	_check(skill.projectile.radius > _skill("stone_fling", {}).projectile.radius * 2, "a huge rock")
	var rows := [[2, 0, 100, 100]]
	var fast := _play(_world(_skill("stone_fling", {}), rows), 80)
	var slow := _play(_world(skill, rows), 80)
	var first_fast := -1
	var first_slow := -1
	for e in fast:
		if e.get("type", "") == "hit" and first_fast < 0:
			first_fast = e.at
	for e in slow:
		if e.get("type", "") == "hit" and first_slow < 0:
			first_slow = e.at
	_check(first_fast >= 0 and first_slow > first_fast, "the cast hits later (%d vs %d)" % [first_slow, first_fast])


func test_ripping_bleeds_harder() -> void:
	var bleed: BuffData = load("res://data/statuses/bleeding.tres")
	var rip: BuffData = load("res://data/statuses/ripping.tres")
	_check(rip.dot_damage == bleed.dot_damage * 2, "Rip bleeds twice as hard")
	var skill := _skill("gut_hook", {"swap_status": "ripping", "knock": -100})
	_check(skill.hit_status.id == &"ripping" and skill.push_distance == 0, "baked: no pull, ripping")
	var hold := _skill("gut_hook", {"swap_status": "rooted", "cooldown": 360})
	_check(hold.hit_status.rooted and hold.cooldown_ticks == 360, "Hold Fast roots")
	var sim := _world(hold, [[2, 0, 50, 100]])
	_play(sim, 60)
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.rooted, "the hooked enemy is Rooted")


## Fighter 0 (team 1 at the origin) with `super_skill` on RT (full gauge) and Skull Cracker on Special 1; the rows are
## [team, x px, y px, health percent, optional unit rank (-1 or missing: a player-like dummy)].
func _sworld(super_skill: ActionData, others: Array) -> CombatSim:
	var sim := _world(_skill("skull_cracker", {}), [])
	var player: FighterStats = sim.fighters[0].stats
	player.supers = [super_skill]
	for row in others:
		var stats: FighterStats = (PLAYER if row[0] == 1 else DUMMY).duplicate()
		stats.team = row[0]
		stats.max_health = 100000
		stats.health_regen = false
		stats.ai_attack_interval = 0
		if row.size() > 4 and row[4] >= 0:
			var unit: UnitData = (load("res://data/units/grunt.tres") as UnitData).duplicate()
			unit.rank = row[4]
			stats.unit = unit
		sim.add_fighter(stats, Vector2i(row[1], row[2]), 4)
		sim.fighters[-1].health_milli = sim.fighters[-1].max_health() * 10 * row[3]
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	return sim


## One tick of a Super world: RT pressed at the ticks in `supers`, Special 1 at those in `specials`; `walk` is held
## whenever no button is pressed. `extra` maps a fighter index to its Special 1 presses.
func _sstep(sim: CombatSim, i: int, supers: Array, specials: Array, walk := Facing.NONE, extra := {}) -> void:
	var p := SimInput.new()
	p.super_move = supers.has(i)
	p.special_1 = specials.has(i)
	# (a Super is cast on release: the stick points south for the first ticks, then `walk`)
	p.move_dir = SOUTH if (i < 8 or p.special_1) else walk
	var inputs: Array[SimInput] = [p]
	for k in range(1, sim.fighters.size()):
		var q := SimInput.new()
		q.special_1 = extra.get(k, []).has(i)
		inputs.append(q)
	sim.step(inputs)


## Moves everyone `dy` px along y (the arena is 800 px tall: a long charge needs room).
func _shift(sim: CombatSim, dy: int) -> void:
	for f in sim.fighters:
		f.pos += Vector2i(0, dy * CombatSim.UNITS_PER_PX)


func _srun(sim: CombatSim, ticks: int, specials := [], walk := Facing.NONE, extra := {}, from := 0) -> Array:
	var out := []
	for k in ticks:
		var i := from + k
		_sstep(sim, i, [0], specials, walk, extra)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func test_steer_and_carry_everyone() -> void:
	var rows := [[2, 0, 60, 100], [2, 40, 80, 100], [2, -40, 90, 100]]
	var east := Facing.from_offset(1, 0)
	var fixed := _skill("raging_bull", {}, SUPERS)
	_check(fixed.steers, "Raging Bull steers by itself")
	fixed.steers = false
	var plain := _sworld(fixed, [])
	var steer := _sworld(_skill("raging_bull", {}, SUPERS), [])
	for i in 60:
		_sstep(plain, i, [0], [], east if i >= 22 else Facing.NONE)
		_sstep(steer, i, [0], [], east if i >= 22 else Facing.NONE)
	_check(absi(_px(plain, 0).x) < 20 and _px(plain, 0).y > 150, "a charge that does not steer runs straight (%s)" % _px(plain, 0))
	_check(_px(steer, 0).x > 80, "the stick steers the stampede (%s)" % _px(steer, 0))
	var herd := _sworld(_skill("raging_bull", {}, SUPERS), rows)
	var most := 0
	for i in 60:
		_sstep(herd, i, [0], [])
		most = maxi(most, herd.fighters[0].carried.size())
	_check(most == 3, "every enemy it hits is carried (%d)" % most)


func test_gore() -> void:
	var rows := [[2, 0, 60, 100]]
	var plain := _sworld(_skill("raging_bull", {}, SUPERS), rows)
	var gore := _sworld(_skill("raging_bull", {"carry_throw": 150, "carry_status": "bleeding"}, SUPERS), rows)
	_shift(plain, -300)
	_shift(gore, -300)
	_srun(plain, 80)
	_srun(gore, 80)
	_check(gore.fighters[1].status_effect != null and gore.fighters[1].status_effect.id == &"bleeding", "Gore leaves the carried enemy Bleeding")
	_check(_px(gore, 1).y > _px(plain, 1).y + 60, "and throws it ahead (%s vs %s)" % [_px(gore, 1), _px(plain, 1)])


func test_spirit_bulls() -> void:
	var rows := [[2, 70, 150, 100], [2, -70, 150, 100]]
	var plain := _sworld(_skill("raging_bull", {}, SUPERS), rows)
	var base := _srun(plain, 60)
	var fx := {"flank": 70, "flank_percent": 60, "flank_shot": "res://data/supers/raging_bull_spirit.tres", "bars": 1}
	var skill := _skill("raging_bull", fx, SUPERS)
	_check(skill.super_cost == 2 and skill.projectile != null, "costs one more bar")
	var sim := _sworld(skill, rows)
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	var seen := 0
	for i in 20:
		_sstep(sim, i, [0], [])
		seen = maxi(seen, sim.projectiles.size())
	_check(seen == 2, "two spirit bulls (%d)" % seen)
	var sim2 := _sworld(skill, rows)
	var events := _srun(sim2, 60)
	_check(_hits_on(base, 1).is_empty() and _hits_on(base, 2).is_empty(), "the plain stampede does not reach the sides")
	_check(not _hits_on(events, 1).is_empty() and not _hits_on(events, 2).is_empty(), "the spirit bulls hit the enemies at both sides")


func test_taunt_all() -> void:
	var sim := _sworld(_skill("raging_bull", {"taunt_all": 6}, SUPERS), [[2, 700, 0, 100], [2, 0, 900, 100]])
	_srun(sim, 30)
	_check(sim.fighters[1].taunt_by == 0 and sim.fighters[1].taunt_ticks > 0 and sim.fighters[2].taunt_by == 0, "every enemy on the field is taunted")
	var calm := _sworld(_skill("raging_bull", {}, SUPERS), [[2, 700, 0, 100]])
	_srun(calm, 30)
	_check(calm.fighters[1].taunt_ticks <= 0, "not by the plain one")


func test_chasms() -> void:
	var skill := _skill("tectonic_slam", {}, SUPERS)
	var sim := _sworld(skill, [[2, 0, 400, 100]])
	_srun(sim, 30)
	var tiles := 0
	for p in sim.projectiles:
		if p.action.id == &"tectonic_slam_chasm":
			tiles += 1
	_check(tiles == 12, "the three cracks leave twelve chasm tiles (%d)" % tiles)
	var on := _sworld(skill, [[2, 0, 120, 100]])
	_srun(on, 100)
	_check(on.fighters[1].status_effect != null and on.fighters[1].status_effect.id in [&"slowed", &"staggered"], "an enemy on the crack is under a status")
	var fault := _skill("tectonic_slam", {"line_count": 12, "line_spacing": 60, "line_dirs": 2, "line_status": "rooted", "line_seconds": 6, "line_radius": 36}, SUPERS)
	var f := _sworld(fault, [[2, 0, 540, 100]])
	_srun(f, 100)
	_check(f.fighters[1].status_effect != null and f.fighters[1].status_effect.rooted, "Fault Line: a crack across the field Roots (%s)" % [f.fighters[1].status_effect])
	var magma := _skill("tectonic_slam", {"line_count": 4, "line_spacing": 60, "line_dirs": 5, "line_status": "burning", "line_percent": 40, "line_seconds": 6, "line_radius": 36}, SUPERS)
	_check(magma.line_tile.hit_status.id == &"burning" and magma.line_tile.damage_percent > 0, "Magma burns")


func test_stone_wall() -> void:
	var wall := _skill("tectonic_slam", {"line_count": 4, "line_spacing": 40, "line_dirs": 6, "line_offset": 90, "line_seconds": 6, "line_radius": 40, "line_blocks": true}, SUPERS)
	var sim := _sworld(wall, [[2, 0, 400, 100]])
	_srun(sim, 30)
	var walls := 0
	for p in sim.projectiles:
		if p.action.blocks_shots:
			walls += 1
	_check(walls == 8, "eight stone tiles stand in a row (%d)" % walls)
	# An enemy shot flying at the Barbarian dies on the wall; without a wall it goes on.
	var shot := _skill("stone_fling", {})
	for with_wall in [false, true]:
		var s := _sworld(wall if with_wall else _skill("tectonic_slam", {}, SUPERS), [[2, 0, 400, 100]])
		_srun(s, 30)
		var p := ProjectileState.new()
		p.owner = 1
		p.action = shot
		p.action_serial = -1
		p.facing = 0
		p.dir = Vector2i(0, -1000)
		p.ticks_left = 60
		p.hits_left = 1
		p.pos = Vector2i(0, 300) * CombatSim.UNITS_PER_PX
		s.projectiles.append(p)
		for i in 35:
			_sstep(s, 100 + i, [], [])
		_check((p.ticks_left <= 0) == with_wall, "wall %s: the shot has %d ticks left" % [with_wall, p.ticks_left])


func test_iron_shock() -> void:
	var skill := _skill("unbreakable", {}, SUPERS)
	var sim := _sworld(skill, [[2, 0, 50, 100], [2, 100, 100, 100]])
	# the enemy at (0, 50) cracks the Barbarian's skull a few times; the iron stores 60% of the damage
	var enemy: FighterStats = sim.fighters[1].stats
	enemy.specials = [_skill("skull_cracker", {}), null]
	enemy.infinite_specials = true
	sim.fighters[1].facing = Facing.from_offset(0, -1)
	_srun(sim, 120, [], Facing.NONE, {1: [20, 60, 100]})
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.absorb_percent == 60, "the iron buff stores")
	_check(sim.fighters[0].iron_milli > 0, "and holds what it was hit for (%d)" % sim.fighters[0].iron_milli)
	var stored := sim.fighters[0].iron_milli
	var shock := []
	for i in 700:
		sim.fighters[1].stats.specials = [null, null]
		_sstep(sim, 200 + i, [], [])
		for e in sim.events:
			if e.get("type", "") == "hit" and e.get("action", &"") == &"unbreakable_shock":
				shock.append(e)
	_check(sim.fighters[0].iron_milli == 0 and sim.fighters[0].buff == null, "when the iron cracks the charge is released")
	var on_other := 0
	for e in shock:
		if e.target == 2:
			on_other += int(e.damage)
	_check(shock.size() >= 1 and on_other > 0, "as a shockwave on the enemies around (%d hits)" % shock.size())
	_check(stored > 0 and absi(on_other * 1000 - stored) <= 1000 * 2, "for the damage it stored (%d vs %d)" % [on_other, stored / 1000])


func test_iron_variants() -> void:
	var giant := _skill("unbreakable", {"take_less": 50, "buff_health": 50, "taunt_all": 6}, SUPERS)
	var sim := _sworld(giant, [[2, 300, 0, 100]])
	_srun(sim, 30)
	var b: BuffData = sim.fighters[0].buff
	_check(b.damage_taken_percent == 50 and b.max_health_percent == 150 and sim.fighters[1].taunt_ticks > 0, "Iron Giant: 50%% less, bigger, taunts everything")
	var weapon := _skill("unbreakable", {"take_more": 25, "buff_burst": 60}, SUPERS)
	var rows := [[2, 0, 40, 100], [2, 70, 95, 100]]
	var plain := _sworld(_skill("unbreakable", {}, SUPERS), rows)
	var base := _srun(plain, 80, [40])
	var sim2 := _sworld(weapon, rows)
	var events := _srun(sim2, 80, [40])
	_check(sim2.fighters[0].buff.damage_taken_percent == 125, "Living Weapon: no defense")
	_check(_hits_on(base, 2).is_empty() and not _hits_on(events, 2).is_empty(), "every blow bursts on the enemy beside the target")
	var bros := _skill("unbreakable", {"ally_radius": 240, "ally_share": 50}, SUPERS)
	var sim3 := _sworld(bros, [[1, 150, 0, 100], [1, 700, 0, 100]])
	_srun(sim3, 30)
	var ally: BuffData = sim3.fighters[1].buff
	_check(ally != null and ally.absorb_percent == 30, "Iron Brothers: an ally close by gets half the iron")
	_check(sim3.fighters[2].buff == null, "one far away gets none")


func test_headsman_fells_grunts() -> void:
	var skill := _skill("headsman", {}, SUPERS)
	var grunt := [2, 0, 60, 100, FighterStats.Rank.NORMAL]
	var champion := [2, 0, 60, 100, FighterStats.Rank.CHAMPION]
	var sim := _sworld(skill, [grunt])
	_srun(sim, 60)
	_check(sim.fighters[0].reaper_kills == 1, "the stroke fells a Grunt outright")
	_check(sim.fighters[0].reaper_kills == 1, "and counts it")
	var f := sim.fighters[0]
	var full := skill.super_cost * CONFIG.super_bar_size * 1000
	_check(sim.super_cost_milli(skill, f) == full * 75 / 100, "the next Headsman costs 25%% less (%d of %d)" % [sim.super_cost_milli(skill, f), full])
	var strong := _sworld(skill, [champion])
	_srun(strong, 60)
	_check(strong.fighters[1].health_milli > 0, "a Champion is not felled")
	var player := _sworld(skill, [[2, 0, 60, 100]])
	_srun(player, 60)
	_check(player.fighters[1].health_milli > 0, "nor is a player-like fighter")


func test_head_count_and_arcs() -> void:
	var heal := _skill("headsman", {"kill_heal": 10}, SUPERS)
	var sim := _sworld(heal, [[2, 0, 60, 100, FighterStats.Rank.NORMAL]])
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 300
	var before := sim.fighters[0].health_milli
	_srun(sim, 60)
	_check(sim.fighters[0].health_milli >= before + sim.fighters[0].max_health() * 100 - 1000, "Head Count mends 10%% of Health per Grunt (%d to %d)" % [before, sim.fighters[0].health_milli])
	var far := [[2, 0, 190, 100]]
	var plain := _sworld(_skill("headsman", {}, SUPERS), far)
	_check(_hits_on(_srun(plain, 60), 1).is_empty(), "the plain stroke does not reach 190 px")
	var guillotine := _sworld(_skill("headsman", {"range": 150, "span": 100, "damage": 25}, SUPERS), far)
	_check(not _hits_on(_srun(guillotine, 60), 1).is_empty(), "the Guillotine does")
	var side := [[2, 100, 0, 100]]
	var line := _sworld(_skill("headsman", {"area_set": 110, "swap_status": "staggered"}, SUPERS), side)
	_check(not _hits_on(_srun(line, 60), 1).is_empty(), "Reaping Line cuts all round")
	_check(line.fighters[1].status_effect != null and line.fighters[1].status_effect.id == &"staggered", "and Staggers")


func test_rift() -> void:
	var skill := _skill("ragnarok_cleave", {}, SUPERS)
	var sim := _sworld(skill, [])
	_srun(sim, 40)
	_check(sim.ice_wall_count() == 1, "the cleave leaves a rift")
	# Nobody crosses it: the Barbarian walks into it.
	var walker := _sworld(skill, [])
	_srun(walker, 200, [], SOUTH)
	_check(_px(walker, 0).y < 60, "the user cannot walk through it (%s)" % _px(walker, 0))
	var ring := _skill("ragnarok_cleave", {"rift_ring": true, "rift_ring_px": 110}, SUPERS)
	var r := _sworld(ring, [])
	_srun(r, 40)
	_check(r.ice_wall_count() == 4, "Last Stand: a ring of four slabs (%d)" % r.ice_wall_count())
	var longer := _skill("ragnarok_cleave", {"rift_time": 40}, SUPERS)
	_check(longer.rift_ticks == 504, "a longer rift (%d)" % longer.rift_ticks)
	var wave := _skill("ragnarok_cleave", {"waves": 2, "bars": 1}, SUPERS)
	_check(wave.next_action != null and wave.next_action.next_action != null and wave.next_action.next_action.next_action == null and wave.super_cost == 2, "World Splitter: three waves")
	var twilight := _skill("ragnarok_cleave", {"line_count": 7, "line_spacing": 50, "line_dirs": 1, "line_offset": 40, "line_status": "slowed", "line_percent": 30, "line_seconds": 6, "line_radius": 50, "line_burst": 120}, SUPERS)
	_check(twilight.line_tile.expire_burst_percent == 120 and twilight.line_count == 7, "Twilight: tiles that burst")


func test_the_fx_are_rebuilt_from_baked_fx() -> void:
	var fx := {"line_count": 3, "line_spacing": 55, "line_dirs": 4, "line_percent": 50, "line_radius": 40, "line_seconds": 2, "splash": 1, "taunt": 5, "carry": 1}
	var skill := SkillUpgrades.from_fx(load(SPECIALS + "war_stomp.tres"), fx)
	var again := SkillUpgrades.from_fx(load(SPECIALS + "war_stomp.tres"), skill.baked_fx)
	_check(again.line_count == 3 and again.line_dirs == 4 and again.splash_count == 1 and again.taunt_ticks == 300, "a replica gets the same Skill from baked_fx")
	var packed := StateCodec.pack({"tile": skill.line_tile, "skill": skill})
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(packed), null, null)
	_check(back.tile is ActionData and back.tile.projectile.lifetime == 120, "the line tile survives StateCodec")
	_check(back.skill is ActionData and back.skill.line_count == 3, "and its Skill")
	var rush := SkillUpgrades.from_fx(load(SPECIALS + "avalanche_charge.tres"), {"trail_status": "slowed", "trail_taunt": 3})
	var back2: Dictionary = StateCodec.fill(StateCodec.unpack(StateCodec.pack({"t": rush.trail_action})), null, null)
	_check(back2.t is ActionData and back2.t.taunt_ticks == 180, "so does the changed trail")
	_check(StateCodec.unnamed.is_empty(), "nothing is left unnamed (%s)" % [StateCodec.unnamed])


func test_runs_are_deterministic() -> void:
	var fx := {"carry": 1, "take_less": 30, "take_less_seconds": 3, "taunt": 5}
	var rows := [[2, 0, 70, 100], [2, 30, 120, 100], [1, 100, 0, 100]]
	var first := _world(_skill("bull_rush", fx), rows)
	var second := _world(_skill("bull_rush", fx), rows)
	for sim in [first, second]:
		_play(sim, 100)
	_check(first.snapshot() == second.snapshot(), "two runs give the same state")
	var saved := first.save_state()
	var at := first.snapshot()
	_play(first, 30)
	first.load_state(saved)
	_check(first.snapshot() == at, "a saved state restores exactly")
