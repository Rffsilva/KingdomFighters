extends Control
## The Gatekeeper's menu in the castle's gate hall: pick the dungeon and its
## level, see who is in the staging area, and descend. Shown over the
## courtyard (Kingdom mode pauses behind it, Online mode's room goes on).
## `open()` takes the party (everyone standing in the hall) and whether the
## descent can start now, and why not. Emits `descend` with the DungeonRun.
## Gamepad: D-pad or left stick, A to pick, B or Start closes. Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

signal closed
signal descend(run: DungeonRun)
## The player picked a party already down a dungeon (a run number of the room).
signal join(run: int)
## The player picked a kept dungeon to continue (a save id of the server).
signal resume(save: int)
## The player closes the Kingdom's live dungeon.
signal close_live
## The starter loadout check put the Skill slots right: the courtyard saves the character.
signal loadout_fixed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const PANEL_SIZE := Vector2(1100, 660)
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const RANK_NAMES := {&"grunt": "Grunts", &"champion": "Champions", &"elite": "Elites", &"fighter": "Fighters",
	&"boss": "Bosses"}
const ArenaViewScript := preload("res://scripts/game/arena_view.gd")
const DEEP: DeepConfig = preload("res://data/dungeons/deep_config.tres")
const ICON_SIZE := 32
const RANK_ICON := 44
## The height of the Dungeon and Floor lists: about three rows, the rest scrolls.
const RANK_ONE := {&"grunt": "a Grunt", &"champion": "a Champion", &"elite": "an Elite", &"fighter": "a Fighter",
	&"boss": "a Boss"}

## The dungeon and level picked (the layout and which monsters appear), the
## monsters' level (suggested: the party's average; the players can change
## it) and the party shown.
var theme_index := 0
## The DungeonLevel number of the floor picked (floor 1 plays the theme's level 2, see
## DungeonTheme.floor_levels).
var level := 2
## The character whose unlocks the menu shows (a dungeon opens when the one before it has its
## boss cleared, a floor when the floor before it is); null: everything is open.
var sheet: CharacterSheet
## How many slots a better piece from the Armory would fill (the courtyard
## counts it before the menu opens), and what wears them (returns how many).
var better_gear := 0
var wear_better: Callable
var monster_level := 1
var mode := ChestConfig.Difficulty.EASY
var level_changed := false
## Play today's seed (the same dungeon for everyone that day) instead of a fresh one.
var daily := false
## This week's Depth (DeepConfig.weekly_depth) is picked: its seed is the week's and its Depth is fixed. `board` is the
## Online Kingdom's best times of the week ([{name, ticks}], best first), sent by the server.
var weekly := false
var board: Array = []
signal board_wanted
var party: Array[Dictionary] = []
var can_start := true
## Parties down a dungeon with a seat free: {run, text}. Online only.
var joinable: Array = []
var why_not := ""
var _title: Label
var _header: MenuHeader
var _theme_box: VBoxContainer
var _level_box: VBoxContainer
var _monster_label: Label
var _detail: Label
var _ranks: HBoxContainer
var _party_box: VBoxContainer
var _note: Label
var _join_box: VBoxContainer
var _close_armed := false
var _start: Button
var _theme_pick: Dictionary
var _floor_pick: Dictionary
var _mode_buttons: Array[Button] = []
## The Deep (docs/design/the-deep.md): the Depth picked, the seed its run will use (so the card can show the theme
## it draws) and the card's pieces. The Deep is the entry after the six dungeons (`theme_index` past the last one).
var depth_picked := 1
var deep_seed := 0
## Whether the theme a Deep run draws is known here (alone: the gate draws the seed; Online: the host does).
var deep_theme_known := true
var _floor_heading: Label
var _depth_heading: Label
var _depth_pick: Dictionary
var _monster_heading: Label
var _monster_row: HBoxContainer
var _deep_row: HBoxContainer
## The six themes a drawn Deep run may play, shown while the theme is not known yet (Online).
var _drawn_row: HBoxContainer
## The curses of the Depth picked, as icons (a cell standing for the drawn one while the seed is not known).
var _curse_row: HBoxContainer
var _daily_button: Button
var _weekly_button: Button
## Quick play (first-hour streamlining): the Difficulty, Today's seed and Monster
## level controls stay folded under Advanced until the player opens them.
var advanced := false
var _advanced_nodes: Array[Control] = []
var _advanced_button: Button
var _loadout: Label
var _fix_button: Button
## The dungeon and floor the player went down last: the menu opens on them.
static var last_theme := -1
static var last_level := 0
var _restored := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.MENU])
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = PANEL_SIZE
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = self
	_header.title.text = "The Gatekeeper"
	column.add_child(_header)
	_title = _header.title
	_header.help_topic = &"dungeons"
	var speech := Label.new()
	speech.text = ""
	speech.visible = false
	speech.modulate = Color(STYLE.bone, 0.85)
	column.add_child(speech)
	# Everything between the speech and the buttons scrolls, so Descend and Step
	# back stay on screen (the page is taller than 720 px with a full party).
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := VBoxContainer.new()
	ViewFit.hug(box, scroll, body)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	left.add_child(_heading("Dungeon"))
	_theme_box = VBoxContainer.new()
	_theme_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_theme_box)
	_floor_heading = _heading("Floor")
	left.add_child(_floor_heading)
	_level_box = VBoxContainer.new()
	_level_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_level_box)
	_depth_heading = _heading("Depth")
	left.add_child(_depth_heading)
	var depth_box := VBoxContainer.new()
	depth_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(depth_box)
	var difficulty_heading := _heading("Difficulty")
	left.add_child(difficulty_heading)
	_advanced_nodes.append(difficulty_heading)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	left.add_child(modes)
	# Only the modes that exist are shown (Medium and Hardcore are designed, not built: no names for them).
	for m in DungeonRun.OPEN_MODES:
		_mode_buttons.append(_choice(modes, DungeonRun.MODE_NAMES[m], func(): pick_mode(m)))
	_daily_button = _choice(modes, "Today's seed", func(): pick_daily(not daily))
	_monster_heading = _heading("Monster level")
	left.add_child(_monster_heading)
	_advanced_nodes.append(_monster_heading)
	var stepper := HBoxContainer.new()
	stepper.add_theme_constant_override("separation", 6)
	left.add_child(stepper)
	_monster_row = stepper
	_advanced_nodes.append(modes)
	_advanced_nodes.append(stepper)
	var less := Button.new()
	less.text = "-"
	less.custom_minimum_size = Vector2(UiTheme.touch_square(48), 44)
	less.pressed.connect(func(): pick_monster_level(monster_level - 1))
	stepper.add_child(less)
	_monster_label = Label.new()
	_monster_label.custom_minimum_size = Vector2(190, 0)
	_monster_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_monster_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stepper.add_child(_monster_label)
	var more := Button.new()
	more.text = "+"
	more.custom_minimum_size = Vector2(UiTheme.touch_square(48), 44)
	more.pressed.connect(func(): pick_monster_level(monster_level + 1))
	stepper.add_child(more)
	var suggested := Button.new()
	suggested.text = "Party's level"
	suggested.custom_minimum_size = Vector2(0, 44)
	suggested.pressed.connect(func(): pick_monster_level(0))
	stepper.add_child(suggested)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	right.add_child(_heading("What waits below"))
	_deep_row = HBoxContainer.new()
	_deep_row.add_theme_constant_override("separation", 18)
	right.add_child(_deep_row)
	_drawn_row = HBoxContainer.new()
	_drawn_row.add_theme_constant_override("separation", 8)
	right.add_child(_drawn_row)
	_curse_row = HBoxContainer.new()
	_curse_row.add_theme_constant_override("separation", 14)
	right.add_child(_curse_row)
	_ranks = HBoxContainer.new()
	_ranks.add_theme_constant_override("separation", 14)
	right.add_child(_ranks)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(0, 90)
	right.add_child(_detail)
	right.add_child(_heading("In the staging area"))
	_party_box = VBoxContainer.new()
	right.add_child(_party_box)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.modulate = Color(STYLE.health.lightened(0.3))
	body.add_child(_note)
	_loadout = Label.new()
	_loadout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loadout.modulate = Color(STYLE.bone, 0.9)
	body.add_child(_loadout)
	_fix_button = Button.new()
	_fix_button.text = "Fix it for me"
	_fix_button.custom_minimum_size = Vector2(240, 44)
	_fix_button.pressed.connect(fix_loadout)
	body.add_child(_fix_button)
	_join_box = VBoxContainer.new()
	_join_box.add_theme_constant_override("separation", 6)
	body.add_child(_join_box)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	_start = Button.new()
	_start.text = "Go"
	_start.custom_minimum_size = Vector2(240, 48)
	_start.pressed.connect(_on_start)
	buttons.add_child(_start)
	_advanced_button = Button.new()
	_advanced_button.text = "Advanced"
	_advanced_button.toggle_mode = true
	_advanced_button.custom_minimum_size = Vector2(160, 48)
	_advanced_button.pressed.connect(func(): set_advanced(not advanced))
	buttons.add_child(_advanced_button)
	var back := Button.new()
	back.text = UiTheme.close_text()
	back.custom_minimum_size = Vector2(260, 48)
	back.pressed.connect(close)
	buttons.add_child(back)
	_theme_pick = _selector(_theme_box, func(step): step_theme(step))
	_theme_pick.icon.expand_icon = true
	_theme_pick.icon.add_theme_constant_override("icon_max_width", ICON_SIZE)
	_floor_pick = _selector(_level_box, func(step): pick_floor(floor_number() + step))
	_depth_pick = _selector(depth_box, func(step): pick_depth(depth_picked + step))
	_weekly_button = _choice(depth_box, "This week's Depth", func(): pick_weekly(not weekly))
	# Last in the list: the Depth picker folds with the rest of Advanced (and shows only in the Deep).
	_advanced_nodes.append(_depth_heading)
	_advanced_nodes.append(depth_box)


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"TitleLabel"
	l.add_theme_font_size_override("font_size", 18)
	l.modulate = STYLE.grace
	return l


## A row with an arrow on each side and the current option between them.
## `on_step` gets -1 or +1. Returns {prev, next, icon (the label button)}.
func _selector(parent: Control, on_step: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var prev := Button.new()
	prev.text = "<"
	prev.custom_minimum_size = Vector2(UiTheme.touch_square(48), 44)
	prev.pressed.connect(func(): on_step.call(-1))
	row.add_child(prev)
	var shown := Button.new()
	shown.focus_mode = Control.FOCUS_NONE
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.flat = true
	shown.custom_minimum_size = Vector2(0, 44)
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A long name ("Crypt (Goblins)   Lv 1-5") wraps to a second line instead of being cut to "L" on a phone.
	shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(shown)
	var next := Button.new()
	next.text = ">"
	next.custom_minimum_size = Vector2(UiTheme.touch_square(48), 44)
	next.pressed.connect(func(): on_step.call(1))
	row.add_child(next)
	return {"prev": prev, "next": next, "icon": shown}


func _choice(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 44)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


static func _race_name(t: DungeonTheme) -> String:
	var race: RaceData = load("res://data/races/%s.tres" % t.race)
	return race.display_name + "s" if race else String(t.race).capitalize()


## Opens the menu for `members` (everyone in the staging area; the first is
## this player). `can_go` and `reason`: whether the descent can start now, and
## what to tell the player if not.
func open(members: Array[Dictionary], can_go := true, reason := "", joinable_runs: Array = []) -> void:
	party = members
	_close_armed = false
	joinable = joinable_runs
	if not level_changed:
		monster_level = DungeonRun.average_level(members)
	can_start = can_go
	why_not = reason
	weekly = false
	board_wanted.emit()
	if in_deep():
		if deep_open_depth() <= 0:
			theme_index = 0
			level = theme_picked().level_of_floor(1)
		else:
			depth_picked = deep_open_depth()
			deep_seed = DungeonRun.random_seed()
	elif DungeonRun.dungeon_open(sheet, theme_index):
		level = theme_picked().level_of_floor(DungeonRun.highest_open_floor(sheet, theme_index))
	if not _restored:
		_restored = true
		_restore_last()
	visible = true
	SoundPlayer.window_opened()
	_header.show_character(sheet)
	_refresh()
	_start.grab_focus()


## Opens on the dungeon went down last (when it is still open), on its highest open floor.
func _restore_last() -> void:
	if last_theme < 0:
		var cfg := ConfigFile.new()
		if cfg.load(_memory_path()) == OK:
			last_theme = int(cfg.get_value("gate", "theme", -1))
			last_level = int(cfg.get_value("gate", "level", 0))
	if last_theme == deep_index() and deep_open_depth() > 0:
		# The Deep: Go enters the highest Depth open (a lower one is picked under Advanced).
		theme_index = last_theme
		depth_picked = deep_open_depth()
		deep_seed = DungeonRun.random_seed()
		return
	if last_theme < 0 or last_theme >= DungeonRun.THEMES.size() or not DungeonRun.dungeon_open(sheet, last_theme):
		return
	# Only the dungeon is restored: the floor is always the highest this character has open.
	theme_index = last_theme
	level = theme_picked().level_of_floor(DungeonRun.highest_open_floor(sheet, last_theme))


static func _memory_path() -> String:
	return (SavePaths.folder if SavePaths.folder != "" else "user:/") + "/gate.cfg"


## Remembers the dungeon and floor for the next visit, on this device.
static func remember(theme: int, lvl: int) -> void:
	last_theme = theme
	last_level = lvl
	var cfg := ConfigFile.new()
	cfg.set_value("gate", "theme", theme)
	cfg.set_value("gate", "level", lvl)
	cfg.save(_memory_path())


## Shows or folds the Difficulty, Today's seed and Monster level controls.
func set_advanced(on: bool) -> void:
	advanced = on
	_refresh(false)


## The starter loadout check's fix: the empty Skill slots get a learned Skill
## and the better gear waiting in the Armory is put on.
func fix_loadout() -> void:
	var fixed := LoadoutCheck.fix(sheet)
	if better_gear > 0 and wear_better.is_valid():
		fixed += int(wear_better.call())
		better_gear = 0
	if fixed > 0:
		loadout_fixed.emit()
	_refresh(false)


func close() -> void:
	if not visible:
		return
	visible = false
	SoundPlayer.window_closed()
	closed.emit()


## Moves to the next (+1) or previous (-1) dungeon that is open.
func step_theme(step: int) -> void:
	var t := theme_index + step
	if t >= 0 and t <= deep_index():
		pick_theme(t)


## The index of the Deep among the Gatekeeper's entries: the one after the six dungeons.
static func deep_index() -> int:
	return DungeonRun.THEMES.size()


## Whether the Deep is the entry picked.
func in_deep() -> bool:
	return theme_index >= deep_index()


## The highest Depth open to this party's own character (all of them with no sheet), or 0 while the Deep is
## closed; a party plays the lowest of its members' open Depths (the members' `deep` keys).
func deep_open_depth() -> int:
	var own: int = DeepRules.open_depth(sheet) if sheet != null else DEEP.last_depth
	for m in party:
		own = mini(own, int(m.get("deep", own)))
	return own


## Picks Depth `number`; one that is not open yet is refused.
func pick_depth(number: int) -> void:
	if in_deep() and number >= 1 and number <= deep_open_depth():
		depth_picked = number
		if weekly and number != DEEP.weekly_depth:
			weekly = false
			deep_seed = DungeonRun.random_seed()
		_refresh(false)


## Plays this week's Depth (the week's seed at the fixed Depth, the same floor for everyone) when it is open to the
## whole party, or goes back to a fresh seed.
func pick_weekly(on: bool) -> void:
	if not in_deep():
		return
	if on and deep_open_depth() < DEEP.weekly_depth:
		return
	weekly = on
	if on:
		depth_picked = DEEP.weekly_depth
		deep_seed = DEEP.weekly_seed(DeepRules.this_week())
	else:
		deep_seed = DungeonRun.random_seed()
	_refresh(false)


## The theme the Deep's run draws from its seed.
func deep_theme() -> DungeonTheme:
	return DungeonRun.THEMES[DEEP.theme_index(deep_seed, DungeonRun.THEMES.size())]


func pick_theme(index: int) -> void:
	weekly = false
	if index == deep_index():
		if deep_open_depth() <= 0:
			return
		theme_index = index
		depth_picked = deep_open_depth()
		deep_seed = DungeonRun.random_seed()
		_refresh(false)
		return
	if not DungeonRun.dungeon_open(sheet, index):
		return
	theme_index = index
	level = theme_picked().level_of_floor(DungeonRun.highest_open_floor(sheet, index))
	_refresh(false)


## Picks the difficulty; one that is not open yet is refused.
func pick_mode(m: int) -> void:
	if m in DungeonRun.OPEN_MODES:
		mode = m
		_refresh(false)


## Plays today's seed (the same dungeon for everyone) or a fresh one.
func pick_daily(on: bool) -> void:
	daily = on
	_refresh(false)


## Picks floor `number` of the dungeon; one that is not open yet is refused.
func pick_floor(number: int) -> void:
	if DungeonRun.floor_open(sheet, theme_index, number):
		level = theme_picked().level_of_floor(number)
		_refresh(false)


## The floor picked (1 to 3).
func floor_number() -> int:
	return maxi(theme_picked().floor_of_level(level), 1)


## "Recommended level 1 to 10", from the dungeon's data.
static func recommended_text(t: DungeonTheme) -> String:
	return "Recommended level %d to %d" % [t.recommended_levels.x, t.recommended_levels.y]


## Sets the monsters' level; 0 goes back to the suggestion (the party's
## average).
func pick_monster_level(number: int) -> void:
	level_changed = number > 0
	monster_level = clampi(number, 1, DungeonRun.max_level()) if number > 0 else DungeonRun.average_level(party)
	_refresh(false)


## Asks twice before closing the live dungeon (unopened chests are paid out).
func _on_close_pressed(button: Button) -> void:
	if not _close_armed:
		_close_armed = true
		button.text = "Sure? Press again"
		return
	_close_armed = false
	pick_close()


## Closes the live dungeon: a won one pays the chests nobody opened.
func pick_close() -> void:
	visible = false
	close_live.emit()


## Joins the party that is down a dungeon already.
func pick_join(run: int) -> void:
	visible = false
	join.emit(run)


## Continues the kept dungeon `save`.
func pick_resume(save: int) -> void:
	visible = false
	resume.emit(save)


func theme_picked() -> DungeonTheme:
	return deep_theme() if in_deep() else DungeonRun.THEMES[theme_index]


## Whether the party fits a dungeon (4 at most).
func party_fits() -> bool:
	return party.size() <= DungeonRun.MAX_PARTY


func _on_start() -> void:
	if in_deep():
		_start_deep()
		return
	if not can_start or not party_fits() or not DungeonRun.floor_open(sheet, theme_index, floor_number()):
		return
	var members: Array[Dictionary] = []
	for m in party:
		members.append(m)
	remember(theme_index, level)
	var run := DungeonRun.new(theme_picked(), level, DungeonRun.todays_seed() if daily else DungeonRun.random_seed(), members, monster_level)
	run.mode = mode
	visible = false
	descend.emit(run)


## Go in the Deep: Depth `depth_picked`, the theme the seed drew.
func _start_deep() -> void:
	if not can_start or not party_fits() or depth_picked < 1 or depth_picked > deep_open_depth():
		return
	var members: Array[Dictionary] = []
	for m in party:
		members.append(m)
	remember(theme_index, depth_picked)
	var run := DungeonRun.deep(depth_picked, deep_seed, members)
	run.mode = mode
	visible = false
	descend.emit(run)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if back:
		get_viewport().set_input_as_handled()
		close()


## The floor's own name: "Crypt II: the Champions' Hall" becomes "the Champions' Hall".
static func short_floor_name(full: String) -> String:
	var at := full.find(": ")
	return full.substr(at + 2) if at >= 0 else full


## What a level holds, in words, from its data.
static func describe(theme: DungeonTheme, number: int) -> String:
	var lvl := theme.level_data(number)
	if lvl == null:
		return ""
	var lines: Array[String] = []
	if lvl.boss_room:
		lines.append("Boss: one of the %d above" % theme.bosses.size())
	else:
		var note := ""
		if lvl.end_rank == &"fighter":
			var names := RaceFighters.of_race(theme.race).map(func(f): return f.display_name.split(" ")[0])
			note = " (your level%s)" % ("; one of %s" % ", ".join(names) if not names.is_empty() else "")
		lines.append("End: %s%s" % [RANK_ONE.get(lvl.end_rank, String(lvl.end_rank)).trim_prefix("an ").trim_prefix("a ").capitalize(), note])
	if lvl.mini_bosses > 0:
		lines.append("%d mini-boss%s (%s)" % [lvl.mini_bosses, "es" if lvl.mini_bosses > 1 else "",
			String(lvl.mini_boss_rank).capitalize()])
	lines.append("Spikes")
	return "\n".join(lines)


## The display names of a theme's possible bosses, from their unit data.
static func boss_names(theme: DungeonTheme) -> Array[String]:
	var names: Array[String] = []
	for id in theme.bosses:
		var path := "res://data/units/%s.tres" % id
		var unit: UnitData = load(path) if ResourceLoader.exists(path) else null
		names.append(unit.display_name if unit != null and unit.display_name != "" else String(id).capitalize())
	return names


## A boss's short name for its portrait: "Gruk Crown-of-Nails" is Gruk, "The Grave Knight" stays whole.
static func boss_short_name(unit_id: StringName) -> String:
	var path := "res://data/units/%s.tres" % unit_id
	var unit: UnitData = load(path) if ResourceLoader.exists(path) else null
	var full := unit.display_name if unit != null and unit.display_name != "" else String(unit_id).capitalize()
	if full.begins_with("The "):
		return full.trim_prefix("The ")
	return full.get_slice(" ", 0)


## The monsters of a level (its rooms' ranks, the end, the mini-bosses) as
## an icon each with its name under it; a boss room shows the portrait of each
## boss it may hold (to-do sweep, 2026-11-12).
func _fill_ranks(lvl: DungeonLevel, theme: DungeonTheme = null) -> void:
	if lvl == null:
		_fill_cells([], _ranks)
		return
	var shown: Array[StringName] = []
	for rank in lvl.rank_weights:
		shown.append(rank)
	if lvl.boss_room:
		shown.append(&"boss")
	elif lvl.end_rank != &"" and lvl.end_rank not in shown:
		shown.append(lvl.end_rank)
	if lvl.mini_bosses > 0 and lvl.mini_boss_rank not in shown:
		shown.append(lvl.mini_boss_rank)
	var cells: Array = []
	for rank in shown:
		if rank == &"boss" and theme != null and not theme.bosses.is_empty():
			for id in theme.bosses:
				cells.append({"texture": ItemIcons.boss_texture(id), "text": boss_short_name(id), "boss": id})
		else:
			cells.append({"texture": ItemIcons.rank_texture(rank), "text": String(rank).capitalize()})
	_fill_cells(cells, _ranks)


## `row` becomes one cell per entry {texture or glyph (an ArenaView glyph name), text, tint?}: an icon with its name
## or number under it.
func _fill_cells(cells: Array, row: HBoxContainer) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for entry in cells:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		row.add_child(cell)
		if entry.has("glyph"):
			var g := GlyphBox.new()
			g.kind = entry.glyph
			g.color = entry.get("tint", STYLE.bone)
			g.custom_minimum_size = Vector2(RANK_ICON, RANK_ICON)
			g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.add_child(g)
		else:
			var icon := ItemIcon.new()
			icon.custom_minimum_size = Vector2(RANK_ICON, RANK_ICON)
			icon.set_texture(entry.texture)
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			if entry.has("boss"):
				icon.set_meta(&"boss", entry.boss)
			cell.add_child(icon)
		var label := Label.new()
		label.text = entry.text
		label.add_theme_font_size_override("font_size", 12)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)


## A HUD glyph (ArenaView.glyph_shapes) as a control: the hourglass of the Deep's card.
class GlyphBox extends Control:
	var kind: StringName = &"delayed"
	var color := Color.WHITE

	func _draw() -> void:
		var half := minf(size.x, size.y) * 0.5
		for shape in ArenaViewScript.glyph_shapes(kind):
			var pts := PackedVector2Array()
			for p in shape:
				pts.append(size * 0.5 + p * half * 0.8)
			draw_colored_polygon(pts, color)
			var rim := pts.duplicate()
			rim.append(pts[0])
			draw_polyline(rim, Color(0.1, 0.08, 0.09), 2.0)


## What the Deep's card says in words: one short line, the rest is icons.
func deep_text() -> String:
	var text := "Clear it before the sand runs out. This is the deepest Depth for now." if depth_picked >= DEEP.last_depth \
		else "Clear it before the sand runs out and Depth %d opens. A late clear still pays." % (depth_picked + 1)
	if weekly:
		text += "\nThis week's Depth: the same floor for everyone."
	if sheet != null and sheet.weekly_best(DeepRules.this_week()) > 0:
		text += "\nYour best this week: %s." % DeepRules.clock_text(sheet.weekly_best(DeepRules.this_week()))
	if not board.is_empty():
		text += "\nThe Kingdom's best this week: " + ", ".join(DeepRules.board_lines(board.slice(0, 3)))
	if deep_theme_known:
		for line in DeepRules.curse_lines(depth_picked, deep_seed):
			text += "\n" + line
		if DEEP.curse_count(depth_picked) > 0:
			text += "\nCursed Depths pay %d%% gold and %d more jewel%s." % [DEEP.gold_percent(depth_picked),
				DEEP.curse_jewel_rolls * DEEP.curse_count(depth_picked), "" if DEEP.curse_jewel_rolls * DEEP.curse_count(depth_picked) == 1 else "s"]
	elif DEEP.curse_count(depth_picked) > 0:
		text += "\nThis Depth is cursed: the host draws the curse with the theme."
	return text


## The Deep's card as icons with numbers: the sand, the monsters' level, the theme, the first clear's jewel; then the
## ranks of the floor's packs, the boss and the Race Fighter.
func _fill_deep_card(dungeon: DungeonTheme) -> void:
	var cells: Array = [
		{"glyph": &"delayed", "text": DeepRules.clock_text(DEEP.clock_ticks), "tint": STYLE.grace},
		{"texture": ItemIcons.menu_texture(&"training"), "text": "Lv %d" % DEEP.monster_level(depth_picked)},
		{"texture": ItemIcons.dungeon_texture(dungeon.id if deep_theme_known else DEEP.open_theme),
			"text": _race_name(dungeon) if deep_theme_known else "One of:"},
	]
	if sheet != null and not DeepRules.cleared_before(sheet, depth_picked) and DEEP.first_clear_pays(depth_picked):
		cells.append({"texture": ItemIcons.jewel_texture(DEEP.first_clear_jewel), "text": "x%d first clear" % DEEP.first_clear_jewels})
	var extra := DEEP.jewel_rolls(depth_picked)
	if extra > 0:
		cells.append({"texture": ItemIcons.jewel_texture(0), "text": "+%d jewel" % extra})
	_fill_cells(cells, _deep_row)
	var drawn: Array = []
	if not deep_theme_known:
		for t in DungeonRun.THEMES:
			drawn.append({"texture": ItemIcons.dungeon_texture(t.id), "text": _race_name(t)})
	_fill_cells(drawn, _drawn_row)
	var curse_cells: Array = []
	if deep_theme_known:
		for id in DEEP.curses(depth_picked, deep_seed):
			curse_cells.append(DeepRules.curse_cell(id, STYLE))
	elif DEEP.curse_count(depth_picked) > 0:
		curse_cells.append({"texture": SkillIcons.status_colored(STYLE, &"bleeding"), "text": "%d curse%s, drawn" % [
			DEEP.curse_count(depth_picked), "s" if DEEP.curse_count(depth_picked) > 1 else ""]})
	_fill_cells(curse_cells, _curse_row)
	var lvl := dungeon.level_data(dungeon.level_of_floor(DEEP.floor_number if DEEP.floor_number > 0 else dungeon.floor_count()))
	var ranks: Array = []
	if lvl != null:
		for rank in lvl.rank_weights:
			ranks.append(rank)
	if DEEP.elite_packs(depth_picked):
		ranks = [&"grunt", &"champion", &"elite"]
	var pack: Array = []
	for rank in ranks:
		pack.append({"texture": ItemIcons.rank_texture(rank), "text": String(rank).capitalize()})
	pack.append({"texture": ItemIcons.rank_texture(&"boss"), "text": "Boss" + (", unique x%d" % (DEEP.unique_percent(depth_picked) / 100) if DEEP.unique_percent(depth_picked) > 100 else "")})
	if DEEP.fighter_depth(depth_picked):
		pack.append({"texture": ItemIcons.rank_texture(&"fighter"), "text": "Fighter"})
	_fill_cells(pack, _ranks)


func _refresh(focus := true) -> void:
	var dungeon := theme_picked()
	_title.text = "The Gatekeeper"
	if in_deep() and deep_open_depth() <= 0:
		theme_index = 0
		level = DungeonRun.THEMES[0].level_of_floor(1)
		dungeon = theme_picked()
	elif not in_deep() and not DungeonRun.floor_open(sheet, theme_index, floor_number()):
		theme_index = 0
		level = DungeonRun.THEMES[0].level_of_floor(1)
		dungeon = theme_picked()
	if in_deep():
		depth_picked = clampi(depth_picked, 1, maxi(deep_open_depth(), 1))
		_theme_pick.icon.icon = ItemIcons.dungeon_texture(dungeon.id if deep_theme_known else DEEP.open_theme)
		_theme_pick.icon.text = "The Deep   Depth %d" % depth_picked
	else:
		_theme_pick.icon.icon = ItemIcons.dungeon_texture(dungeon.id)
		_theme_pick.icon.text = "%s   (%s)   Lv %d-%d" % [dungeon.name, _race_name(dungeon),
			dungeon.recommended_levels.x, dungeon.recommended_levels.y]
	_theme_pick.prev.disabled = theme_index <= 0
	_theme_pick.next.disabled = theme_index >= deep_index() \
		or (theme_index + 1 == deep_index() and deep_open_depth() <= 0) \
		or (theme_index + 1 < deep_index() and not DungeonRun.dungeon_open(sheet, theme_index + 1))
	_daily_button.button_pressed = daily
	_daily_button.text = "Today's seed: %d" % DungeonRun.todays_seed() if daily else "Today's seed"
	for m in _mode_buttons.size():
		_mode_buttons[m].button_pressed = m == mode
	var floor_data := dungeon.level_data(level)
	_floor_pick.icon.text = "%d / 3   %s" % [floor_number(), short_floor_name(floor_data.name) if floor_data else ""]
	_floor_pick.prev.disabled = floor_number() <= 1
	_floor_pick.next.disabled = floor_number() >= 3 \
		or not DungeonRun.floor_open(sheet, theme_index, floor_number() + 1)
	_depth_pick.icon.text = "Depth %d / %d" % [depth_picked, maxi(deep_open_depth(), 1)]
	_weekly_button.button_pressed = weekly
	_weekly_button.disabled = deep_open_depth() < DEEP.weekly_depth
	_depth_pick.prev.disabled = depth_picked <= 1
	_depth_pick.next.disabled = depth_picked >= deep_open_depth()
	_deep_row.visible = in_deep()
	if in_deep():
		_detail.text = deep_text()
		_fill_deep_card(dungeon)
	else:
		_detail.text = describe(dungeon, level)
		_fill_ranks(dungeon.level_data(level), dungeon)
		_fill_cells([], _deep_row)
		_fill_cells([], _drawn_row)
		_fill_cells([], _curse_row)
	_monster_label.text = "Level %d%s" % [monster_level,
		"" if level_changed else "  (the party's)"]
	for child in _party_box.get_children():
		_party_box.remove_child(child)
		child.queue_free()
	for k in party.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_party_box.add_child(row)
		var archetype := ARCHETYPES.find(party[k].get("archetype", &""))
		if archetype:
			var badge := ItemIcon.new()
			badge.custom_minimum_size = Vector2(40, 40)
			badge.set_archetype(archetype)
			row.add_child(badge)
		var l := Label.new()
		l.text = "%d.  %s   (level %d)" % [k + 1, party[k].name, party[k].level]
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	var note := ""
	if not can_start:
		note = why_not
	elif not party_fits():
		note = "A dungeon takes %d adventurers at most: %d are standing here." % [DungeonRun.MAX_PARTY, party.size()]
	elif party.size() > 1:
		note = "The whole staging area goes down together."
	_note.text = note
	for child in _join_box.get_children():
		_join_box.remove_child(child)
		child.queue_free()
	for entry in joinable:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_join_box.add_child(row)
		var b := Button.new()
		b.text = entry.text
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if entry.has("resume"):
			b.pressed.connect(func(): pick_resume(entry.resume))
		else:
			b.pressed.connect(func(): pick_join(entry.run))
		row.add_child(b)
		if entry.has("resume"):
			# A kept dungeon can be closed; one with a party in it can't.
			var c := Button.new()
			c.text = "Close it"
			c.custom_minimum_size = Vector2(150, 44)
			c.pressed.connect(func(): _on_close_pressed(c))
			row.add_child(c)
	for node in _advanced_nodes:
		node.visible = advanced
	# The Deep has no floors to pick and its monsters' level follows the Depth; its Depth is picked under Advanced.
	_floor_heading.visible = not in_deep()
	_level_box.visible = not in_deep()
	_depth_heading.visible = advanced and in_deep()
	_depth_pick.prev.get_parent().get_parent().visible = advanced and in_deep()
	_monster_heading.visible = advanced and not in_deep()
	_monster_row.visible = advanced and not in_deep()
	_advanced_button.button_pressed = advanced
	var problem := sheet != null and LoadoutCheck.has_problem(sheet, better_gear)
	_loadout.visible = sheet != null
	if sheet != null:
		_loadout.text = "Your loadout:  " + LoadoutCheck.summary(sheet, better_gear)
	_fix_button.visible = problem and LoadoutCheck.fixable(sheet, better_gear)
	_start.disabled = not can_start or not party_fits()
	if focus:
		_start.grab_focus()
