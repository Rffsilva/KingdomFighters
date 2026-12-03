extends SceneTree
## Trinity step 6a, the Skill cut (2026-12-02, docs/content/skill-cut.md): every class pool holds exactly its 12
## Specials and 5 Supers, the cut Skills are gone from the pools, the catalog, the starter shelves and the Skill
## quests, and a save that holds a cut Skill is swapped once, at load, for its closest kept Skill of the same class
## (the table is data/skill_swaps.json). Run with:
##   godot --headless --path . --script res://tests/test_skill_cut.gd

const POOLS := "res://data/skill_pools.json"
const SHELF_SUPERS := ["spirit_cannon", "giant_swing", "lightning_legs", "iron_body", "pressure_points",
	"meteor_drop_kick", "hundred_hand_slap", "lions_roar", "spinning_bird_kick"]

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_every_pool_holds_twelve_specials_and_five_supers,
		test_the_swap_table_covers_every_cut_skill_and_lands_on_a_kept_one,
		test_a_cut_skill_leaves_the_catalog_the_quests_and_the_shelves,
		test_a_save_with_cut_skills_is_swapped_once_at_load,
		test_two_cut_skills_swapped_to_one_take_one_slot,
		test_a_kept_skill_is_never_swapped,
		test_a_save_with_audit_deleted_skills_loads_and_drops_them,
	]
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


func _pools() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(POOLS))


func _kept() -> Dictionary:
	var out := {}
	for arch in _pools():
		for kind in _pools()[arch]:
			for p in _pools()[arch][kind]:
				out[String(p)] = arch
	return out


func test_every_pool_holds_twelve_specials_and_five_supers() -> void:
	var pools := _pools()
	_check(pools.size() == 10, "ten archetypes")
	for arch in pools:
		var specials: Array = pools[arch]["special"]
		var supers: Array = pools[arch].get("super", []) + pools[arch].get("ultimate", [])
		# The Druid and the Scholar hold their 12th Special as a NEW signature Skill.
		_check(specials.size() == 12, "%s has 12 Specials (%d)" % [arch, specials.size()])
		_check(supers.size() == 5, "%s has 5 Supers (%d)" % [arch, supers.size()])
		for p in specials + supers:
			_check(ResourceLoader.exists(p), "%s exists" % p)


func test_the_swap_table_covers_every_cut_skill_and_lands_on_a_kept_one() -> void:
	var table := SkillSwaps.table()
	_check(table.size() == 144, "144 cut Skills in the table (%d)" % table.size())
	var kept := _kept()
	for cut in table:
		var target: String = table[cut]
		_check(not ResourceLoader.exists("res://data/specials/%s.tres" % cut)
			and not ResourceLoader.exists("res://data/supers/%s.tres" % cut), "%s is gone" % cut)
		var path := "res://data/specials/%s.tres" % target
		if not kept.has(path):
			path = "res://data/supers/%s.tres" % target
		_check(kept.has(path), "%s -> %s is a kept pool Skill" % [cut, target])
		_check(not table.has(target), "%s is not itself swapped" % target)
		if kept.has(path):
			var a: ActionData = load(path)
			# A Special swaps to a Special, a Super to a Super.
			var was_special := ResourceLoader.exists("res://data/specials/%s.tres" % target)
			_check(a != null and a.is_special == was_special, "%s keeps its kind" % target)


func test_a_cut_skill_leaves_the_catalog_the_quests_and_the_shelves() -> void:
	var catalog: TrainingCatalog = load("res://data/training_catalog.tres")
	for a in catalog.specials + catalog.supers:
		_check(a != null and not SkillSwaps.table().has(String(a.id)) or a.resource_path.begins_with("res://data/bosses"),
			"%s is not a cut Skill" % (a.id if a else &"null"))
	var quests := FileAccess.get_file_as_string("res://data/skill_quests.json")
	for cut in SkillSwaps.table():
		_check(not quests.contains("/%s.tres" % cut), "no Skill quest teaches %s" % cut)
	for id in SHELF_SUPERS:
		_check(not ResourceLoader.exists("res://data/supers/%s.tres" % id), "the generic shelf Super %s is gone" % id)
	var archetypes: ArchetypeList = load("res://data/archetypes/all.tres")
	var pools := _pools()
	for arch in archetypes.archetypes:
		var own: Array = pools[String(arch.id)]["super"] + pools[String(arch.id)].get("ultimate", [])
		for s in arch.starter_supers:
			_check(own.has(s.resource_path), "%s's starter Super %s is one of its own" % [arch.id, s.id])
		_check(not arch.starter_supers.is_empty(), "%s has a level 1 Super" % arch.id)


func _sheet_with(specials: Array, supers: Array) -> Dictionary:
	var c := CharacterSheet.new()
	c.name = "Tester"
	var d := c.to_dict()
	d["specials"] = specials
	d["supers"] = supers
	d["set_skills"] = [specials[0] if not specials.is_empty() else "", "", supers[0] if not supers.is_empty() else "", ""]
	return d


func test_a_save_with_cut_skills_is_swapped_once_at_load() -> void:
	var table := SkillSwaps.table()
	var cut_special := "res://data/specials/piledriver.tres"
	var cut_super := "res://data/supers/bloodstorm.tres"
	var d := _sheet_with([cut_special], [cut_super])
	var c := CharacterSheet.from_dict(d)
	var want_special := "res://data/specials/%s.tres" % table["piledriver"]
	var want_super := "res://data/supers/%s.tres" % table["bloodstorm"]
	_check(c.specials.size() == 1 and c.specials[0].resource_path == want_special, "the learned Special is swapped for %s" % want_special)
	_check(c.supers.size() == 1 and c.supers[0].resource_path == want_super, "the learned Super is swapped for %s" % want_super)
	_check(c.set_skills[0] != null and c.set_skills[0].resource_path == want_special, "the equipped Special is swapped")
	_check(c.set_skills[2] != null and c.set_skills[2].resource_path == want_super, "the equipped Super is swapped")
	# Saved again, it holds only kept Skills: the swap happens once.
	var again := c.to_dict()
	_check(String(again["specials"][0]) == want_special and String(again["supers"][0]) == want_super, "the next save holds the kept Skills")
	var code := CharacterSheet.from_code(c.to_code(), CharacterSheet._default_rules())
	_check(code != null and code.specials.size() == 1 and code.specials[0].resource_path == want_special, "the code round trip keeps them")


func test_two_cut_skills_swapped_to_one_take_one_slot() -> void:
	var table := SkillSwaps.table()
	var first := ""
	var second := ""
	for a in table:
		for b in table:
			if a < b and table[a] == table[b] and ResourceLoader.exists("res://data/specials/%s.tres" % table[a]):
				first = a
				second = b
				break
		if first != "":
			break
	_check(first != "", "two cut Specials share a target")
	if first == "":
		return
	var d := _sheet_with(["res://data/specials/%s.tres" % first, "res://data/specials/%s.tres" % second], [])
	d["set_skills"] = ["res://data/specials/%s.tres" % first, "res://data/specials/%s.tres" % second, "", ""]
	var c := CharacterSheet.from_dict(d)
	_check(c.specials.size() == 1, "the learned list holds the kept Skill once (%d)" % c.specials.size())
	_check(c.set_skills[0] != null and c.set_skills[1] == null, "the second slot is emptied, not doubled")


func test_a_kept_skill_is_never_swapped() -> void:
	for path in _kept():
		_check(SkillSwaps.of(path) == path, "%s stays" % path)
	_check(SkillSwaps.of("res://data/bosses/malphas/hellfire_slam.tres") == "res://data/bosses/malphas/hellfire_slam.tres",
		"a boss move that shares a cut Skill's id is not swapped")


## The Skill audit of 2026-12-03 deleted the Skill files nothing used and left no swap for them (no player
## could own one): a save that names three of them still loads, drops them from the learned list, the slots,
## the XP and the tree points, and keeps its kept Skill.
func test_a_save_with_audit_deleted_skills_loads_and_drops_them() -> void:
	var gone := ["%s/aegis_of_faith.tres" % "res://data/specials", "%s/absolute_zero.tres" % "res://data/supers",
		"%s/mana_surge.tres" % "res://data/specials"]
	for g in gone:
		_check(not ResourceLoader.exists(g) and SkillSwaps.is_gone(g) and SkillSwaps.is_retired(g), "%s is gone" % g)
	var kept: String = _kept().keys()[0]
	var d := _sheet_with([gone[0], gone[2], kept], [gone[1]])
	d["set_skills"] = [gone[0], kept, gone[1], ""]
	d["skill_xp"] = {gone[0]: 500, kept: 500}
	d["upgrades"] = {gone[1]: ["power"]}
	var c := CharacterSheet.from_dict(d)
	_check(c != null, "the save loads")
	_check(c.specials.size() == 1 and c.specials[0].resource_path == kept, "only the kept Special is learned")
	_check(c.supers.is_empty(), "the gone Super is dropped")
	_check(c.set_skills[0] == null and c.set_skills[2] == null, "the slots of gone Skills are empty")
	_check(not c.skill_xp.has(gone[0]) and c.skill_xp.has(kept), "XP of a gone Skill is dropped, a kept Skill's stays")
	_check(c.upgrades.is_empty(), "tree points of a gone Skill are dropped")
	var again := c.to_dict()
	_check(not str(again).contains("aegis_of_faith"), "the next save no longer names it")
