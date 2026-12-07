extends SceneTree
## Headless tests for Survivor mode (docs/design/survivors.md): the run
## director (monsters in the ring, weaker horde stats, kills, shards and run
## levels, slots reused, the act's boss and the next act, the last boss's
## death wins, falling ends it), the cards (drawn by kind, one per Skill,
## learn / upgrade / stat change the fighter), and the scene (the run starts,
## a card is picked, the end pays XP into the character). Run with:
##   godot --headless --path . --script res://tests/test_survivors.gd

const Survivors := preload("res://scripts/game/survivors.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const RUN_CONFIG: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const TEST_SAVE := "user://test_survivors.json"
const TEST_ACCOUNT := "user://test_survivors_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _sim(run_config: SurvivorConfig, stats: FighterStats, seed_value := 5) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = run_config.field_half_px
	config.arena_half_height = run_config.field_half_px
	var sim := CombatSim.new(config, seed_value)
	sim.cache_stats = true
	sim.add_fighter(stats, Vector2i.ZERO, 2)
	return sim


## Every kind of run-level card has a picture of its own (CardIcons): each
## Empower axis, boon and stat its own glyph, upgrades and Evolve the Skill's
## icon with a mark, never the bare Skill glyph or another kind's picture.
func _card_icons() -> void:
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"wizard", 10), RUN_CONFIG, 3)
	var drawn := cards._candidates(0, 50)
	var skill: ActionData = null
	for c in drawn:
		if c.has("skill"):
			skill = c.skill
			break
	_check(skill != null, "the sample run offers a Skill card")
	var samples: Array[Dictionary] = []
	for e in SurvivorCards.EMPOWER:
		samples.append({"kind": "empower", "axis": e.axis, "skill": skill})
	samples.append({"kind": "upgrade", "skill": skill})
	samples.append({"kind": "evolve", "skill": skill})
	for k in SurvivorCards.TRAINED:
		samples.append({"kind": "stat", "stat": k})
	for b in SurvivorCards.BOONS:
		samples.append({"kind": "boon", "boon": b.id})
	samples.append({"kind": "magnet"})
	samples.append({"kind": "heal"})
	var kinds := {}
	var ids := {}
	var textures := {}
	for c in samples:
		kinds[c.kind] = true
		var id := CardIcons.glyph_of(c)
		var what := "%s %s" % [c.kind, c.get("axis", c.get("boon", c.get("stat", "")))]
		_check(id != "", "the %s card has an icon of its own" % what)
		_check(not ids.has(id), "the %s card's icon %s is no other card's" % [what, id])
		ids[id] = true
		var tex := CardIcons.texture(c)
		_check(tex != null, "the %s card draws an icon" % what)
		if tex != null:
			_check(not textures.has(tex), "the %s card's picture is no other card's" % what)
			textures[tex] = true
		if c.has("skill"):
			_check(tex != SkillIcons.texture(skill) and tex != SkillIcons.colored(CardIcons.STYLE, skill),
				"the %s card is not just the Skill's own glyph" % what)
		if id.begins_with("axis_") or id.begins_with("boon_") or id.begins_with("mark_") or id in ["magnet", "stat_health"]:
			_check(CardIcons.has_glyph(id), "art/icons/cards/%s.png is rendered and tinted" % id)
	for kind in SurvivorCards.WEIGHTS:
		_check(kinds.has(kind), "the icon test covers the %s cards" % kind)
	# Every card the run really offers draws a picture.
	for c in drawn:
		_check(CardIcons.texture(c) != null, "the drawn card %s has an icon" % c.title)


## The Efficient card makes a Super spend less of the gauge.
func _super_cost_card() -> void:
	var base: ActionData = load("res://data/supers/apocalypse_dragon.tres")
	var cheap := base.duplicate()
	cheap.is_gauge_move = true
	cheap.super_cost = maxi(1, base.super_cost)
	SkillUpgrades.apply_fx(cheap, {"cost": -15}, true, base)
	_check(cheap.super_cost_percent == 85, "an Efficient card lowers a Super's gauge cost to 85%")
	SkillUpgrades.apply_fx(cheap, {"cost": -15}, true, base)
	_check(cheap.super_cost_percent < 85, "Efficient cards stack")
	var sim := CombatSim.new(CONFIG.duplicate(), 1)
	_check(sim.super_cost_milli(cheap) < sim.super_cost_milli(base), "the cheaper Super costs less gauge")


## One loot level (2026-11-11): the chest's depth is how far the run went, the tier the monsters' level.
func _chest_depth() -> void:
	_check(RUN_CONFIG.chest_depth(0) == 1 and RUN_CONFIG.chest_depth(1) == 2 and RUN_CONFIG.chest_depth(2) == 3,
		"each act boss that fell deepens the chest by one")
	_check(RUN_CONFIG.chest_depth(3) == 4 and RUN_CONFIG.chest_depth(6) == 4, "four at most")


func _run() -> void:
	_director()
	_chest_depth()
	_cards()
	_card_icons()
	_super_cost_card()
	_scene()
	if _failures.is_empty():
		print("test_survivors: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _director() -> void:
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"wizard", 10), RUN_CONFIG, 3)
	var sim := _sim(RUN_CONFIG, cards.stats())
	var run := SurvivorRun.new(RUN_CONFIG, sim, 3)
	run.step()
	sim.step([_in()] as Array[SimInput])
	_check(run.events.any(func(e): return e.type == "act" and e.act == 0) or run.act == 0, "the run opens on act 1")
	_check(run.recipes.size() >= 1, "monsters come in")
	for k in 20:
		run.step()
		sim.step([_in()] as Array[SimInput])
	var alive := 0
	var near_ring := true
	for i in run.recipes:
		if run._alive(i):
			alive += 1
		var gap := sim.gap_px(sim.fighters[0], sim.fighters[i])
		if gap < RUN_CONFIG.ring_px - 200:
			near_ring = false
	_check(alive >= RUN_CONFIG.alive_start, "the field fills up to the start count (%d)" % alive)
	_check(near_ring, "monsters come in from the ring, off screen")
	# A horde Grunt is weaker than the same Grunt in a dungeon.
	var grunt_slot: int = run.recipes.keys()[0]
	var grunt := sim.fighters[grunt_slot]
	var plain := FighterState.new(DungeonRunner.monster_stats(run.theme(), run.recipes[grunt_slot]), sim.rules)
	_check(grunt.max_health() < plain.max_health(), "horde Grunts have less Health (%d < %d)" % [grunt.max_health(), plain.max_health()])
	# Levels: the character's level minus the offsets at the start.
	_check(run.monster_level(&"grunt") == clampi(10 + RUN_CONFIG.level_offset + int(run.theme().rank_level_offset.get(&"grunt", 0)), 1, 30),
		"the Grunts' level follows the character's")

	# Kills drop shards; shards in reach fly in; enough make a run level.
	var victim := sim.fighters[grunt_slot]
	victim.health_milli = 0
	victim.status = FighterState.Status.KO
	victim.pos = sim.fighters[0].pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	var shards_before := run.shards
	var kills_before := run.kills
	for k in 40:
		run.step()
		sim.step([_in()] as Array[SimInput])
	_check(run.kills > kills_before, "a dead monster counts as a kill")
	_check(run.shards > shards_before or run.run_level > 0, "its shard flew to the player and was taken")
	_check(run.xp > 0, "kills give character XP")
	run.shards = 0
	run._gain_shards(run.shards_for(1) + run.shards_for(2))
	_check(run.run_level >= 2 and run.levels_waiting >= 2, "enough shards make run levels")

	# Slots of the dead are used again once their corpse has faded.
	var size := sim.fighters.size()
	run._ko_at[grunt_slot] = run.tick - RUN_CONFIG.corpse_ticks
	var reused := run._spawn(&"grunt")
	_check(reused == grunt_slot and sim.fighters.size() == size, "a faded corpse's slot is reused")

	# The act ends with its boss, then the next act's race.
	var short: SurvivorConfig = RUN_CONFIG.duplicate()
	short.run_ticks = 600
	var sim2 := _sim(short, cards.stats(), 8)
	var run2 := SurvivorRun.new(short, sim2, 8)
	var seen_boss := false
	var seen_act2 := false
	for k in 110:
		run2.step()
		sim2.step([_in()] as Array[SimInput])
		for e in run2.events:
			if e.type == "boss":
				seen_boss = true
			if e.type == "act" and e.act == 1:
				seen_act2 = true
	_check(seen_boss and seen_act2 and run2.act == 1, "an act ends with its boss and the next race takes over")
	# The last boss comes at the end; its death wins.
	while run2.tick <= short.run_ticks and not run2.fell:
		run2.step()
		sim2.step([_in()] as Array[SimInput])
		sim2.fighters[0].health_milli = sim2.fighters[0].max_health() * 1000
	_check(run2.last_boss > 0, "the last boss comes at the end of the run")
	if run2.last_boss > 0:
		var boss := sim2.fighters[run2.last_boss]
		boss.health_milli = 0
		boss.status = FighterState.Status.KO
		run2.step()
		_check(run2.won, "the last boss's death wins the run")
	# Falling ends it.
	var sim3 := _sim(RUN_CONFIG, cards.stats(), 9)
	var run3 := SurvivorRun.new(RUN_CONFIG, sim3, 9)
	sim3.fighters[0].status = FighterState.Status.KO
	run3.step()
	_check(run3.fell, "falling ends the run")
	# Deterministic: the same seed plays the same run.
	var a := _sim(RUN_CONFIG, cards.stats(), 21)
	var b := _sim(RUN_CONFIG, cards.stats(), 21)
	var ra := SurvivorRun.new(RUN_CONFIG, a, 21)
	var rb := SurvivorRun.new(RUN_CONFIG, b, 21)
	for k in 600:
		ra.step()
		a.step([_in()] as Array[SimInput])
		rb.step()
		b.step([_in()] as Array[SimInput])
	_check(ra.kills == rb.kills and a.fighters.size() == b.fighters.size()
		and a.fighters[0].snapshot() == b.fighters[0].snapshot(), "the same seed plays the same run")


func _cards() -> void:
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"barbarian", 12), RUN_CONFIG, 4)
	var start := cards.stats()
	_check(not cards.carried.is_empty(), "the run carries the character's Specials")
	for k in 30:
		var hand := cards.draw(0, 100)
		_check(hand.size() == RUN_CONFIG.cards, "a draw has %d cards" % RUN_CONFIG.cards)
		var keys := {}
		for c in hand:
			_check(not keys.has(c.key), "one card per Skill or stat in a draw")
			keys[c.key] = true
			_check(c.kind != "heal", "no Second Breath at full Health")
	var stat := {"kind": "stat", "key": "stat0", "stat": 0, "title": "", "text": ""}
	cards.apply(stat)
	_check(cards.stats().strength == start.strength + RUN_CONFIG.stat_points, "a stat card adds its points")
	# Stat cards only for stats the character has points in.
	for k in 40:
		for c in cards.draw(0, 100):
			if c.kind == "stat":
				_check(cards.sheet.stats[c.stat] > 0, "stat cards are for stats the character has")
			_check(c.kind != "learn", "no learn cards")
	var emp: Dictionary = {}
	for k in 60:
		for c in cards.draw(0, 100):
			if c.kind == "empower" and c.axis != "damage" and c.slot not in [SurvivorCards.COMBO, SurvivorCards.UNIQUE]:
				emp = c
		if not emp.is_empty():
			break
	_check(not emp.is_empty(), "empower cards come up on other axes than damage")
	if not emp.is_empty():
		var before_fx := cards.stats().specials.size()
		_check(cards.apply(emp), "an empower card changes the fighter")
		var after_fx := cards.stats()
		_check(after_fx.specials.size() == before_fx, "empowering keeps the rotation")
		var changed := false
		for a in after_fx.specials + after_fx.supers:
			if a != null and not a.baked_fx.is_empty():
				changed = true
		_check(changed, "the empowered Skill is baked with the card")
	# Combo and Unique can be empowered too.
	var base_weapon := cards.stats().weapon
	for slot in ["combo", "unique"]:
		var wc: Dictionary = {}
		for k in 200:
			for c in cards.draw(0, 100):
				if c.kind == "empower" and c.slot == slot and c.axis == "damage":
					wc = c
			if not wc.is_empty():
				break
		_check(not wc.is_empty(), "%s empower cards come up" % slot)
		if not wc.is_empty():
			cards.apply(wc)
			var w2 := cards.stats().weapon
			var m1: ActionData = base_weapon.light_attack if slot == "combo" else base_weapon.unique
			var m2: ActionData = w2.light_attack if slot == "combo" else w2.unique
			_check(m2.damage_percent > m1.damage_percent, "%s hits harder after Power" % slot)
	var up: Dictionary = {}
	for k in 50:
		for c in cards.draw(0, 100):
			if c.kind == "upgrade":
				up = c
		if not up.is_empty():
			break
	_check(not up.is_empty() and cards.apply(up), "an upgrade card picks the Skill's next node")
	# Nothing is saved: the character itself is untouched.
	var fresh := SurvivorCards.sample_character(&"barbarian", 12)
	_check(fresh.stats[0] == cards.sheet.stats[0] - RUN_CONFIG.stat_points, "the cards work on a copy")
	var hurt := cards.draw(0, 40)
	var any_heal := false
	for k in 40:
		for c in cards.draw(0, 40):
			if c.kind == "heal":
				any_heal = true
	_check(any_heal and not hurt.is_empty(), "Second Breath comes when hurt")
	_boons()


## Run boons (move speed, area, recovery) and the evolution step.
func _boons() -> void:
	# The classes that fall first in a horde start with boons (the Wizard has none: the "no boons" checks below use it).
	for cls in RUN_CONFIG.class_start_boons:
		var started := SurvivorCards.new(SurvivorCards.sample_character(cls, 5), RUN_CONFIG, 9).stats()
		var plain := SurvivorCards.new(SurvivorCards.sample_character(&"wizard", 5), RUN_CONFIG, 9).stats()
		_check(started.run_area_percent > 100 and started.run_recovery_percent > 100 and started.move_speed > 0, "%s starts the run with boons" % cls)
		_check(plain.run_area_percent == 100 and plain.run_recovery_percent == 100, "a class without start boons starts at 100 percent")
		for id in RUN_CONFIG.class_start_boons[cls]:
			_check(RUN_CONFIG.class_start_boons[cls][id] <= RUN_CONFIG.boon_max, "%s's start %s boon is within the cap" % [cls, id])
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"wizard", 12), RUN_CONFIG, 9)
	var base := cards.stats()
	_check(base.run_area_percent == 100 and base.run_recovery_percent == 100, "no boons, no change")
	var seen := {}
	for k in 60:
		for c in cards.draw(0, 100):
			if c.kind == "boon":
				seen[c.boon] = true
	_check(seen.size() == 3, "all three boon cards come up")
	for id in ["speed", "area", "recovery"]:
		cards.apply({"kind": "boon", "boon": id})
	var s := cards.stats()
	_check(s.move_speed == base.move_speed * (100 + RUN_CONFIG.speed_boon_percent) / 100, "Fleet Foot speeds the walk")
	_check(s.run_area_percent == 100 + RUN_CONFIG.area_boon_percent, "Broad Strokes widens areas")
	_check(s.run_recovery_percent == 100 + RUN_CONFIG.recovery_boon_percent, "Quickening recovers faster")
	# The sim hooks: radius, Mana regeneration and Super gauge gain.
	var sim := _sim(RUN_CONFIG, base)
	var f := sim.fighters[0]
	var action: ActionData = null
	for a in base.specials:
		if a != null and a.area_radius > 0:
			action = a
	if action != null:
		f.action = action
		var r0 := sim.area_radius_of(f)
		f.stats = s
		_check(sim.area_radius_of(f) > r0, "the area boon widens the sim's radius")
		f.stats = base
	f.super_milli = 0
	sim._gain_super(f, 100000, 1000)
	var g0 := f.super_milli
	f.stats = s
	f.super_milli = 0
	sim._gain_super(f, 100000, 1000)
	_check(f.super_milli > g0, "the recovery boon fills the Super gauge faster")
	# Boons survive a save and load.
	var other := SurvivorCards.new(SurvivorCards.sample_character(&"barbarian", 12), RUN_CONFIG, 9)
	other.load(cards.save())
	_check(other.stats().run_area_percent == s.run_area_percent, "boons are saved")
	# Evolution: needs a finished tree, Empower cards and a stat card.
	var skill := cards.carried[0]
	_check(not cards.can_evolve(skill), "no evolution without its steps")
	while true:
		var picks := cards.sheet.upgrade_picks(skill)
		if SkillUpgrades.finished(skill, picks):
			break
		cards.sheet.pick_upgrade(skill, SkillUpgrades.choices(skill, picks)[0], true)
	for k in RUN_CONFIG.evolve_empower_cards:
		cards.apply({"kind": "empower", "slot": skill.data_path(), "axis": "cast"})
	cards.apply({"kind": "stat", "stat": 0, "title": "", "text": ""})
	cards.apply({"kind": "stat", "stat": 1, "title": "", "text": ""})
	cards.apply({"kind": "stat", "stat": 2, "title": "", "text": ""})
	cards.apply({"kind": "stat", "stat": 3, "title": "", "text": ""})
	cards.apply({"kind": "stat", "stat": 4, "title": "", "text": ""})
	_check(cards.can_evolve(skill), "a finished, empowered Skill with a stat card can evolve")
	var offered := false
	for k in 80:
		for c in cards.draw(0, 100):
			offered = offered or c.kind == "evolve"
	_check(offered, "the evolve card is offered")
	var before := cards._built(skill)
	cards.apply({"kind": "evolve", "slot": skill.data_path()})
	var after := cards._built(skill)
	_check(not cards.can_evolve(skill), "a Skill evolves once")
	_check(after.damage_percent + after.damage > before.damage_percent + before.damage or after.projectile != before.projectile
		or after.heal > before.heal or after.baked_fx != before.baked_fx, "the evolved Skill is stronger")


func _scene() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var hero := SurvivorCards.sample_character(&"ranger", 5)
	roster.slots[0] = hero
	roster.save()
	Survivors.roster_path = TEST_SAVE
	Survivors.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var scene: Node = load("res://scenes/survivors.tscn").instantiate()
	var opened := []
	scene.open_scene = func(path): opened.append(path)
	root.add_child(scene)
	_check(scene._fighting and scene.run != null, "the run starts with the picked character")
	_check(scene.sim.fighters[0].stats.ai == null, "the run plays the character from input")
	scene.run.levels_waiting = 1
	scene.run.run_level = 1
	scene._show_cards()
	_check(scene._cards_root.visible and scene._hand.size() == RUN_CONFIG.cards, "a run level shows the cards")
	_check(scene._cards_title.text == "Run level 1", "the first pick is titled Run level 1, not 0 (%s)" % scene._cards_title.text)
	var dimmed: Array = scene._cards_row.get_children().filter(func(c): return c is Button and c.modulate != Color.WHITE)
	_check(dimmed.size() == scene._hand.size() - 1 and dimmed.all(func(c): return c.modulate.a == 1.0),
		"the cards out of focus are dimmed but opaque")
	scene.pick_card(0)
	_check(not scene._cards_root.visible and scene.run.levels_waiting == 0, "picking a card goes on")
	# Continue: a run kept mid way comes back the same.
	SurvivorSave.path_override = "user://test_survivor_run.dat"
	for n in 700:
		scene._physics_process(0.0)
	scene.save_run()
	_check(SurvivorSave.exists() and SurvivorSave.slot_of_saved() == 0, "a run in progress is kept")
	var before_tick: int = scene.run.tick
	var before_pos: Vector2i = scene.sim.fighters[0].pos
	var before_count: int = scene.sim.fighters.size()
	var before_sum: int = scene.sim.snapshot().hash()
	var again: Node = load("res://scenes/survivors.tscn").instantiate()
	again.open_scene = func(path): opened.append(path)
	root.add_child(again)
	_check(again._resumed and again.run.tick == before_tick, "Continue puts the run back at its tick")
	_check(again.sim.fighters[0].pos == before_pos and again.sim.fighters.size() == before_count, "the player and the horde come back")
	_check(again.sim.snapshot().hash() == before_sum, "the resumed sim equals the kept one")
	again.queue_free()
	scene.run.xp = 500
	scene.finish("left")
	_check(not SurvivorSave.exists(), "a finished run is no longer kept")
	SurvivorSave.path_override = ""
	_check(scene.outcome == "left" and not scene._fighting, "leaving ends the run")
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	var after: CharacterSheet = saved.slots[0]
	_check(after.level > hero.level or after.xp > hero.xp, "the run's XP goes to the character")
	_check(int(after.quest_flags.get("survivors_runs", 0)) == 1, "the run is counted")
	_check(RunLoot.pending.size() == 1 and RunLoot.pending[0].xp > 0, "the run queues its loot summary for the courtyard")
	RunLoot.pending.clear()
	scene.leave()
	_check(opened.has(Survivors.COURTYARD), "leaving goes back to the courtyard")
	scene.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	Survivors.roster_path = ""
	Survivors.account_path = ""
	Screen.courtyard_slot = -1


## An input that plays the Survivor preset (Combo, Unique and Specials by themselves).
func _in() -> SimInput:
	var i := SimInput.new()
	i.auto_flags = AutoFlags.SURVIVOR
	return i
