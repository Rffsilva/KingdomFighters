extends Control
## The Kingdom screen: 5 character slots (CharacterRoster). An empty slot has
## Create (the character creator: archetype, look, then name), a filled one
## Rename, Appearance and Delete (only the name and look can change), and its banner opens Kingdom mode for that
## character: their castle's courtyard (courtyard.gd), whose gear chest
## changes their gear. A new character starts at level 1 and doesn't level
## up here (2026-10-24): levels are earned in the Dungeon (and later the
## Arena), which raises `level`, and the pages below pick each earned level
## (`levels_to_pick`): the courtyard's Trainer opens them (`trainer_slot`, the
## Trainer page: four buttons, Level stats (6 points a level), Level specials
## (a pick every 3 levels), Level supers (every 5) and Level ultimates (every
## 10), each with what is owed, plus Reset points). A pick is an offer
## (SkillOffers rolls 3, the player picks 1, or
## spends one of the character's rerolls for 3 others), and at level 30 the
## gear pages pick the weapons, armor (within carry capacity) and the
## Skills.
## Gamepad: D-pad or left stick to move, A to pick, B to go back. Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const MAIN_MENU := "res://scenes/main_menu.tscn"
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const VersusSelectScript := preload("res://scripts/game/versus_select.gd")
const StarChart := preload("res://scripts/game/star_chart.gd")
const Glossary := preload("res://scripts/game/glossary.gd")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
enum Page { SLOTS, NAME, CREATOR, DELETE, TRAINER, COMBAT, STATS, OFFER, UPGRADE, KIT, TREES, WEAPONS, ARMOR, SKILLS, DONE, HELP }

## The panel's size, and with the side panel of learned Skills.
## The width of a slot's Create, Rename, Appearance and Delete buttons.
const SLOT_BUTTON_WIDTH := 120
const BOX_SIZE := Vector2(860, 660)
const BOX_SIZE_WITH_SIDE := Vector2(1240, 690)
const SIDE_WIDTH := 330
## The stat page's side panel holds the Character numbers with their changes.
const BOX_SIZE_STATS := Vector2(1260, 690)
const SIDE_WIDTH_STATS := 420
## Kingdom mode: the castle courtyard.
const COURTYARD := "res://scenes/courtyard.tscn"

## The courtyard's character (a slot).
static var courtyard_slot := -1
## The slot whose Trainer page the screen opens on, set by the courtyard's
## Trainer (-1: the Kingdom's slots as usual). Leaving goes back to the courtyard.
static var trainer_slot := -1
## Where leaving the Trainer goes instead of the courtyard: Online mode's
## lobby (it goes back into the room by itself, see `OnlineMode.rejoin`).
static var trainer_back := ""
## Set by the courtyard's Wardrobe: the screen opens on the slots, picking a
## character returns to the courtyard with it and Back returns with the same one.
static var wardrobe_open := false

## Changes scene (to the courtyard); tests swap it to stay on this screen.
var open_scene := func(path: String): get_tree().change_scene_to_file(path)

var roster := CharacterRoster.new()
## Set before the screen is added: the Online lobby makes a new character in
## this slot with exactly this screen's creator and first Skills pages, then
## `create_finished` fires (made or cancelled) and the lobby takes over.
var create_only_slot := -1
signal create_finished
var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
var rng := RandomNumberGenerator.new()

var _page := Page.SLOTS
## The Trainer's Combat options page while it is showing (tests read it).
var combat_page: CombatOptionsPage
## Opened by the courtyard's Trainer: leaving goes back to the courtyard.
var _from_trainer := false
## The stat page is the Trainer's Reset points: respending every point of the
## picked levels (the draft's stats start at 0) instead of a new level's.
var _respend := false
var _body: VBoxContainer
var _title: Label
var _header: MenuHeader
## A new character's archetype, look and name while its first kit is picked,
## and the Skills picked so far.
var _kit_archetype: ArchetypeData
## The weapons picked in the creator: main hand and off hand.
var _kit_weapons: Array[WeaponData] = []
var _kit_look: Appearance
var _from_wardrobe := false
var _kit_name := ""
var _kit_picks: Array[ActionData] = []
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
## The kind of Skill pick in progress at the Trainer.
var _pick_kind: CharacterSheet.Kind = CharacterSheet.Kind.SPECIAL
## The buttons that stay on screen under the scrolling page (Confirm, Stop, Back,
## Leave), so a short window never hides them.
var _footer: VBoxContainer
var _name_edit: LineEdit
## The character creator while it is open.
var _creator: CharacterCreator
var _box: PanelContainer
var _side: PanelContainer
var _side_body: VBoxContainer
var _side_title: Label
## The page the Help page returns to (the level-up step it was opened from).
var _help_back := Callable()
## Gear editing: whether the Skill picker starts from the automatic loadout
## (no Skills picked yet).
var _auto_skills := false


func _ready() -> void:
	SoundPlayer.music(&"title")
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
	MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_box = PanelContainer.new()
	_box.custom_minimum_size = BOX_SIZE
	center.add_child(_box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_box.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	_build_side(row)
	_header = MenuHeader.new()
	_header.overlay_parent = self
	column.add_child(_header)
	_title = _header.title
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_footer = VBoxContainer.new()
	_footer.add_theme_constant_override("separation", 8)
	column.add_child(_footer)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)
	if create_only_slot >= 0:
		_show_creator(create_only_slot)
		return
	_from_wardrobe = wardrobe_open
	wardrobe_open = false
	var pick := trainer_slot
	trainer_slot = -1
	if pick >= 0 and pick < roster.slots.size() and roster.slots[pick] != null:
		courtyard_slot = pick
		_from_trainer = true
		_show_trainer(pick)
	else:
		_show_slots(courtyard_slot)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or _page == Page.CREATOR:
		return
	get_viewport().set_input_as_handled()
	match _page:
		Page.SLOTS:
			_leave_slots()
		Page.TRAINER:
			_leave_trainer()
		Page.COMBAT:
			_show_trainer(_slot)
		Page.DONE, Page.WEAPONS, Page.ARMOR, Page.SKILLS:
			# Gear changes are saved only by the Skills page's Save.
			_stop_level()
		Page.STATS, Page.OFFER:
			_stop_level()
		Page.UPGRADE:
			_show_offer(_pending[0])
		Page.HELP:
			_help_back.call()
		Page.KIT:
			_back_from_kit()
		Page.TREES:
			_show_trainer(_slot)
		_:
			# Leaving a level halfway drops it: nothing is saved.
			_show_slots()


# --- Pages ---

func _show_slots(focus_slot := -1) -> void:
	_start_page(Page.SLOTS, "Kingdom")
	var free := roster.slots.count(null)
	_text("Pick a banner to enter the Kingdom." if free > 0 else
		"Pick a banner to enter the Kingdom. All %d slots are full: a Kingdom keeps %d characters, so delete one to make room for a new one." % [
			CharacterRoster.SLOTS, CharacterRoster.SLOTS])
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
		var slot := i
		var main: Button
		if c == null:
			var info := Label.new()
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.text = "Slot %d: empty" % (i + 1)
			row.add_child(info)
		else:
			# The banner: picking it enters Kingdom mode with this character.
			var archetype := ARCHETYPES.find(c.archetype)
			if archetype:
				var badge := ItemIcon.new()
				badge.custom_minimum_size = Vector2(64, 64)
				badge.set_archetype(archetype)
				row.add_child(badge)
			main = _button(row, _banner_text(c), func(): _enter_courtyard(slot))
			main.alignment = HORIZONTAL_ALIGNMENT_LEFT
			main.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# Room for the summary: the slot's buttons are narrower than the other pages'.
			main.custom_minimum_size = Vector2(340, 44)
			main.tooltip_text = "Enter the Kingdom with %s" % c.name
		# One row per slot: the banner, then its buttons, so the pad's columns
		# are the same in every slot.
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 8)
		buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(buttons)
		if c == null:
			main = _button(buttons, "Create", func(): _show_creator(slot))
		else:
			_button(buttons, "Rename", func(): _show_name(slot))
			_button(buttons, "Appearance", func(): _show_creator(slot))
			_button(buttons, "Delete", func(): _show_delete(slot))
		for b in buttons.get_children():
			b.custom_minimum_size.x = SLOT_BUTTON_WIDTH
		if first == null:
			first = main
		if i == focus_slot:
			focus = main
	var back := _button(_footer, "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B),
		_leave_slots)
	(focus if focus else first if first else back).grab_focus()


## Back from the slots: to the main menu, or from the Wardrobe to the courtyard.
func _leave_slots() -> void:
	if _from_wardrobe:
		_enter_courtyard(courtyard_slot)
	else:
		get_tree().change_scene_to_file(MAIN_MENU)


## Kingdom mode with the character in `slot`: their castle's courtyard.
func _enter_courtyard(slot: int) -> void:
	courtyard_slot = slot
	if _from_wardrobe:
		_from_wardrobe = false
		# From a server's room: back into it.
		var room := OnlineMode.visit_return(slot)
		if room != "":
			open_scene.call(room)
			return
		load("res://scripts/game/courtyard.gd").arrive_at = &"wardrobe"
	open_scene.call(COURTYARD)


## Renames a character already made: a character's name and look can always
## change, nothing else.
func _show_name(slot: int) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	_start_page(Page.NAME, "Rename: %s" % c.name)
	_text("Change %s's name. A character's name and look can always change; their level, stats, Skills and gear are earned in the Kingdom." % c.name)
	_name_edit = LineEdit.new()
	_name_edit.text = c.name
	_name_edit.max_length = 24
	_name_edit.custom_minimum_size = Vector2(0, 48)
	_name_edit.select_all_on_focus = true
	_name_edit.text_submitted.connect(func(_t): _rename())
	TextPrompt.attach(_name_edit, "Rename the character")
	_body.add_child(_name_edit)
	var next := _button(_body, "Save name", _rename)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(slot))
	next.grab_focus()


## Saves the renamed character (an empty name keeps the old one).
func _rename() -> void:
	var c: CharacterSheet = roster.slots[_slot]
	var name := _name_edit.text.strip_edges()
	if name != "":
		c.name = name
		roster.save()
	_show_slots(_slot)


## The character creator (character_creator.gd): a new character's archetype,
## look and name in a few steps, or the look of one already made.
func _show_creator(slot: int) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	_start_page(Page.CREATOR, "")
	_box.visible = false
	_creator = CharacterCreator.new()
	add_child(_creator)
	# The first character gets the quick start (archetype and name); later ones the full steps.
	_creator.begin(c, "Fighter %d" % (slot + 1), rules, c == null and _made_count() == 0)
	_creator.cancelled.connect(_close_creator.bind(slot))
	_creator.finished.connect(func(archetype: ArchetypeData, look: Appearance, given: String):
		if c:
			c.appearance = look
			roster.save()
			_close_creator(slot)
		else:
			_kit_weapons = _creator.weapons.duplicate()
			_begin_kit(archetype, look, given))


## How many characters the roster holds.
func _made_count() -> int:
	var n := 0
	for slot in roster.slots:
		if slot != null:
			n += 1
	return n


## The creator is done: before the character is made, its first kit is picked
## from the archetype's starter shelf (2 Specials, a Super, an Ultimate).
func _begin_kit(a: ArchetypeData, look: Appearance, given: String) -> void:
	_kit_archetype = a
	_kit_look = look
	_kit_name = given
	_kit_picks.clear()
	if a == null or a.starter_specials.is_empty():
		_create(a, look, given)
		return
	_creator.visible = false
	_show_kit()


func _show_kit() -> void:
	var step := _kit_picks.size()
	var kind: CharacterSheet.Kind = CharacterSheet.SET_KINDS[step]
	var kind_name: String = CharacterSheet.KIND_NAMES[kind]
	_start_page(Page.KIT, "Pick your %s (%d of %d)" % [SKILL_SLOT_NAMES[step], step + 1, CharacterSheet.SET_SIZE])
	_box.visible = true
	var preview := CharacterSheet.new()
	preview.start_as(_kit_archetype, _kit_weapons)
	var geared := preview.to_preset(CATALOG.presets, BASE)
	_text("Your first Skills: you start with 2 Specials, a Super and an Ultimate, ready from level 1 whatever their stat requirements. Level-ups let you learn more or upgrade these.")
	var first: Button = null
	for skill in _kit_archetype.shelf(kind):
		if skill in _kit_picks:
			continue
		var b := _skill_card(skill, "%s %s" % [ActionData.skill_class_name(skill.required_class), kind_name], SkillReadout.text(skill, geared, CONFIG), null, true)
		b.pressed.connect(_kit_pick.bind(skill))
		_body.add_child(b)
		if first == null:
			first = b
	_button(_body, "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _back_from_kit)
	if first:
		first.grab_focus()
		# The creator's last press can still be taking focus back as this page
		# opens, which left a pad with no highlight: grab it again next frame.
		_refocus_next_frame(first)


func _refocus_next_frame(control: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(control) and control.is_visible_in_tree() and not control.has_focus():
		control.grab_focus()


func _kit_pick(skill: ActionData) -> void:
	_kit_picks.append(skill)
	if _kit_picks.size() >= CharacterSheet.SET_SIZE:
		var kit: Array[ActionData] = _kit_picks.duplicate()
		_create(_kit_archetype, _kit_look, _kit_name, kit)
	else:
		_show_kit()


## Back from a kit page: the previous pick, then the creator's last page.
func _back_from_kit() -> void:
	if not _kit_picks.is_empty():
		_kit_picks.pop_back()
		_show_kit()
		return
	_page = Page.CREATOR
	_box.visible = false
	if _creator:
		_creator.visible = true


func _close_creator(slot: int) -> void:
	if _creator:
		remove_child(_creator)
		_creator.queue_free()
		_creator = null
	_box.visible = true
	if create_only_slot >= 0:
		create_finished.emit()
		return
	_show_slots(slot)


## Makes the new character: the archetype, look and name picked in the creator.
func _create(a: ArchetypeData, look: Appearance, given: String, kit: Array[ActionData] = []) -> void:
	var c := CharacterSheet.new()
	if a:
		c.start_as(a, _kit_weapons)
	if not kit.is_empty():
		c.start_kit(kit)
	c.name = given
	if c.name == "":
		c.name = "Fighter %d" % (_slot + 1)
	c.appearance = look
	roster.slots[_slot] = c
	roster.save()
	# A new character starts at level 1: levels are earned in the Kingdom
	# (the Arena and the Dungeon), not here.
	_close_creator(_slot)


func _show_delete(slot: int) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	_start_page(Page.DELETE, "Delete %s?" % c.name)
	_text("%s (level %d) will be gone for good." % [c.name, c.level])
	var cancel := _button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B),
		func(): _show_slots(slot))
	var gone := HoldButton.new()
	gone.text = "Hold to delete %s" % c.name
	gone.custom_minimum_size = Vector2(200, 44)
	gone.held.connect(func():
		roster.slots[slot] = null
		roster.save()
		_show_slots(slot))
	_body.add_child(gone)
	cancel.grab_focus()


## Level stats: a working copy of the character with every earned and unspent
## stat point to spend (6 a level). Nothing is kept until it is confirmed.
func _start_stats(slot: int) -> void:
	_slot = slot
	_respend = false
	var c: CharacterSheet = roster.slots[slot]
	if c.stat_points_owed(rules) <= 0:
		_stop_level()
		return
	_draft = CharacterSheet.from_dict(c.to_dict())
	_added.clear()
	_added.resize(_draft.stats.size())
	_added.fill(0)
	_show_stats()


## Level specials, supers or ultimates: the next earned pick of `kind` (a
## Special every 3 levels, a Super every 5, an Ultimate every 10), as an offer
## of Skills to learn or upgrade. The next pick of the kind follows while any
## are owed.
func _start_pick(slot: int, kind: CharacterSheet.Kind) -> void:
	_slot = slot
	_respend = false
	var c: CharacterSheet = roster.slots[slot]
	if c.skill_picks_owed(kind, rules) <= 0:
		_stop_level()
		return
	_draft = CharacterSheet.from_dict(c.to_dict())
	_pick_kind = kind
	_pending = [kind]
	_next_offer()


## The Trainer's page: where earned levels are picked (stat points, then
## Skill offers) and stat points are taken back to be spent again. Skills are
## never taken back.
func _show_trainer(slot: int) -> void:
	_slot = slot
	_respend = false
	var c: CharacterSheet = roster.slots[slot]
	var auto_spent := _auto_spend(c) if c.auto_spend else 0
	_start_page(Page.TRAINER, "The Trainer: %s" % c.name)
	if auto_spent > 0:
		_text("Auto-spend put %d stat point%s on the %s build." % [auto_spent, "" if auto_spent == 1 else "s",
			ARCHETYPES.find(c.archetype).display_name if ARCHETYPES.find(c.archetype) else "balanced"])
	var waiting := c.has_pending(rules)
	_text("\"Level %d, %d point%s spent. %s\"" % [c.level, c.spent_points(), "" if c.spent_points() == 1 else "s",
		"Spend what you have earned." if waiting else "Nothing waits. Earn XP in the Dungeon."])
	var first: Button = null
	var rows := [
		["Level stats", c.stat_points_owed(rules), "point", "%d per level" % rules.stat_points_per_level,
			_start_stats.bind(slot)],
		["Level specials", c.skill_picks_owed(CharacterSheet.Kind.SPECIAL, rules), "pick",
			"1 every %d levels" % rules.special_every_levels, _start_pick.bind(slot, CharacterSheet.Kind.SPECIAL)],
		["Level supers", c.skill_picks_owed(CharacterSheet.Kind.SUPER, rules), "pick",
			"1 every %d levels" % rules.super_every_levels, _start_pick.bind(slot, CharacterSheet.Kind.SUPER)],
		["Level ultimates", c.skill_picks_owed(CharacterSheet.Kind.ULTIMATE, rules), "pick",
			"1 every %d levels" % rules.ultimate_every_levels, _start_pick.bind(slot, CharacterSheet.Kind.ULTIMATE)],
	]
	for row in rows:
		var b := _button(_body, "%s: %d %s%s   (%s)" % [row[0], row[1], row[2], "" if row[1] == 1 else "s", row[3]], row[4])
		b.disabled = row[1] <= 0
		if first == null and not b.disabled:
			first = b
	var reset := _button(_body, "Reset points", func(): _start_respend(slot))
	reset.tooltip_text = "Take back all %d stat points and spend them again (free; Skills stay)" % CharacterSheet.points_at(c.picked(), rules)
	_button(_body, "Skill trees", _show_trees.bind(CharacterSheet.Kind.SPECIAL))
	_auto_toggle(_body)
	_button(_body, "Combat options", _show_combat_options)
	_button(_footer, "Leave  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _leave_trainer)
	(first if first else reset).grab_focus()
	_draft = CharacterSheet.from_dict(c.to_dict())
	_show_side(_draft.fighter_stats(BASE))


## The Combat options at the Trainer (2026-11-02, the Combat Master's menu moved
## here): which kinds of attack the game fires for you, the same page as the
## Settings' Combat options tab. Saved at once as the account's setting.
func _show_combat_options() -> void:
	var c: CharacterSheet = roster.slots[_slot]
	_start_page(Page.COMBAT, "The Trainer: combat options")
	_text("\"Fight how you like. Tell me what the game should swing for you, and what stays in your hands. Block and parry are always yours.\"")
	var page := CombatOptionsPage.new()
	combat_page = page
	_body.add_child(page)
	_button(_footer, "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _show_trainer.bind(_slot))
	page.preset_buttons[AutoFlags.MANUAL].grab_focus()
	_header.show_character(c)


## The character's Skill upgrade trees at the Trainer: read them, take a tree
## back (free; every upgrade becomes a pick to spend again) and spend freed picks.
func _show_trees(kind: CharacterSheet.Kind, selected: ActionData = null) -> void:
	var c: CharacterSheet = roster.slots[_slot]
	_start_page(Page.TREES, "%s: Skill trees" % c.name)
	_size_box(BOX_SIZE_WITH_SIDE)
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override("separation", 8)
	_body.add_child(kinds)
	for k in 3:
		var b := Button.new()
		b.text = "%ss%s" % [CharacterSheet.KIND_NAMES[k], " (%d to spend)" % c.upgrade_credits[k] if c.upgrade_credits[k] > 0 else ""]
		b.toggle_mode = true
		b.button_pressed = k == kind
		b.pressed.connect(_show_trees.bind(k))
		kinds.add_child(b)
	var spend: bool = c.upgrade_credits[kind] > 0
	_text(("You have %d upgrade pick%s to spend: choose a node to take it." % [c.upgrade_credits[kind], "" if c.upgrade_credits[kind] == 1 else "s"])
		if spend else "Resetting a tree is free: each upgrade in it becomes a pick you can spend in any %s tree." % CharacterSheet.KIND_NAMES[kind])
	var view := SkillTreeView.new()
	view.custom_minimum_size = Vector2(0, 600)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(view)
	view.setup(c, kind, spend, selected)
	view.picked.connect(func(skill: ActionData, id: String):
		if c.credit_pick(skill, id):
			roster.save()
			_show_trees(kind, skill))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	var reset := _button(row, "Reset this tree", func():
		if view.skill and c.reset_tree(view.skill) > 0:
			roster.save()
			_show_trees(kind, view.skill))
	reset.disabled = view.skill == null or c.upgrade_picks(view.skill).is_empty()
	_button(row, "Reset every tree", func():
		if c.reset_all_trees() > 0:
			roster.save()
			_show_trees(kind))
	_button(_footer, "Back to the Trainer  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _show_trainer.bind(_slot))


## Back to the courtyard.
func _leave_trainer() -> void:
	if trainer_back != "":
		var back := trainer_back
		trainer_back = ""
		open_scene.call(back)
		return
	# By his rack (loaded here: the courtyard script preloads this one).
	load("res://scripts/game/courtyard.gd").arrive_at = &"trainer"
	open_scene.call(COURTYARD)


## Stopping a level or a respend halfway: nothing is saved; back to the
## Trainer, or the Kingdom's slots when the screen wasn't opened by him.
func _stop_level() -> void:
	if _from_trainer:
		_show_trainer(_slot)
	else:
		_show_slots(_slot)


## Reset points: a working copy with every stat at 0 and all the points of
## the levels already picked to spend. Nothing changes until it is confirmed.
func _start_respend(slot: int) -> void:
	_slot = slot
	_respend = true
	_draft = CharacterSheet.from_dict(roster.slots[slot].to_dict())
	_draft.level = _draft.picked()
	_draft.picked_level = -1
	for k in _draft.stats.size():
		_draft.stats[k] = 0
	_added.clear()
	_added.resize(_draft.stats.size())
	_added.fill(0)
	_show_stats()


## The respent points go onto the saved character (its Skills, gear and
## levels untouched) and are saved (and so synced with the account).
func _finish_respend() -> void:
	var c: CharacterSheet = roster.slots[_slot]
	c.stats.assign(_draft.stats)
	roster.save()
	_respend = false
	_show_trainer(_slot)


func _points_left() -> int:
	return CharacterSheet.points_at(_draft.level, rules) - _draft.spent_points()


func _show_stats(focus_row := 0, focus_plus := true) -> void:
	_start_page(Page.STATS, "%s: %s" % [_draft.name, "reset points" if _respend else "level %d" % _draft.level])
	var left := _points_left()
	if _respend:
		_text("Spend all %d stat points again (%d left). Skills you have learned stay, but one whose stats you no longer meet stays locked." % [
			CharacterSheet.points_at(_draft.level, rules), left])
	else:
		var owed := left
		for n in _added:
			owed += n
		_text("Level %d. Spend your %d stat point%s (%d left)." % [_draft.level, owed, "" if owed == 1 else "s", left])
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	var focus: Button = null
	for k in CharacterSheet.STAT_NAMES.size():
		grid.add_child(StatMarks.named(k, CharacterSheet.STAT_NAMES[k]))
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
	var after := _draft.to_preset(CATALOG.presets, BASE)
	# The numbers before this page's points, so each point shows what it changes.
	var kept := _draft.stats.duplicate()
	for k in kept.size():
		kept[k] -= _added[k]
	var now := _draft.stats
	_draft.stats = kept
	var before := _draft.to_preset(CATALOG.presets, BASE)
	_draft.stats = now
	_show_side_numbers(before, after, "Character: %s" % ("change from the start" if _added.any(func(n): return n > 0) else "numbers"))
	var confirm := _button(_footer, "Confirm points", _finish_respend if _respend else _finish_stats)
	confirm.disabled = left > 0
	var recommend := _button(_footer, "Recommended: spend the %d left like a %s" % [left, _archetype_name()], _recommend)
	recommend.disabled = left <= 0
	recommend.tooltip_text = "Spends the points left by the %s build (you can still change them with + and -)." % _archetype_name()
	if not _respend:
		_auto_toggle(_footer)
	_button(_footer, "Help: what each stat does", _show_help.bind(Page.STATS))
	_button(_footer, "Stop here  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _stop_level)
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


## The Help page of a level-up step (2026-10-28): `from` is the page it was
## opened from, STATS or OFFER (with the offer's `kind`); Back returns there.
## The text is the Glossary's, read from the game's numbers.
func _show_help(from: Page, kind := CharacterSheet.Kind.SPECIAL) -> void:
	var stats := from == Page.STATS
	_start_page(Page.HELP, "Help: %s" % ("stats" if stats else "choosing a %s" % CharacterSheet.KIND_NAMES[kind]))
	_help_back = _show_stats if stats else _show_offer.bind(kind)
	var text := ""
	if stats:
		text = "[b]Spending your points[/b]: put the level's stat points where your build needs them with + and -. The Character panel on the right shows every number of your character and, in gold or red, what the points you have added this level change. Nothing is kept until you confirm.\n\n" + \
			Glossary.stats_help(CONFIG, STYLE.grace)
	else:
		text = "[b]Your options[/b]: each offer is one Skill. [b]Learn[/b] it, or [b]Upgrade[/b] a %s you already have instead (every pick is one or the other). A Skill's stat requirements make it more or less likely to be offered: it holds a ticket in the raffle per point in the stats it needs, minus %d per point you are short, and a Skill you are short on stays locked until the stats are met. [b]Reroll[/b] draws a new offer (you have %d of %d left). Your %ss so far are on the right.\n" % [
			CharacterSheet.KIND_NAMES[kind].to_lower(), rules.offer_missing_point_penalty,
			_draft.rerolls_left(kind, rules), CharacterSheet.rerolls_for(kind, rules), CharacterSheet.KIND_NAMES[kind]]
		if not _offer.is_empty():
			text += "\n[b]This offer[/b]"
			for skill in _offer:
				text += "\n    • [b]%s[/b]: %s" % [skill.display_name,
					SkillPurposes.text_of(SkillPurposes.id_for(skill)) if SkillPurposes.id_for(skill) != "" else skill.description]
			text += "\n"
		text += "\n" + Glossary.skills_help(CONFIG, STYLE.grace)
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.custom_minimum_size = Vector2(780, 0)
	label.text = text
	_body.add_child(label)
	var back := _button(_body, "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _help_back)
	back.grab_focus()


## The name of the draft's archetype for the Recommended button.
func _archetype_name() -> String:
	var a := ARCHETYPES.find(_draft.archetype)
	return a.display_name if a != null else "balanced fighter"


## Spends every point left by the archetype's recommended build.
func _recommend() -> void:
	var add := RecommendedBuild.spread(_draft.stats, _points_left(), RecommendedBuild.weights(_draft.archetype))
	for k in add.size():
		_added[k] += add[k]
		_draft.stats[k] += add[k]
	_show_stats(0, true)


## The Auto-spend switch of the character in `_slot`: on, the Trainer spends
## new stat points by the recommended build by itself.
func _auto_toggle(parent: Control) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = "Auto-spend stat points (recommended build)"
	toggle.button_pressed = roster.slots[_slot].auto_spend
	toggle.tooltip_text = "On: the Trainer spends this character's new stat points like the Recommended button, by itself. Reset points takes them back for free."
	toggle.toggled.connect(func(on: bool):
		roster.slots[_slot].auto_spend = on
		roster.save()
		if on and _page == Page.TRAINER:
			_show_trainer(_slot))
	parent.add_child(toggle)
	return toggle


## Auto-spend: the points the character owes go on the recommended build and are
## saved. Returns how many were spent.
func _auto_spend(c: CharacterSheet) -> int:
	var owed := c.stat_points_owed(rules)
	if owed <= 0:
		return 0
	var add := RecommendedBuild.spread(c.stats, owed, RecommendedBuild.weights(c.archetype))
	for k in add.size():
		c.stats[k] += add[k]
	c.picked_level = -1
	roster.save()
	return owed


func _change(stat: int, step: int, plus: bool) -> void:
	if step > 0 and _points_left() <= 0:
		return
	if step < 0 and _added[stat] <= 0:
		return
	_added[stat] += step
	_draft.stats[stat] += step
	_show_stats(stat, plus)


## The stat points are kept (the character keeps its level, XP and Skills).
func _finish_stats() -> void:
	_draft.picked_level = -1
	roster.slots[_slot] = _draft
	roster.save()
	_after_step()


func _next_offer() -> void:
	if _pending.is_empty():
		_finish_pick()
		return
	var kind: CharacterSheet.Kind = _pending[0]
	_offer = _saved().offer_for(_draft.next_pick_level(kind, rules), kind)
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
	_offer = SkillOffers.roll(_pool(kind), s, known, rules.offer_choices, rng, rules)
	if _offer.is_empty() and not skip.is_empty():
		_offer = SkillOffers.roll(_pool(kind), s, _draft.learned(kind), rules.offer_choices, rng, rules)
	_saved().set_offer(_draft.next_pick_level(kind, rules), kind, _offer)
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
	_start_page(Page.OFFER, "%s: %s pick" % [_draft.name, kind_name.to_lower()])
	var s := _draft.fighter_stats()
	var geared := _draft.to_preset(CATALOG.presets, BASE)
	_show_side(s, kind)
	var total := 0
	for skill in SkillOffers.candidates(_pool(kind), s, _draft.learned(kind), rules):
		total += SkillOffers.weight(skill, s, rules)
	if _offer.is_empty():
		_text("No %s can be offered yet: put points in the stats Skills require (Strength, Intelligence, Dexterity, Spirit or Speed)." %
			kind_name)
		var can_grow := _draft.learned(kind).any(func(a: ActionData): return _draft.can_upgrade(a))
		if can_grow:
			_button(_body, "Upgrade one of your %ss instead" % kind_name, _show_upgrade.bind(kind)).grab_focus()
		_button(_body, "Continue", _picked.bind(null))
		if not can_grow:
			_body.get_child(_body.get_child_count() - 1).grab_focus()
		return
	var left := _draft.rerolls_left(kind, rules)
	_text("Learn a new %s, or upgrade one you have." % kind_name)
	var first: Button = null
	var star := RecommendedBuild.starred(_offer, s, _draft.archetype)
	for skill in _offer:
		var missing := SkillOffers.missing_points(skill, s)
		var b := _skill_card(skill, "%s%s%s" % [
			"★ Recommended for your build · " if skill == star else "",
			ActionData.skill_class_name(skill.required_class),
			"  (%d short, locked)" % missing if missing > 0 else ""], SkillReadout.text(skill, geared, CONFIG), s)
		b.tooltip_text = "%d tickets of %d in the offer raffle: a ticket per point in the stats it needs, minus %d per point short." % [
			SkillOffers.weight(skill, s, rules), total, rules.offer_missing_point_penalty]
		b.pressed.connect(_picked.bind(skill))
		_body.add_child(b)
		if first == null:
			first = b
	var upgradable := _draft.learned(kind).filter(func(a: ActionData): return _draft.can_upgrade(a))
	var upgrade := _button(_footer, "Upgrade one of your %ss instead  (%d with a tree to grow)" % [kind_name, upgradable.size()],
		_show_upgrade.bind(kind))
	upgrade.disabled = upgradable.is_empty()
	var reroll := _button(_footer, "Reroll  (%d of %d %s rerolls left)" % [left,
		CharacterSheet.rerolls_for(kind, rules), kind_name], _reroll.bind(kind))
	reroll.disabled = left <= 0
	_button(_footer, "Help: your options and what Skills are for", _show_help.bind(Page.OFFER, kind))
	_button(_footer, "Stop here  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _stop_level)
	first.grab_focus()


## A button showing a Skill: its name, `info`, what it does and its star
## chart.
## With `stats` the card shows the Skill's stat requirements as icon chips, red
## for what the character lacks (StatMarks); `waived` for starter picks, whose
## requirements are not checked.
func _skill_card(skill: ActionData, info: String, damage := "", stats: FighterStats = null, waived := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 184)
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	pad.add_child(row)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(120, 120)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.set_skill(skill)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var title := _small(words, skill.display_name, 20)
	title.add_theme_color_override("font_color", STYLE.grace)
	_small(words, info, 14).add_theme_color_override("font_color", STYLE.grace_pale)
	var reqs := StatMarks.requirements_of(skill)
	if not reqs.is_empty():
		words.add_child(StatMarks.row(reqs, stats, 14, waived))
	if SkillPurposes.id_for(skill) != "":
		_small(words, "Purpose: " + SkillPurposes.name_for(skill), 14).add_theme_color_override("font_color", STYLE.grace)
	_small(words, PlainText.skill(skill), 15).add_theme_color_override("font_color", STYLE.grace_pale)
	_small(words, skill.description, 15)
	if damage != "":
		_small(words, damage, 14).add_theme_color_override("font_color", STYLE.grace_pale)
	var chart := StarChart.new()
	chart.scores = StarChart.scores_for(skill)
	chart.custom_minimum_size = Vector2(220, 148)
	row.add_child(chart)
	return b


## The Skill upgrade tree: this pick makes one of the character's Skills of
## `kind` stronger instead of learning a new one.
func _show_upgrade(kind: CharacterSheet.Kind) -> void:
	_start_page(Page.UPGRADE, "%s: upgrade a %s" % [_draft.name, CharacterSheet.KIND_NAMES[kind]])
	_size_box(BOX_SIZE_WITH_SIDE)
	var view := SkillTreeView.new()
	view.custom_minimum_size = Vector2(0, 540)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(view)
	view.setup(_draft, kind, true)
	view.picked.connect(_upgraded.bind(kind))
	_button(_body, "Back to the offer  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _show_offer.bind(kind))


func _upgraded(skill: ActionData, node_id: String, kind: CharacterSheet.Kind) -> void:
	if not _draft.pick_upgrade(skill, node_id):
		return
	_pending.pop_front()
	_next_offer()


func _picked(skill: ActionData) -> void:
	var kind: CharacterSheet.Kind = _pending.pop_front()
	if skill:
		_draft.learned(kind).append(skill)
		_draft.equip_new(skill, kind)
	_next_offer()


## The pick is made: saved at once. Another pick of the same kind follows while
## any are owed; otherwise back to the Trainer (or the gear pages at level 30).
func _finish_pick() -> void:
	var kind := _pick_kind
	_draft.skill_picks[kind] += 1
	_draft.clear_offer(kind)
	roster.slots[_slot] = _draft
	roster.save()
	if _draft.skill_picks_owed(kind, rules) > 0:
		_start_pick(_slot, kind)
	else:
		_after_step()


## A stat or Skill step is done: at the top level with nothing left, the gear
## pages open once; otherwise back to the Trainer.
func _after_step() -> void:
	var c := _saved()
	if c.level >= rules.max_level and not c.has_pending(rules):
		_open_gear(_slot)
	else:
		_show_leveled()


## Back to the Trainer (or the Kingdom's slots).
func _show_leveled() -> void:
	if _from_trainer:
		_show_trainer(_slot)
	else:
		_show_slots(_slot)


## Gear, at the end of creation (and from Edit gear on a level 30 slot):
## weapons, then armor, then the Skills, saved together at the
## end. Each starts from the picked ones, or the closest archetype preset's
## (weapons and armor need their stat requirements).
func _open_gear(slot: int) -> void:
	_slot = slot
	_draft = CharacterSheet.from_dict(_saved().to_dict())
	var gear := _draft.closest_preset(CATALOG.presets)
	if not _draft.weapons_chosen:
		for k in CharacterSheet.WEAPON_KEYS.size():
			var w: WeaponData = gear.get(CharacterSheet.WEAPON_KEYS[k]) if gear else null
			_draft.weapons[k] = w if w and w in hand_choices(k) else null
	if not _draft.armor_chosen:
		for k in CharacterSheet.ARMOR_KEYS.size():
			_draft.armor[k] = gear.get(CharacterSheet.ARMOR_KEYS[k]) if gear else null
	_auto_skills = not _draft.skills_chosen
	_draft.weapons_chosen = true
	_draft.armor_chosen = true
	_show_weapons()


## Where the empty armor silhouettes start in ItemIcons.slot_texture (after
## the 4 hands), and the size of a picker row's icon.
const PICKER_ARMOR_SLOT := 4
const PICKER_ICON := 48
const HAND_NAMES := ["Main hand", "Off hand"]
const SLOT_NAMES := ["Helm", "Gloves", "Chest", "Pants"]
const SKILL_SLOT_NAMES := ["Special 1", "Special 2", "Super", "Ultimate"]


## The weapons a hand can hold: any but an off hand item in the main hand,
## a Shield, Seal, Catalyst or Buckler or a one-handed weapon in the off hand (weapons have no
## stat requirements since 2026-10-24); null is empty.
static func hand_choices(hand: int) -> Array:
	var out: Array = [null]
	for w in CATALOG.weapons:
		if w.is_off_hand() == (hand == 1) or (hand == 1 and w.can_off_hand()):
			out.append(w)
	return out


## The armor pieces for `slot` (ArmorData.Slot), all of them (armor has no
## stat requirements since 2026-10-24, only weight); null is none.
static func armor_choices(slot: int) -> Array:
	var out: Array = [null]
	for piece in CATALOG.armor:
		if piece.slot == slot:
			out.append(piece)
	return out


## The Skills slot `index` (CharacterSheet.SET_KINDS) can hold: learned ones
## of its kind the weapons can use, whose requirements are met (others stay
## locked), not already in another slot; null is empty.
func skill_choices(index: int, p: FighterStats) -> Array:
	var out: Array = [null]
	var hands := CharacterSheet.hands(p)
	var taken := _draft.set_skills.duplicate()
	taken.remove_at(index)
	for a in _draft.learned(CharacterSheet.SET_KINDS[index]):
		if a not in taken and CharacterSheet.usable(a, hands, p):
			out.append(a)
	return out


## " - base 12, Light 14 / Medium 18 / Heavy 22" for the weapon in `hand`: the
## damage this character deals with it, next to the other hand's weapon.
func _damage_brief(hand: int, w: WeaponData, s: FighterStats) -> String:
	if w == null:
		return ""
	if w.is_off_hand():
		return " - %s" % WeaponReadout.off_hand_text(w, s, rules)
	if hand == 1:
		return " - %s" % WeaponReadout.dual_text(w, s, rules).replace("\n", "; ")
	return " - base %d, Combo %d / %d / %d, Unique %d" % [w.damage,
		WeaponReadout.attack_damage(w, w.light_attack, s, rules),
		WeaponReadout.attack_damage(w, w.medium_attack, s, rules),
		WeaponReadout.attack_damage(w, w.heavy_attack, s, rules),
		WeaponReadout.attack_damage(w, w.unique_action(), s, rules)]


func _show_weapons(focus_hand := 0, focus_next := true) -> void:
	_start_page(Page.WEAPONS, "%s: weapons" % _draft.name)
	var s := _draft.fighter_stats()
	_text("Choose your main hand weapon and your off hand: a Shield, Seal, Catalyst or Buckler, which gives the block (without one, B parries). Two-handed weapons take both hands. Next: armor, then Skills.")
	var grid := _picker_grid()
	var focus: Button = null
	for hand in HAND_NAMES.size():
		var main: WeaponData = _draft.weapons[0]
		var blocked := hand == 1 and main != null and main.two_handed
		var w: WeaponData = _draft.weapons[hand]
		var buttons := _picker_row(grid, HAND_NAMES[hand],
			"(two-handed main hand)" if blocked else _weapon_text(w) + _damage_brief(hand, w, s), func(step): _cycle_weapon(hand, step), blocked,
			_item_icon(w, hand))
		if hand == focus_hand:
			focus = buttons[1] if focus_next else buttons[0]
	var p := _draft.to_preset(CATALOG.presets, BASE)
	var next := _button(_body, "Next: armor", _show_armor)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _stop_level)
	(focus if focus and not focus.disabled else next).grab_focus()
	_show_side(p)


func _cycle_weapon(hand: int, step: int) -> void:
	var choices := hand_choices(hand)
	var i := maxi(choices.find(_draft.weapons[hand]), 0)
	_draft.weapons[hand] = choices[posmod(i + step, choices.size())]
	_show_weapons(hand, step > 0)


func _show_armor(focus_slot := 0, focus_next := true) -> void:
	_start_page(Page.ARMOR, "%s: armor" % _draft.name)
	var s := _draft.fighter_stats()
	_text("Choose each armor piece: any piece, as long as the armor doesn't weigh more than your carry capacity. Light, Medium, Heavy and Fortified pieces give more of their type's defenses the heavier they are.")
	var grid := _picker_grid()
	var focus: Button = null
	for slot in SLOT_NAMES.size():
		var buttons := _picker_row(grid, SLOT_NAMES[slot], _armor_text(_draft.armor[slot]),
			func(step): _cycle_armor(slot, step), false, _item_icon(_draft.armor[slot], PICKER_ARMOR_SLOT + slot))
		if slot == focus_slot:
			focus = buttons[1] if focus_next else buttons[0]
	var p := _draft.to_preset(CATALOG.presets, BASE)
	var weight := CharacterSheet.armor_weight(_draft.armor)
	var capacity := rules.carry_capacity(s)
	_text("Defense %d   Barrier %d   Delayed damage %d%%   Health %d" % [
		p.total_defense(rules), p.max_barrier(rules), p.glancing_percent(rules), rules.max_health(p)])
	var weight_line := _text("Armor weight %d of %d%s" % [weight, capacity,
		"" if weight <= capacity else ": too heavy, put on lighter pieces"])
	if weight > capacity:
		weight_line.add_theme_color_override("font_color", STYLE.health)
	var next := _button(_body, "Next: Skills", _show_skills)
	next.disabled = weight > capacity
	_button(_body, "Back to weapons", _show_weapons)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _stop_level)
	(focus if focus else next).grab_focus()
	_show_side(p)


func _cycle_armor(slot: int, step: int) -> void:
	var choices := armor_choices(slot)
	var i := maxi(choices.find(_draft.armor[slot]), 0)
	_draft.armor[slot] = choices[posmod(i + step, choices.size())]
	_show_armor(slot, step > 0)


func _show_skills(focus_slot := 0, focus_next := true) -> void:
	_start_page(Page.SKILLS, "%s: Skills" % _draft.name)
	if _auto_skills:
		var auto := CharacterSheet.from_dict(_draft.to_dict())
		auto.skills_chosen = false
		_draft.pick_skills_from(auto.to_preset(CATALOG.presets, BASE))
		_auto_skills = false
	_draft.skills_chosen = true
	var p := _draft.to_preset(CATALOG.presets, BASE)
	# Drop picks the weapons can no longer use.
	for i in _draft.set_skills.size():
		var a: ActionData = _draft.set_skills[i]
		if a and not CharacterSheet.usable(a, CharacterSheet.hands(p), p):
			_draft.set_skills[i] = null
	_text("Choose the Skills you equip, from the ones you learned that your weapons can use and whose requirements you meet (others stay locked).")
	var focus: Button = null
	_text(VersusSelectScript.loadout_name(p)).add_theme_color_override("font_color", STYLE.grace)
	var grid := _picker_grid()
	for i in CharacterSheet.SET_SIZE:
		var a: ActionData = _draft.set_skills[i]
		var value := "Empty" if a == null else "%s  (%s)" % [a.display_name,
			ActionData.skill_class_name(a.required_class)]
		var buttons := _picker_row(grid, SKILL_SLOT_NAMES[i], value, func(step): _cycle_skill(i, step),
			skill_choices(i, p).size() <= 1 and a == null, _skill_icon(a))
		if i == focus_slot:
			focus = buttons[1] if focus_next else buttons[0]
	var save := _button(_body, "Save", _confirm_gear)
	_button(_body, "Back to armor", _show_armor)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), _stop_level)
	(focus if focus and not focus.disabled else save).grab_focus()
	_show_side(p)


func _cycle_skill(i: int, step: int) -> void:
	var choices := skill_choices(i, _draft.to_preset(CATALOG.presets, BASE))
	var at := maxi(choices.find(_draft.set_skills[i]), 0)
	_draft.set_skills[i] = choices[posmod(at + step, choices.size())]
	_show_skills(i, step > 0)


func _confirm_gear() -> void:
	_draft.weapons_chosen = true
	_draft.armor_chosen = true
	_draft.skills_chosen = true
	roster.slots[_slot] = _draft
	roster.save()
	_show_done()


static func _weapon_text(w: WeaponData) -> String:
	if w == null:
		return "Empty"
	return "%s  (%s%s)" % [w.display_name, w.types_text(), ", two-handed" if w.two_handed else ""]


static func _armor_text(piece: ArmorData) -> String:
	if piece == null:
		return "None"
	var gives := PackedStringArray()
	if piece.armor_type != ArmorData.ArmorType.NONE:
		gives.append(ArmorData.type_name(piece.armor_type))
	if piece.defense:
		gives.append("defense %d" % piece.defense)
	if piece.barrier:
		gives.append("barrier %d" % piece.barrier)
	if piece.glancing_percent:
		gives.append("delayed %d%%" % piece.glancing_percent)
	if piece.health_percent:
		gives.append("health %d%%" % piece.health_percent)
	gives.append("weight %d" % piece.weight)
	return "%s\n%s%s" % [piece.display_name, _tier_text(piece.tier, piece.requirement_text()), ", ".join(gives)]


## "Tier 2, needs Str 30: " for a tiered item (requirement_text), "" for others.
static func _tier_text(tier: int, needs: String) -> String:
	if tier <= 0:
		return ""
	return "Tier %d%s: " % [tier, ", needs " + needs if needs != "" else ""]


static func _milli_text(milli: int) -> String:
	return "%d.%d" % [milli / 1000, milli % 1000 / 100]


## What the character equips.
static func _loadout_text(p: FighterStats) -> String:
	var names := PackedStringArray()
	for a in p.specials_of() + p.supers_of() + [p.ultimate_of()]:
		if a:
			names.append(a.display_name)
	return "%s equips: %s" % [VersusSelectScript.loadout_name(p),
		", ".join(names) if not names.is_empty() else "no Skills"]


func _show_done() -> void:
	_start_page(Page.DONE, "%s: level %d" % [_draft.name, _draft.level])
	_text("%s reached level %d, their peak. Edit gear on their slot, or the chest in their courtyard, changes weapons, armor and Skills." % [
		_draft.name, _draft.level])
	_text(_summary(_draft))
	var p := _draft.to_preset(CATALOG.presets, BASE)
	_text(_loadout_text(p))
	var worn := PackedStringArray()
	for piece in p.armor():
		worn.append(piece.display_name)
	_text("Armor: " + (", ".join(worn) if not worn.is_empty() else "none"))
	_button(_body, "Done", _stop_level).grab_focus()


# --- Helpers ---

func _start_page(page: Page, title: String) -> void:
	_page = page
	_title.text = title
	# The character in play shows on every page that has one.
	var shown: CharacterSheet = null
	if page in [Page.TRAINER, Page.COMBAT, Page.STATS, Page.OFFER, Page.UPGRADE, Page.KIT, Page.TREES, Page.WEAPONS, Page.ARMOR, Page.SKILLS, Page.DONE]:
		shown = _draft if _draft != null else (roster.slots[_slot] if roster and _slot >= 0 and _slot < roster.slots.size() else null)
	_header.show_character(shown)
	_side.visible = false
	_size_box(BOX_SIZE)
	for holder in [_body, _footer]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()


## Sets the page box's size, never taller than the window, so the header and the
## footer buttons stay in view on a short window (the page itself scrolls).
func _size_box(wanted: Vector2) -> void:
	var window := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	_box.custom_minimum_size = Vector2(wanted.x, minf(wanted.y, maxf(window.y - 24.0, 320.0)))


func _text(s: String) -> Label:
	var label := Label.new()
	label.text = s
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(780, 0)
	_body.add_child(label)
	return label


func _small(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _picker_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	return grid


## The icon of a picked weapon or armor piece (`slot` is the empty silhouette:
## a hand 0 to 3, or PICKER_ARMOR_SLOT plus the armor slot).
func _item_icon(item, slot: int) -> ItemIcon:
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(PICKER_ICON, PICKER_ICON)
	if item == null:
		icon.set_empty(slot)
	else:
		icon.set_item(item)
	return icon


## The icon of a picked Skill (or an empty Skill slot).
func _skill_icon(a: ActionData) -> ItemIcon:
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(PICKER_ICON, PICKER_ICON)
	if a == null:
		icon.set_empty_skill()
	else:
		icon.set_skill(a)
	return icon


## A picker row: a label, < value >. `on_step` takes -1 or 1. Returns the
## < and > buttons.
func _picker_row(grid: GridContainer, label_text: String, value_text: String, on_step: Callable,
		disabled: bool, icon: ItemIcon = null) -> Array[Button]:
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(170, 0)
	grid.add_child(label)
	var prev := _button(grid, "<", func(): on_step.call(-1))
	prev.custom_minimum_size = Vector2(56, 44)
	var value := Label.new()
	value.text = value_text
	value.custom_minimum_size = Vector2(420 if icon == null else 420 - PICKER_ICON - 8, 0)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if icon == null:
		grid.add_child(value)
	else:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 8)
		cell.add_child(icon)
		cell.add_child(value)
		grid.add_child(cell)
	var next := _button(grid, ">", func(): on_step.call(1))
	next.custom_minimum_size = Vector2(56, 44)
	prev.disabled = disabled
	next.disabled = disabled
	return [prev, next]


# --- Side panel: the Skills learned so far ---

func _build_side(row: HBoxContainer) -> void:
	_side = PanelContainer.new()
	_side.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	_side.visible = false
	row.add_child(_side)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	_side.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	pad.add_child(column)
	_side_title = Label.new()
	_side_title.text = "Your Skills"
	_side_title.theme_type_variation = &"TitleLabel"
	_side_title.add_theme_font_size_override("font_size", 20)
	column.add_child(_side_title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = false
	column.add_child(scroll)
	_side_body = VBoxContainer.new()
	_side_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_side_body)


## Shows the side panel with the Skills learned so far: what each one does
## and its requirements, against `s`'s stats (gold when met).
func _show_side(s: FighterStats, only_kind := -1) -> void:
	_side.visible = true
	_side.custom_minimum_size.x = SIDE_WIDTH
	_size_box(BOX_SIZE_WITH_SIDE)
	_clear_side()
	_side_title.text = "Your Skills" if only_kind < 0 else "Your %ss" % CharacterSheet.KIND_NAMES[only_kind]
	var any := false
	for kind in CharacterSheet.Kind.values():
		var skills: Array[ActionData] = _draft.learned(kind)
		if skills.is_empty() or (only_kind >= 0 and kind != only_kind):
			continue
		any = true
		_small(_side_body, CharacterSheet.KIND_NAMES[kind] + "s", 17).add_theme_color_override(
			"font_color", STYLE.grace_pale)
		for a in skills:
			var met := CharacterSheet.meets(a, s)
			var needs := a.requirements_text()
			var entry := HBoxContainer.new()
			entry.add_theme_constant_override("separation", 8)
			_side_body.add_child(entry)
			var icon := ItemIcon.new()
			icon.custom_minimum_size = Vector2(52, 52)
			icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			icon.set_skill(a)
			icon.set_flags(not met, false, false)
			entry.add_child(icon)
			var words := VBoxContainer.new()
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			entry.add_child(words)
			_small(words, a.display_name, 16).add_theme_color_override("font_color",
				STYLE.grace if met else STYLE.health)
			_small(words, "%s%s" % [ActionData.skill_class_name(a.required_class),
				"" if needs != "" else " · no requirements"], 13)
			if needs != "":
				words.add_child(StatMarks.row(StatMarks.requirements_of(a), s, 13, a in s.free_skills))
			_small(words, a.description, 13).add_theme_color_override("font_color", STYLE.staggered)
	if not any:
		_small(_side_body, "None yet. Specials come every %d levels, Supers every %d, Ultimates every %d." % [
			rules.special_every_levels, rules.super_every_levels, rules.ultimate_every_levels], 14)


func _clear_side() -> void:
	for child in _side_body.get_children():
		_side_body.remove_child(child)
		child.queue_free()


## The side panel as the Character page: every number of `after` with the
## change from `before`, then the learned Skills by name (red when the stats
## don't meet them).
func _show_side_numbers(before: FighterStats, after: FighterStats, title := "Character") -> void:
	_side.visible = true
	_side.custom_minimum_size.x = SIDE_WIDTH_STATS
	_size_box(BOX_SIZE_STATS)
	_clear_side()
	_side_title.text = title
	var panel := CharacterStatsPanel.new()
	_side_body.add_child(panel)
	panel.show_rows(CharacterStats.compare(CharacterStats.rows(before, rules, CONFIG),
		CharacterStats.rows(after, rules, CONFIG)))
	var names := PackedStringArray()
	for kind in CharacterSheet.Kind.values():
		for a in _draft.learned(kind):
			names.append(a.display_name if CharacterSheet.meets(a, after) else a.display_name + " (locked)")
	if not names.is_empty():
		var head := _small(_side_body, "Skills", 15)
		head.add_theme_color_override("font_color", STYLE.grace)
		_small(_side_body, ", ".join(names), 13)


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 44)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## A slot's banner: name, level, archetype, and a count of each kind of Skill.
func _banner_text(c: CharacterSheet) -> String:
	var archetype := ARCHETYPES.find(c.archetype)
	var counts := PackedStringArray()
	for kind in CharacterSheet.Kind.values():
		counts.append("%d %s" % [c.learned(kind).size(), CharacterSheet.KIND_NAMES[kind]])
	return "%s   Lv %d %s%s\n%s" % [c.name, c.level, archetype.display_name if archetype else "",
		"   (Trainer waits)" if c.has_pending(rules) else "", "   ".join(counts)]


func _summary(c: CharacterSheet) -> String:
	var lines := PackedStringArray()
	var archetype := ARCHETYPES.find(c.archetype)
	lines.append("%s, level %d%s%s" % [c.name, c.level, " %s" % archetype.display_name if archetype else "",
		"   (points or picks wait at the Trainer)" if c.has_pending(rules) else ""])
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
