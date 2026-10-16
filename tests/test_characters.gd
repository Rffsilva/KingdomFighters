extends SceneTree
## Headless tests for the Characters screen: Skill offers, level unlocks,
## saving the slots and a whole level 1 to 30 run. Run with:
##   godot --headless --path . --script res://tests/test_characters.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const TEST_SAVE := "user://test_characters.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_weight()
	_test_ranges()
	_test_roll()
	_test_unlocks()
	_test_roster()
	_test_to_preset()
	_test_screen.call_deferred()


func _skill(str_req: int, int_req: int, spirit_req := 0) -> ActionData:
	var a := ActionData.new()
	a.requires_strength = str_req
	a.requires_intelligence = int_req
	a.requires_spirit = spirit_req
	return a


func _stats(strength: int, intelligence: int, spirit := 0, endurance := 0) -> FighterStats:
	var s := FighterStats.new()
	s.strength = strength
	s.intelligence = intelligence
	s.spirit = spirit
	s.endurance = endurance
	return s


func _test_weight() -> void:
	var s := _stats(20, 5)
	# The character's points in the stats the Skill requires, added up.
	_check(SkillOffers.weight(_skill(10, 5), s) == 25, "Str / Int Skill weighs Str + Int")
	_check(SkillOffers.weight(_skill(45, 0), s) == 20, "Str Skill weighs Str, whatever it requires")
	_check(SkillOffers.weight(_skill(0, 0, 10), s) == 0, "Spirit Skill weighs 0 without Spirit")


func _test_ranges() -> void:
	# Weights 20 then 10: the first Skill holds 1 to 20, the second 21 to 30.
	var s := _stats(20, 10)
	var list: Array[ActionData] = [_skill(5, 0), _skill(0, 5)]
	_check(SkillOffers.index_of_roll(list, s, 1) == 0, "roll 1 is the first Skill")
	_check(SkillOffers.index_of_roll(list, s, 20) == 0, "roll 20 is the first Skill")
	_check(SkillOffers.index_of_roll(list, s, 21) == 1, "roll 21 is the second Skill")
	_check(SkillOffers.index_of_roll(list, s, 30) == 1, "roll 30 is the second Skill")
	# Over many rolls each Skill comes up about as often as its share.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var firsts := 0
	for i in 3000:
		if SkillOffers.pick(list, s, rng) == 0:
			firsts += 1
	_check(firsts > 1850 and firsts < 2150, "a weight of 20 out of 30 comes up about 2 times in 3 (%d / 3000)" % firsts)


func _test_roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var s := _stats(10, 0)
	var known: Array[ActionData] = []
	for n in 50:
		var offer := SkillOffers.roll(CATALOG.specials, s, known, 3, rng)
		_check(offer.size() == 3, "a Strength character gets 3 Specials")
		var distinct := {}
		for skill in offer:
			distinct[skill] = true
			_check(SkillOffers.weight(skill, s) > 0, "%s shares a stat" % skill.display_name)
		_check(distinct.size() == offer.size(), "no Skill twice in one offer")
	# Skills whose requirements are met come first: Str 10 meets Ground Slam
	# and Stomp (Str 10) only, so both are always offered.
	var offer := SkillOffers.roll(CATALOG.specials, s, known, 3, rng)
	var names := offer.map(func(a): return a.display_name)
	_check("Ground Slam" in names and "Stomp" in names, "Skills with their requirements met come first")
	# Known Skills aren't offered again.
	var ground_slam: ActionData = offer[names.find("Ground Slam")]
	known.append(ground_slam)
	for n in 20:
		_check(ground_slam not in SkillOffers.roll(CATALOG.specials, s, known, 3, rng), "known Skill left out")
	# No points in a stat any Skill requires: nothing to offer.
	_check(SkillOffers.roll(CATALOG.specials, _stats(0, 0, 0, 10), [], 3, rng).is_empty(),
		"Endurance only: no offer")


func _test_unlocks() -> void:
	var r := StatRules.new()
	_check(CharacterSheet.unlocks_at(1, r).is_empty(), "nothing at level 1")
	_check(CharacterSheet.unlocks_at(3, r) == [CharacterSheet.Kind.SPECIAL], "a Special at level 3")
	_check(CharacterSheet.unlocks_at(10, r) == [CharacterSheet.Kind.SUPER, CharacterSheet.Kind.ULTIMATE],
		"a Super and an Ultimate at level 10")
	var totals := [0, 0, 0]
	for lvl in range(2, r.max_level + 1):
		for kind in CharacterSheet.unlocks_at(lvl, r):
			totals[kind] += 1
	_check(totals == [10, 6, 3], "10 Specials, 6 Supers, 3 Ultimates by level 30 (%s)" % [totals])
	_check(CharacterSheet.points_at(1, r) == 0 and CharacterSheet.points_at(30, r) == 145, "145 points at 30")


func _test_roster() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ada"
	c.level = 7
	c.stats = [10, 20, 0, 0, 0, 0, 0]
	c.specials = [CATALOG.specials[0], CATALOG.specials[1]]
	roster.slots[1] = c
	roster.save()
	var loaded := CharacterRoster.new(TEST_SAVE)
	loaded.load_saved()
	var back: CharacterSheet = loaded.slots[1]
	_check(loaded.slots[0] == null and loaded.slots[2] == null, "empty slots stay empty")
	_check(back != null and back.name == "Ada" and back.level == 7, "name and level saved")
	_check(back != null and back.stats == c.stats, "stats saved")
	_check(back != null and back.specials == c.specials, "Specials saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _test_to_preset() -> void:
	var by_name := {}
	for p in CATALOG.presets:
		by_name[p.display_name] = p
	# A Strength / Intelligence character dresses like the Druid.
	var c := CharacterSheet.new()
	c.name = "Dru"
	c.level = 12
	c.stats = [25, 20, 0, 0, 5, 5, 0]
	var thorn: ActionData = load("res://data/specials/thorn_lash.tres")
	var pillar: ActionData = load("res://data/specials/holy_pillar.tres")
	var arcane_orb: ActionData = load("res://data/specials/arcane_orb.tres")
	c.specials = [thorn, pillar, arcane_orb]
	var p := c.to_preset(CATALOG.presets, PLAYER)
	var druid: FighterStats = by_name["Druid"]
	_check(c.closest_preset(CATALOG.presets) == druid, "Str / Int is closest to the Druid")
	_check(p.weapon == druid.weapon and p.chest == druid.chest, "the Druid's weapons and armor")
	_check(p.display_name == "Dru" and p.level == 12 and p.strength == 25 and p.intelligence == 20,
		"the character's name, level and stats")
	_check(p.max_health == PLAYER.max_health, "the base fighter's numbers")
	_check(p.learned_specials == c.specials, "learned Skills carried")
	# Only Skills the set's weapons can use are equipped, in learned order.
	for a in p.specials:
		if a:
			_check(a.required_class == ActionData.WeaponClass.NONE or p.weapon.has_type(a.required_class)
				or (p.off_hand and p.off_hand.has_type(a.required_class)), "%s usable in set 1" % a.display_name)
	_check(p.specials.size() == 3 and p.supers.size() == 2, "3 Special and 2 Super slots")
	_check(p.specials[0] == thorn, "first learned usable Special in slot 1")
	_check(pillar not in p.specials and pillar not in p.specials_2, "Holy Pillar left out: no Holy weapon")
	# A Precision character dresses like the Fencer.
	var f := CharacterSheet.new()
	f.stats = [0, 0, 30, 0, 0, 0, 0]
	_check(f.closest_preset(CATALOG.presets) == by_name["Fencer"], "Precision is closest to the Fencer")
	# Saved characters show up for the Training Room and Versus.
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[2] = c
	roster.save()
	var playable := CharacterRoster.playable(CATALOG.presets, PLAYER, TEST_SAVE)
	_check(playable.size() == 1 and playable[0].display_name == "Dru", "saved characters are playable")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


## Rerolls: a limited number per kind for the character's life, each
## rolling Skills other than the ones shown; the offer and the spent rerolls
## survive leaving the level halfway.
func _test_rerolls(screen) -> void:
	var r: StatRules = screen.rules
	var c := CharacterSheet.new()
	c.name = "Rex"
	c.level = 2
	c.stats = [5, 5, 0, 0, 0, 0, 0]
	screen.roster.slots[1] = c
	screen.roster.save()
	screen._start_level(1)
	while screen._points_left() > 0:
		screen._change(0, 1, true)
	screen._after_stats()
	_check(screen._page == Screen.Page.OFFER, "level 3 offers a Special")
	var first: Array[ActionData] = screen._offer.duplicate()
	screen._reroll(CharacterSheet.Kind.SPECIAL)
	var second: Array[ActionData] = screen._offer.duplicate()
	_check(screen._draft.rerolls_left(CharacterSheet.Kind.SPECIAL, r) == r.special_rerolls - 1, "a reroll is spent")
	var overlap := 0
	for a in second:
		if a in first:
			overlap += 1
	_check(overlap == 0, "a reroll offers other Skills")
	# Leave and come back: same offer, the reroll still spent.
	screen._show_slots(1)
	screen._start_level(1)
	while screen._points_left() > 0:
		screen._change(0, 1, true)
	screen._after_stats()
	_check(screen._offer == second, "the same offer after leaving the level")
	_check(screen._draft.rerolls_left(CharacterSheet.Kind.SPECIAL, r) == r.special_rerolls - 1,
		"leaving doesn't give the reroll back")
	for i in r.special_rerolls + 2:
		screen._reroll(CharacterSheet.Kind.SPECIAL)
	_check(screen._draft.rerolls_used[CharacterSheet.Kind.SPECIAL] == r.special_rerolls, "no more than the limit")
	screen._picked(screen._offer[0])
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	var back: CharacterSheet = saved.slots[1]
	_check(back.level == 3 and back.specials.size() == 1, "level 3 saved with its Special")
	_check(back.rerolls_left(CharacterSheet.Kind.SPECIAL, r) == 0 and back.offers.is_empty(),
		"rerolls spent and no offer left after the level")
	screen.roster.slots[1] = null
	screen.roster.save()


## Create a character in slot 1 and level it to 30, picking the first Skill
## of every offer.
func _test_screen() -> void:
	var screen: Control = Screen.new()
	screen.roster = CharacterRoster.new(TEST_SAVE)
	screen.rng.seed = 3
	root.add_child(screen)
	screen._show_name(0)
	screen._name_edit.text = "Bea"
	screen._create()
	var guard := 0
	while guard < 500:
		guard += 1
		if screen._page == Screen.Page.STATS:
			# Strength and Spirit, alternately.
			var stat := 0 if screen._draft.level % 2 == 0 else 3
			while screen._points_left() > 0:
				screen._change(stat, 1, true)
			screen._after_stats()
		elif screen._page == Screen.Page.OFFER:
			screen._picked(screen._offer[0] if not screen._offer.is_empty() else null)
		else:
			break
	_check(screen._page == Screen.Page.DONE, "the run ends on the level 30 page")
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	var c: CharacterSheet = saved.slots[0]
	_check(c != null and c.name == "Bea" and c.level == 30, "level 30 character saved")
	if c:
		_check(c.spent_points() == 145, "every stat point spent")
		_check(c.specials.size() == 10 and c.supers.size() == 6 and c.ultimates.size() == 3,
			"10 Specials, 6 Supers, 3 Ultimates learned (%d, %d, %d)" % [c.specials.size(), c.supers.size(),
			c.ultimates.size()])
	# Delete empties the slot.
	screen._show_delete(0)
	for child in screen._body.get_children():
		if child is Button and child.text == "Delete Bea":
			child.pressed.emit()
	saved.load_saved()
	_check(saved.slots[0] == null, "deleted slot is empty")
	_test_rerolls(screen)
	screen.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	_finish()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("test_characters: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAILED: ", f)
		quit(1)
