extends SceneTree
## Headless tests for the Kingdom quests: the chain's data, how each goal reads
## the character and the account, the ordered chain with side quests that never
## block it, rewards, saves, and the courtyard's quest log and tracker. Run with:
##   godot --headless --path . --script res://tests/test_quests.gd

const TEST_SAVE := "user://test_quests_roster.json"
const TEST_ACCOUNT := "user://test_quests_account.json"
const Screen := preload("res://scripts/game/characters_screen.gd")
const Courtyard := preload("res://scripts/game/courtyard.gd")

var _failures: Array[String] = []


func _init() -> void:
	_test_data()
	_test_ordered_chain()
	_test_questline_counters()
	_test_world_questline()
	_test_goals()
	_test_flags_and_rewards()
	_test_tracker()
	_test_saves()
	_test_gear_goals()
	_test_scene.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("test_quests: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _sheet() -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Quest"
	return c


func _quest(id: String) -> QuestBook.Quest:
	var q := QuestBook.find(id)
	_check(q != null, "quest %s exists" % id)
	return q


## Every quest is complete data, ids are unique, goals are known and the main
## chain climbs to level 30 and maxed gear.
func _test_data() -> void:
	var seen := {}
	var chapters := {}
	for c in QuestBook.chapters():
		chapters[c.id] = true
	for q in QuestBook.all():
		_check(not seen.has(q.id), "unique id %s" % q.id)
		seen[q.id] = true
		_check(q.goal in QuestBook.GOALS, "%s has a known goal" % q.id)
		_check(chapters.has(q.chapter), "%s is in a known chapter" % q.id)
		_check(q.title != "" and q.text != "", "%s has a title and a text" % q.id)
		_check(q.target >= 1, "%s has a target" % q.id)
		_check(q.gold >= 0 and q.gold <= 3000, "%s pays modest gold" % q.id)
		if q.goal == "floors":
			var known := false
			for t in DungeonRun.THEMES:
				known = known or String(t.id) == q.key
			_check(known, "%s names a real dungeon" % q.id)
		if q.goal == "tutorial":
			_check(int(q.key) in [0, 1, 2], "%s names a tutorial level" % q.id)
	var chain := QuestBook.main_chain()
	_check(chain.size() >= 50, "the chain is long enough to guide a whole run")
	_check(chain[0].id == "meet_helper", "the chain starts with meeting the Helper")
	_check(chain[1].id == "tour", "then the Kingdom tour")
	for id in ["tutorial_beginner", "tutorial_intermediate", "tutorial_advanced"]:
		_check(_quest(id).side, "%s is an optional side quest" % id)
	var last := chain[chain.size() - 1]
	_check(last.goal == "worn_level" and last.target == 12, "the chain ends with gear at +12")
	var top_level := 0
	for q in chain:
		if q.goal == "level":
			top_level = maxi(top_level, q.target)
	_check(top_level == StatRules.new().max_level, "the chain reaches the top level")
	var themes := {}
	for q in chain:
		if q.goal == "floors":
			themes[q.key] = true
	_check(themes.size() == DungeonRun.THEMES.size(), "the chain clears every dungeon")
	for q in QuestBook.side_quests():
		_check(q.side, "side quests are marked")
	_check(not QuestBook.side_quests().is_empty(), "there are side quests")
	# Everything is playable alone: no quest asks for other players or the Online mode.
	for q in QuestBook.all():
		_check(q.key not in ["online_visit", "coop_clear", "coop_arena", "duel_played"], "%s needs no other player" % q.id)
	for id in ["attributes_3", "worn_gems_10", "upgrades_3", "upgrade_failed"]:
		_check(_quest(id).side, "%s is an optional side quest" % id)
	# Dungeon quests ask for floors that exist.
	for q in chain:
		if q.goal == "floors":
			_check(q.target <= DungeonRun.THEMES[0].floor_count(), "%s asks for a floor that exists" % q.id)


## The chain is strict and takes itself: a later quest waits for the earlier
## ones, the next one is always taken with nothing to press (2026-11-11), and
## side quests, taken at the Helper, do not wait for the chain.
func _test_ordered_chain() -> void:
	var s := _sheet()
	var ctx := QuestBook.Context.new()
	ctx.tutorial = {0: Vector2i(3, 3), 1: Vector2i(0, 4), 2: Vector2i(0, 4)}
	ctx.tour = Vector2i(0, 5)
	_check(QuestBook.current(s).id == "meet_helper", "a new character starts at meeting the Helper")
	_check(QuestBook.active(s).id == "meet_helper", "which needs no taking and is tracked")
	s.note_quest("visit_armory")
	_check(QuestBook.refresh(s, ctx).is_empty(), "the Armory visited first does not skip the Helper")
	s.note_quest("met_helper")
	var done := QuestBook.refresh(s, ctx)
	_check(done.size() == 1 and done[0].id == "meet_helper", "talking to the Helper finishes the first quest")
	_check(QuestBook.active(s) != null and QuestBook.active(s).id == "tour", "the next main quest is taken and tracked by itself")
	_check(QuestBook.is_accepted(s, _quest("tour")) and not QuestBook.is_accepted(s, _quest("visit_pen")),
			"the chain's next quest is taken, the ones after it not yet")
	var offered := QuestBook.offered(s)
	_check(offered.size() == QuestBook.side_quests().size() and offered.all(func(q): return q.side),
			"the Helper offers only side quests")
	_check(not QuestBook.accept(s, _quest("tour")) and not QuestBook.accept(s, _quest("visit_armory")),
			"a main quest is never taken by hand")
	_check(QuestBook.taken(s).size() == 1, "one main quest at a time is taken")
	ctx.tour = Vector2i(5, 5)
	done = QuestBook.refresh(s, ctx)
	_check(done.size() == 2 and done[0].id == "tour" and done[1].id == "visit_armory",
			"work done before a quest came up counts the moment it does")
	_check(QuestBook.current(s).id == "visit_pen", "the next quest is current")
	# Each tutorial level is its own optional quest, tracked on its own.
	QuestBook.accept(s, _quest("tutorial_beginner"))
	QuestBook.accept(s, _quest("tutorial_intermediate"))
	done = QuestBook.refresh(s, ctx)
	_check(done.size() == 1 and done[0].id == "tutorial_beginner", "the First fight level finishes only its own quest")
	# A far quest that is already met still waits for the ones before it.
	s.level = 30
	done = QuestBook.refresh(s, ctx)
	_check(done.is_empty() and QuestBook.current(s).id == "visit_pen", "level 30 does not skip the pen")
	s.note_quest("visit_pen")
	done = QuestBook.refresh(s, ctx)
	_check(done.size() == 1 and done[0].id == "visit_pen", "the chain stops at the first quest not met")
	_check(QuestBook.current(s).id not in ["visit_armory", "visit_pen"], "the chain moves on")
	var p := QuestBook.chain_progress(s)
	_check(p.x == 4 and p.y == QuestBook.main_chain().size(), "chain progress counts finished main quests")
	# A side quest needs taking, then finishes on its own, ahead of the chain.
	s.note_quest("upgrade_failed")
	_check(QuestBook.refresh(s, ctx).is_empty(), "a side quest not taken does not finish")
	QuestBook.accept(s, _quest("upgrade_failed"))
	done = QuestBook.refresh(s, ctx)
	_check(done.size() == 1 and done[0].id == "upgrade_failed", "a side quest does not wait for the chain")
	_check(QuestBook.refresh(s, ctx).is_empty(), "a finished quest does not finish twice")
	# Picking the tracked quest.
	var crypt := QuestBook.current(s)
	QuestBook.accept(s, _quest("upgrades_3"))
	_check(QuestBook.active(s).id == "upgrades_3", "the last quest taken is tracked")
	_check(QuestBook.track(s, crypt) and QuestBook.active(s) == crypt, "a taken quest can be picked to track")
	_check(not QuestBook.track(s, _quest("graveyard_1")) and QuestBook.active(s) == crypt, "one not taken cannot")
	_check(not QuestBook.track(s, _quest("tour")), "nor one already finished")
	QuestBook.untrack(s)
	_check(QuestBook.active(s) == null and QuestBook.taken(s).size() > 0, "untracking leaves quests taken but none tracked")
	_check(QuestBook.tracker_lines(s, QuestBook.Context.new())[0] == "No quest tracked", "the tracker says so")
	_check(QuestBook.track(s, crypt) and QuestBook.active(s) == crypt, "a quest can be tracked again")
	var back := CharacterSheet.new()
	QuestBook.untrack(s)
	back = CharacterSheet.from_dict(s.to_dict())
	_check(QuestBook.active(back) == null, "no tracked quest is saved")


func _test_questline_counters() -> void:
	var s := _sheet()
	var ctx := QuestBook.Context.new()
	_check(QuestBook.value(s, _quest("upgrades_3"), ctx) == 0, "no upgrades yet")
	for _i in 2:
		s.bump_quest("upgrades_done")
	_check(not QuestBook.met(s, _quest("upgrades_3"), ctx), "two upgrades are not three")
	s.bump_quest("upgrades_done")
	_check(QuestBook.met(s, _quest("upgrades_3"), ctx) and QuestBook.value(s, _quest("upgrades_3"), ctx) == 3, "upgrades are counted")


func _test_world_questline() -> void:
	var s := _sheet()
	var ctx := QuestBook.Context.new()
	# The Open World is in the main chain (2026-11-11); its extras stay side quests.
	for id in ["world_1", "world_2", "world_5", "world_6", "world_7"]:
		_check(not _quest(id).side, "%s is a main quest" % id)
	for id in ["world_3", "world_4", "world_8"]:
		_check(_quest(id).side, "%s is an optional side quest" % id)
	var order: Array[String] = []
	for q in QuestBook.main_chain():
		order.append(q.id)
	_check(order.find("world_1") > order.find("first_loot"), "the first outing comes once the gate is open (first loot)")
	_check(order.find("world_7") > order.find("world_6") and order.find("world_6") > order.find("world_5"),
			"a brazier, then four, then a god")
	_check(not QuestBook.met(s, _quest("world_1"), ctx), "no outing yet")
	s.bump_quest("world_outings")
	_check(QuestBook.met(s, _quest("world_1"), ctx), "an outing counts")
	s.note_quest("world_camps_cleared", 3)
	_check(QuestBook.met(s, _quest("world_3"), ctx), "three camps in one outing")
	var zone: WorldRegion = WorldRun.REGIONS[0]
	var ids: Array = zone.boss_camps
	s.note_quest(WorldRun.boss_flag(ids[0]))
	_check(QuestBook.met(s, _quest("world_5"), ctx) and not QuestBook.met(s, _quest("world_6"), ctx), "one boss lights a brazier, not four")
	for r in WorldRun.ALL:
		if r.god != null:
			s.note_quest(WorldRun.boss_flag(r.god.id))
	_check(WorldRun.gods_beaten(s) == 6 and QuestBook.met(s, _quest("world_8"), ctx), "six gods")
	_check(QuestGuide.spot_of(_quest("world_5")) == &"open_world", "the guide points at the gate")


func _test_goals() -> void:
	var s := _sheet()
	var ctx := QuestBook.Context.new()
	ctx.tutorial = {0: Vector2i(2, 3)}
	_check(QuestBook.value(s, _quest("tutorial_beginner"), ctx) == 0, "a half done tutorial level is not done")
	ctx.tutorial = {0: Vector2i(3, 3)}
	_check(QuestBook.value(s, _quest("tutorial_beginner"), ctx) == 1, "all lessons of a level finish it")
	s.level = 6
	_check(QuestBook.met(s, _quest("level_6"), ctx) and not QuestBook.met(s, _quest("level_10"), ctx), "level goals")
	s.picked_level = 3
	_check(QuestBook.value(s, _quest("spend_level_2"), ctx) == 3, "spent levels are the picked ones")
	s.record_clear(&"crypt", 2)
	_check(QuestBook.met(s, _quest("crypt_2"), ctx) and not QuestBook.met(s, _quest("crypt_3"), ctx), "floor goals")
	_check(QuestBook.value(s, _quest("graveyard_1"), ctx) == 0, "another dungeon's floors do not count")
	var sup: ActionData = load("res://data/supers/super_fireball.tres")
	s.supers.append(sup)
	_check(QuestBook.value(s, _quest("full_tree"), ctx) == 1, "a Skill starts at level 1")
	s.add_skill_xp(sup.resource_path, SkillUpgrades.xp_at(5))
	_check(QuestBook.value(s, _quest("full_tree"), ctx) == 5 and QuestBook.met(s, _quest("full_tree"), ctx), "the Skill level goal reads the best Skill")
	_check(QuestBook.value(s, _quest("first_upgrade"), ctx) == 0, "no tree point spent yet")
	s.note_quest("skill_tree_set")
	_check(QuestBook.met(s, _quest("first_upgrade"), ctx), "spending a tree point counts")
	ctx.chest.pieces.append(LootItem.new())
	_check(QuestBook.value(s, _quest("first_loot"), ctx) == 1, "the Armory's pieces")
	_check(QuestBook.value(s, _quest("bank_piece"), ctx) == 0, "the Bank is empty")
	ctx.chest.move_to_kingdom(ctx.chest.pieces[0], load("res://data/loot/chest_config.tres"))
	_check(QuestBook.value(s, _quest("bank_piece"), ctx) == 1, "a piece in the Bank")
	_check(QuestBook.progress_text(s, _quest("level_10"), ctx) == "6 / 10", "progress text for a counted goal")
	_check(QuestBook.progress_text(s, _quest("visit_armory"), ctx) == "", "no progress text for a yes or no goal")


## The tracker's lines are shared by the courtyard, the dungeon and the Arena.
func _test_tracker() -> void:
	var s := _sheet()
	var ctx := QuestBook.Context.new()
	var lines := QuestBook.tracker_lines(s, ctx)
	_check(lines.size() == 2 and lines[0] != "", "the tracker has a title and a line")
	var tracker := QuestTracker.new()
	tracker.update(s, ctx.chest, true)
	_check(tracker.title == lines[0] and tracker.lines == lines[1], "the dungeon's tracker reads the same lines")
	s.note_quest("met_helper")
	tracker.update(s, ctx.chest)
	_check(tracker.title == lines[0], "it waits for its refresh time")
	tracker.update(s, ctx.chest, true)
	_check(tracker.title == QuestBook.tracker_lines(s, ctx)[0], "a forced look reads again")


func _test_flags_and_rewards() -> void:
	var s := _sheet()
	_check(s.note_quest("arena_round", 2), "a new best is noted")
	_check(not s.note_quest("arena_round", 1) and s.quest_flags["arena_round"] == 2, "a lower value is ignored")
	var ctx := QuestBook.Context.new()
	ctx.tutorial = {0: Vector2i(1, 1)}
	var before := ctx.chest.gold
	s.note_quest("met_helper")
	QuestBook.refresh(s, ctx)
	QuestBook.accept(s, _quest("tutorial_beginner"))
	before = ctx.chest.gold
	var done := QuestBook.refresh(s, ctx)
	_check(done.size() == 1 and ctx.chest.gold == before + done[0].gold, "a finished quest pays its gold")
	var q := _quest("crypt_1")
	var pay := AccountChest.new()
	QuestBook.pay(pay, q)
	_check(pay.gold == q.gold and pay.jewels[0] == q.jewels[0] and q.jewels[0] > 0, "jewels go to the pouch")
	_check(q.reward_text().contains("Jewels of Power"), "the reward reads in words")
	_check(QuestBook.summary([q]).begins_with("Quest complete: " + q.title), "one finished quest has its title")
	_check(QuestBook.summary([q, q]).begins_with("2 quests complete"), "several are counted")
	# The whole chain is modest: less than a couple of end chests per dungeon level.
	var gold := 0
	var power := 0
	for x in QuestBook.all():
		gold += x.gold
		power += x.jewels[0]
	_check(gold <= 30000 and power <= 40, "the rewards stay modest")


func _test_saves() -> void:
	var s := _sheet()
	s.quests_done.assign(["meet_helper", "tour", "visit_pen"])
	s.note_quest("arena_round", 4)
	var back := CharacterSheet.from_dict(s.to_dict())
	_check(back.quests_done == s.quests_done and back.quest_flags["arena_round"] == 4, "quests are saved with the character")
	s.quests_accepted.assign(["crypt_1"])
	s.quest_active = "crypt_1"
	back = CharacterSheet.from_dict(s.to_dict())
	_check(back.quests_accepted == s.quests_accepted and back.quest_active == "crypt_1", "taken and tracked quests are saved")
	_check("meet_helper" in back.quests_done, "a character with quests done has met the Helper")
	var old := CharacterSheet.from_dict({"name": "Old", "level": 5})
	_check(old.quests_done.is_empty() and old.quest_flags.is_empty(), "an older save starts with no quests done")
	var code := CharacterSheet.from_code(s.to_code(), StatRules.new())
	_check(code != null and code.quests_done.is_empty() and code.quests_accepted.is_empty(), "the text sent to another player carries no quests")


## Gear goals read worn pieces, the Armory and the Bank.
func _test_gear_goals() -> void:
	var s := _sheet()
	var ctx := QuestBook.Context.new()
	_check(QuestBook.value(s, _quest("tier_2"), ctx) == 0, "no worn gear is tier 0")
	var weapon: WeaponData = load("res://data/weapons/thornroot_cudgel/crooked_branch.tres") if ResourceLoader.exists("res://data/weapons/club/club.tres") else null
	if weapon == null:
		weapon = WeaponData.new()
	weapon = weapon.duplicate()
	weapon.tier = 3
	s.weapons[0] = weapon
	for slot in 4:
		var a := ArmorData.new()
		a.tier = 2 + (slot % 2)
		a.slot = slot
		s.armor[slot] = a
	_check(QuestBook.value(s, _quest("tier_2"), ctx) == 2, "worn tier is the lowest worn piece")
	s.armor[0].gear_level = 5
	_check(QuestBook.value(s, _quest("plus_5"), ctx) == 5, "the best piece sets the +level goal")
	_check(QuestBook.value(s, _quest("worn_plus_5"), ctx) == 0, "every worn piece must have the level")
	for a in s.armor:
		a.gear_level = 9
	weapon.gear_level = 9
	_check(QuestBook.value(s, _quest("worn_plus_9"), ctx) == 9, "all worn pieces at +9")
	# Attributes: a worn piece and a piece in the Bank are both counted once.
	var attribute := LootItem.new(ArmorData.new(), 1)
	attribute.attributes = [1] as Array[int]
	ctx.chest.kingdom.append(attribute)
	s.armor[1].attributes = [1] as Array[int]
	s.owned.append(s.armor[1])
	_check(QuestBook.value(s, _quest("three_geared"), ctx) == 2, "a worn piece is not counted twice")
	_check(QuestBook.value(s, _quest("worn_gems"), ctx) == 1, "worn attributes")


func _test_scene() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Quin"
	c.level = 4
	roster.slots[0] = c
	roster.save()
	AccountStore.save(AccountChest.new(), TEST_ACCOUNT)
	Courtyard.roster_path = TEST_SAVE
	Courtyard.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	yard._physics_process(1.0 / 60.0)
	_check(yard._quest_title.begins_with("Quest 1 / "), "the tracker names the first quest: %s" % yard._quest_title)
	# Opening a shop notes the visit and the courtyard's next look finishes it.
	var gold_before := AccountStore.load_saved(TEST_ACCOUNT).gold
	yard.character.quests_done.assign(["meet_helper", "tutorial_beginner", "tour"])
	yard.character.quests_accepted.assign(["visit_armory", "visit_pen"])
	yard.use_spot(&"armory")
	_check(yard.character.quest_flags.get("visit_armory", 0) == 1, "using the Armory is noted")
	yard.chest.close()
	await process_frame
	_check(QuestBook.is_done(yard.character, QuestBook.find("visit_armory")), "the visit finished the quest")
	_check(AccountStore.load_saved(TEST_ACCOUNT).gold == gold_before + QuestBook.find("visit_armory").gold, "and its reward was saved")
	_check(yard.message.begins_with("Quest complete"), "the courtyard says so: %s" % yard.message)
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	_check("visit_armory" in saved.slots[0].quests_done, "the roster was saved with it")
	# The pen counts too.
	yard.sim.fighters[0].pos = Courtyard.LAYOUT.dummy_spot * CombatSim.UNITS_PER_PX - Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(QuestBook.is_done(yard.character, QuestBook.find("visit_pen")), "stepping into the pen finishes its quest")
	# The Helper's Quests tab offers and takes quests, the log picks the tracked one.
	yard.use_spot(&"helper")
	_check(yard.character.quest_flags.get("met_helper", 0) == 1, "talking to the Helper is noted")
	yard.helper._show_page(true)
	_check(yard.helper._quests_tab.disabled and not yard.helper._lessons_tab.disabled, "the Quests tab is open")
	var take: Button = yard.helper._first
	_check(take.tooltip_text.begins_with("Take: "), "the Helper offers a quest: %s" % take.tooltip_text)
	take.pressed.emit()
	_check(QuestBook.find(yard.character.quests_accepted[-1]).side and QuestBook.active(yard.character).side,
			"pressing it takes a side quest")
	yard.helper.close()
	_check(yard._quest_title.begins_with("Side quest: "), "the tracker follows: %s" % yard._quest_title)
	QuestBook.track(yard.character, QuestBook.current(yard.character))
	_check(QuestBook.active(yard.character).id == "crypt_1", "the main quest is there to track without taking it")
	# The log lists every quest and shows the current one.
	yard.menu.open()
	_check(yard.menu._quests_button.visible, "the menu has a Quests button")
	yard.menu.close()
	yard._open_quests()
	_check(yard.quest_log.is_open(), "the quest log opens")
	yard.quest_log._set_tab(3)
	_check(yard.quest_log._quests_by_button.size() == QuestBook.all().size(), "the All tab lists every quest")
	yard.quest_log._set_tab(2)
	_check(yard.quest_log._quests_by_button.size() == yard.character.quests_done.size(), "the Done tab lists the finished ones")
	yard.quest_log._set_tab(1)
	_check(yard.quest_log._quests_by_button.size() >= 1, "the Available tab lists what can be taken")
	yard.quest_log._set_tab(0)
	var shown: QuestBook.Quest = yard.quest_log._shown
	_check(shown == QuestBook.active(yard.character) and yard.quest_log._track.disabled and yard.quest_log._track.text == "Tracked (press the quest again to stop)",
			"the Active tab opens on the tracked quest")
	_check(yard.quest_log._title.text.begins_with("Quests   "), "the log shows the chain's progress")
	_check(yard.quest_log._detail.text.length() > 10, "the log describes the focused quest")
	yard.quest_log.close()
	yard.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	_finish()
