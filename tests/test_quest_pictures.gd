extends SceneTree
## Headless tests for the quest pictures (polish round 7, pictures over text):
## every quest has the emblem of the stop it sends you to (the same stop as the
## guide arrow, QuestGuide), every reward kind has a chip, and the Helper's
## Quests tab and the quest log draw their quests as QuestRows. Run with:
##   godot --headless --path . --script res://tests/test_quest_pictures.gd

var _failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	_test_stops()
	_test_rewards()
	_test_rows()
	await _test_windows()
	if _failures.is_empty():
		print("test_quest_pictures: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Every quest shows a stop emblem, and it is the guide arrow's stop (a
## dungeon's floors show that dungeon's door, the Gatekeeper's).
func _test_stops() -> void:
	for spot in QuestGuide.GOAL_SPOTS.values() + QuestGuide.FLAG_SPOTS.values():
		_check(QuestIcons.spot_texture(spot) != null, "stop %s has an emblem" % spot)
	for spot in QuestIcons.SPOT_EMBLEMS:
		_check(QuestIcons.spot_texture(spot) != null, "the emblem of %s exists" % spot)
	for q in QuestBook.all():
		var t := QuestIcons.texture(q)
		_check(t != null, "quest %s has a stop icon" % q.id)
		var spot := QuestGuide.spot_of(q)
		if q.goal == "floors":
			_check(spot == &"gatekeeper", "quest %s's floors are the Gatekeeper's" % q.id)
			_check(t == ItemIcons.dungeon_texture(StringName(q.key)), "quest %s shows its dungeon's emblem" % q.id)
		else:
			_check(t == QuestIcons.spot_texture(spot), "quest %s's icon is its guide stop's (%s)" % [q.id, spot])


## Every reward kind has a chip, and every quest's reward is made of them.
func _test_rewards() -> void:
	for kind in QuestIcons.REWARD_KINDS:
		_check(QuestIcons.reward_texture(kind) != null, "reward kind %s has a chip" % kind)
	_check(QuestIcons.REWARD_KINDS.size() == 1 + QuestBook.JEWEL_NAMES.size(), "a chip for gold and each quest jewel")
	for q in QuestBook.all():
		var rewards := QuestIcons.rewards(q)
		_check(not rewards.is_empty(), "quest %s pays something" % q.id)
		for r in rewards:
			_check(r[0] in QuestIcons.REWARD_KINDS and r[1] > 0, "quest %s's reward %s is a known kind" % [q.id, r[0]])
		var row := QuestIcons.reward_row(q)
		_check(row.get_child_count() == rewards.size(), "quest %s shows one chip per reward" % q.id)
		row.free()
	_check(QuestIcons.clock(200) == "3:20", "seconds read as minutes")


## A row per state: its emblem, its mark, its progress.
func _test_rows() -> void:
	var sheet := CharacterSheet.new()
	sheet.start_as(load("res://data/archetypes/barbarian.tres"))
	var ctx := QuestBook.Context.new()
	var first: QuestBook.Quest = QuestBook.main_chain()[0]
	var later: QuestBook.Quest = QuestBook.main_chain()[1]
	var side: QuestBook.Quest = QuestBook.side_quests()[0]
	_check(QuestRow.state_of(sheet, first) == QuestRow.State.TRACKED, "the chain's first quest is tracked")
	_check(QuestRow.state_of(sheet, later) == QuestRow.State.LATER, "the next one comes later")
	_check(QuestRow.state_of(sheet, side) == QuestRow.State.AVAILABLE, "a side quest is there to take")
	var row := QuestRow.of(later, sheet, ctx)
	_check(row.icon_view.locked, "a later quest shows a padlock")
	_check(row.icon_view.art().texture == QuestIcons.texture(later), "the row shows the quest's stop")
	row.free()
	row = QuestRow.of(side, sheet, ctx)
	_check(row.tooltip_text.begins_with("Take: "), "a side quest's row says it is taken by pressing")
	row.free()
	sheet.quests_done.append(first.id)
	row = QuestRow.of(first, sheet, ctx)
	_check(row.icon_view.equipped, "a done quest shows a tick")
	row.free()
	# A count: pips for a few, a bar for a level.
	var counted: QuestBook.Quest = QuestBook.find("world_3")
	sheet.quests_accepted.append(counted.id)
	sheet.quest_flags["world_camps_cleared"] = 1
	row = QuestRow.of(counted, sheet, ctx)
	_check(row.meter != null and row.meter.pips and row.meter.have == Vector2i(1, 3), "a count of 3 is three pips, one lit")
	_check(row.count_label.text == "1 / 3", "and its count is beside them")
	row.free()


func _test_windows() -> void:
	var sheet := CharacterSheet.new()
	sheet.start_as(load("res://data/archetypes/barbarian.tres"))
	var helper: Helper = load("res://scripts/game/helper.gd").new()
	root.add_child(helper)
	await process_frame
	helper.sheet = sheet
	helper.open()
	helper._show_page(true)
	await process_frame
	var rows := helper.find_children("*", "QuestRow", true, false)
	_check(rows.size() == QuestBook.offered(sheet).size() + QuestBook.taken(sheet).size(), "the Helper draws a row per quest")
	_check(helper._first is QuestRow and helper._focus_line.text != "", "the focused quest's description shows")
	helper.queue_free()
	var log: QuestLog = load("res://scripts/game/quest_log.gd").new()
	root.add_child(log)
	await process_frame
	log.open(sheet, QuestBook.Context.new())
	log._set_tab(3)
	await process_frame
	_check(log.find_children("*", "QuestRow", true, false).size() == QuestBook.all().size(), "the log's All tab draws every quest as a row")
	_check(log._detail_icon.art().texture != null, "the side shows the focused quest's stop")
	log.close()
	log.queue_free()
	await process_frame
