extends Control
## The Characters screen: 3 slots (CharacterRoster). An empty slot has Create,
## a filled one Level up and Delete. A new character starts at level 1 and
## grows one level at a time: each level spends its stat points, then makes
## the level's Skill offers (a Special every 3 levels, a Super every 5, an
## Ultimate every 10: SkillOffers rolls 3, the player picks 1, or spends one
## of the character's rerolls for 3 others). A level is saved once it's done;
## leaving halfway drops that level, but its rolled offers and the rerolls
## spent are kept, so coming back shows the same offers.
## Gamepad: D-pad or left stick to move, A to pick, B to go back. Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const MAIN_MENU := "res://scenes/main_menu.tscn"
const VersusSelectScript := preload("res://scripts/game/versus_select.gd")

enum Page { SLOTS, NAME, DELETE, STATS, OFFER, WEAPONS, DONE }

var roster := CharacterRoster.new()
var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
var rng := RandomNumberGenerator.new()

var _page := Page.SLOTS
var _body: VBoxContainer
var _title: Label
## The slot being created, levelled up or deleted.
var _slot := 0
## The character being levelled up: a working copy, saved into the slot once
## the level is done.
var _draft: CharacterSheet
## Points spent this level, per stat (they can be taken back until the
## level is confirmed).
var _added: Array[int] = []
## Skill offers still to make at this level, and the one shown.
var _pending: Array[CharacterSheet.Kind] = []
var _offer: Array[ActionData] = []
var _name_edit: LineEdit


func _ready() -> void:
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	rng.randomize()
	roster.load_saved()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	var background := ColorRect.new()
	background.color = STYLE.void_color
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(860, 660)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 26)
	column.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)
	_show_slots()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	match _page:
		Page.SLOTS:
			get_tree().change_scene_to_file(MAIN_MENU)
		Page.DONE, Page.WEAPONS:
			_show_slots(_slot)
		_:
			# Leaving a level halfway drops it: nothing is saved.
			_show_slots()


# --- Pages ---

func _show_slots(focus_slot := -1) -> void:
	_start_page(Page.SLOTS, "Characters")
	_text("Up to %d characters. Each starts at level 1 and grows one level at a time, up to level %d." % [
		CharacterRoster.SLOTS, rules.max_level])
	var first: Button = null
	var focus: Button = null
	for i in CharacterRoster.SLOTS:
		var c: CharacterSheet = roster.slots[i]
		var panel := PanelContainer.new()
		_body.add_child(panel)
		var pad := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, 12)
		panel.add_child(pad)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		pad.add_child(row)
		var info := Label.new()
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = "Slot %d: empty" % (i + 1) if c == null else _summary(c)
		row.add_child(info)
		var buttons := VBoxContainer.new()
		row.add_child(buttons)
		var slot := i
		var main: Button
		if c == null:
			main = _button(buttons, "Create", func(): _show_name(slot))
		else:
			if c.level >= rules.max_level:
				main = _button(buttons, "Weapons", func(): _open_weapons(slot))
			else:
				main = _button(buttons, "Level up", func(): _start_level(slot))
			_button(buttons, "Delete", func(): _show_delete(slot))
		if first == null:
			first = main
		if i == focus_slot:
			focus = main
	var back := _button(_body, "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B),
		func(): get_tree().change_scene_to_file(MAIN_MENU))
	(focus if focus else first if first else back).grab_focus()


func _show_name(slot: int) -> void:
	_slot = slot
	_start_page(Page.NAME, "New character")
	_text("Name your character. They start at level 1 with no stat points, a blank shell.")
	_name_edit = LineEdit.new()
	_name_edit.text = "Fighter %d" % (slot + 1)
	_name_edit.max_length = 24
	_name_edit.custom_minimum_size = Vector2(0, 48)
	_name_edit.select_all_on_focus = true
	_name_edit.text_submitted.connect(func(_t): _create())
	_body.add_child(_name_edit)
	var start := _button(_body, "Start at level 1", _create)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(slot))
	start.grab_focus()


func _create() -> void:
	var c := CharacterSheet.new()
	c.name = _name_edit.text.strip_edges()
	if c.name == "":
		c.name = "Fighter %d" % (_slot + 1)
	roster.slots[_slot] = c
	roster.save()
	_start_level(_slot)


func _show_delete(slot: int) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	_start_page(Page.DELETE, "Delete %s?" % c.name)
	_text("%s (level %d) will be gone for good." % [c.name, c.level])
	var cancel := _button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B),
		func(): _show_slots(slot))
	_button(_body, "Delete %s" % c.name, func():
		roster.slots[slot] = null
		roster.save()
		_show_slots(slot))
	cancel.grab_focus()


## The next level: a working copy of the character one level up, with that
## level's stat points to spend.
func _start_level(slot: int) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	if c.level >= rules.max_level:
		_show_slots(slot)
		return
	_draft = CharacterSheet.from_dict(c.to_dict())
	_draft.level = c.level + 1
	_added.clear()
	_added.resize(_draft.stats.size())
	_added.fill(0)
	if _points_left() > 0:
		_show_stats()
	else:
		_after_stats()


func _points_left() -> int:
	return CharacterSheet.points_at(_draft.level, rules) - _draft.spent_points()


func _show_stats(focus_row := 0, focus_plus := true) -> void:
	_start_page(Page.STATS, "%s: level %d" % [_draft.name, _draft.level])
	var left := _points_left()
	_text("Level %d. Spend %d stat point%s (%d left)." % [_draft.level, rules.stat_points_per_level,
		"" if rules.stat_points_per_level == 1 else "s", left])
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	var focus: Button = null
	for k in CharacterSheet.STAT_NAMES.size():
		var label := Label.new()
		label.text = CharacterSheet.STAT_NAMES[k]
		label.custom_minimum_size = Vector2(220, 0)
		grid.add_child(label)
		var value := Label.new()
		value.text = str(_draft.stats[k]) + ("  (+%d)" % _added[k] if _added[k] > 0 else "")
		value.custom_minimum_size = Vector2(110, 0)
		if _added[k] > 0:
			value.add_theme_color_override("font_color", STYLE.grace)
		grid.add_child(value)
		var stat := k
		var minus := _button(grid, "-", func(): _change(stat, -1, false))
		minus.custom_minimum_size = Vector2(64, 44)
		minus.disabled = _added[k] <= 0
		var plus := _button(grid, "+", func(): _change(stat, 1, true))
		plus.custom_minimum_size = Vector2(64, 44)
		plus.disabled = left <= 0
		if k == focus_row:
			focus = plus if focus_plus else minus
	var s := _draft.fighter_stats(BASE)
	_text("Health %d   Mana %d   Stamina %d   Carry capacity %d" % [rules.max_health(s), rules.max_mana(s),
		rules.max_stamina(s), rules.carry_capacity(s)])
	var unlocks := CharacterSheet.unlocks_at(_draft.level, rules)
	if not unlocks.is_empty():
		_text("Then choose: %s." % ", ".join(unlocks.map(func(k): return "a " + CharacterSheet.KIND_NAMES[k])))
	var confirm := _button(_body, "Confirm level %d" % _draft.level, _after_stats)
	confirm.disabled = left > 0
	_button(_body, "Stop here  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	if focus == null or focus.disabled:
		focus = confirm if not confirm.disabled else null
	if focus == null:
		# The first stat with a button that still works.
		for child in grid.get_children():
			if child is Button and not child.disabled:
				focus = child
				break
	if focus:
		focus.grab_focus()


func _change(stat: int, step: int, plus: bool) -> void:
	if step > 0 and _points_left() <= 0:
		return
	if step < 0 and _added[stat] <= 0:
		return
	_added[stat] += step
	_draft.stats[stat] += step
	_show_stats(stat, plus)


func _after_stats() -> void:
	_pending = CharacterSheet.unlocks_at(_draft.level, rules)
	_next_offer()


func _next_offer() -> void:
	if _pending.is_empty():
		_finish_level()
		return
	var kind: CharacterSheet.Kind = _pending[0]
	_offer = _saved().offer_for(_draft.level, kind)
	if _offer.is_empty():
		_roll(kind, [])
	_show_offer(kind)


func _saved() -> CharacterSheet:
	return roster.slots[_slot]


## Rolls the offer of `kind`, leaving out `skip` too (the offer a reroll
## replaces) unless that leaves nothing, and saves it on the character.
func _roll(kind: CharacterSheet.Kind, skip: Array[ActionData]) -> void:
	var s := _draft.fighter_stats()
	var known: Array[ActionData] = _draft.learned(kind).duplicate()
	known.append_array(skip)
	_offer = SkillOffers.roll(_pool(kind), s, known, rules.offer_choices, rng)
	if _offer.is_empty() and not skip.is_empty():
		_offer = SkillOffers.roll(_pool(kind), s, _draft.learned(kind), rules.offer_choices, rng)
	_saved().set_offer(_draft.level, kind, _offer)
	roster.save()


func _reroll(kind: CharacterSheet.Kind) -> void:
	if _draft.rerolls_left(kind, rules) <= 0:
		return
	_draft.rerolls_used[kind] += 1
	_saved().rerolls_used[kind] = _draft.rerolls_used[kind]
	_roll(kind, _offer.duplicate())
	_show_offer(kind)


func _pool(kind: CharacterSheet.Kind) -> Array[ActionData]:
	return [CATALOG.specials, CATALOG.supers, CATALOG.ultimates][kind]


func _show_offer(kind: CharacterSheet.Kind) -> void:
	var kind_name: String = CharacterSheet.KIND_NAMES[kind]
	_start_page(Page.OFFER, "%s: level %d" % [_draft.name, _draft.level])
	var s := _draft.fighter_stats()
	var lists := SkillOffers.candidates(_pool(kind), s, _draft.learned(kind))
	var total := 0
	for skill in lists[0]:
		total += SkillOffers.weight(skill, s)
	if _offer.is_empty():
		_text("No %s matches your stats yet: put points in Strength, Intelligence, Precision, Spirit or Dexterity." %
			kind_name)
		_button(_body, "Continue", _picked.bind(null)).grab_focus()
		return
	var left := _draft.rerolls_left(kind, rules)
	_text("Choose a %s. Offers are rolled from the %ss your stats can use, weighted by your points in the stats each one requires (%d in all)." % [
		kind_name, kind_name, total])
	var first: Button = null
	for skill in _offer:
		var b := _button(_body, "", _picked.bind(skill))
		b.text = "%s\n%s %s · requires %s · weight %d%s" % [skill.display_name,
			ActionData.skill_class_name(skill.required_class), kind_name, skill.requirements_text(),
			SkillOffers.weight(skill, s), "" if skill.requirements_met(s) else " · requirements not met yet"]
		b.custom_minimum_size = Vector2(0, 72)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if first == null:
			first = b
	var reroll := _button(_body, "Reroll  (%d of %d %s rerolls left)" % [left,
		CharacterSheet.rerolls_for(kind, rules), kind_name], _reroll.bind(kind))
	reroll.disabled = left <= 0
	_button(_body, "Stop here  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	first.grab_focus()


func _picked(skill: ActionData) -> void:
	var kind: CharacterSheet.Kind = _pending.pop_front()
	if skill:
		_draft.learned(kind).append(skill)
	_next_offer()


func _finish_level() -> void:
	_draft.clear_offers()
	roster.slots[_slot] = _draft
	roster.save()
	if _draft.level >= rules.max_level:
		_open_weapons(_slot)
	else:
		_start_level(_slot)


## Weapons, at the end of creation (and from a level 30 slot): each hand of
## both weapon sets, starting from the picked ones, or the closest archetype
## preset's.
func _open_weapons(slot: int) -> void:
	_slot = slot
	_draft = CharacterSheet.from_dict(_saved().to_dict())
	if not _draft.weapons_chosen:
		var gear := _draft.closest_preset(CATALOG.presets)
		for k in CharacterSheet.WEAPON_KEYS.size():
			_draft.weapons[k] = gear.get(CharacterSheet.WEAPON_KEYS[k]) if gear else null
	_show_weapons()


const HAND_NAMES := ["Set 1 main hand", "Set 1 off hand", "Set 2 main hand", "Set 2 off hand"]


## The weapons a hand can hold: any but a shield in a main hand, a
## one-handed weapon or a shield in an off hand; null is empty.
static func hand_choices(hand: int) -> Array:
	var out: Array = [null]
	for w in CATALOG.weapons:
		if (hand % 2 == 0 and not w.is_shield) or (hand % 2 == 1 and not w.two_handed):
			out.append(w)
	return out


func _show_weapons(focus_hand := 0, focus_next := true) -> void:
	_start_page(Page.WEAPONS, "%s: weapons" % _draft.name)
	_text("Choose the weapons of both weapon sets (RT + LT switches in a fight). Each set equips the Skills its weapons can use. Armor comes from the closest archetype.")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	var focus: Button = null
	for hand in HAND_NAMES.size():
		var label := Label.new()
		label.text = HAND_NAMES[hand]
		label.custom_minimum_size = Vector2(190, 0)
		grid.add_child(label)
		var main: WeaponData = _draft.weapons[hand - hand % 2]
		var blocked := hand % 2 == 1 and main != null and main.two_handed
		var prev := _button(grid, "<", _cycle_weapon.bind(hand, -1))
		prev.custom_minimum_size = Vector2(56, 44)
		var value := Label.new()
		var w: WeaponData = _draft.weapons[hand]
		value.text = "(two-handed main hand)" if blocked else _weapon_text(w)
		value.custom_minimum_size = Vector2(380, 0)
		grid.add_child(value)
		var next := _button(grid, ">", _cycle_weapon.bind(hand, 1))
		next.custom_minimum_size = Vector2(56, 44)
		prev.disabled = blocked
		next.disabled = blocked
		if hand == focus_hand:
			focus = next if focus_next else prev
	_text(_loadout_text(_draft.to_preset(CATALOG.presets, BASE)))
	var confirm := _button(_body, "Confirm weapons", _confirm_weapons)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	(focus if focus and not focus.disabled else confirm).grab_focus()


func _cycle_weapon(hand: int, step: int) -> void:
	var choices := hand_choices(hand)
	var i := maxi(choices.find(_draft.weapons[hand]), 0)
	_draft.weapons[hand] = choices[posmod(i + step, choices.size())]
	_show_weapons(hand, step > 0)


func _confirm_weapons() -> void:
	_draft.weapons_chosen = true
	roster.slots[_slot] = _draft
	roster.save()
	_show_done()


static func _weapon_text(w: WeaponData) -> String:
	if w == null:
		return "Empty"
	return "%s  (%s%s)" % [w.display_name, w.types_text(), ", two-handed" if w.two_handed else ""]


## What each weapon set equips with these weapons.
static func _loadout_text(p: FighterStats) -> String:
	var lines := PackedStringArray()
	for set in 2:
		var specials: Array[ActionData] = p.specials if set == 0 else p.specials_2
		var supers: Array[ActionData] = p.supers if set == 0 else p.supers_2
		var ultimate: ActionData = p.ultimate if set == 0 else p.ultimate_2
		var names := PackedStringArray()
		for a in specials + supers + [ultimate]:
			if a:
				names.append(a.display_name)
		lines.append("%s equips: %s" % [VersusSelectScript.weapon_set_name(p, set),
			", ".join(names) if not names.is_empty() else "no Skills"])
	return "\n".join(lines)


func _show_done() -> void:
	_start_page(Page.DONE, "%s: level %d" % [_draft.name, _draft.level])
	_text("%s reached level %d, their peak." % [_draft.name, _draft.level])
	_text(_summary(_draft))
	_button(_body, "Done", func(): _show_slots(_slot)).grab_focus()


# --- Helpers ---

func _start_page(page: Page, title: String) -> void:
	_page = page
	_title.text = title
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()


func _text(s: String) -> Label:
	var label := Label.new()
	label.text = s
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(780, 0)
	_body.add_child(label)
	return label


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 44)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _summary(c: CharacterSheet) -> String:
	var lines := PackedStringArray()
	lines.append("%s, level %d" % [c.name, c.level])
	var stats := PackedStringArray()
	for k in c.stats.size():
		if c.stats[k] > 0:
			stats.append("%s %d" % [CharacterSheet.STAT_NAMES[k], c.stats[k]])
	lines.append("Stats: " + (", ".join(stats) if not stats.is_empty() else "none yet"))
	for kind in CharacterSheet.Kind.values():
		var skills: Array[ActionData] = c.learned(kind)
		if not skills.is_empty():
			lines.append("%ss: %s" % [CharacterSheet.KIND_NAMES[kind],
				", ".join(skills.map(func(a: ActionData): return a.display_name))])
	var rerolls := PackedStringArray()
	for kind in CharacterSheet.Kind.values():
		rerolls.append("%d %s" % [c.rerolls_left(kind, rules), CharacterSheet.KIND_NAMES[kind]])
	lines.append("Rerolls left: " + ", ".join(rerolls))
	return "\n".join(lines)
