extends SceneTree
## Headless test of the Skill book stand (skill_stand.gd, 2026-12-03): it opens, equips a Skill into a slot,
## a locked Skill shows its reason and a red chip, the Skill card's number rows carry a delta, the Tree
## button opens the tree, the Quests tab lists quests, Start closes it. Run with:
##   godot --headless --path . --script res://tests/test_skill_stand.gd

const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const SkillStand := preload("res://scripts/game/skill_stand.gd")
const SAVE := "user://test_skill_stand.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _rows(stand) -> Array:
	return stand._card.get_children().filter(func(n): return n.has_meta(&"row"))


func _run() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_pools.json"))
	var hero := CharacterSheet.new()
	hero.name = "Reader"
	hero.start_as(ARCHETYPES.find(&"wizard"))
	hero.start_fixed_kit(ARCHETYPES.find(&"wizard"))
	for path in pools.wizard.special:
		var a: ActionData = load(path)
		if not hero.knows(a):
			hero.specials.append(a)
	var roster := CharacterRoster.new(SAVE)
	roster.slots[0] = hero
	roster.save()
	var stand := SkillStand.new()
	stand.account_path = "user://test_skill_stand_account.json"
	root.add_child(stand)
	var gear_signals := [0]
	stand.gear_changed.connect(func(): gear_signals[0] += 1)
	stand.next_tab = SkillStand.Tab.EQUIPPED
	stand.open(roster, 0)
	await process_frame
	await process_frame
	_check(stand.visible and stand.tab == SkillStand.Tab.EQUIPPED, "the stand opens on the tab asked for")
	_check(stand._title.text == "Skill book", "its title is Skill book")
	_check(stand._slot_buttons.size() == CharacterSheet.SET_SIZE, "a tile for every Skill slot")
	var p := hero.to_preset(stand.CATALOG.presets, stand.BASE)
	# A usable Skill goes in slot 0; a locked one is refused with its reason.
	var usable: ActionData = null
	var locked: ActionData = null
	for a in hero.specials:
		if stand.locked_reason(a, p) == "" and usable == null:
			usable = a
		elif stand.locked_reason(a, p) != "" and locked == null:
			locked = a
	_check(usable != null, "the wizard has a Skill it can use")
	if usable != null:
		_check(stand.put_skill(0, usable) and hero.set_skills[0] == usable, "a Skill is equipped into slot 0")
		_check(gear_signals[0] >= 1, "equipping tells gear_changed")
		var saved := CharacterRoster.new(SAVE)
		saved.load_saved()
		_check(saved.slots[0].set_skills[0] != null, "and it is saved")
	if locked != null:
		var before: Array = hero.set_skills.duplicate()
		_check(not stand.put_skill(1, locked) and hero.set_skills == before, "a locked Skill is refused")
		_check(stand.locked_reason(locked, p).begins_with("Locked: needs"), "and says what it needs")
		stand._show_card(locked, p, null)
		var chips: Array = stand._card.find_children("*", "HBoxContainer", true, false).filter(func(n): return n.has_meta(&"met"))
		_check(chips.any(func(n): return not n.get_meta(&"met")), "a locked Skill shows a red chip")
		var state: Array = stand._card.get_children().filter(func(n): return n.has_meta(&"state"))
		_check(not state.is_empty() and state[0].text.begins_with("Locked"), "the state line gives the lock reason")
	# The card's rows carry a delta against the Skill in the slot.
	var other: ActionData = null
	for a in hero.specials:
		if a != usable and a.cooldown_ticks != usable.cooldown_ticks:
			other = a
			break
	if other != null and usable != null:
		stand._show_card(other, p, usable)
		var rows := _rows(stand)
		_check(rows.size() >= 4, "the card has the number rows (%d)" % rows.size())
		var names := rows.map(func(r): return r.get_meta(&"row"))
		_check(names.has("Damage") and names.has("Cooldown s") and names.has("Cast time s") and names.has("Range"), "Damage, Cooldown, Cast time, Range")
		var cooldown = rows[names.find("Cooldown s")]
		_check(cooldown.has_meta(&"delta") and absf(float(cooldown.get_meta(&"delta"))) > 0.0, "the Cooldown row carries a delta")
		_check(bool(cooldown.get_meta(&"good")) == (other.cooldown_ticks < usable.cooldown_ticks), "a lower cooldown is the good one")
		stand._show_card(usable, p, null)
		_check(not _rows(stand)[0].has_meta(&"delta"), "the worn Skill shows plain numbers")
	# The Tree button on an equipped Skill opens the tree.
	if usable != null and SkillUpgrades.has_tree(usable):
		stand._show_card(usable, p, null)
		var trees: Array = stand._card.get_children().filter(func(n): return n.has_meta(&"tree"))
		_check(trees.size() == 1, "an equipped Skill has a Tree button")
		if trees.size() == 1:
			trees[0].pressed.emit()
			await process_frame
			var screens := stand.get_children().filter(func(n): return n is SkillTreeScreen)
			_check(screens.size() == 1, "the Tree button opens the tree")
			if screens.size() == 1:
				screens[0]._close()
				await process_frame
	# The Quests tab lists the quests.
	stand.show_tab(SkillStand.Tab.QUESTS)
	await process_frame
	var labels: Array = stand.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check(labels.any(func(s): return " I  " in s or "/" in s), "the Quests tab lists the themes (%s)" % str(labels.slice(0, 6)))
	var texts: Array = stand._list.find_children("*", "Label", true, false).map(func(l: Label): return l.text)
	_check(texts.any(func(s): return s.begins_with("Next:") or s.begins_with("Every")), "and the next quest")
	# Start closes it.
	var closed := [0]
	stand.closed.connect(func(): closed[0] += 1)
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	stand._input(start)
	_check(not stand.visible and closed[0] == 1, "Start closes the stand")
	stand.open(roster, 0)
	await process_frame
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	stand._input(back)
	_check(stand.visible, "B steps back and does not close")
	stand.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_skill_stand_account.json"))
	if _failures.is_empty():
		print("test_skill_stand: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
