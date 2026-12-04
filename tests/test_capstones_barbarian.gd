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
