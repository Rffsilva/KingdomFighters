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
	_check(cheap.cooldown_ticks == FIREBALL.cooldown_ticks * 75 / 100, "Tempo: costs 25% less")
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
	for list in [CATALOG.specials, CATALOG.supers]:
		for skill in list:
			if skill == null:
				continue
			count += 1
			_check(not SkillUpgrades.node(skill, "a").is_empty(), "%s has a tree" % skill.id)
			for path in [["a", "a1", "a1m"], ["a", "a1", "a1n"], ["a", "a2", "a2m"], ["a", "a2", "a2n"],
					["b", "b1", "b1m"], ["b", "b1", "b1n"], ["b", "b2", "b2m"], ["b", "b2", "b2n"]]:
				var baked := SkillUpgrades.bake(skill, path)
				_check(baked.startup >= 1 and baked.recovery >= 0 and baked.cooldown_ticks >= 0,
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
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.upgrade_picks(FIREBALL) == ["a", "a2", "a2m"], "upgrades are saved")
	var sent := CharacterSheet.from_code(c.to_code(), StatRules.new())
	_check(sent != null and sent.upgrade_picks(FIREBALL) == ["a", "a2", "a2m"], "upgrades are sent as text")
	var bad := c.to_dict()
	bad["upgrades"] = {FIREBALL.resource_path: ["a", "b1"], "res://nope.tres": ["a"]}
	_check(CharacterSheet.from_dict(bad).upgrades.is_empty(), "an impossible path or an unknown Skill is dropped on load")
	# Saves from before skill rework 2 step 3 drop their upgrade picks.
	var old := c.to_dict()
	old.erase("skills_v")
	_check(CharacterSheet.from_dict(old).upgrades.is_empty(), "an old save's upgrade picks are dropped")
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
	var baked := SkillUpgrades.bake(FIREBALL, ["a", "a1"])
	var packed := StateCodec.pack({"action": baked, "plain": FIREBALL})
	_check(StateCodec.unnamed.is_empty(), "a baked Skill has a name in a packed state")
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(packed), StatRules.new(), null)
	var again: ActionData = back["action"]
	_check(again != null and again.damage == baked.damage and again.projectile.speed == baked.projectile.speed
		and again.data_path() == FIREBALL.resource_path, "and is rebuilt the same")
	_check(back["plain"] == FIREBALL, "a plain Skill still travels by its path")
