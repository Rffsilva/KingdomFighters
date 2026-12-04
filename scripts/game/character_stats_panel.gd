class_name CharacterStatsPanel
extends VBoxContainer
## The character's numbers as a panel (2026-10-28): the rows of
## `CharacterStats`, grouped, with the change a choice would make next to each
## number, "+12" in gold when better and "-3" in red when worse. The level-up
## stat page and the Characters screen show it; the Armory has its own copy.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")


func _init() -> void:
	add_theme_constant_override("separation", 4)


## Fills the panel from `rows` (`CharacterStats.compare`): value, then change.
func show_rows(rows: Array[Dictionary]) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var grid: GridContainer = null
	var group := ""
	for row in rows:
		if row.group != group:
			group = row.group
			var title := Label.new()
			title.text = group
			title.add_theme_color_override("font_color", STYLE.grace)
			add_child(title)
			grid = GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 8)
			add_child(grid)
		grid.add_child(name_cell(row, 14))
		grid.add_child(_label(CharacterStats.format(row.value, row.fmt), STYLE.grace_pale, HORIZONTAL_ALIGNMENT_RIGHT))
		var tint := STYLE.buff_up if row.mood > 0 else STYLE.buff_down if row.mood < 0 else STYLE.bone
		var change := _label(row.delta_text, tint, HORIZONTAL_ALIGNMENT_RIGHT)
		change.custom_minimum_size.x = 64
		grid.add_child(change)
		if row.get("sentence", "") != "":
			grid.add_child(sentence_label(row))
			grid.add_child(Control.new())
			grid.add_child(Control.new())


## A set bonus row's sentence, small and wrapped, under its name.
static func sentence_label(row: Dictionary) -> Label:
	var l := Label.new()
	l.text = row.sentence
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 170
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", STYLE.staggered)
	return l


func _label(text: String, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	return l


## A row's name cell: plain text, or for a stat its icon and color with what its
## points count as (2026-11-03).
static func name_cell(row: Dictionary, size := 14) -> Control:
	var text: String = row.label
	if row.get("note", "") != "":
		text += "  (%s)" % row.note
	var stat: int = row.get("stat", -1)
	var cell: Control
	if row.get("icon", &"") == &"mana":
		# Pictures over text: the Mana drop before the name.
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var drop := TextureRect.new()
		drop.texture = preload("res://art/ui/buffs/mana.svg")
		drop.custom_minimum_size = Vector2(size + 4, size + 4)
		drop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		drop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		drop.modulate = STYLE.mana.lightened(0.35)
		line.add_child(drop)
		var l := Label.new()
		l.text = text
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", STYLE.bone)
		line.add_child(l)
		cell = line
	elif stat >= 0:
		cell = StatMarks.named(stat, text, 0.0)
		cell.tooltip_text = "%s: %d points" % [row.label, row.value]
	else:
		var l := Label.new()
		l.text = text
		l.clip_text = true
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", STYLE.bone)
		cell = l
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return cell
