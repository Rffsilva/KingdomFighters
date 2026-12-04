extends SceneTree
## Headless tests for the Monk's two-part hybrid Skills (Lotus Hook, Moonlit Fang, Bell Vault, Tethered Flash) and for
## the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md, "Monk"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_monk.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const WRAPS: WeaponData = preload("res://data/weapons/dawnfist_wraps/dawnfist_wraps.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SUPERS := "res://data/supers/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""
var _gauge := false


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_has_its_own_stat,
		test_part2_requirements_count,
		test_part2_damage_node_grows_both,
		test_lotus_hook,
		test_moonlit_fang,
		test_bell_vault,
		test_tethered_flash,
		test_runs_are_deterministic,
		test_every_special_has_three_capstones_and_a_default,
		test_lotus_hook_capstones,
		test_temple_bell_capstones,
		test_chain_sash_capstones,
		test_saffron_ember_capstones,
		test_moon_fang_capstones,
		test_bell_vault_capstones,
		test_incense_trail_capstones,
		test_storm_lotus_capstones,
		test_harvest_moon_capstones,
		test_heavens_tether_capstones,
		test_tethered_flash_capstones,
		test_thousand_prayers_capstones,
		test_every_super_has_three_capstones_and_a_default,
		test_moon_reaver,
		test_temple_of_dawn,
		test_heavens_thunder,
		test_black_moon,
		test_samsara,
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


func _skill(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)


func _super(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SUPERS + id + ".tres"), fx)


## Fighter 0 (team 1, at the origin, a Monk with the Dawnfist Wraps) uses `skill` on Special 1 (or, a Super, on the
## gauge) with the given Precision and Spirit; every row of `others` is [team, x px, y px, health percent] (fighter 1
## on): team 1 an ally, team 2 a dummy. Real stat rules, Mana full, health 50%.
func _world(skill: ActionData, others: Array, dex_points := 80, spirit_points := 80) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	_gauge = skill.is_gauge_move
	player.weapon = WRAPS
	if _gauge:
		player.supers = [skill]
	else:
		player.specials = [skill, null]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.dexterity = dex_points
	player.spirit = spirit_points
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = (PLAYER if row[0] == 1 else DUMMY).duplicate()
		stats.team = row[0]
		stats.health_regen = false
		stats.ai_attack_interval = 0
		if row[0] != 1:
			stats.max_health = 5000
		sim.add_fighter(stats, Vector2i(row[1], row[2]), 4)
		sim.fighters[-1].health_milli = sim.fighters[-1].max_health() * 10 * row[3]
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	sim.fighters[0].super_milli = 3 * CONFIG.super_bar_size * 1000
	return sim


func _tick(sim: CombatSim, i: int, aim := SOUTH) -> void:
	var p := SimInput.new()
	if _gauge:
		p.super_move = i == 0
	else:
		p.special_1 = i == 0
	p.move_dir = aim if i == 0 else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _play(sim: CombatSim, ticks: int, aim := SOUTH) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, aim)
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


func _sum(a: Array) -> int:
	var n := 0
	for v in a:
		n += int(v)
	return n


## The damage (milli) of one hit of `a` with the given stats.
func _damage(a: ActionData, dex_points: int, spirit_points: int) -> int:
	var sim := _world(a, [], dex_points, spirit_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


func test_part2_has_its_own_stat() -> void:
	for id in ["crane_hook", "moon_fang", "scythe_vault", "crescent_moon_flash"]:
		var two := _skill(id)
		_check(two.part2 != null, "%s has a second part" % id)
		var base := _damage(two, 40, 40)
		_check(_damage(two, 100, 40) > base, "%s: Precision grows the first part" % id)
		_check(_damage(two, 40, 100) > base, "%s: Spirit grows the second part" % id)
		var pure := two.duplicate()
		pure.part2 = null
		_check(_damage(pure, 40, 100) == _damage(pure, 40, 40), "%s: without the second part Spirit adds nothing" % id)
		var alone: ActionData = two.part2.duplicate()
		alone.is_special = true
		alone.cast_shape = pure.cast_shape
		alone.startup = pure.startup
		var sum := _damage(pure, 40, 40) + _damage(alone, 40, 40)
		_check(absi(sum - base) <= 2, "%s: the two parts add up exactly (%d vs %d)" % [id, sum, base])


func test_part2_requirements_count() -> void:
	for id in ["crane_hook", "moon_fang", "scythe_vault", "crescent_moon_flash"]:
		var two: ActionData = load(SPECIALS + id + ".tres")
		var names := []
		for pair in two.requirements():
			names.append(pair[0])
		_check(names.has("Prec") and names.has("Spirit"), "%s asks Precision and Spirit (%s)" % [id, names])
		var weak: FighterStats = PLAYER.duplicate()
		weak.dexterity = 100
		weak.spirit = 0
		_check(not two.requirements_met(weak), "%s: no Spirit: not met" % id)
		weak.spirit = 100
		_check(two.requirements_met(weak), "%s: both stats: met" % id)


func test_part2_damage_node_grows_both() -> void:
	var plain := _skill("crane_hook")
	var more := _skill("crane_hook", {"damage": 50})
	_check(more.damage_percent > plain.damage_percent, "the first part grows")
	_check(more.part2.damage > plain.part2.damage, "the second part grows")
	_check(load(SPECIALS + "crane_hook_lightning.tres").damage == plain.part2.damage, "the shared resource is untouched")


func test_lotus_hook() -> void:
	var a := _skill("crane_hook")
	var sim := _world(a, [[2, 0, 80, 100], [2, 40, 90, 100]])
	var y0 := sim.fighters[1].pos.y
	var events := _play(sim, 60)
	_check(_hits_on(events, 1).size() == 1, "the hook hits the first enemy once (%s)" % [_hits_on(events, 1)])
	_check(_hits_on(events, 2).is_empty(), "and only one enemy")
	_check(sim.fighters[1].pos.y < y0, "the hooked enemy is pulled in")
	_check(sim.fighters[1].mark_ticks > 0, "and Marked")


func test_moonlit_fang() -> void:
	var a := _skill("moon_fang")
	_check(a.after_zone != null and a.after_zone.projectile.heal_pulse > 0, "the line stays as a mending light")
	var sim := _world(a, [[2, 0, 160, 100], [1, 0, 150, 50]])
	var before := sim.fighters[2].health_milli
	var events := _play(sim, 160)
	_check(not _hits_on(events, 1).is_empty(), "the crescent cuts the enemy")
	_check(sim.fighters[2].health_milli > before, "the light mends the ally")


func test_bell_vault() -> void:
	var a := _skill("scythe_vault")
	_check(a.after_zone_at_end and a.after_zone != null, "a bell rings where you land")
	var sim := _world(a, [[2, 0, 175, 100], [1, 40, 150, 50]])
	var before := sim.fighters[2].health_milli
	var events := _play(sim, 140)
	_check(not _hits_on(events, 1).is_empty(), "the vault slices the enemy")
	_check(sim.fighters[2].health_milli > before, "the bell mends an ally near the landing")


func test_tethered_flash() -> void:
	var a := _skill("crescent_moon_flash")
	_check(a.mark_heal_percent > 0, "the crescents put the Mark of Life")
	var sim := _world(a, [[2, 0, 80, 100]])
	var events := _play(sim, 60)
	_check(_hits_on(events, 1).size() >= 3, "three crescents (%s)" % [_hits_on(events, 1)])
	_check(sim.fighters[1].mark_heal_percent > 0 and sim.fighters[1].mark_ticks > 0, "the enemy bears the Mark of Life")


func test_runs_are_deterministic() -> void:
	for id in ["crane_hook", "moon_fang", "scythe_vault", "crescent_moon_flash"]:
		var one := _world(_skill(id), [[2, 0, 90, 100], [1, 0, 150, 50]])
		var two := _world(_skill(id), [[2, 0, 90, 100], [1, 0, 150, 50]])
		_play(one, 120)
		_play(two, 120)
		_check(one.snapshot() == two.snapshot(), "%s: two runs end in the same state" % id)


## The real Skill `id` with the capstone `cap` of its tree baked in (the fx come from the tree, so a node that does
## nothing fails here).
func _cap(id: String, cap: String, super_kind := false) -> ActionData:
	var base: ActionData = load((SUPERS if super_kind else SPECIALS) + id + ".tres")
	return SkillUpgrades.bake(base, [cap])


func _health(sim: CombatSim, i: int) -> int:
	return sim.fighters[i].health_milli


func _status_of(sim: CombatSim, i: int) -> String:
	var t := sim.fighters[i]
	return str(t.status_effect.id) if t.status_effect != null and t.status_ticks > 0 else ""


func _lost(sim: CombatSim, i: int) -> int:
	return sim.fighters[i].max_health() * 1000 - _health(sim, i)


func test_every_special_has_three_capstones_and_a_default() -> void:
	for id in ["crane_hook", "temple_bell", "chain_sash", "saffron_ember", "moon_fang", "scythe_vault", "incense_trail",
			"storm_lotus", "harvest_moon", "heavens_tether", "crescent_moon_flash", "thousand_prayers"]:
		var s: ActionData = load(SPECIALS + id + ".tres")
		_check(SkillUpgrades.has_tree(s), "%s has a tree" % id)
		var caps := SkillUpgrades.capstones(s)
		_check(caps.size() == 3, "%s has 3 capstones" % id)
		_check(SkillUpgrades.default_capstone(s) != "", "%s has a default capstone" % id)
		var ranks := 0
		for n in SkillUpgrades.nodes(s):
			if not SkillUpgrades.is_capstone(n):
				ranks += int(n.ranks)
		_check(ranks == 10, "%s: 10 plain ranks (%d)" % [id, ranks])
	var styles_ids := []
	for st in SkillUpgrades.styles("monk"):
		styles_ids.append(str(st.id))
	_check(styles_ids == ["reaper", "abbot", "wheel"], "the Monk's styles (%s)" % [styles_ids])


func test_lotus_hook_capstones() -> void:
	var rows := [[2, 0, 80, 100], [2, 8, 90, 100], [2, -8, 90, 100]]
	var reap := _cap("crane_hook", "reaping_hook")
	_check(reap.part2 == null and reap.max_targets == 3, "Reaping Hook: no lightning, three targets")
	var sim := _world(reap, rows)
	_play(sim, 60)
	_check(_lost(sim, 2) > 0 and _lost(sim, 3) > 0, "Reaping Hook hooks more than one")
	var base := _world(_skill("crane_hook"), rows)
	_play(base, 60)
	_check(_lost(base, 2) == 0 or _lost(base, 3) == 0, "the plain hook takes one")
	var thunder := _cap("crane_hook", "thunder_hook")
	_check(thunder.cooldown_ticks == 360, "Thunder Hook: 6 s cooldown")
	sim = _world(thunder, [[2, 0, 80, 100], [2, 60, 90, 100]])
	_play(sim, 60)
	_check(_status_of(sim, 2) == "staggered", "the lightning Staggers the enemy near the hooked one (%s)" % _status_of(sim, 2))
	var plain := _world(_skill("crane_hook"), [[2, 0, 80, 100], [2, 60, 90, 100]])
	_play(plain, 60)
	_check(_status_of(plain, 2) == "", "and the plain hook does not")
	sim = _world(_cap("crane_hook", "hook_of_life"), [[2, 0, 80, 100]])
	_play(sim, 60)
	_check(sim.fighters[1].mark_heal_percent == 30 and sim.fighters[1].mark_ticks > 0, "Hook of Life: the Mark of Life")


func test_temple_bell_capstones() -> void:
	var base := _skill("temple_bell")
	var great := _cap("temple_bell", "great_bell")
	_check(great.area_radius == base.area_radius * 2 and great.mana_cost == base.mana_cost + 5, "Great Bell: twice as wide, 5 Mana")
	var sim := _world(great, [[2, 90, 0, 100]])
	_play(sim, 40)
	_check(_lost(sim, 1) > 0, "the wide ring reaches an enemy 90 px away")
	sim = _world(base, [[2, 90, 0, 100]])
	_play(sim, 40)
	_check(_lost(sim, 1) == 0, "the plain ring does not")
	sim = _world(_cap("temple_bell", "bell_party"), [[1, 40, 0, 50]])
	var before := _health(sim, 1)
	_play(sim, 40)
	_check(_health(sim, 1) > before, "Bell for the Party mends the ally in the ring")
	sim = _world(base, [[1, 40, 0, 50]])
	_play(sim, 40)
	_check(_health(sim, 1) == before, "the plain bell does not")
	var toll := _cap("temple_bell", "tolling_bell")
	sim = _world(toll, [[2, 50, 0, 100], [1, 30, 0, 50]])
	_play(sim, 30)
	_check(sim.fighters[0].mnk_mode == 3 and sim.fighters[0].mnk_ticks > 0, "Tolling Bell opens its window")
	sim.fighters[1].pos = sim.fighters[0].pos + Vector2i(40, 0) * CombatSim.UNITS_PER_PX
	sim.fighters[2].pos = sim.fighters[0].pos + Vector2i(-30, 0) * CombatSim.UNITS_PER_PX
	var enemy := _lost(sim, 1)
	var ally := _health(sim, 2)
	MonkRules.on_mark(sim, sim.fighters[0], 0, sim.fighters[1])
	_check(_lost(sim, 1) > enemy and _health(sim, 2) > ally, "a Mark rings the bell again: it hits and mends")


func _rooted(a: ActionData, rows: Array) -> CombatSim:
	var sim := _world(a, rows)
	_play(sim, 24)
	return sim


func test_chain_sash_capstones() -> void:
	var base := _skill("chain_sash")
	var s0 := _rooted(base, [[2, 0, 100, 100]])
	var s1 := _rooted(_cap("chain_sash", "long_sash"), [[2, 0, 100, 100]])
	_check(s1.fighters[1].status_ticks > s0.fighters[1].status_ticks, "Long Sash: a longer Root")
	_check(_cap("chain_sash", "long_sash").cooldown_ticks == base.cooldown_ticks + 120, "and 2 s more cooldown")
	var rows := [[2, 0, 60, 100], [2, 0, 120, 100]]
	var sweep := _rooted(_cap("chain_sash", "sash_sweep"), rows)
	var one := _rooted(base, rows)
	_check(_status_of(sweep, 1) == "rooted" and _status_of(sweep, 2) == "rooted", "Sash Sweep wraps both enemies in front")
	_check(_status_of(one, 2) == "", "the plain sash wraps one")
	var prayer := _rooted(_cap("chain_sash", "prayer_sash"), [[2, 0, 100, 100]])
	_check(prayer.fighters[1].mark_heal_percent == 30, "Prayer Sash: the Mark of Life")


func test_saffron_ember_capstones() -> void:
	var line := _cap("saffron_ember", "ember_line")
	_check(line.after_zone != null, "Ember Line leaves ground")
	var sim := _world(line, [[2, 0, 120, 100], [2, 60, 140, 100]])
	_play(sim, 240)
	_check(_lost(sim, 2) > 0, "an enemy off the flame's path burns on the ground")
	sim = _world(_skill("saffron_ember"), [[2, 0, 120, 100], [2, 60, 140, 100]])
	_play(sim, 240)
	_check(_lost(sim, 2) == 0, "and not without it")
	var candle := _world(_cap("saffron_ember", "candle"), [[1, 150, 0, 40], [2, 0, 300, 100]])
	var before := _health(candle, 1)
	_play(candle, 300)
	_check(_health(candle, 1) > before, "Candle mends the wounded ally")
	var off := _cap("saffron_ember", "offering")
	sim = _world(off, [[2, 0, 120, 100]])
	_play(sim, 80)
	_check(sim.fighters[0].mnk_mode == 1, "Offering opens its window")
	sim.apply_status(sim.fighters[1], load("res://data/statuses/burning.tres"))
	var hp := _health(sim, 0)
	MonkRules.after_hit(sim, sim.fighters[0], 0, sim.fighters[1], 1, off, 1000, {})
	_check(_health(sim, 0) == hp + 3000, "a hit on a Burning enemy mends 3 Health")


func test_moon_fang_capstones() -> void:
	var black := _cap("moon_fang", "black_fang")
	_check(black.part2 == null and black.after_zone == null, "Black Fang: no light")
	var far := [[2, 0, 400, 100]]
	var sim := _world(black, far)
	_play(sim, 120)
	_check(_lost(sim, 1) > 0, "the crescent reaches 400 px")
	sim = _world(_skill("moon_fang"), far)
	_play(sim, 120)
	_check(_lost(sim, 1) == 0, "the plain one does not")
	var long := _cap("moon_fang", "path_of_light")
	_check(long.after_zone.projectile.lifetime == _skill("moon_fang").after_zone.projectile.lifetime * 2, "Path of Light: twice as long")
	var rows := [[2, 0, 150, 100], [1, 30, 0, 50]]
	var rise := _world(_cap("moon_fang", "rising_moon"), rows)
	var plain := _world(_skill("moon_fang"), rows)
	_play(rise, 90)
	_play(plain, 90)
	_check(rise.fighters[1].mark_heal_percent == 20, "Rising Moon: the Mark of Life")
	_check(_health(rise, 2) > _health(plain, 2), "each cut mends the ally near you")


func test_bell_vault_capstones() -> void:
	var reap := _cap("scythe_vault", "reapers_vault")
	_check(reap.after_zone == null and reap.land_burst_percent == 80, "Reaper's Vault: no bell, a second slice")
	var side := [[2, 100, 175, 100]]
	var sim := _world(reap, side)
	_play(sim, 80)
	_check(_lost(sim, 1) > 0, "the landing slice hits an enemy beside the landing")
	var plain_v := _world(_skill("scythe_vault"), side)
	_play(plain_v, 80)
	_check(_lost(sim, 1) > _lost(plain_v, 1), "the plain vault does less")
	var rows := [[1, 40, 175, 30]]
	var plain := _world(_skill("scythe_vault"), rows)
	var sanct := _world(_cap("scythe_vault", "sanctuary_bell"), rows)
	_play(plain, 140)
	_play(sanct, 140)
	_check(_health(sanct, 1) > _health(plain, 1), "Sanctuary Bell mends more")
	var heaven := _world(_cap("scythe_vault", "vault_of_heaven"), rows)
	_play(heaven, 150)
	var b := heaven.fighters[1].buff
	_check(b != null and b.mnk_marked_more_percent == 25, "Vault of Heaven puts its blessing on the ally in the ring")
	var marked := _world(_skill("scythe_vault"), [[2, 0, 30, 100]])
	var t := marked.fighters[1]
	marked.fighters[0].buff = b
	var none := MonkRules.more_percent(marked.fighters[0], t)
	marked.mark(t, 10, 100)
	_check(MonkRules.more_percent(marked.fighters[0], t) == 25 and none == 0, "the blessing hits a Marked enemy 25% harder")


func test_incense_trail_capstones() -> void:
	var wide := _cap("incense_trail", "wide_circle")
	_check(wide.move_distance == _skill("incense_trail").move_distance * 2, "Wide Circle: twice the circle")
	var rows := [[1, 0, 150, 40]]
	var plain := _world(_skill("incense_trail"), rows)
	var carried := _world(_cap("incense_trail", "carried_incense"), rows)
	_play(plain, 400)
	_play(carried, 400)
	_check(_health(carried, 1) > _health(plain, 1), "Carried Incense mends an ally standing by you")
	var smoke := _cap("incense_trail", "smoke_and_steel")
	var sim := _world(smoke, [[1, 0, 150, 40], [2, 0, 300, 100]])
	_play(sim, 30)
	_check(sim.fighters[0].mnk_mode == 2, "Smoke and Steel opens its window")
	var hp := _health(sim, 1)
	MonkRules.after_hit(sim, sim.fighters[0], 0, sim.fighters[2], 2, smoke, 1000, {})
	_check(_health(sim, 1) == hp + 3000, "a cut mends the ally near you 3 Health")


func test_storm_lotus_capstones() -> void:
	var rows := [[2, 0, 200, 100], [2, 60, 220, 100]]
	var chain := _world(_cap("storm_lotus", "lotus_chain"), rows)
	var plain := _world(_skill("storm_lotus"), rows)
	_play(chain, 160)
	_play(plain, 160)
	_check(_lost(chain, 2) > _lost(plain, 2), "Lotus Chain jumps to another enemy")
	var clear := _world(_cap("storm_lotus", "clear_sky"), rows)
	_play(clear, 160)
	_check(_status_of(clear, 1) == "" and _status_of(plain, 1) == "staggered", "Clear Sky: no Stagger")
	_check(_lost(clear, 1) > _lost(plain, 1), "and more damage")
	var judge := _world(_cap("storm_lotus", "judging_bolt"), [[2, 0, 200, 100]])
	var base := _world(_skill("storm_lotus"), [[2, 0, 200, 100]])
	judge.mark(judge.fighters[1], 10, 600)
	base.mark(base.fighters[1], 10, 600)
	_play(judge, 160)
	_play(base, 160)
	_check(_lost(judge, 1) > _lost(base, 1) * 3 / 2, "Judging Bolt strikes twice on a Marked enemy (%d vs %d)" % [_lost(judge, 1), _lost(base, 1)])


func test_harvest_moon_capstones() -> void:
	var wide := _cap("harvest_moon", "wide_harvest")
	_check(wide.area_radius == _skill("harvest_moon").area_radius * 2, "Wide Harvest: twice the circle")
	var sim := _world(wide, [[2, 140, 0, 100]])
	_play(sim, 40)
	_check(_lost(sim, 1) > 0, "it reaches an enemy 140 px away")
	var gentle := _cap("harvest_moon", "gentle_harvest")
	_check(gentle.push_distance == 0 and gentle.heal > 0, "Gentle Harvest: no drag, a heal")
	sim = _world(gentle, [[1, 40, 0, 50]])
	var before := _health(sim, 1)
	_play(sim, 40)
	_check(_health(sim, 1) > before, "it mends the ally in the circle")
	var full := _cap("harvest_moon", "full_moon")
	var base := _skill("harvest_moon")
	_check(full.mark_heal_percent == base.mark_heal_percent * 2 and full.mark_frames == base.mark_frames * 2, "Full Moon: twice as long, twice as much")


func test_heavens_tether_capstones() -> void:
	var ally := [[1, 300, 0, 40]]
	var sim := _world(_cap("heavens_tether", "tether_ally"), ally)
	_play(sim, 140)
	_check(sim.fighters[1].pos.x < 200 * CombatSim.UNITS_PER_PX, "Tether an Ally pulls the ally to you")
	var plain := _world(_skill("heavens_tether"), ally)
	_play(plain, 140)
	_check(plain.fighters[1].pos.x == 300 * CombatSim.UNITS_PER_PX, "the plain one does not")
	var leash := _cap("heavens_tether", "short_leash")
	_check(leash.cooldown_ticks == 540, "Short Leash: 9 s cooldown")
	sim = _world(leash, [[2, 0, 200, 100]])
	_play(sim, 150)
	_check(sim.fighters[1].tether_ticks > 0, "the bound enemy is leashed")
	sim = _world(_cap("heavens_tether", "shared_tether"), [[2, 0, 200, 100]])
	_play(sim, 150)
	_check(sim.fighters[1].mark_heal_percent == 25, "Shared Tether: the Mark of Life")


func test_tethered_flash_capstones() -> void:
	var reap := _cap("crescent_moon_flash", "reapers_flash")
	_check(reap.mark_heal_percent == 0, "Reaper's Flash: no Mark of Life")
	var sim := _world(reap, [[2, 0, 80, 100]])
	var events := _play(sim, 70)
	_check(_hits_on(events, 1).size() == 4, "four crescents (%s)" % [_hits_on(events, 1)])
	var mercy := _world(_cap("crescent_moon_flash", "flash_of_mercy"), [[1, 200, 0, 40]])
	var before := _health(mercy, 1)
	_play(mercy, 70)
	_check(_health(mercy, 1) > before, "Flash of Mercy mends the ally")
	_check(absi(mercy.fighters[0].pos.x - mercy.fighters[1].pos.x) < 120 * CombatSim.UNITS_PER_PX, "and lands by them")
	var rows := [[2, 0, 80, 100], [2, 150, 100, 100]]
	var wheel := _world(_cap("crescent_moon_flash", "turning_wheel"), rows)
	var plain := _world(_skill("crescent_moon_flash"), rows)
	wheel.mark(wheel.fighters[2], 10, 600, 30)
	plain.mark(plain.fighters[2], 10, 600, 30)
	_play(wheel, 70)
	_play(plain, 70)
	_check(_lost(wheel, 2) > _lost(plain, 2), "Turning Wheel flashes on to the other Mark of Life")


func test_thousand_prayers_capstones() -> void:
	var rows := [[2, 0, 160, 100], [1, 20, 150, 40]]
	var bless := _world(_cap("thousand_prayers", "thousand_blessings"), rows)
	var plain := _world(_skill("thousand_prayers"), rows)
	_play(bless, 200)
	_play(plain, 200)
	_check(_lost(bless, 1) == 0, "Thousand Blessings deals no damage")
	_check(_health(bless, 2) > _health(plain, 2), "and mends the ally ahead")
	var cuts := _cap("thousand_prayers", "thousand_cuts")
	_check(cuts.heal == 0 and cuts.mark_percent > 0, "Thousand Cuts: no heal, a Mark")
	var sim := _world(cuts, [[2, 0, 160, 100]])
	_play(sim, 140)
	_check(sim.fighters[1].mark_ticks > 0, "each hand Marks")
	var palm := _world(_cap("thousand_prayers", "open_palm"), rows)
	_play(palm, 200)
	_check(_health(palm, 2) > _health(plain, 2), "Open Palm mends the ally for every enemy struck")


func _super_play(id: String, cap: String, rows: Array, ticks: int, aim := SOUTH) -> CombatSim:
	var a := _cap(id, cap, true) if cap != "" else _super(id)
	var sim := _world(a, rows)
	_play(sim, ticks, aim)
	return sim


func test_every_super_has_three_capstones_and_a_default() -> void:
	for id in ["moon_reaver", "temple_of_dawn", "heavens_thunder", "black_moon", "samsara"]:
		var s: ActionData = load(SUPERS + id + ".tres")
		_check(SkillUpgrades.has_tree(s), "%s has a tree" % id)
		_check(SkillUpgrades.capstones(s).size() == 3, "%s has 3 capstones" % id)
		_check(SkillUpgrades.default_capstone(s) != "", "%s has a default capstone" % id)
		var ranks := 0
		var plain := 0
		for n in SkillUpgrades.nodes(s):
			if not SkillUpgrades.is_capstone(n):
				ranks += int(n.ranks)
				plain += 1
		_check(plain == 3 and ranks >= 6, "%s: 3 plain nodes, at least 6 ranks (%d)" % [id, ranks])


func test_moon_reaver() -> void:
	var a := _super("moon_reaver")
	_check(a.projectile.returns, "the crescent comes back like a boomerang")
	var sim := _world(a, [[2, 0, 90, 100]])
	var events := _play(sim, 150)
	var turned := events.any(func(e): return e.type == "boomerang_turn")
	_check(turned, "it turns back")
	var base := _super_play("moon_reaver", "", [[2, 0, 90, 100], [2, 0, 300, 100]], 34)
	var tide := _super_play("moon_reaver", "tide", [[2, 0, 90, 100], [2, 0, 300, 100]], 34)
	_check(tide.fighters[1].pos.y > base.fighters[1].pos.y, "Tide drags the enemy it cuts forward (%d vs %d)" % [tide.fighters[1].pos.y, base.fighters[1].pos.y])
	var boss := _world(_cap("moon_reaver", "tide", true), [[2, 0, 90, 100]])
	boss.fighters[1].stats = boss.fighters[1].stats.duplicate()
	var rows := [[2, 0, 120, 100], [1, 0, 60, 40]]
	var plain := _super_play("moon_reaver", "", rows, 60)
	var moons := _super_play("moon_reaver", "two_moons", rows, 60)
	_check(_health(moons, 2) > _health(plain, 2), "Two Moons mends the ally the crescent passes over")
	var orbit := _world(_cap("moon_reaver", "orbit", true), [[2, 130, 0, 100]])
	var orbit_base := _world(_super("moon_reaver"), [[2, 130, 0, 100]])
	_play(orbit, 200)
	_play(orbit_base, 200)
	_check(orbit.projectiles.size() > 0 or _lost(orbit, 1) > 0, "Orbit keeps the crescent about you")
	_check(_lost(orbit, 1) > _lost(orbit_base, 1), "and it cuts an enemy beside you")


func test_temple_of_dawn() -> void:
	var a := _super("temple_of_dawn")
	_check(a.mnk_bell_px > 0, "the temple has a bell")
	var sim := _world(a, [[2, 80, 0, 100]])
	_play(sim, 40)
	var x0 := sim.fighters[1].pos.x
	MonkRules.after_hit(sim, sim.fighters[0], 0, sim.fighters[1], 1, load(SPECIALS + "chain_sash.tres"), 1000, {})
	for i in 20:
		sim.step([SimInput.new(), SimInput.new()])
	_check(sim.fighters[1].pos.x > x0, "an attack rings the bell: the enemy is knocked away (%d to %d)" % [x0, sim.fighters[1].pos.x])
	_check(sim.fighters[0].mnk_bell_ticks > 0, "and the bell rests a moment")
	var pagoda := _cap("temple_of_dawn", "pagoda", true)
	var base_p := _super("temple_of_dawn").projectile
	_check(pagoda.projectile.radius == base_p.radius * 2 and pagoda.projectile.lifetime == base_p.lifetime * 3 / 2, "Pagoda: twice as wide, 50% longer")
	var dojo := _super_play("temple_of_dawn", "dojo", [[1, 50, 0, 100]], 80)
	_check(dojo.fighters[1].buff != null and dojo.fighters[1].buff.action_speed_percent == 125, "Dojo: allies inside act faster")
	var gate := _super_play("temple_of_dawn", "gate_of_life", [[2, 60, 0, 100], [2, 100, 40, 100]], 20)
	gate.fighters[1].health_milli = 0
	gate._check_ko(gate.fighters[1], 1)
	_check(gate.fighters[2].mark_heal_percent == 30, "Gate of Life: the Mark of Life on those near the fallen")
	var plain_gate := _super_play("temple_of_dawn", "", [[2, 60, 0, 100], [2, 100, 40, 100]], 20)
	plain_gate.fighters[1].health_milli = 0
	plain_gate._check_ko(plain_gate.fighters[1], 1)
	_check(plain_gate.fighters[2].mark_heal_percent == 0, "and not without it")


func test_heavens_thunder() -> void:
	var a := _super("heavens_thunder")
	_check(a.projectile.steer_speed > 0, "the lightning follows where you point")
	var east := _super_play("heavens_thunder", "", [[2, 0, 220, 100]], 60, 0)
	var south := _super_play("heavens_thunder", "", [[2, 0, 220, 100]], 60, SOUTH)
	_check(east.projectiles.size() > 0 and south.projectiles.size() > 0 and east.projectiles[0].pos != south.projectiles[0].pos, "the storm moves with the held direction")
	var far := [[2, 330, 0, 100]]
	var dragon := _super_play("heavens_thunder", "storm_dragon", far, 240)
	var plain := _super_play("heavens_thunder", "", far, 240)
	_check(_lost(dragon, 1) > _lost(plain, 1), "the Storm Dragon reaches an enemy off the storm's spot")
	var step := _super_play("heavens_thunder", "thunder_step", [[2, 0, 220, 100]], 60)
	_check(step.fighters[0].pos.y > 150 * CombatSim.UNITS_PER_PX, "Thunder Step: you appear where the storm lands")
	var rows := [[2, 0, 220, 100], [1, 300, 0, 30]]
	var rain := _world(_cap("heavens_thunder", "rain_of_mercy", true), rows)
	var base := _world(_super("heavens_thunder"), rows)
	rain.mark(rain.fighters[1], 10, 600)
	base.mark(base.fighters[1], 10, 600)
	_play(rain, 120)
	_play(base, 120)
	_check(_health(rain, 2) > _health(base, 2), "Rain of Mercy mends the party for bolts on a Marked enemy")


func test_black_moon() -> void:
	var a := _super("black_moon")
	_check(a.mnk_window_mode == 4, "under the black moon your Dodge cuts")
	var sim := _world(a, [[2, 60, 0, 100]])
	_play(sim, 20)
	var dodge := ActionData.new()
	dodge.kind = ActionData.Kind.DODGE
	sim.fighters[1].pos = sim.fighters[0].pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	var before := _lost(sim, 1)
	MonkRules.on_start(sim, sim.fighters[0], dodge)
	_check(_lost(sim, 1) > before and sim.fighters[1].mark_ticks > 0, "the Dodge leaves a crescent that cuts and Marks")
	var rows := [[2, 200, 0, 100]]
	var eclipse := _super_play("black_moon", "eclipse_of_ki", rows, 380)
	var plain := _super_play("black_moon", "", rows, 380)
	_check(_lost(eclipse, 1) > _lost(plain, 1), "Eclipse of Ki: the moon grows and falls again")
	var rows2 := [[1, 40, 0, 40], [2, 100, 0, 100]]
	var moonlight := _super_play("black_moon", "moonlight", rows2, 120)
	var plain2 := _super_play("black_moon", "", rows2, 120)
	_check(_health(moonlight, 1) > _health(plain2, 1), "Moonlight mends the ally under the moon")
	var rows3 := [[2, 120, 0, 100], [2, -120, 0, 100]]
	var lock := _super_play("black_moon", "tidal_lock", rows3, 200)
	var plain3 := _super_play("black_moon", "", rows3, 200)
	var d_lock := absi(lock.fighters[1].pos.x - lock.fighters[2].pos.x)
	var d_plain := absi(plain3.fighters[1].pos.x - plain3.fighters[2].pos.x)
	_check(d_lock < d_plain, "Tidal Lock draws the enemies together (%d vs %d)" % [d_lock, d_plain])


func test_samsara() -> void:
	var a := _super("samsara")
	_check(a.mnk_window_mode == 5, "the wheel turns")
	var sim := _world(a, [[2, 60, 0, 100]])
	_play(sim, 30)
	var ticks := sim.fighters[0].mnk_ticks
	sim.fighters[1].health_milli = 0
	sim._check_ko(sim.fighters[1], 1)
	_check(sim.fighters[0].mnk_feed == 1 and sim.fighters[0].mnk_ticks > ticks, "an enemy that dies inside feeds the wheel: it lasts longer")
	var far := _world(a, [[2, 600, 0, 100]])
	_play(far, 30)
	far.fighters[1].health_milli = 0
	far._check_ko(far.fighters[1], 1)
	_check(far.fighters[0].mnk_feed == 0, "one that dies outside does not")
	var reb := _world(_cap("samsara", "rebirth", true), [[1, 50, 0, 100]])
	_play(reb, 30)
	reb.fighters[1].health_milli = 0
	reb._check_ko(reb.fighters[1], 1)
	_check(reb.fighters[1].health_milli > 0 and reb.fighters[1].status != FighterState.Status.KO, "Rebirth: the fallen ally rises")
	reb.fighters[1].health_milli = 0
	reb._check_ko(reb.fighters[1], 1)
	_check(reb.events.any(func(e): return e.type == "ko" and e.target == 1), "and only once")
	var karma := _world(_cap("samsara", "karma", true), [[1, 50, 0, 100], [2, 80, 0, 100]])
	_play(karma, 30)
	karma.fighters[2].pos = karma.fighters[0].pos + Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	var lost := _lost(karma, 2)
	MonkRules.after_hit(karma, karma.fighters[2], 2, karma.fighters[1], 1, load(SPECIALS + "chain_sash.tres"), 10000, {})
	_check(_lost(karma, 2) > lost, "Karma: the damage comes back on the enemy inside")
	var plain := _world(a, [[1, 50, 0, 100], [2, 80, 0, 100]])
	_play(plain, 30)
	plain.fighters[2].pos = plain.fighters[0].pos + Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	lost = _lost(plain, 2)
	MonkRules.after_hit(plain, plain.fighters[2], 2, plain.fighters[1], 1, load(SPECIALS + "chain_sash.tres"), 10000, {})
	_check(_lost(plain, 2) == lost, "and not without it")
	var nirvana := _world(_cap("samsara", "nirvana", true), [[1, 700, 0, 30]])
	var low := _world(a, [[1, 700, 0, 30]])
	_play(nirvana, 560)
	_play(low, 560)
	_check(_health(nirvana, 1) == nirvana.fighters[1].max_health() * 1000, "Nirvana mends the party to the brim")
	_check(_health(low, 1) < low.fighters[1].max_health() * 1000, "and not without it")
