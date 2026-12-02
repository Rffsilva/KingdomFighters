extends SceneTree
## Headless tests for the Skill quests and the Skill book (skill rework 2 step
## 4, docs/design/skill-rework.md sections 4, 5 and 11; Skill quests v3,
## docs/design/skill-quests.md: every step achievable, a kind per step;
## SkillQuests, SuperTally's counters, the Armory's book tab). Run with:
##   godot --headless --path . --script res://tests/test_skill_quests.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const POOLS := "res://data/skill_pools.json"
const GearChest := preload("res://scripts/game/gear_chest.gd")
const TEST_SAVE := "user://test_skill_quests.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_data()
	_test_achievable()
	_test_learning()
	_test_tally()
	_test_new_counters()
	_test_settled()
	_test_leftovers()
	_test_book.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("test_skill_quests: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## Every pool Skill past the fixed kit is in exactly one theme of its
## archetype, and the counts grow along each theme.
func _test_data() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	for arch in ARCHETYPES.archetypes:
		var themes := SkillQuests.themes(arch.id)
		_check(not themes.is_empty(), "%s has Skill quests" % arch.id)
		var seen := {}
		for t in themes:
			var last := 0
			if t.family in ["Weapon", "Class"]:
				_check(t.steps.size() <= 7, "%s %s: a ladder holds at most 7 Skills" % [arch.id, t.id])
			# Each counter's counts grow along a ladder (a feat is one run's best).
			var lasts := {}
			for step in t.steps:
				var c := str(step.get("counter", t.counter))
				if int(step.count) == 0:
					# Only a stats step (a ladder's first, the Ascension) or a level lock is free.
					_check(step.get("needs_stats", false) or step.has("level"), "%s %s: a zero count is a stats or level step" % [arch.id, t.id])
				elif t.family != "Boss":
					_check(int(step.count) > int(lasts.get(c, 0)) or c.begins_with("best:"), "%s %s: the counts of %s grow" % [arch.id, t.id, c])
					lasts[c] = int(step.count)
				_check(not seen.has(step.skill), "%s: %s is in one theme" % [arch.id, step.skill])
				seen[step.skill] = true
				_check(SkillQuests.skill_of(step) != null, "%s exists" % step.skill)
			for step in t.steps:
				_check(step.has("text") or "%d" in str(t.text) or step.get("needs_stats", false), "%s %s has a quest line with its count" % [arch.id, t.id])
			if t.family in ["Weapon", "Class"]:
				_check(t.steps[0].get("needs_stats", false), "%s %s: the first step needs only its stats" % [arch.id, t.id])
		var kit := arch.fixed_kit([arch.weapons[0]])
		for kind in ["special", "super", "ultimate"]:
			for path in pools[String(arch.id)][kind]:
				var a: ActionData = load(path)
				_check(seen.has(path) or a in kit, "%s's %s is learned by a quest" % [arch.id, a.id])


## Rule 1 (docs/design/skill-quests.md): a step asks only for what the
## universal kit or an earlier step of its ladder gives; the first steps of a
## Healing ladder never ask for heals. Rule 3: no two steps in a row of the
## same kind, and a ladder mixes at least three kinds.
func _test_achievable() -> void:
	var ladders := 0
	for t in SkillQuests.themes(&"barbarian"):
		if not t.family in ["Weapon", "Class"]:
			continue
		ladders += 1
		var given := {}
		var kinds := {}
		var last_kind := ""
		for i in t.steps.size():
			var step: Dictionary = t.steps[i]
			var a := SkillQuests.skill_of(step)
			var kind := str(step.get("kind", ""))
			_check(kind != "", "%s step %d has a kind" % [t.id, i])
			_check(kind != last_kind, "%s step %d is not the same kind as the one before (%s)" % [t.id, i, kind])
			last_kind = kind
			kinds[kind] = true
			if step.has("counter"):
				var need := SkillQuests.needs_of(str(step.counter))
				_check(need == "" or given.has(need), "%s step %d (%s) needs %s, which no earlier step gives" % [t.id, i, step.counter, need])
				_check(need == str(step.get("needs", "")), "%s step %d names what it needs (%s)" % [t.id, i, need])
				var text := SkillQuests.quest_text(t, step)
				_check(not text.contains("%") or text.contains("25%"), "%s step %d reads well (%s)" % [t.id, i, text])
			if a != null:
				for f in SkillQuests.features_of(a):
					given[f] = true
		_check(kinds.size() >= mini(3, t.steps.size()), "%s mixes kinds of quest (%s)" % [t.id, str(kinds.keys())])
		if str(t.id).begins_with("heal_"):
			for i in mini(2, t.steps.size()):
				_check(SkillQuests.needs_of(str(t.steps[i].get("counter", ""))) != "heal", "%s: step %d asks for no heal before the ladder gives one" % [t.id, i])
			# A short ladder (3 steps, step 6a's smaller pools) may end before the heal step.
			_check(t.steps.size() < 4 or t.steps.any(func(st): return str(st.get("counter", "")) == "healed"), "%s: a Healing ladder asks for heals once it gave one" % t.id)
	_check(ladders >= 30, "every ladder was checked (%d)" % ladders)
	# The checker itself: a step asking for heals with no heal before it fails.
	var bad := {"id": "bad", "family": "Class", "steps": [{"skill": "res://data/specials/skull_cracker.tres", "counter": "healed", "count": 5}]}
	_check(SkillQuests.needs_of(str(bad.steps[0].counter)) == "heal" and not SkillQuests.features_of(SkillQuests.skill_of(bad.steps[0])).has("heal"),
		"a heal quest on a ladder with no heal is caught")


func _test_learning() -> void:
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var t := SkillQuests.theme(&"barbarian", "melee_strength_0")
	var free := SkillQuests.skill_of(t.steps[0])
	var learned_free := SkillQuests.learn_earned(c)
	_check(c.knows(free) and SkillQuests.is_visible(c, t), "a ladder's first Skill comes with the stats, no quest")
	# A ladder whose first Skill is not known learns it on stats alone.
	var other := SkillQuests.theme(&"barbarian", "hyperarmor_strength_0")
	_check(c.knows(SkillQuests.skill_of(other.steps[0])), "the Hyperarmor ladder's first Skill is learned with Strength 6")
	_check(c.quest_flags.get(SkillQuests.BOOK_NEW, 0) == 0, "a free Skill does not send the guide to the book")
	var first: Dictionary = t.steps[1]
	var a := SkillQuests.skill_of(first)
	# The second step practises the first Skill: hits with it.
	_check(str(first.counter) == "use:%s" % free.id or str(first.counter) == "cast:%s" % free.id,
		"the second step practises the Skill the first gave (%s)" % first.counter)
	_check(SkillQuests.learn_earned(c).is_empty(), "nothing more is learned at 0")
	SkillQuests.add(c, str(first.counter), int(first.count) - 1)
	_check(SkillQuests.learn_earned(c).is_empty() and not c.knows(a), "one short teaches nothing")
	SkillQuests.add(c, "hits_melee", 999)
	_check(SkillQuests.learn_earned(c).is_empty(), "another counter teaches nothing")
	SkillQuests.add(c, str(first.counter), 1)
	var learned := SkillQuests.learn_earned(c)
	_check(learned == [a] and c.knows(a), "reaching the count teaches the theme's next Skill")
	_check(SkillQuests.next_step(c, t) == t.steps[2], "the next step moves on")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.knows(a) and SkillQuests.step_value(back, t, first) == int(first.count), "the counter and the Skill are saved")
	_check(SkillQuests.quest_text(t, first).contains(str(int(first.count))) and SkillQuests.quest_text(t, first).contains(free.display_name),
		"the quest line names its count and the Skill (%s)" % SkillQuests.quest_text(t, first))
	# A level step shows the level, and teaches at it.
	var lv_step: Dictionary = {}
	for step in t.steps:
		if step.has("level"):
			lv_step = step
			break
	_check(not lv_step.is_empty() and SkillQuests.progress_text(c, t, lv_step) == "Level %d / %d" % [c.level, int(lv_step.level)],
		"a level step shows the level (%s)" % SkillQuests.progress_text(c, t, lv_step))
	# A feat counts the best of one run, never the total.
	var feat: Dictionary = {}
	for step in t.steps:
		if str(step.get("counter", "")).begins_with("best:"):
			feat = step
	_check(not feat.is_empty() and SkillQuests.quest_text(t, feat).begins_with("In one run: "), "a ladder has a feat in one run")
	if not feat.is_empty():
		var c2 := CharacterSheet.new()
		c2.archetype = &"barbarian"
		var inner := str(feat.counter).trim_prefix("best:")
		for n in 2:
			var run := SuperTally.new()
			run.quest_counts = {inner: int(feat.count) - 1}
			run.run_counts = run.quest_counts.duplicate()
			run.save_into(c2)
		_check(SkillQuests.step_value(c2, t, feat) == int(feat.count) - 1, "two runs just short of a feat are not added up (%d)" % SkillQuests.step_value(c2, t, feat))
		var good := SuperTally.new()
		good.run_counts = {inner: int(feat.count)}
		good.quest_counts = good.run_counts.duplicate()
		good.save_into(c2)
		_check(SkillQuests.step_value(c2, t, feat) == int(feat.count), "one good run does it")


func _test_tally() -> void:
	var player: FighterStats = BASE.duplicate()
	player.weapon = load("res://data/weapons/war_hammer/war_hammer.tres")
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 20, 0), 4)
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 90:
		var input := SimInput.new()
		input.normal = i % 30 == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	_check(int(tally.quest_counts.get("hits_melee", 0)) >= 1, "a Melee weapon's hits count for Melee (%s)" % str(tally.quest_counts))
	var c := CharacterSheet.new()
	c.archetype = &"barbarian"
	c.stats = [6, 0, 0, 0, 0, 0]
	_check(tally.save_into(c) and int(c.quest_flags.get("skillq:hits_melee@melee_strength_0", 0)) >= 1,
		"the run's hits go into the character's shown ladder")
	# A Survivor run adds a quarter, keeping the rest for next time; bosses count in full.
	var s := CharacterSheet.new()
	s.archetype = &"barbarian"
	var survivor := SuperTally.new()
	survivor.share_percent = SuperTally.SURVIVOR_SHARE
	survivor.quest_counts = {"hits_melee": 6, "boss_goblin_bomb_king": 1}
	survivor.save_into(s)
	_check(int(s.quest_flags.get("skillq:hits_melee", 0)) == 1 and int(s.quest_flags.get("skillq:boss_goblin_bomb_king", 0)) == 1,
		"a Survivor run counts a quarter of the hits, a boss in full (%s)" % str(s.quest_flags))
	survivor.quest_counts = {"hits_melee": 2}
	survivor.save_into(s)
	_check(int(s.quest_flags.get("skillq:hits_melee", 0)) == 2, "what was short of a hit carries over (%s)" % str(s.quest_flags))
	# A Survivor run saved in pieces (pause, close, continue) loses no race kills.
	for n in [3, 5, 4]:
		survivor.quest_counts = {"kills_skeleton": n}
		survivor.save_into(s)
	_check(int(s.quest_flags.get("skillq:kills_skeleton", 0)) == 3, "skeleton kills saved in pieces add up (%s)" % str(s.quest_flags))


## The counters Skill quests v3 added, from small sims and the sim's events.
func _test_new_counters() -> void:
	var player: FighterStats = BASE.duplicate()
	player.weapon = load("res://data/weapons/war_hammer/war_hammer.tres")
	# A Combo chain against a dummy: chains finished, poise broken, Melee hits.
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.max_health *= 10  # survives the whole chain whatever the damage tuning
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 20, 0), 4)
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 240:
		var input := SimInput.new()
		input.normal = i % 8 == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	var q := tally.quest_counts
	_check(int(q.get("chains", 0)) >= 1, "a Combo chain's last hit finishes a chain (%s)" % str(q))
	_check(int(q.get("poise_breaks", 0)) >= 1, "a hit that makes a fighter flinch breaks its poise (%s)" % str(q))
	_check(int(q.get("multi_hits", 0)) == 0 and int(q.get("far_hits", 0)) == 0 and int(q.get("kills", 0)) == 0, "one dummy close by: no multi-hit, far hit or kill (%s)" % str(q))
	# Three enemies in front, low on Health: one swing hits them all, kills count.
	var sim3 := CombatSim.new(CONFIG)
	sim3.add_fighter(player, Vector2i(0, 0), 0)
	for k in 3:
		var foe: FighterStats = DUMMY.duplicate()
		foe.ai_attack_interval = 0
		foe.refill_on_ko = false
		sim3.add_fighter(foe, Vector2i(player.body_radius + foe.body_radius + 25, (k - 1) * 56), 4)
	for k in range(1, 4):
		sim3.fighters[k].health_milli = 1000
	var t3 := SuperTally.new()
	t3.enabled = true
	for i in 120:
		var input := SimInput.new()
		input.normal = i % 8 == 0
		var inputs: Array[SimInput] = [input, SimInput.new(), SimInput.new(), SimInput.new()]
		sim3.step(inputs)
		t3.observe(sim3, 0, sim3.events)
	q = t3.quest_counts
	_check(int(q.get("kills", 0)) == 3, "three enemies defeated count three kills (%s)" % str(q))
	_check(int(q.get("multi_hits", 0)) == 1, "one swing that hits three counts one multi-hit (%s)" % str(q))
	# The defender's side, from the sim's events: guards, parries, evades, hits taken, statuses.
	var sim2 := CombatSim.new(CONFIG)
	sim2.add_fighter(player, Vector2i(0, 0), 0)
	sim2.add_fighter(dummy, Vector2i(400, 0), 4)
	var t2 := SuperTally.new()
	t2.enabled = true
	var events: Array[Dictionary] = [
		{"type": "block", "attacker": 1, "target": 0, "action": &"x"},
		{"type": "parry", "attacker": 1, "target": 0, "action": &"x", "perfect": false},
		{"type": "parry", "attacker": 1, "target": 0, "action": &"x", "perfect": true},
		{"type": "evade", "attacker": 1, "target": 0},
		{"type": "hit", "attacker": 1, "target": 0, "action": &"x"},
		{"type": "hit", "attacker": 0, "target": 1, "action": &"war_hammer_light"},
		{"type": "status", "target": 1, "status": &"burning"},
		{"type": "status", "target": 0, "status": &"rooted"},
	]
	t2.observe(sim2, 0, events)
	q = t2.quest_counts
	_check(int(q.get("guards", 0)) == 3 and int(q.get("parries", 0)) == 2 and int(q.get("perfect_parries", 0)) == 1,
		"a block and two parries are three guards, two parries, one Perfect (%s)" % str(q))
	_check(int(q.get("evades", 0)) == 1 and int(q.get("hits_taken", 0)) == 1, "an evade and a hit taken count (%s)" % str(q))
	_check(int(q.get("far_hits", 0)) == 1, "a hit from 400 px away is a far hit (%s)" % str(q))
	_check(int(q.get("status_burning", 0)) == 1 and not q.has("status_rooted"), "a status the player's hit put on counts, one on the player not (%s)" % str(q))
	# A comeback: under a quarter of max Health, then back over half.
	var me := sim2.fighters[0]
	me.health_milli = me.max_health() * 1000 / 10
	t2.observe(sim2, 0, [] as Array[Dictionary])
	me.health_milli = me.max_health() * 1000 * 6 / 10
	t2.observe(sim2, 0, [] as Array[Dictionary])
	t2.observe(sim2, 0, [] as Array[Dictionary])
	_check(int(t2.quest_counts.get("comebacks", 0)) == 1, "back from under 25%% Health is one comeback (%s)" % str(t2.quest_counts))
	# Floors: a clean one only without a fall; a Survivor run counts its feats at its share.
	t2.floor_cleared()
	_check(int(t2.quest_counts.get("floors", 0)) == 1 and int(t2.quest_counts.get("floors_clean", 0)) == 1, "a floor cleared without falling")
	t2.fell = true
	t2.floor_cleared()
	_check(int(t2.quest_counts.get("floors", 0)) == 2 and int(t2.quest_counts.get("floors_clean", 0)) == 1, "a floor after a fall is not clean")
	var c := CharacterSheet.new()
	c.archetype = &"barbarian"
	t2.save_into(c)
	_check(int(c.quest_flags.get("skillq:best:perfect_parries", 0)) == 1 and int(c.quest_flags.get("skillq:guards", 0)) == 3,
		"the run's counts and bests go into the character (%s)" % str(c.quest_flags))


## The leftovers settled 2026-11-04 (Ricardo): a two-type weapon counts for
## both its types, level steps are milestones, and the two feats of their own
## (one Super's kills, floors cleared without falling) are asked where they fit.
func _test_settled() -> void:
	var player: FighterStats = BASE.duplicate()
	player.weapon = load("res://data/weapons/sacred_mace/sacred_mace.tres")
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 20, 0), 4)
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 90:
		var input := SimInput.new()
		input.normal = i % 30 == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	var q := tally.quest_counts
	_check(int(q.get("hits_melee", 0)) >= 1 and int(q.get("hits_holy", 0)) == int(q.get("hits_melee", 0)),
		"a Melee and Holy weapon's hits count for both types (%s)" % str(q))
	# One Super cast's kills: the best is kept in full, whatever the share.
	var c := CharacterSheet.new()
	c.archetype = &"barbarian"
	var run := SuperTally.new()
	run.share_percent = SuperTally.SURVIVOR_SHARE
	run.best_cast_kills = 7
	run.save_into(c)
	_check(int(c.quest_flags.get("skillq:best:super_cast_kills", 0)) == 7, "the most one Super cast defeated is saved (%s)" % str(c.quest_flags))
	var low := 99
	var super_feats := 0
	var floor_feats := 0
	var purposes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_purposes.json")).skills
	for t in SkillQuests.themes(&"barbarian"):
		if not t.family in ["Weapon", "Class"]:
			continue
		for step in t.steps:
			if step.has("level"):
				low = mini(low, int(step.level))
			var counter := str(step.get("counter", ""))
			if counter == "best:super_cast_kills":
				super_feats += 1
				var a := SkillQuests.skill_of(step)
				_check(not a.is_special and str(purposes.get(a.resource_path, "")) in ["crowd", "burst"],
					"%s: one Super's kills are asked for a crowd clear or burst Super" % t.id)
				_check(SkillQuests.quest_text(t, step).begins_with("Defeat "), "its line reads well (%s)" % SkillQuests.quest_text(t, step))
			if counter == "floors_clean":
				floor_feats += 1
				_check(str(step.kind) == "feat" and SkillQuests.quest_text(t, step).ends_with("without falling"), "%s: a clean floor feat (%s)" % [t.id, SkillQuests.quest_text(t, step)])
	_check(low >= 2, "no level step asks for less than level 2 (%d)" % low)
	_check(low <= 4, "some level step opens early, at level 2 to 4 (%d)" % low)
	_check(super_feats >= 1 and floor_feats >= 1, "both feats are asked somewhere (%d, %d)" % [super_feats, floor_feats])


## Equipping from the book, the hidden boss hints, the tracker line, the
## first-time pointer and the boss met in a fight.
func _test_leftovers() -> void:
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var p := c.fighter_stats()
	# Equip: a Special goes in place of the slot filled longest ago.
	var specials := c.specials.filter(func(a): return CharacterSheet.meets(a, p) and CharacterSheet.usable(a, CharacterSheet.hands(p)))
	var t := SkillQuests.theme(&"barbarian", "bare__0")
	var free := SkillQuests.skill_of(t.steps[0]) if not t.is_empty() else null
	if free != null and free.is_special:
		c.learned(CharacterSheet.Kind.SPECIAL).append(free)
		p = c.fighter_stats()
		var k := SkillQuests.equip(c, free, p, -1)
		_check(k in [0, 1] and c.set_skills[k] == free, "a learned Special is equipped from the book (%d)" % k)
		var again := SkillQuests.equip(c, free, p, k)
		_check(again == k, "equipping it again keeps its slot")
		_check(SkillQuests.equip(c, free, p, k) == k and c.set_skills.count(free) == 1, "never in two slots")
	_check(specials.size() >= 1, "the kit has a usable Special")
	var unknown := SkillQuests.skill_of(SkillQuests.theme(&"barbarian", "melee_strength_0").steps[-1])
	_check(SkillQuests.equip(c, unknown, p) == -1, "a Skill not learned can't be equipped")
	# Boss hints.
	var bosses := SkillQuests.theme(&"barbarian", "bosses")
	var step: Dictionary = bosses.steps[0]
	_check(SkillQuests.quest_text_for(c, bosses, step) == SkillQuests.HIDDEN_BOSS, "a boss not met hides its name")
	var unit := str(step.counter).trim_prefix("boss_")
	SkillQuests.add(c, "seen_" + unit, 1)
	_check(SkillQuests.quest_text_for(c, bosses, step).begins_with("Defeat ") and SkillQuests.quest_text_for(c, bosses, step) != SkillQuests.HIDDEN_BOSS,
		"once met, the trophy names its boss")
	# Deed hints: the count stays secret until a fifth of the way.
	var guard := SkillQuests.theme(&"barbarian", "deed_parry")
	var dstep: Dictionary = guard.steps[0]
	_check(str(guard.get("hint", "")) != "", "the Perfect guard deed has a hint")
	c.quest_flags.erase(SkillQuests.counter_key(guard))
	SkillQuests.add(c, "perfect_parries", 1)
	_check(SkillQuests.quest_text_for(c, guard, dstep) == str(guard.hint) and SkillQuests.progress_text(c, guard, dstep) == "",
		"a deed barely started shows its hint, not its count")
	SkillQuests.add(c, "perfect_parries", int(dstep.count) / 5)
	_check(SkillQuests.quest_text_for(c, guard, dstep).begins_with("Land "), "a fifth of the way, the deed names its count")
	c.quest_flags.erase(SkillQuests.counter_key(guard))
	# The Ascension counts nothing: it names the stats it needs, no count, no hint.
	var ascension := SkillQuests.theme(&"barbarian", "form")
	_check(str(ascension.counter) == "" and int(ascension.steps[0].count) == 0 and not ascension.has("hint"), "the Ascension has no counter")
	_check(SkillQuests.quest_text_for(c, ascension, ascension.steps[0]) == "Reach 122 Strength", "the Ascension asks for its stats (%s)" % SkillQuests.quest_text_for(c, ascension, ascension.steps[0]))
	_check(SkillQuests.progress_text(c, ascension, ascension.steps[0]) == "Strength %d / 122" % c.fighter_stats().strength,
		"the Ascension shows the stat's progress, no count (%s)" % SkillQuests.progress_text(c, ascension, ascension.steps[0]))
	_check(SkillQuests.goal(c, ascension, ascension.steps[0]) == Vector2i(c.fighter_stats().strength, 122), "its bar is the stat")
	# Tracker and pointer.
	var melee := SkillQuests.theme(&"barbarian", "melee_strength_0")
	SkillQuests.add(c, str(melee.steps[1].counter), int(melee.steps[1].count) - 1)
	var line := SkillQuests.tracker_line(c)
	_check(line.contains("Melee"), "the tracker names the closest Skill quest (%s)" % line)
	_check(QuestGuide.spot_for(c) != &"book", "no book pointer before a Skill is learned")
	SkillQuests.add(c, str(melee.steps[1].counter), 1)
	SkillQuests.learn_earned(c)
	_check(QuestGuide.spot_for(c) == &"book", "the first Skill a quest teaches points at the book")
	c.quest_flags.erase(SkillQuests.BOOK_NEW)
	c.quest_flags[SkillQuests.BOOK_SEEN] = 1
	SkillQuests.add(c, str(melee.steps[2].counter), int(melee.steps[2].count))
	SkillQuests.learn_earned(c)
	_check(QuestGuide.spot_for(c) != &"book", "only the first time")
	# A boss in the fight is met.
	var player: FighterStats = BASE.duplicate()
	var boss: FighterStats = DUMMY.duplicate()
	boss.race = load("res://data/races/goblin.tres")
	boss.unit = load("res://data/units/goblin_bomb_king.tres")
	boss.team = 1
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(boss, Vector2i(300, 0), 4)
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 3:
		sim.step([SimInput.new(), SimInput.new()])
		tally.observe(sim, 0, sim.events)
	_check(int(tally.quest_counts.get("seen_goblin_bomb_king", 0)) == 1, "a boss in the fight is met, once (%s)" % str(tally.quest_counts))


## A press on the page already shown (a tap on a phone) rebuilds it without
## scrolling either column back to the top or moving the focus off the tile.
func _test_book_keeps_place(chest) -> void:
	chest.show_tab(GearChest.Tab.BOOK)
	var tiles: Array = chest._focusables(chest._list)
	_check(tiles.size() >= 3, "the book page has tiles to press (%d)" % tiles.size())
	if tiles.size() < 3:
		return
	var list_scroll: ScrollContainer = chest._list.get_parent()
	var slots_scroll: ScrollContainer = chest._slots.get_parent()
	# Short columns (as on a phone), so both scroll; then scroll them down.
	for scroll in [list_scroll, slots_scroll]:
		scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		scroll.custom_minimum_size = Vector2(scroll.custom_minimum_size.x, 60)
	await process_frame
	await process_frame
	# Tap the third tile: it takes the focus and its column scrolls to it.
	slots_scroll.scroll_vertical = 30
	tiles[2].grab_focus()
	await process_frame
	await process_frame
	var list_before := list_scroll.scroll_vertical
	var slots_before := slots_scroll.scroll_vertical
	chest._refresh(false)
	await process_frame
	await process_frame
	var again: Array = chest._focusables(chest._list)
	_check(chest.get_viewport().gui_get_focus_owner() == again[2], "a press keeps the focus on the pressed tile, not the first")
	_check(list_scroll.scroll_vertical == list_before, "a press keeps the page's scroll (%d, was %d)" % [list_scroll.scroll_vertical, list_before])
	_check(slots_scroll.scroll_vertical == slots_before, "a press keeps the pages list's scroll (%d, was %d)" % [slots_scroll.scroll_vertical, slots_before])
	_check(list_before > 0 and slots_before > 0, "the test window is small enough to scroll both columns (%d, %d)" % [list_before, slots_before])


func _test_book() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.name = "Reader"
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var t := SkillQuests.theme(&"barbarian", "melee_strength_0")
	SkillQuests.learn_earned(c)
	SkillQuests.add(c, str(t.steps[1].counter), int(t.steps[1].count))
	roster.slots[0] = c
	roster.save()
	var chest: GearChest = GearChest.new()
	chest.account_path = "user://test_skill_quests_account.json"
	root.add_child(chest)
	chest.next_tab = GearChest.Tab.BOOK
	chest.open(roster, 0)
	_check(chest.tab == GearChest.Tab.BOOK, "the lectern opens the Armory on its Skill book")
	_check(c.knows(SkillQuests.skill_of(t.steps[1])), "opening the book teaches what the counts reached")
	var labels: Array = chest.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check(labels.any(func(s): return s.begins_with("Melee (Strength) I  2/")), "the Melee page lists 1 learned (%s)" % str(labels.slice(0, 8)))
	_check("Skill trees" in labels, "the book has a Skill trees page")
	chest.picked = SkillQuests.visible_themes(c).size()
	chest._refresh(false)
	labels = chest.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	var switches: Array = chest.find_children("*", "Button", true, false).filter(func(b: Button): return b.toggle_mode)
	_check(not switches.is_empty() or labels.any(func(s): return s.begins_with("Locked: ")),
		"the forge page shows the equipped Super's modifiers (%s)" % str(labels.slice(0, 12)))
	# Reveal rules: the book shows a page only for what the character has met.
	var page_names := SkillQuests.visible_themes(c).map(func(x): return x.name)
	_check(page_names.any(func(n): return n.begins_with("Melee")) and page_names.any(func(n): return n.begins_with("Hyperarmor")) and page_names.any(func(n): return n.begins_with("Bare hands")), "weapon and class pages show at once (%s)" % str(page_names))
	_check(not page_names.any(func(n): return n in ["Goblins", "Skeletons", "Boss trophies", "Perfect guard"]), "race, boss and deed pages wait (%s)" % str(page_names))
	_check("Ascension" in page_names, "the Ascension page is always there (%s)" % str(page_names))
	_check(not page_names.any(func(n): return n.begins_with("Healing") or n.begins_with("Mark") or n.begins_with("Familiars")),
		"a Barbarian sees no pages for stats it has not got (%s)" % str(page_names))
	c.stats[3] = 12 # Spirit
	page_names = SkillQuests.visible_themes(c).map(func(x): return x.name)
	_check(page_names.any(func(n): return n.begins_with("Healing")), "Spirit points open the Healing page, whatever the archetype (%s)" % str(page_names))
	c.stats[3] = 0
	SkillQuests.add(c, "kills_skeleton", 1)
	SkillQuests.add(c, "seen_goblin_bomb_king", 1)
	SkillQuests.add(c, "perfect_parries", 1)
	page_names = SkillQuests.visible_themes(c).map(func(x): return x.name)
	_check(page_names.any(func(n): return n.begins_with("Skeleton")) and not page_names.any(func(n): return n.begins_with("Goblin")), "one skeleton kill opens the Skeleton page only (%s)" % str(page_names))
	_check("Boss trophies" in page_names and "Perfect guard" in page_names, "a boss met and a Perfect parry open their pages (%s)" % str(page_names))
	chest.close()
	chest.open(roster, 0)
	_check(chest.tab == GearChest.Tab.EQUIPMENT, "the Armory itself still opens on Equipment")
	await _test_book_keeps_place(chest)
	chest.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_skill_quests_account.json"))
	_finish()
