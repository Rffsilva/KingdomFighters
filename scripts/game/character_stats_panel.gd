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
		var name_label := _label(row.label, STYLE.bone, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		grid.add_child(name_label)
		grid.add_child(_label(CharacterStats.format(row.value, row.fmt), STYLE.grace_pale, HORIZONTAL_ALIGNMENT_RIGHT))
		var tint := STYLE.buff_up if row.mood > 0 else STYLE.buff_down if row.mood < 0 else STYLE.bone
		var change := _label(row.delta_text, tint, HORIZONTAL_ALIGNMENT_RIGHT)
		change.custom_minimum_size.x = 64
		grid.add_child(change)


func _label(text: String, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	return l
