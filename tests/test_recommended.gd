extends SceneTree
## Headless tests for the recommended level-up and Equip best (2026-11-02):
## the archetype stat spread, the Recommended button and Auto-spend at the
## Trainer, the starred Skill offer, GearBest's rule, the Armory's Equip best
## and Wearable only, and auto equip of a bare slot from a run's loot. Run with:
##   godot --headless --path . --script res://tests/test_recommended.gd

const Screen := preload("res://scripts/game/characters_screen.gd")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const TEST_ROSTER := "user://test_recommended_roster.json"
const TEST_ACCOUNT := "user://test_recommended_account.json"

var _failures: Array[String] = []


func _init() -> void:
	await process_frame
	_test_spread()
	await _test_trainer()
	_test_star()
	_test_rule()
	await _test_equip_best()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)
	if _failures.is_empty():
		print("test_recommended: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _fighter(archetype: StringName) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Rec"
	c.start_as(ARCHETYPES.find(archetype))
	return c


func _test_spread() -> void:
	for a in ARCHETYPES.archetypes:
		var w := RecommendedBuild.weights(a.id)
		var sum := 0
		for n in w:
			sum += n
		_check(a.recommended_stats.size() == CharacterSheet.STAT_KEYS.size() and sum == 100,
			"%s has a recommended spread of 7 shares adding up to 100 (%s)" % [a.id, str(a.recommended_stats)])
		# Its own stats get the most weight.
		for k in CharacterSheet.STAT_KEYS.size():
			if k < a.starting_stats.size() and a.starting_stats[k] > 0:
				_check(w[k] >= 25, "%s weighs the stat it starts in (%d)" % [a.id, k])
	var barb := _fighter(&"barbarian")
	var add := RecommendedBuild.spread(barb.stats, 24, RecommendedBuild.weights(&"barbarian"))
	var total := 0
	for n in add:
		total += n
	_check(total == 24, "every point is spent (%s)" % str(add))
	_check(add[0] == add.max(), "the Barbarian puts the most into Strength (%s)" % str(add))
	_check(add[1] == 0 and add[2] == 0 and add[3] == 0, "and none into stats it has no share for")
	var none := RecommendedBuild.spread(barb.stats, 0, RecommendedBuild.weights(&"barbarian"))
	_check(none.all(func(n): return n == 0), "no points, nothing added")
	# From a full 180 the stats land on the shares.
	var all := RecommendedBuild.spread([0, 0, 0, 0, 0, 0, 0], 180, RecommendedBuild.weights(&"wizard"))
	_check(all[1] >= 115 and all[1] <= 119 and all[6] >= 25 and all[6] <= 29, "180 points follow the Wizard's shares (%s)" % str(all))
	_check(RecommendedBuild.weights(&"nobody").all(func(n): return n == 1), "an unknown archetype shares equally")


func _test_trainer() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter(&"ranger")
	c.gain_xp(1800, StatRules.new(), XP_CONFIG)
	roster.slots[0] = c
	roster.save()
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(not back.auto_spend, "Auto-spend is off by default")
	back.auto_spend = true
	_check(CharacterSheet.from_dict(back.to_dict()).auto_spend, "Auto-spend is saved")
	# The stat page's Recommended button.
	Screen.trainer_slot = 0
	var screen: Control = Screen.new()
	screen.roster = CharacterRoster.new(TEST_ROSTER)
	screen.open_scene = func(_path: String): pass
	root.add_child(screen)
	await process_frame
	_check(screen.roster.slots[0] != null, "the saved Ranger loads into the screen's roster")
	if screen.roster.slots[0] == null:
		screen.roster.slots[0] = CharacterSheet.from_dict(c.to_dict())
	screen._start_stats(0)
	var owed: int = screen._points_left()
	_check(owed == 18, "three levels owe 18 points (%d)" % owed)
	screen._recommend()
	_check(screen._points_left() == 0, "Recommended spends every point left")
	_check(screen._draft.stats[2] == screen._draft.stats.max(), "the Ranger's points lead in Dexterity (%s)" % str(screen._draft.stats))
	screen._finish_stats()
	var saved: CharacterSheet = screen.roster.slots[0]
	_check(saved.stat_points_owed(StatRules.new()) == 0, "and confirming saves them")
	# Auto-spend at the Trainer.
	saved.gain_xp(1800, StatRules.new(), XP_CONFIG)
	saved.auto_spend = true
	var before := saved.spent_points()
	var gained := saved.stat_points_owed(StatRules.new())
	_check(gained > 0, "new points wait (%d)" % gained)
	screen._show_trainer(0)
	_check(saved.spent_points() == before + gained and saved.stat_points_owed(StatRules.new()) == 0,
		"with Auto-spend the Trainer spends the new points by itself (%d)" % saved.spent_points())
	var reload := CharacterRoster.new(TEST_ROSTER)
	reload.load_saved()
	_check(reload.slots[0].spent_points() == before + gained, "and saves them")
	var texts: Array = screen.find_children("*", "CheckButton", true, false).map(func(b: CheckButton): return b.text)
	_check(texts.any(func(t): return t.begins_with("Auto-spend")), "the Trainer has the Auto-spend switch")
	# Reset stays free and respends from scratch.
	screen._start_respend(0)
	_check(screen._draft.spent_points() == 0 and screen._points_left() == CharacterSheet.points_at(saved.picked(), StatRules.new()),
		"Reset points still takes every point back")
	screen.queue_free()


func _test_star() -> void:
	var wiz := _fighter(&"wizard")
	wiz.stats[1] = 100
	var s := wiz.fighter_stats()
	var intel: ActionData = null
	var neutral: ActionData = null
	for a in load("res://data/training_catalog.tres").specials:
		if intel == null and a.requires_intelligence > 0 and a.requires_strength == 0 and a.requires_speed == 0 \
				and a.requires_dexterity == 0 and a.requires_spirit == 0 and SkillOffers.missing_points(a, s) == 0:
			intel = a
		if neutral == null and not a.has_requirements():
			neutral = a
	_check(intel != null and neutral != null, "found an Intelligence Skill and a Neutral one")
	if intel == null or neutral == null:
		return
	var offer: Array[ActionData] = [neutral, intel]
	_check(RecommendedBuild.starred(offer, s, &"wizard") == intel, "the Wizard's offer stars its Intelligence Skill")
	var offer2: Array[ActionData] = [neutral]
	_check(RecommendedBuild.starred(offer2, s, &"wizard") == null, "an offer of Neutral Skills stars none")
	_check(RecommendedBuild.starred(offer, s, &"barbarian") == null, "a Skill the build has no share for is not starred")


func _armor(slot: int, tier: int) -> ArmorData:
	for a in POOL.entry_of(&"barbarian").armor:
		if a.slot == slot and a.tier == tier:
			return a
	return null


func _test_rule() -> void:
	var t1 := LootItem.new(_armor(ArmorData.Slot.CHEST, 1), 0, &"barbarian")
	var t2 := LootItem.new(_armor(ArmorData.Slot.CHEST, 2), 0, &"barbarian")
	var t2plus := LootItem.new(_armor(ArmorData.Slot.CHEST, 2), 0, &"barbarian")
	t2plus.gear_level = 3
	var t2gem := LootItem.new(_armor(ArmorData.Slot.CHEST, 2), 1, &"barbarian")
	t2gem.gems = [1]
	_check(GearBest.is_better(t2, t1), "a higher tier is better")
	_check(GearBest.is_better(t2plus, t2), "the same tier at a higher upgrade level is better")
	_check(GearBest.is_better(t2gem, t2), "the same tier and level with more gems is better")
	_check(GearBest.is_better(t2plus, t2gem) and not GearBest.is_better(t2gem, t2plus), "the upgrade level counts before gems")
	_check(not GearBest.is_better(t2, t2), "a tie is not better")
	_check(GearBest.is_better(t1, null) and not GearBest.is_better(null, t1), "anything beats a bare slot")
	_check(GearBest.slot_of(t1) == 2 + int(ArmorData.Slot.CHEST), "a chest piece goes in the chest slot")


func _test_equip_best() -> void:
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter(&"barbarian")
	c.stats[0] = 100
	c.stats[5] = 100
	roster.slots[0] = c
	var menu: Control = GearChest.new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	var chest_slot: int = GearChest.HANDS + int(ArmorData.Slot.CHEST)
	var worn: ArmorData = c.armor[chest_slot - GearChest.HANDS]
	var better := LootItem.new(_armor(ArmorData.Slot.CHEST, 2), 0, &"barbarian")
	var worse := LootItem.new(_armor(ArmorData.Slot.CHEST, 1), 0, &"barbarian")
	menu.account.pieces.append(worse)
	menu.account.pieces.append(better)
	_check(menu.equip_best() >= 1, "Equip best changes a slot")
	var now: ArmorData = c.armor[chest_slot - GearChest.HANDS]
	_check(now.tier == 2 and GearBest.score(now) > GearBest.score(worn), "it wears the higher tier (%d)" % now.tier)
	_check(menu.equip_best() == 0, "pressed again, nothing changes")
	_check(menu.account.pieces.any(func(p): return p.item == GearInstance.base_of(worn)), "the old piece went back to the Armory")
	# Locked pieces are never worn: a tier 4 chest piece with no Strength.
	var weak := _fighter(&"barbarian")
	roster.slots[0] = weak
	menu.open(roster, 0)
	var top := LootItem.new(_armor(ArmorData.Slot.CHEST, 4), 0, &"barbarian")
	menu.account.pieces.append(top)
	menu.equip_best()
	_check(weak.armor[chest_slot - GearChest.HANDS].tier < 4, "a piece the character cannot wear is not equipped")
	_check(not GearBest.upgrades(weak, menu.rules, top), "and it gets no arrow")
	# Wearable only hides it, switching it off shows it.
	menu.picked = chest_slot
	menu.wearable_only = true
	menu._refresh(false)
	var hidden: int = menu._list.find_children("*", "ItemTile", true, false).size()
	menu.wearable_only = false
	menu._refresh(false)
	var shown: int = menu._list.find_children("*", "ItemTile", true, false).size()
	_check(shown > hidden, "Wearable only hides pieces that are locked or too heavy (%d of %d)" % [hidden, shown])
	# Auto equip of a bare slot from loot.
	var bare := _fighter(&"barbarian")
	bare.stats[0] = 100
	bare.stats[5] = 100
	bare.armor[ArmorData.Slot.HELM] = null
	roster.slots[0] = bare
	menu.open(roster, 0)
	menu.account.pieces.clear()
	var helm := LootItem.new(_armor(ArmorData.Slot.HELM, 2), 0, &"barbarian")
	menu.account.pieces.append(helm)
	var loot := ChestLoot.new()
	loot.gear.append(helm)
	AccountStore.save(menu.account, TEST_ACCOUNT)
	var said: Array[String] = menu.equip_bare_from(roster, 0, loot)
	_check(bare.armor[ArmorData.Slot.HELM] != null and said.size() == 1, "a bare helm slot is filled from the loot (%s)" % str(said))
	var chest_before = bare.armor[ArmorData.Slot.CHEST]
	var chest_piece := LootItem.new(_armor(ArmorData.Slot.CHEST, 3), 0, &"barbarian")
	menu.account.pieces.append(chest_piece)
	var loot2 := ChestLoot.new()
	loot2.gear.append(chest_piece)
	AccountStore.save(menu.account, TEST_ACCOUNT)
	menu.equip_bare_from(roster, 0, loot2)
	_check(bare.armor[ArmorData.Slot.CHEST] == chest_before, "a slot that is not bare is left alone")
	menu.queue_free()
