class_name QuestLog
extends CanvasLayer
## The quest log (docs/design/quests.md), opened from the courtyard's menu: four
## tabs (Active: the quests taken, Available: what the Helper offers and the
## next few of the chain, Done, All) on the left, and on the right the focused
## quest with what to do, where, a progress bar, its reward and a Track button.
## Pressing a quest tracks it. Each quest is a row of pictures (QuestRow,
## polish round 7): the stop it sends you to, its progress, its reward as
## chips and its state, under its chapter's name; the side shows the focused
## one large. Gamepad: D-pad or stick, B or Start closes.
## Keyboard: arrows, Esc. Touch: tap, drag to scroll.

signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

const TABS := ["Active", "Available", "Done", "All", "Skills"]
## The Skills tab: every Skill quest theme's next quest (SkillQuests).
const SKILLS_TAB := 4
## How many quests of the chain after the next one the Available tab previews.
const PREVIEW := 3

var sheet: CharacterSheet
var ctx: QuestBook.Context

var _panel: Control
var _title: Label
var _header: MenuHeader
var _tab_buttons: Array[Button] = []
var _tab := 0
var _list: VBoxContainer
var _scroll: ScrollContainer
var _detail: Label
var _detail_icon: ItemIcon
var _detail_title: Label
var _detail_chapter: Label
var _reward_holder: HBoxContainer
var _bar_count: Label
var _req_row: HBoxContainer
var _bar: ProgressBar
var _track: Button
var _focus: Button
var _shown: QuestBook.Quest
var _quests_by_button := {}


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## Opens the log for `for_sheet`; `with_ctx` is what the quests read besides it.
func open(for_sheet: CharacterSheet, with_ctx: QuestBook.Context) -> void:
	sheet = for_sheet
	ctx = with_ctx
	_header.show_character(sheet)
	_panel.visible = true
	SoundPlayer.window_opened()
	_tab = 0 if not QuestBook.taken(sheet).is_empty() else 1
	_fill()


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	SoundPlayer.window_closed()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_B])
	if back:
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(980, 600)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.SCROLL, MenuHints.BACK])
	_header = MenuHeader.new()
	_header.overlay_parent = _panel
	column.add_child(_header)
	_title = _header.title
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	column.add_child(tabs)
	for i in TABS.size():
		var t := Button.new()
		t.custom_minimum_size = Vector2(0, 38)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.pressed.connect(_set_tab.bind(i))
		tabs.add_child(t)
		_tab_buttons.append(t)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	column.add_child(split)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(430, 340)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	split.add_child(side)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	side.add_child(head)
	_detail_icon = ItemIcon.new()
	_detail_icon.custom_minimum_size = Vector2(72, 72)
	head.add_child(_detail_icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	_detail_title = Label.new()
	_detail_title.theme_type_variation = &"TitleLabel"
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.add_theme_font_size_override("font_size", 21)
	names.add_child(_detail_title)
	_detail_chapter = Label.new()
	_detail_chapter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_chapter.add_theme_font_size_override("font_size", 15)
	_detail_chapter.add_theme_color_override("font_color", STYLE.grace)
	names.add_child(_detail_chapter)
	_reward_holder = HBoxContainer.new()
	side.add_child(_reward_holder)
	var bar_line := HBoxContainer.new()
	bar_line.add_theme_constant_override("separation", 10)
	side.add_child(bar_line)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 18)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = STYLE.grace
	var trough := StyleBoxFlat.new()
	trough.bg_color = STYLE.ink
	trough.border_color = STYLE.grace_dark
	trough.set_border_width_all(1)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", trough)
	bar_line.add_child(_bar)
	_bar_count = Label.new()
	_bar_count.add_theme_font_size_override("font_size", 16)
	_bar_count.add_theme_color_override("font_color", STYLE.grace_pale)
	bar_line.add_child(_bar_count)
	_bar.visibility_changed.connect(func(): _bar_count.visible = _bar.visible)
	# The words scroll (a phone's bigger text would grow the window past the view).
	var words := ScrollContainer.new()
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(words)
	_detail = Label.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_font_size_override("font_size", 16)
	words.add_child(_detail)
	_req_row = HBoxContainer.new()
	_req_row.add_theme_constant_override("separation", 12)
	_req_row.visible = false
	side.add_child(_req_row)
	_track = Button.new()
	_track.custom_minimum_size = Vector2(0, 44)
	_track.pressed.connect(func(): _pick(_shown))
	side.add_child(_track)
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.custom_minimum_size = Vector2(0, 44)
	leave.pressed.connect(close)
	column.add_child(leave)


func _set_tab(i: int) -> void:
	_tab = i
	_fill()


## The quests a tab lists.
func _tab_quests(tab: int) -> Array[QuestBook.Quest]:
	var out: Array[QuestBook.Quest] = []
	match tab:
		0:
			out = QuestBook.taken(sheet)
			var now := QuestBook.active(sheet)
			if now != null:
				out.erase(now)
				out.push_front(now)
		1:
			out = QuestBook.offered(sheet)
			var seen := false
			var shown := 0
			for q in QuestBook.main_chain():
				if QuestBook.is_done(sheet, q):
					continue
				if not seen:
					seen = true
					continue
				if shown >= PREVIEW:
					break
				if q not in out:
					out.append(q)
					shown += 1
		2:
			for q in QuestBook.all():
				if QuestBook.is_done(sheet, q):
					out.append(q)
		SKILLS_TAB:
			pass
		_:
			out = QuestBook.all().duplicate()
	return out


func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_quests_by_button.clear()
	_focus = null
	var progress := QuestBook.chain_progress(sheet)
	_title.text = "Quests   %d / %d done" % [progress.x, progress.y]
	for i in TABS.size():
		var count := _tab_quests(i).size() if i != 3 else QuestBook.all().size()
		if i == SKILLS_TAB:
			count = _skill_rows().size()
		_tab_buttons[i].text = "%s (%d)" % [TABS[i], count]
		_tab_buttons[i].disabled = i == _tab
	if _tab == SKILLS_TAB:
		_fill_skills()
		return
	var now := QuestBook.active(sheet)
	var list := _tab_quests(_tab)
	var last_chapter := ""
	for q in list:
		if q.chapter != last_chapter:
			last_chapter = q.chapter
			var head := Label.new()
			head.text = QuestBook.chapter_name(q.chapter)
			head.add_theme_color_override("font_color", STYLE.grace)
			head.add_theme_font_size_override("font_size", 16)
			_list.add_child(head)
		var b := QuestRow.of(q, sheet, ctx)
		b.focus_entered.connect(_show.bind(q))
		b.pressed.connect(_pick.bind(q))
		b.mouse_entered.connect(b.grab_focus)
		_list.add_child(b)
		_quests_by_button[b] = q
		if _focus == null or q == now:
			_focus = b
	if list.is_empty():
		var none := Label.new()
		none.text = "Nothing here yet." if _tab != 0 else "No quest here. The Helper has side quests; see Available."
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(none)
		_clear_detail()
		_shown = null
	if _focus != null:
		_grab_later(_focus)
		_show(_quests_by_button[_focus])
	else:
		_grab_later(_tab_buttons[_tab] if not _tab_buttons[_tab].disabled else _tab_buttons[(_tab + 1) % TABS.size()])


## The Skills tab's rows: each theme's next step, {theme, step, have}.
func _skill_rows() -> Array:
	var out := []
	for t in SkillQuests.visible_themes(sheet):
		for step in t.steps:
			var a := SkillQuests.skill_of(step)
			if a == null or sheet.knows(a):
				continue
			out.append({"theme": t, "step": step, "have": SkillQuests.step_value(sheet, t, step)})
			if SkillQuests.in_order(t):
				break
	return out


## Lists the Skill quests: they run on their own (no need to take or track
## them), so the side shows the quest and its progress, and points at the book.
func _fill_skills() -> void:
	var rows := _skill_rows()
	for r in rows:
		var t: Dictionary = r.theme
		var g := SkillQuests.goal(sheet, t, r.step)
		var progress := SkillQuests.progress_text(sheet, t, r.step)
		var have := g if g.y > 1 and not SkillQuests.deed_hidden(sheet, t, r.step) else Vector2i.ZERO
		var b := QuestRow.new(null, QuestRow.State.TAKEN, have, progress, false, QuestIcons.spot_texture(&"book"),
				t.name, _skill_reward(r.step))
		b.tooltip_text = "%s   %s" % [t.name, progress if progress != "" else str(r.step.get("text", ""))]
		b.focus_entered.connect(_show_skill.bind(r))
		b.mouse_entered.connect(b.grab_focus)
		_list.add_child(b)
		if _focus == null:
			_focus = b
	if rows.is_empty():
		var none := Label.new()
		none.text = "Every Skill quest is done."
		_list.add_child(none)
		_clear_detail()
		_grab_later(_tab_buttons[0])
		return
	_grab_later(_focus)
	_show_skill(rows[0])


func _show_skill(r: Dictionary) -> void:
	_shown = null
	var t: Dictionary = r.theme
	var a := SkillQuests.skill_of(r.step)
	var known := SkillQuests.met(sheet, r.step)
	_detail_icon.set_emblem(QuestIcons.spot_texture(&"book"))
	_detail_title.text = t.name
	_detail_chapter.text = "%s theme" % str(t.family).capitalize()
	_fill_rewards(_skill_reward(r.step, 32))
	var lines: Array[String] = [
		"Next Skill: " + (a.display_name if a and known else "a Skill to come"),
		SkillQuests.quest_text_for(sheet, t, r.step) + ".",
		"", "Skill quests run on their own in dungeons and Survivor runs: no need to take them.",
		"The Skill book (the lectern in the courtyard) shows every theme."]
	_detail.text = "\n".join(lines)
	var reqs: Array = StatMarks.requirements_of(a) if a != null else []
	StatMarks.fill(_req_row, reqs, sheet.fighter_stats() if sheet != null and sheet.owns_gear() else null, 16)
	_req_row.visible = not reqs.is_empty()
	# A count, a level or stats: the bar shows how far (SkillQuests.goal).
	var g := SkillQuests.goal(sheet, t, r.step)
	_bar.visible = g.y > 0 and not SkillQuests.deed_hidden(sheet, t, r.step)
	_bar.max_value = maxi(1, g.y)
	_bar.value = g.x
	_bar_count.text = SkillQuests.progress_text(sheet, t, r.step)
	_track.visible = true
	_track.text = "Runs on its own"
	_track.disabled = true


## Focuses `c` once the frame ends, if it is still in the tree by then (the
## log may be closed or freed first).
func _grab_later(c: Control) -> void:
	_grab.call_deferred(weakref(c))


func _grab(ref: WeakRef) -> void:
	var c := ref.get_ref() as Control
	if c != null and c.is_inside_tree():
		c.grab_focus()


## Pressing a taken quest makes it the tracked one.
func _pick(q: QuestBook.Quest) -> void:
	if q != null and q == QuestBook.active(sheet):
		QuestBook.untrack(sheet)
		_fill()
		for b in _quests_by_button:
			if _quests_by_button[b] == q:
				_grab_later(b)
	elif q != null and QuestBook.track(sheet, q):
		_fill()
		for b in _quests_by_button:
			if _quests_by_button[b] == q:
				_grab_later(b)
	elif q != null:
		_show(q)


func _show(q: QuestBook.Quest) -> void:
	_shown = q
	var done := QuestBook.is_done(sheet, q)
	var taken := QuestBook.is_accepted(sheet, q)
	var st := QuestRow.state_of(sheet, q)
	_detail_icon.set_emblem(QuestIcons.texture(q))
	_detail_icon.set_flags(st == QuestRow.State.LATER, false, done)
	_detail_title.text = q.title
	_detail_chapter.text = QuestBook.chapter_name(q.chapter) + ("   (side quest)" if q.side else "")
	# The focused quest's rewards: a little bigger than a row's.
	_fill_rewards(QuestIcons.reward_row(q, QuestIcons.chip_size() + 6, QuestIcons.chip_font() + 2))
	var lines: Array[String] = [q.text]
	if q.hint != "":
		lines.append("")
		lines.append("Where: " + q.hint)
	var count := QuestIcons.progress_text(sheet, q, ctx)
	_bar.visible = taken and not done and count != ""
	if _bar.visible:
		var p := QuestIcons.progress(sheet, q, ctx)
		_bar.max_value = p.y
		_bar.value = p.x
		_bar_count.text = count
	_detail.text = "\n".join(lines)
	_req_row.visible = false
	_track.visible = true
	if done:
		_track.text = "Done"
		_track.disabled = true
	elif not taken:
		_track.text = "Side quest: take it at the Helper" if q.side else "Comes after the quests before it"
		_track.disabled = true
	elif q == QuestBook.active(sheet):
		_track.text = "Tracked (press the quest again to stop)"
		_track.disabled = true
	else:
		_track.text = "Track this quest"
		_track.disabled = false


## Puts `row` (reward chips) on the side, in place of the last ones.
func _fill_rewards(row: Control) -> void:
	for child in _reward_holder.get_children():
		_reward_holder.remove_child(child)
		child.queue_free()
	_reward_holder.add_child(row)


## A Skill quest's reward: the Skill's icon once its name is known.
func _skill_reward(step: Dictionary, side := 26) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := SkillQuests.skill_of(step)
	if a != null and SkillQuests.met(sheet, step):
		var icon := ItemIcon.new()
		icon.custom_minimum_size = Vector2(side, side)
		icon.set_skill(a)
		box.add_child(icon)
	return box


func _clear_detail() -> void:
	_detail.text = ""
	_detail_title.text = ""
	_detail_chapter.text = ""
	_detail_icon.set_emblem(null)
	_fill_rewards(HBoxContainer.new())
	_bar.visible = false
	_track.visible = false
	_req_row.visible = false
