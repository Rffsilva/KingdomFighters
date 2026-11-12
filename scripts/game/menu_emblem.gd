class_name MenuEmblem
extends RefCounted
## A choice button's emblem (polish round 7, pictures over text): the glyph from
## art/icons/menu/ (tools/lowpoly/menu_glyphs.py) in the same chip frame as the
## main menu's entries, at the button's left edge, with the text moved clear of
## it. Tests find it by its node name.

const NODE_NAME := "Emblem"
## The chip's side, in px (the main menu's ICON_SIZE).
const SIDE := 40
## On a phone the chip grows with the boosted buttons, so it reads at fingertip size.
const PHONE_GROWTH := 1.4
## Space between the button's edge, the chip and the text.
const GAP := 10
const STATES := ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]


## Puts emblem `key` on `b`. With `pad_text`, the button's text starts after the
## chip (left aligned or wrapped text); centered short text can leave it.
static func add(b: Button, key: StringName, pad_text := true, side := SIDE) -> ItemIcon:
	var grown := side
	if UiTheme.small_screen():
		grown = roundi(side * PHONE_GROWTH)
	side = grown
	var chip := ItemIcon.new()
	chip.name = NODE_NAME
	chip.custom_minimum_size = Vector2(side, side)
	chip.size = Vector2(side, side)
	chip.set_emblem(ItemIcons.menu_texture(key))
	chip.set_meta(&"emblem", key)
	b.add_child(chip)
	var place := func():
		chip.position = Vector2(GAP, roundf((b.size.y - side) / 2.0))
	b.resized.connect(place)
	place.call()
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, side + 8)
	if pad_text:
		var pad := func():
			for state in STATES:
				if not b.has_theme_stylebox(state):
					continue
				var box: StyleBox = b.get_theme_stylebox(state).duplicate()
				box.content_margin_left = maxf(box.content_margin_left, 0.0) + side + GAP
				b.add_theme_stylebox_override(state, box)
		if b.is_inside_tree():
			pad.call()
		else:
			b.tree_entered.connect(pad, CONNECT_ONE_SHOT)
	return chip


## The emblem key a button carries, or &"" (for tests).
static func of(b: Control) -> StringName:
	var chip := b.get_node_or_null(NODE_NAME)
	if chip == null or not (chip is ItemIcon) or (chip as ItemIcon).art().texture == null:
		return &""
	return chip.get_meta(&"emblem", &"")
