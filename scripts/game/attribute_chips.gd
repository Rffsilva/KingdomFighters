class_name AttributeChips
extends RefCounted
## A gear piece's attributes as stat icons with their value (Ricardo, 2026-11-14: "no names
## for the passives on the menus for gear, use stat icons"). One chip is the attribute's
## picture (the Glossary's, `GlossaryView.attribute_icon`) and its value: "+3", "+5%",
## "-10%", "+1.5s". The name is not written; the chip's tooltip says what it does.
## Every gear menu uses this: the Workshop, the Kingdom Bank, the Celestial Blacksmith, the
## Armory, the Gambler's prize and the worn totals.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ICON_SIZE := 22


## The value as the chip shows it. Percent when the description says "{v}%"; a minus for
## Decrease and Reduce; seconds and "a second" kept as "s" and "/s"; a chance has no sign.
static func value_text(a: AttributeData, value: int) -> String:
	var d := a.description
	var number := a.format_value(value)
	var percent := d.contains("{v}%")
	var sign := "-" if d.begins_with("Decrease") or d.begins_with("Reduce") else "+"
	if d.contains("chance"):
		sign = ""
	var unit := "%" if percent else ""
	if d.contains("second(s)") or d.contains("{v} seconds"):
		unit = "s"
	elif d.contains("a second"):
		unit = "/s"
	return "%s%s%s" % [sign, number, unit]


## What the chip says when pointed at: what the attribute does, with its value, no name.
static func tooltip(a: AttributeData, value: int) -> String:
	return a.describe_total(value)


## One chip for the attribute `a` with `value` (a code's own value, or a total).
static func chip(a: AttributeData, value: int, font_size := 16, size_index := -1) -> Control:
	var tint := STYLE.grace
	var box := PanelContainer.new()
	box.name = "AttributeChip"
	box.set_meta(&"attribute", a.id)
	box.set_meta(&"value_text", value_text(a, value))
	box.tooltip_text = tooltip(a, value)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(STYLE.ink, 0.6)
	sb.border_color = Color(tint, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	box.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(row)
	var look := GlossaryView.attribute_icon(a)
	var pic := TextureRect.new()
	pic.name = "Icon"
	pic.texture = look.get("tex")
	pic.modulate = look.get("tint", Color.WHITE)
	var side := float(maxi(ICON_SIZE, font_size + 6))
	pic.custom_minimum_size = Vector2(side, side)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(pic)
	var label := Label.new()
	label.name = "Value"
	label.text = value_text(a, value)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", STYLE.bone)
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(label)
	return box


## Puts the chips of the attribute `codes` of one piece in `box` (cleared first), one chip per
## code, the piece's own roll. A two-handed weapon's worth is `piece` (null: the plain value).
static func fill(box: Container, codes: Array, font_size := 16, piece = null) -> void:
	_clear(box)
	var t: AttributeTable = GearAttributes.TABLE
	for code in codes:
		var a := t.attribute_of(code)
		if a == null:
			continue
		var value := t.value_of(code)
		if piece is WeaponData and piece.two_handed:
			value = (value * t.two_handed_percent + 50) / 100
		box.add_child(chip(a, value, font_size))


## Puts the chips of a piece (a WeaponData, ArmorData or LootItem) in `box`.
static func fill_piece(box: Container, piece, font_size := 16) -> void:
	var item = piece.item if piece is LootItem else piece
	fill(box, piece.attributes if piece != null and "attributes" in piece else [], font_size, item)


## Puts the totals of several pieces (what a fighter wears) in `box`: one chip per effect.
static func fill_totals(box: Container, items: Array, font_size := 16) -> void:
	_clear(box)
	var totals := {}
	var kinds := {}
	for item in items:
		if item == null or item.attributes.is_empty():
			continue
		var seen := {}
		for code in item.attributes:
			var effect := GearAttributes.TABLE.effect_of(code)
			if not seen.has(effect):
				seen[effect] = true
				totals[effect] = totals.get(effect, 0) + GearAttributes.sum(item, effect)
				kinds[effect] = GearAttributes.TABLE.attribute_of(code)
	var effects: Array = totals.keys()
	effects.sort()
	for effect in effects:
		box.add_child(chip(kinds[effect], totals[effect], font_size))


static func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## A wrapping row for chips (the caller adds it where the chips go).
static func row() -> HFlowContainer:
	var r := HFlowContainer.new()
	r.name = "AttributeChips"
	r.add_theme_constant_override("h_separation", 6)
	r.add_theme_constant_override("v_separation", 4)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


## "+3" for a code's roll, no name.
static func value_of_code(code: int) -> String:
	var a := GearAttributes.TABLE.attribute_of(code)
	return value_text(a, GearAttributes.TABLE.value_of(code)) if a != null else ""


## What a code does with its value, no name ("Heal 2% of all the damage you deal"), for the
## one-line messages.
static func words_of_code(code: int) -> String:
	var a := GearAttributes.TABLE.attribute_of(code)
	return a.describe(GearAttributes.TABLE.size_of(code)).to_lower() if a != null else ""


## Gives a button the attribute's picture as its icon (a button that names an attribute).
static func icon_button(b: Button, code: int) -> void:
	var a := GearAttributes.TABLE.attribute_of(code)
	if a == null:
		return
	var look := GlossaryView.attribute_icon(a)
	b.icon = look.get("tex")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", ICON_SIZE)
	b.add_theme_color_override("icon_normal_color", look.get("tint", Color.WHITE))
