extends SceneTree
## Headless tests for Skill upgrade trees
## (docs/design/skill-upgrades.md). Run with:
##   godot --headless --path . --script res://tests/test_skill_upgrades.gd

const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_trees()
	_test_bake()
	_test_every_skill()
	_test_sheet()
	_test_starter_kits()
	_test_codec()
	_test_respec()
	_test_view()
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


func _test_trees() -> void:
	_check(SkillUpgrades.choices([]) == ["a", "b"], "tier I offers two nodes")
	_check(SkillUpgrades.choices(["a"]) == ["a1", "a2"], "tier II branches from the first pick")
	_check(SkillUpgrades.choices(["b", "b2"]) == ["b2m", "b2n"], "two Mutations follow tier II")
	_check(SkillUpgrades.choices(["a", "a1", "a1m"]).is_empty() and SkillUpgrades.finished(["a", "a1", "a1m"]), "a tree is 3 picks deep")
	_check(SkillUpgrades.valid(FIREBALL, ["a", "a2", "a2m"]), "a real path is valid")
	_check(not SkillUpgrades.valid(FIREBALL, ["a", "b1"]), "a node from the other branch is not")
	for kind in ["attack", "support"]:
		var tree: Dictionary = SkillUpgrades.data()["trees"][kind]
		_check(tree.size() == 14, "%s tree has 14 nodes" % kind)
		for id in tree:
			_check(int(tree[id]["tier"]) == id.length() if id.length() < 3 else int(tree[id]["tier"]) == 3, "%s/%s tier matches its id" % [kind, id])
			_check(str(tree[id]["name"]) != "" and not tree[id]["fx"].is_empty(), "%s/%s has a name and effects" % [kind, id])


func _test_bake() -> void:
	_check(SkillUpgrades.bake(FIREBALL, []) == FIREBALL, "no upgrades leaves the shared Skill")
	var power := SkillUpgrades.bake(FIREBALL, ["a"])
	_check(power != FIREBALL and power.damage == 12, "Power: +20% of a spell's 10 damage")
	_check(FIREBALL.damage == 10, "baking never changes the shared data")
	_check(power.baked_from == FIREBALL.resource_path and power.data_path() == FIREBALL.resource_path, "a copy remembers its file")
	_check(power.id == FIREBALL.id and power.baked_nodes == PackedStringArray(["a"]), "a copy keeps its id and nodes")
	var quick := SkillUpgrades.bake(FIREBALL, ["b"])
	_check(quick.startup == FIREBALL.startup - 2 and quick.recovery == FIREBALL.recovery - 3, "Technique: faster")
	var cheap := SkillUpgrades.bake(FIREBALL, ["b", "b1"])
	_check(cheap.mana_cost == 19 and cheap.stamina_cost == 8, "Tempo: costs 25% less (25 -> 19)")
	var reach := SkillUpgrades.bake(FIREBALL, ["a", "a1"])
	_check(reach.projectile != FIREBALL.projectile and reach.projectile.speed > FIREBALL.projectile.speed, "Reach: a faster projectile, its own copy")
	var guard := SkillUpgrades.bake(FIREBALL, ["b", "b2"])
	_check(guard.invulnerable_from == 0 and guard.invulnerable_frames == 6 and int(guard.poise) == int(FIREBALL.poise) + 1, "Resolve: guard frames and poise")
	var mutated := SkillUpgrades.bake(FIREBALL, ["a", "a2", "a2m"])
	_check(mutated.hit_status != null and mutated.hit_status.id == &"slowed", "Affliction: Fireball (Zoning) slows")
	_check("Base damage 10 -> 12" in SkillUpgrades.diff_lines(FIREBALL, [], "a"), "the preview reads the Skill's own numbers")


## Every Skill has a tree it can finish along every path, and baking it keeps
## the Skill a legal action.
func _test_every_skill() -> void:
	var count := 0
	for list in [CATALOG.specials, CATALOG.supers, CATALOG.ultimates]:
		for skill in list:
			if skill == null:
				continue
			count += 1
			_check(not SkillUpgrades.node(skill, "a").is_empty(), "%s has a tree" % skill.id)
			for path in [["a", "a1", "a1m"], ["a", "a1", "a1n"], ["a", "a2", "a2m"], ["a", "a2", "a2n"],
					["b", "b1", "b1m"], ["b", "b1", "b1n"], ["b", "b2", "b2m"], ["b", "b2", "b2n"]]:
				var baked := SkillUpgrades.bake(skill, path)
				_check(baked.startup >= 1 and baked.recovery >= 0 and baked.mana_cost >= 0 and baked.stamina_cost >= 0,
					"%s along %s stays legal" % [skill.id, path])
				_check(baked.id == skill.id and baked.is_special == skill.is_special and baked.super_cost == skill.super_cost,
					"%s along %s keeps its kind and cost" % [skill.id, path])
	_check(count > 400, "the catalog's Skills were all checked (%d)" % count)


func _test_sheet() -> void:
	var c := CharacterSheet.new()
	c.specials.append(FIREBALL)
	_check(c.can_upgrade(FIREBALL), "a known Skill can be upgraded")
	_check(not c.pick_upgrade(FIREBALL, "a1"), "tier II can't be picked first")
	_check(c.pick_upgrade(FIREBALL, "a") and c.pick_upgrade(FIREBALL, "a2") and c.pick_upgrade(FIREBALL, "a2m"), "three picks finish a tree")
	_check(not c.can_upgrade(FIREBALL) and not c.pick_upgrade(FIREBALL, "b"), "a finished tree takes no more")
	_check(c.upgrades_picked() == 3, "the picks are counted")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.upgrade_picks(FIREBALL) == ["a", "a2", "a2m"], "upgrades are saved")
	var sent := CharacterSheet.from_code(c.to_code(), StatRules.new())
	_check(sent != null and sent.upgrade_picks(FIREBALL) == ["a", "a2", "a2m"], "upgrades are sent as text")
	var bad := c.to_dict()
	bad["upgrades"] = {FIREBALL.resource_path: ["a", "b1"], "res://nope.tres": ["a"]}
	_check(CharacterSheet.from_dict(bad).upgrades.is_empty(), "an impossible path or an unknown Skill is dropped on load")
	var stranger := CharacterSheet.new()
	_check(not stranger.pick_upgrade(FIREBALL, "a"), "an unknown Skill can't be upgraded")
	# A fighter wears the upgraded copy.
	var s := c.fighter_stats(FighterStats.new())
	s.specials = [FIREBALL, null] as Array[ActionData]
	SkillUpgrades.bake_kit(s, c.upgrades)
	_check(s.specials[0].damage > FIREBALL.damage and s.specials[1] == null, "bake_kit swaps in the upgraded Skill")


## Every archetype has a starter shelf its starting weapons can use, and a
## character made from it fights with its picks from level 1.
func _test_starter_kits() -> void:
	for a in ARCHETYPES.archetypes:
		_check(a.starter_specials.size() == 4 and a.starter_supers.size() == 3 and a.starter_ultimates.size() == 3,
			"%s has a shelf of 4, 3 and 3" % a.id)
		var c := CharacterSheet.new()
		c.start_as(a)
		var hands := [c.weapons[0], c.weapons[1]]
		for kind in 3:
			for skill in a.shelf(kind):
				_check(CharacterSheet.usable(skill, hands), "%s's %s works with the starting weapons" % [a.id, skill.id])
				# The Supers and Ultimates are Neutral body Skills: no more stats than level 1 has.
				if kind > 0:
					_check(not skill.has_requirements(), "%s's starter %s needs no stats" % [a.id, skill.id])
		var kit: Array[ActionData] = [a.starter_specials[0], a.starter_specials[1], a.starter_supers[0], a.starter_ultimates[0]]
		c.start_kit(kit)
		var s := c.to_preset(CATALOG.presets, BASE)
		# (Skills that resonate come baked: compare their files.)
		_check(s.specials[0].data_path() == kit[0].resource_path and s.specials[1].data_path() == kit[1].resource_path
				and s.supers[0].data_path() == kit[2].resource_path and s.ultimate.data_path() == kit[3].resource_path,
			"%s starts with the kit it picked" % a.id)
		_check(c.level == 1 and kit.all(func(k: ActionData): return CharacterSheet.meets(k, c.fighter_stats())),
			"%s's starter Skills ignore their requirements at level 1" % a.id)
		var back := CharacterSheet.from_dict(c.to_dict())
		_check(back.starter.size() == 4 and back.set_skills[3] == kit[3], "%s's kit is saved" % a.id)


## A baked Skill in a game state travels by its file and effects.
func _test_codec() -> void:
	var baked := SkillUpgrades.bake(FIREBALL, ["a", "a1"])
	var packed := StateCodec.pack({"action": baked, "plain": FIREBALL})
	_check(StateCodec.unnamed.is_empty(), "a baked Skill has a name in a packed state")
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(packed), StatRules.new(), null)
	var again: ActionData = back["action"]
	_check(again != null and again.damage == baked.damage and again.projectile.speed == baked.projectile.speed
		and again.data_path() == FIREBALL.resource_path, "and is rebuilt the same")
	_check(back["plain"] == FIREBALL, "a plain Skill still travels by its path")


## A tree can be taken back for free and its picks spent again.
func _test_respec() -> void:
	var c := CharacterSheet.new()
	c.specials.append(FIREBALL)
	c.pick_upgrade(FIREBALL, "a")
	c.pick_upgrade(FIREBALL, "a1")
	_check(c.reset_tree(FIREBALL) == 2 and c.upgrade_picks(FIREBALL).is_empty() and c.upgrade_credits[0] == 2, "resetting a tree frees its picks")
	_check(c.reset_tree(FIREBALL) == 0, "an empty tree frees nothing")
	_check(not c.credit_pick(FIREBALL, "a1"), "a freed pick still follows the tree")
	_check(c.credit_pick(FIREBALL, "b") and c.credit_pick(FIREBALL, "b2") and c.upgrade_credits[0] == 0, "freed picks go into a different branch")
	_check(not c.credit_pick(FIREBALL, "b2n"), "and run out")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.upgrade_credits == c.upgrade_credits and back.upgrade_picks(FIREBALL) == ["b", "b2"], "credits are saved")
	c.upgrade_credits[0] = 3
	c.reset_all_trees()
	_check(c.upgrade_credits[0] == 5 and c.upgrades.is_empty(), "resetting every tree frees them all")


## The tree screen has a button per node and marks what can be taken.
func _test_view() -> void:
	var c := CharacterSheet.new()
	c.specials.append(FIREBALL)
	c.pick_upgrade(FIREBALL, "a")
	var view := SkillTreeView.new()
	root.add_child(view)
	view.setup(c, CharacterSheet.Kind.SPECIAL, true, FIREBALL)
	_check(view._buttons.size() == 14, "a button for each of the 14 nodes")
	_check(view._state("a", ["a"]) == "taken" and view._state("a1", ["a"]) == "next" and view._state("b", ["a"]) == "closed"
		and view._state("b1", ["a"]) == "closed" and view._state("a1m", ["a"]) == "later" and view._state("a2n", ["a", "a1"]) == "closed",
		"node states: taken, next, closed, later")
	var rects := {}
	for id in view._buttons:
		rects[(view._buttons[id] as Button).position] = true
	_check(rects.size() == 14, "no two nodes share a place")
	# Pad navigation: each direction goes where it points.
	var b: Dictionary = view._buttons
	var step := func(id: String, dir: String) -> String:
		var from: Button = b[id]
		var path: NodePath = from.get("focus_neighbor_" + {"up": "top", "down": "bottom"}.get(dir, dir))
		var to := from.get_node(path)
		for k in b:
			if b[k] == to:
				return k
		return "list" if to is Button else "?"
	_check(not MenuNav.handles(b["a"], "ui_up") and not MenuNav.handles(b["a"], "ui_right"), "tree nodes keep their own arrows")
	_check(step.call("a", "right") == "a1", "right from a taken tier I goes to its next tier")
	_check(step.call("a1", "right") == "a1m" and step.call("a1m", "left") == "a1" and step.call("a1", "left") == "a", "right and left walk a branch")
	_check(step.call("a1m", "down") == "a1n" and step.call("a1n", "up") == "a1m", "mutations go up and down")
	_check(step.call("a1", "down") == "a2" and step.call("a", "down") == "b", "up and down keep the column")
	_check(step.call("a1m", "up") == "a1m" and step.call("b2n", "down") == "b2n", "column ends stay put")
	_check(step.call("a", "left") == "list", "left from tier I returns to the Skill list")
	var listed: Array = []
	for child in view._list.get_children():
		listed.append(child)
	_check(not listed.is_empty() and not MenuNav.handles(listed[0], "ui_right")
		and listed[0].get_node(listed[0].focus_neighbor_right) == b["a1"], "right from the list enters the tree at the next pick")
	view.queue_free()
