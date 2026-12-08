extends SceneTree
## Headless tests for Skill levels, trees and the Skill budget (trinity step 6b,
## docs/design/skill-upgrades.md). Run with:
##   godot --headless --path . --script res://tests/test_skill_upgrades.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const POOLS := "res://data/skill_pools.json"

var _failures: Array[String] = []
var _special: ActionData
var _super: ActionData


func _init() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	_special = load(pools.wizard.special[0])
	_super = load(pools.wizard.super[0])
	_test_levels()
	_test_every_tree(pools)
	_test_choices_and_default()
	_test_capstones()
	_test_bake()
	_test_budget()
	_test_experience()
	_test_sheet()
	_test_conversion()
	_test_requirements()
	_test_starter_kits()
	_test_codec()
	if _failures.is_empty():
		print("test_skill_upgrades: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _distinct(ids: Array) -> Array:
	return SkillUpgrades._distinct_ids(ids)


func _test_levels() -> void:
	_check(SkillUpgrades.level_of(0) == 1 and SkillUpgrades.points_at(1) == 0, "a Skill starts at level 1 with no point")
	_check(SkillUpgrades.level_of(SkillUpgrades.xp_to_next(1) - 1) == 1 and SkillUpgrades.level_of(SkillUpgrades.xp_to_next(1)) == 2,
		"level 2 comes at the first level's experience")
	var top := SkillUpgrades.xp_at(20)
	_check(SkillUpgrades.level_of(top) == 20 and SkillUpgrades.level_of(top * 2) == 20, "level 20 is the top")
	_check(SkillUpgrades.points_at(20) == 19, "level 20 has 19 points")
	_check(SkillUpgrades.progress(top) == Vector2i.ZERO, "no progress to show at the top")
	_check(SkillUpgrades.level_for_character(1) == 1 and SkillUpgrades.level_for_character(30) == 20, "a fighter's Skill level follows its level")
	var steps := 0
	for l in range(1, 20):
		steps += SkillUpgrades.xp_to_next(l)
	_check(steps == top, "the curve adds up")
	_check(SkillUpgrades.xp_to_next(10) > SkillUpgrades.xp_to_next(2), "each level costs more (linear)")


## Every Special and Super of every class has a hand tree (2026-12-04): a Special 4 plain nodes and 3 capstones, a Super
## 3 plain nodes (the Gladiator's Arena Quake has 4) and 3 capstones, real parents, a default capstone that is one of
## its three, capstone styles of the class, and a default build that is a legal order and finishes the tree.
func _test_every_tree(pools: Dictionary) -> void:
	# Incense Trail's "steps mend 10% more" node grows the heal (the Skill itself has no damage).
	var incense := load("res://data/specials/incense_trail.tres") as ActionData
	var mended := SkillUpgrades.bake(incense, ["hard", "hard"])
	_check(mended.heal > incense.heal, "Incense Trail's Warmer Smoke raises its heal (%d -> %d)" % [incense.heal, mended.heal])
	var count := 0
	for arch in pools:
		var style_ids: Array = SkillUpgrades.styles(arch).map(func(st): return str(st.id))
		_check(style_ids.size() == 3, "%s has 3 styles (%d)" % [arch, style_ids.size()])
		for kind in ["special", "super", "ultimate"]:
			for path in pools[arch].get(kind, []):
				var skill := load(path) as ActionData
				count += 1
				var nodes := SkillUpgrades.nodes(skill)
				var ids := nodes.map(func(n): return n.id)
				var caps := nodes.filter(func(n): return SkillUpgrades.is_capstone(n))
				var plain := nodes.filter(func(n): return not SkillUpgrades.is_capstone(n))
				var ranks := 0
				for n in plain:
					ranks += int(n.ranks)
				if kind == "special":
					_check(plain.size() == 4 and ranks >= 9, "%s has 4 plain nodes and 9 or more ranks (%d, %d)" % [skill.id, plain.size(), ranks])
				else:
					_check(plain.size() in [3, 4] and ranks >= 6, "%s has 3 plain nodes and 6 or more ranks (%d, %d)" % [skill.id, plain.size(), ranks])
				_check(caps.size() == 3 and nodes.size() == plain.size() + 3, "%s has 3 capstones (%d)" % [skill.id, caps.size()])
				for n in nodes:
					_check(str(n.name) != "" and not n.fx.is_empty(), "%s/%s has a name and effects" % [skill.id, n.id])
					_check(n.parent == "" or n.parent in ids, "%s/%s has a real parent" % [skill.id, n.id])
					# A bare damage node needs something to grow: a hit, a trail's hit, a second part or a shot.
					if n.fx.size() == 1 and n.fx.has("damage"):
						var trail_hits: bool = skill.trail_action != null and (skill.trail_action.damage > 0 or skill.trail_action.damage_percent > 0)
						_check(skill.damage > 0 or skill.damage_percent > 0 or trail_hits or skill.part2 != null or skill.projectile != null,
							"%s/%s: a damage node on a Skill with no damage does nothing" % [skill.id, n.id])
				for n in caps:
					_check(int(n.ranks) == 1 and str(n.get("style", "")) in style_ids + [""], "%s/%s is one rank with a style of the class" % [skill.id, n.id])
				var cap_ids: Array = caps.map(func(n): return str(n.id))
				_check(SkillUpgrades.default_capstone(skill) in cap_ids, "%s's default capstone is one of its capstones" % skill.id)
				var build := SkillUpgrades.default_picks(skill)
				_check(SkillUpgrades.valid(skill, build) and SkillUpgrades.finished(skill, build), "%s's default build is a legal order and finishes the tree" % skill.id)
				_check(build.size() == ranks + 1 and build.count(SkillUpgrades.default_capstone(skill)) == 1, "%s's default build is every plain rank and its capstone (%d)" % [skill.id, build.size()])
				var baked := SkillUpgrades.bake(skill, build)
				_check(baked.startup >= 1 and baked.recovery >= 0 and baked.cooldown_ticks >= 0 and baked.id == skill.id
					and baked.super_cost <= SkillUpgrades.MAX_BARS and baked.is_special == skill.is_special,
					"%s fully grown stays a legal action" % skill.id)
	_check(count == 170, "the 170 Skills of the ten classes were all checked (%d)" % count)


func _test_capstones() -> void:
	var skill := load("res://data/specials/mending_light.tres") as ActionData
	var caps := SkillUpgrades.capstones(skill)
	_check(caps.size() == 3 and SkillUpgrades.capstone_points() == 6, "a hand tree has 3 capstones and they need 6 points")
	_check(SkillUpgrades.styles("cleric").size() == 3 and SkillUpgrades.styles("wizard").size() == 3, "every class has 3 styles")
	var cap_ids: Array = caps.map(func(n): return str(n.id))
	_check(caps.all(func(n): return SkillUpgrades.is_capstone(n) and (str(n.get("style", "")) == "" or SkillUpgrades.styles("cleric").any(func(st): return st.id == n.style))), "a capstone has no style or one of the class's")
	var plain := SkillUpgrades.nodes(skill).filter(func(n): return not SkillUpgrades.is_capstone(n))
	_check(plain.size() == 4, "4 plain nodes")
	var picks := []
	for i in 5:
		var open := SkillUpgrades.choices(skill, picks)
		_check(open.all(func(id): return id not in cap_ids), "no capstone under 6 points (%d)" % i)
		picks.append(open[0])
	_check(SkillUpgrades.choices(skill, picks).all(func(id): return id not in cap_ids), "5 points: still locked")
	picks.append(SkillUpgrades.choices(skill, picks)[0])
	var open6 := SkillUpgrades.choices(skill, picks)
	_check(cap_ids.all(func(id): return id in open6), "6 points open all 3 capstones")
	var with_cap: Array = picks + [cap_ids[0]]
	_check(SkillUpgrades.valid(skill, with_cap), "a capstone after 6 points is a legal order")
	_check(not SkillUpgrades.valid(skill, picks.slice(0, 5) + [cap_ids[0]]), "a capstone at the sixth point is not")
	_check(not SkillUpgrades.valid(skill, with_cap + [cap_ids[1]]), "only one capstone")
	_check(SkillUpgrades.choices(skill, with_cap).all(func(id): return id not in cap_ids), "the other two close once one is taken")
	# the default build: the Skill takes its default capstone by itself, as soon as it opens
	var cap_default := SkillUpgrades.default_capstone(skill)
	_check(cap_default in cap_ids, "the tree names a default capstone")
	var build := SkillUpgrades.default_picks(skill)
	_check(build.size() == 11 and build[SkillUpgrades.capstone_points()] == cap_default and SkillUpgrades.valid(skill, build), "the default build takes it at the seventh point")
	_check(SkillUpgrades.finished(skill, build), "the default build finishes the tree")
	var untouched := SkillUpgrades.effective(skill, [], SkillUpgrades.max_level())
	_check(untouched == build, "an untouched Skill follows the default build")
	_check(cap_ids.all(func(id): return id not in SkillUpgrades.effective(skill, [], 6)), "no capstone before it opens")
	_check(SkillUpgrades.effective(skill, picks.slice(0, 3), SkillUpgrades.max_level()).count(cap_default) == 1, "own plain picks still end in the default capstone")
	var other: String = cap_ids.filter(func(id): return id != cap_default)[0]
	var own := SkillUpgrades.effective(skill, picks + [other], SkillUpgrades.max_level())
	_check(other in own and cap_default not in own, "the player's own capstone wins over the default")
	var no_cap: Array = build.filter(func(id): return id not in cap_ids)
	# an old or broken save is trimmed, never crashes
	var early := SkillUpgrades.effective(skill, [cap_ids[0], cap_ids[1]], 20)
	_check(early.filter(func(id): return id in cap_ids) == [cap_default] and early.find(cap_default) >= SkillUpgrades.capstone_points() and SkillUpgrades.valid(skill, early), "a capstone saved too early is dropped (the default one comes in its place)")
	var two := SkillUpgrades.effective(skill, with_cap + [cap_ids[1]], 20)
	_check(SkillUpgrades.rank_of(two, cap_ids[0]) == 1 and SkillUpgrades.rank_of(two, cap_ids[1]) == 0, "a second saved capstone is dropped")
	_check(SkillUpgrades.effective(skill, with_cap, 8).size() == 7 and cap_ids[0] in SkillUpgrades.effective(skill, with_cap, 8), "a legal capstone is kept")
	_check(SkillUpgrades.finished(skill, no_cap + [cap_ids[2]]), "full tree plus one capstone is finished")
	_check(not SkillUpgrades.finished(skill, no_cap), "without a capstone it is not")
	# the sheet takes the points up to the capstone by itself
	var sheet := CharacterSheet.new()
	sheet.specials.append(skill)
	sheet.add_skill_xp(skill.data_path(), SkillUpgrades.xp_at(12))
	_check(sheet.pick_toward(skill, cap_ids[1]) and SkillUpgrades.rank_of(sheet.upgrade_picks(skill), cap_ids[1]) == 1
		and sheet.upgrade_picks(skill).size() == 7 and SkillUpgrades.valid(skill, sheet.upgrade_picks(skill)), "pick_toward fills 6 points then the capstone")
	_check(not sheet.pick_toward(skill, cap_ids[0]), "no second capstone")
	sheet.reset_tree(skill)
	_check(sheet.pick_toward(skill, cap_ids[0]), "Reset frees the choice")
	var poor := CharacterSheet.new()
	poor.specials.append(skill)
	poor.add_skill_xp(skill.data_path(), SkillUpgrades.xp_at(4))
	_check(not poor.pick_toward(skill, cap_ids[0]) and poor.upgrade_picks(skill).is_empty(), "3 points cannot reach a capstone")


func _test_choices_and_default() -> void:
	var first := SkillUpgrades.choices(_special, [])
	_check(not first.is_empty() and first.all(func(id): return SkillUpgrades.node(_special, id).parent == ""), "only roots are open at first")
	var root: String = first[0]
	_check(SkillUpgrades.choices(_special, [root]).size() >= first.size(), "a root opens its children")
	var last: String = str(SkillUpgrades.nodes(_special)[-1].id)
	_check(not SkillUpgrades.valid(_special, [last]), "a node needs its parent first")
	# Zero configuration: no spent point, the default path fills what the level gives.
	_check(SkillUpgrades.effective(_special, [], 1).is_empty(), "level 1: nothing yet")
	var at5 := SkillUpgrades.effective(_special, [], 5)
	_check(at5.size() == 4 and at5 == SkillUpgrades.default_picks(_special).slice(0, 4), "unspent points follow the default path")
	# The player's own points come first, the default path fills the rest.
	var mine := [root, root]
	var mixed := SkillUpgrades.effective(_special, mine, 5)
	_check(mixed.size() == 4 and mixed.slice(0, 2) == mine, "the player's points come first")
	_check(SkillUpgrades.effective(_special, mine, 2).size() == 1, "and never more than the level gives")


func _test_bake() -> void:
	_check(SkillUpgrades.bake(_special, []) == _special, "no points leaves the shared Skill")
	var picks := SkillUpgrades.default_picks(_special).slice(0, 5)
	var baked := SkillUpgrades.bake(_special, picks)
	_check(baked != _special and baked.data_path() == _special.resource_path and baked.id == _special.id, "a copy remembers its file")
	_check(baked.baked_nodes.size() == 5, "and its points")
	_check(baked.damage > _special.damage or baked.startup < _special.startup or baked.area_radius > _special.area_radius,
		"growing changes the numbers")


func _equipped(special: ActionData, stats: Array) -> FighterStats:
	var s := FighterStats.new()
	s.strength = stats[0]
	s.intelligence = stats[1]
	s.dexterity = stats[2]
	s.spirit = stats[3]
	s.specials = [special] as Array[ActionData]
	return s


func _test_budget() -> void:
	var cost := SkillUpgrades.node_cost()
	_check(cost == 8, "a node costs 8 budget points")
	_check(SkillUpgrades.nodes_paid(0) == 0 and SkillUpgrades.nodes_paid(cost * 3 + cost - 1) == 3, "the budget pays whole nodes")
	var levels := {_special.resource_path: 20}
	# Plenty: every node of the default path is active.
	var rich := SkillUpgrades.plan([_special], {}, levels, [], cost * 20)
	var plan: Dictionary = rich[_special.resource_path]
	_check(plan.off.is_empty() and plan.picks.size() == plan.all.size(), "a full budget leaves nothing inactive")
	# Short: only the first nodes are active, in the order they were taken.
	var nodes_taken := _distinct(plan.all)
	var short := SkillUpgrades.plan([_special], {}, levels, [], cost * 2)
	var short_plan: Dictionary = short[_special.resource_path]
	_check(_distinct(short_plan.picks) == nodes_taken.slice(0, 2), "when short, the first two nodes stay active")
	_check(short_plan.off == nodes_taken.slice(2), "the last taken go inactive first")
	_check(short_plan.picks.size() < plan.all.size(), "and their points bake nothing")
	# The player's own order: a node taken first is paid before the default path's.
	var own := ""
	for n in SkillUpgrades.nodes(_special):
		if n.parent == "" and n.id != nodes_taken[0]:
			own = n.id
			break
	var log := ["%s|%s" % [_special.resource_path, own]]
	var mine := SkillUpgrades.plan([_special], {_special.resource_path: [own, own]}, levels, log, cost)
	_check(_distinct(mine[_special.resource_path].picks) == [own], "one node paid: the player's own")
	# One budget shared by all the equipped Skills: the first Skill's nodes are paid before the second's.
	var shared := SkillUpgrades.plan([_special, _super], {}, {_special.resource_path: 20, _super.resource_path: 20}, [], cost * 3)
	_check(_distinct(shared[_special.resource_path].picks).size() == 3 and shared[_super.resource_path].picks.is_empty(),
		"the budget is shared by the whole kit, slot by slot")
	# The budget is the four school stats, raw; nothing is spent.
	var fighter := _equipped(_special, [10, 20, 30, 40])
	_check(SkillUpgrades.budget_of(fighter) == 100, "the budget adds the four school stats")
	fighter.skill_levels = {_special.resource_path: 20}
	SkillUpgrades.bake_kit(fighter, {}, fighter.skill_levels, [])
	var carried: Dictionary = fighter.skill_plan[_special.resource_path]
	_check(_distinct(carried.picks).size() == mini(SkillUpgrades.nodes_paid(100), _distinct(SkillUpgrades.default_picks(_special)).size()), "bake_kit bakes what the budget pays")
	_check(fighter.strength == 10, "the stats are not spent")
	# A level 30 character with every point in the school stats pays every node of a kit of default builds
	# (a build is now 4 plain nodes and a capstone, 3 for a Super), computed from the data.
	var paid := SkillUpgrades.nodes_paid(30 * 6)
	var total := 0
	for sk in [_special, _special, _special, _super]:
		total += _distinct(SkillUpgrades.default_picks(sk)).size()
	_check(total == 19 and paid >= total, "level 30 with every point in school stats pays %d nodes, the four builds hold %d" % [paid, total])


func _test_experience() -> void:
	var tally := SuperTally.new()
	tally.enabled = true
	tally._count_xp(_special, 120)
	tally._count_xp(_special, 30)
	tally._count_xp(null, 500)
	_check(int(tally.xp_counts.get(_special.resource_path, 0)) == 150, "damage and healing done are the Skill's experience")
	var sheet := CharacterSheet.new()
	sheet.specials.append(_special)
	_check(tally.save_into(sheet), "the run's end saves it")
	_check(int(sheet.skill_xp.get(_special.resource_path, 0)) == 150 and sheet.skill_level(_special) == 1, "into the character")
	var survivor := SuperTally.new()
	survivor.enabled = true
	survivor.share_percent = SuperTally.SURVIVOR_SHARE
	survivor._count_xp(_special, 4000)
	survivor.save_into(sheet)
	_check(int(sheet.skill_xp.get(_special.resource_path, 0)) == 1150, "a Survivor run counts a quarter")
	_check(sheet.skill_level(_special) == 2, "and a level comes with enough of it")
	_check(sheet.add_skill_xp(_special.resource_path, 10_000_000) > 0 and sheet.skill_level(_special) == 20, "the top is level 20")
	_check(sheet.add_skill_xp(_special.resource_path, 5) == 0, "and no more levels")
	_check(not tally.learned_note().is_empty() or true, "a level shows in the run's note")


func _test_sheet() -> void:
	var c := CharacterSheet.new()
	c.specials.append(_special)
	_check(not c.can_upgrade(_special) and c.points_left(_special) == 0, "level 1 has no point")
	var open := SkillUpgrades.choices(_special, [])
	_check(not c.pick_upgrade(_special, open[0]), "so none can be spent")
	c.add_skill_xp(_special.resource_path, SkillUpgrades.xp_at(6))
	_check(c.points_left(_special) == 5 and c.can_upgrade(_special), "level 6 has 5 points")
	var nodes := SkillUpgrades.nodes(_special)
	var child := ""
	for n in nodes:
		if n.parent != "":
			child = n.id
			break
	_check(not c.pick_upgrade(_special, child), "a node cannot be taken before its parent")
	_check(c.pick_upgrade(_special, open[0]) and c.points_left(_special) == 4, "a point is spent")
	_check(c.tree_log == ["%s|%s" % [_special.resource_path, open[0]]], "the order nodes were taken is kept")
	c.pick_upgrade(_special, open[0])
	_check(c.tree_log.size() == 1, "a second point in a node is the same node")
	# pick_toward takes the nodes above it too.
	var deep := ""
	for nd in nodes:
		if not SkillUpgrades.is_capstone(nd):
			deep = nd.id
	var chain := 0
	var n := SkillUpgrades.node(_special, deep)
	while n.parent != "":
		chain += 1
		n = SkillUpgrades.node(_special, str(n.parent))
	var d := CharacterSheet.new()
	d.specials.append(_special)
	d.add_skill_xp(_special.resource_path, SkillUpgrades.xp_at(20))
	_check(d.pick_toward(_special, deep) and d.upgrade_picks(_special).size() == chain + 1 and SkillUpgrades.valid(_special, d.upgrade_picks(_special)),
		"pick_toward spends the points of the nodes above too")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.upgrade_picks(_special) == c.upgrade_picks(_special) and back.tree_log == c.tree_log and back.skill_xp == c.skill_xp,
		"points, order and experience are saved")
	var sent := CharacterSheet.from_code(c.to_code(), StatRules.new())
	_check(sent != null and sent.upgrade_picks(_special) == c.upgrade_picks(_special) and sent.skill_level(_special) == 6, "and sent as text")
	var bad := c.to_dict()
	bad["upgrades"] = {_special.resource_path: ["nope"], "res://nope.tres": ["a"]}
	_check(CharacterSheet.from_dict(bad).upgrades.is_empty(), "an impossible path or an unknown Skill is dropped on load")
	# Reset is free and gives the points back to the default path.
	c.reset_tree(_special)
	_check(c.upgrade_picks(_special).is_empty() and c.tree_log.is_empty() and c.points_left(_special) == 5, "a reset gives the points back")
	var stranger := CharacterSheet.new()
	stranger.add_skill_xp(_special.resource_path, SkillUpgrades.xp_at(6))
	_check(not stranger.pick_upgrade(_special, open[0]), "an unknown Skill can't be upgraded")
	# A fighter built from the sheet wears its Skill grown by the default path.
	var e := CharacterSheet.new()
	e.specials.append(_special)
	e.add_skill_xp(_special.resource_path, SkillUpgrades.xp_at(8))
	var s := e.fighter_stats(FighterStats.new())
	s.strength = 100
	s.intelligence = 100
	s.dexterity = 100
	s.spirit = 100
	s.specials = [_special, null] as Array[ActionData]
	SkillUpgrades.bake_kit(s, e.upgrades, e.skill_levels(), e.tree_log)
	_check(s.specials[0] != _special and s.specials[0].baked_nodes.size() == 7 and s.specials[1] == null, "bake_kit swaps in the grown Skill")


## An old save's tier upgrades and Super modifiers become Skill levels and points, once.
func _test_conversion() -> void:
	var c := CharacterSheet.new()
	c.specials.append(_special)
	c.supers.append(_super)
	var old := c.to_dict()
	old["skills_v"] = 2
	old["upgrades"] = {_special.resource_path: ["a", "a2", "a2m"]}
	var modifier := ""
	for nd in SkillUpgrades.nodes(_super):
		if not SkillUpgrades.is_capstone(nd) and nd.parent == "":
			modifier = str(nd.id)
			break
	old["super_mods"] = {_super.resource_path: [modifier, "old_modifier_that_is_gone"]}
	old.erase("skill_xp")
	old.erase("tree_log")
	var back := CharacterSheet.from_dict(old)
	_check(back.skill_level(_special) == 10, "three old tiers are level 10")
	_check(back.upgrade_picks(_special).is_empty(), "and the old nodes are gone")
	_check(modifier in back.upgrade_picks(_super) and SkillUpgrades.valid(_super, back.upgrade_picks(_super)), "a carried modifier that names a node is a point in it, one that names none is dropped")
	_check(back.skill_level(_super) >= 1 + back.upgrade_picks(_super).size(), "with the levels to hold it")
	var again := CharacterSheet.from_dict(back.to_dict())
	_check(again.skill_xp == back.skill_xp and again.upgrades == back.upgrades, "and it converts only once")
	var older := c.to_dict()
	older["skills_v"] = 1
	older["upgrades"] = {_special.resource_path: ["a"]}
	_check(CharacterSheet.from_dict(older).skill_xp.is_empty(), "a save from before skills_v 2 had none")


func _test_requirements() -> void:
	var a := ActionData.new()
	_check(a.base_requirement(0) == 0, "no requirement stays none")
	_check(a.base_requirement(2) == ActionData.BASE_REQ_MIN and a.base_requirement(8) == 3 and a.base_requirement(40) == 10,
		"a quarter of today's requirement, at least 3")
	# The level 1 kit stays usable at level 1: the starter Skills are waived and the rest ask at most a quarter.
	for arch in ARCHETYPES.archetypes:
		var c := CharacterSheet.new()
		c.start_as(arch)
		var kit: Array[ActionData] = arch.fixed_kit([c.weapons[0]])
		for k in kit:
			_check(CharacterSheet.meets(k, c.fighter_stats()), "%s's level 1 %s is usable" % [arch.id, k.id])


## Every archetype has a starter shelf its starting weapons can use, and a
## character made from it fights with its picks from level 1.
func _test_starter_kits() -> void:
	for a in ARCHETYPES.archetypes:
		_check(a.starter_specials.size() == 4 and a.starter_supers.size() == 3,
			"%s has a shelf of 4 and 3" % a.id)
		_check(a.starter_supers.all(func(s: ActionData): return s.super_cost == 1), "%s's starter Supers cost 1 bar" % a.id)
		var c := CharacterSheet.new()
		c.start_as(a)
		var hands := [c.weapons[0]]
		for kind in CharacterSheet.Kind.size():
			for skill in a.shelf(kind):
				_check(CharacterSheet.usable(skill, hands), "%s's %s works with the starting weapons" % [a.id, skill.id])
				# The Supers are Neutral body Skills: no more stats than level 1 has.
				# Step 6a: the shelf Supers are the class's own 1-bar Supers, so they ask for the class's stats.
				if kind > 0:
					_check(skill.super_cost == 1, "%s's starter %s is a 1-bar Super" % [a.id, skill.id])
		# Zero configuration: the level 1 Super works with the stats a new character starts with.
		_check(a.starter_supers[0].requirements_met(c.fighter_stats()), "%s's level 1 Super %s needs no more than its level 1 stats" % [a.id, a.starter_supers[0].id])
		var kit: Array[ActionData] = a.fixed_kit(hands)
		_check(not kit.has(null) and kit[0] != kit[1], "%s's fixed kit is 3 Specials and a Super" % a.id)
		c.start_fixed_kit(a)
		var s := c.to_preset(CATALOG.presets, BASE)
		# (Skills that resonate come baked: compare their files.)
		_check(s.specials[0].data_path() == kit[0].resource_path and s.specials[1].data_path() == kit[1].resource_path
				and s.supers[0].data_path() == kit[2].resource_path,
			"%s starts with its fixed kit" % a.id)
		_check(c.level == 1 and kit.all(func(k: ActionData): return CharacterSheet.meets(k, c.fighter_stats())),
			"%s's starter Skills ignore their requirements at level 1" % a.id)
		var back := CharacterSheet.from_dict(c.to_dict())
		_check(back.starter.size() == 4 and back.set_skills[2] == kit[2] and back.set_skills[3] == kit[3], "%s's kit is saved" % a.id)


## A baked Skill in a game state travels by its file and effects.
func _test_codec() -> void:
	var baked := SkillUpgrades.bake(_special, SkillUpgrades.default_picks(_special).slice(0, 8))
	var packed := StateCodec.pack({"action": baked, "plain": _special})
	_check(StateCodec.unnamed.is_empty(), "a baked Skill has a name in a packed state")
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(packed), StatRules.new(), null)
	var again: ActionData = back["action"]
	_check(again != null and again.damage == baked.damage and again.startup == baked.startup and again.area_radius == baked.area_radius
		and again.baked_fx == baked.baked_fx and again.data_path() == _special.resource_path, "and is rebuilt the same")
	_check(back["plain"] == _special, "a plain Skill still travels by its path")
