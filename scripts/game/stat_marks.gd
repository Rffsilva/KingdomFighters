class_name StatMarks
extends RefCounted
## The one look of the four combat stats and Speed in every menu (2026-11-02):
## an icon and a color each (Strength orange, Intelligence blue, Dexterity green,
## Spirit violet, Speed cyan), and the requirement chips a Skill card, a gear
## tile or a gem shows. A requirement the character meets reads in the normal
## text color; one it misses is red, with what the character has ("Str 7/12").
## View only: no menu may print "Str 12" on its own any more, it calls `row`.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const KEYS: Array[StringName] = [&"strength", &"intelligence", &"dexterity", &"spirit", &"speed"]
const SHORT := {&"strength": "Str", &"intelligence": "Int", &"dexterity": "Dex", &"spirit": "Spirit", &"speed": "Spd"}
const NAMES := {&"strength": "Strength", &"intelligence": "Intelligence", &"dexterity": "Dexterity",
	&"spirit": "Spirit", &"speed": "Speed"}
## The mark files (art/icons/skills/marks/); Dexterity's is still named after the
## old Precision and Speed's after the old Dexterity.
const FILES := {&"strength": "stat_str", &"intelligence": "stat_int", &"dexterity": "stat_pre",
	&"spirit": "stat_spi", &"speed": "stat_dex"}
const COLORS := {&"strength": Color("e8803c"), &"intelligence": Color("5fa3e8"), &"dexterity": Color("6cc070"),
	&"spirit": Color("d58be8"), &"speed": Color("4fd6d0")}
const MARK_DIR := "res://art/icons/skills/marks/"
const MISSING := Color("ff5a4d")
const ICON_SIZE := 20

static var _icons := {}


static func color(stat: StringName) -> Color:
	return COLORS.get(stat, Color.WHITE)


## The stat's icon, tinted with its color (a white silhouette of the mark
## shaded by the mark's own greys).
static func icon(stat: StringName) -> Texture2D:
	if _icons.has(stat):
		return _icons[stat]
	var tex: Texture2D = null
	var path: String = MARK_DIR + str(FILES.get(stat, "")) + ".png"
	if FILES.has(stat) and ResourceLoader.exists(path):
		var img: Image = (load(path) as Texture2D).get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var tint := color(stat)
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.a > 0.0:
					var lum := clampf((p.r + p.g + p.b) / 3.0 * 1.6, 0.35, 1.0)
					img.set_pixel(x, y, Color(tint.r * lum, tint.g * lum, tint.b * lum, p.a))
		img.resize(48, 48, Image.INTERPOLATE_LANCZOS)
		tex = ImageTexture.create_from_image(img)
	_icons[stat] = tex
	return tex


## What an item needs, as [stat key, points] pairs: a Skill (ActionData), a
## weapon (WeaponData; `in_off_hand` for its off hand cost) or an armor piece.
static func requirements_of(item, in_off_hand := false) -> Array:
	var out := []
	if item is ActionData:
		for pair in [[&"strength", item.requires_strength], [&"intelligence", item.requires_intelligence],
				[&"dexterity", item.requires_dexterity], [&"spirit", item.requires_spirit],
				[&"speed", item.requires_speed]]:
			if pair[1] > 0:
				out.append(pair)
	elif item is WeaponData:
		for key in item.required_stats():
			out.append([key, item.requirement_in(in_off_hand)])
	elif item is ArmorData:
		for key in item.required_stats():
			out.append([key, item.requirement])
	return out


## Whether `stats` has every point of `reqs`.
static func met(reqs: Array, stats: FighterStats) -> bool:
	for pair in reqs:
		if stats != null and int(stats.get(pair[0])) < pair[1]:
			return false
	return true


## The points of `reqs` that `stats` lacks, in all.
static func missing_points(reqs: Array, stats: FighterStats) -> int:
	var total := 0
	if stats == null:
		return 0
	for pair in reqs:
		total += maxi(0, pair[1] - int(stats.get(pair[0])))
	return total


## One chip: the stat's icon and "Str 12" (red "Str 7/12" when `stats` has 7).
## `forced_met` is for a Skill the character carries whatever its stats.
static func chip(stat: StringName, points: int, stats: FighterStats = null, font_size := 15, forced_met := false) -> HBoxContainer:
	var have := int(stats.get(stat)) if stats != null else points
	var ok := forced_met or have >= points
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_meta(&"stat", stat)
	box.set_meta(&"met", ok)
	var tex := icon(stat)
	if tex != null:
		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(rect)
	var label := Label.new()
	label.text = "%s %d" % [SHORT[stat], points] if ok else "%s %d/%d" % [SHORT[stat], have, points]
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", STYLE.grace_pale if ok else MISSING)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	box.tooltip_text = "%s %d%s" % [NAMES[stat], points, "" if ok else " (you have %d)" % have]
	return box


## The chips of `reqs` as BBCode for a RichTextLabel (the Glossary): each stat's
## mark in its color and "Str 90" after it, "Needs" first; "" when there are none.
static func bbcode(reqs: Array, font_size := 18) -> String:
	if reqs.is_empty():
		return ""
	var out := "[color=#%s]Needs[/color]" % STYLE.staggered.to_html(false)
	for pair in reqs:
		var tint := color(pair[0]).to_html(false)
		out += " [img=%d color=#%s]%s%s.png[/img][color=#%s]%s %d[/color]" % [font_size, tint, MARK_DIR, FILES[pair[0]], tint, SHORT[pair[0]], pair[1]]
	return out


## A row of chips for `reqs`; "No requirements" (dim) when there are none.
## `hide_empty` leaves the row blank instead.
static func row(reqs: Array, stats: FighterStats = null, font_size := 15, forced_met := false) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(box, reqs, stats, font_size, forced_met)
	return box


## Puts the chips of `reqs` in `box` (cleared first).
static func fill(box: Container, reqs: Array, stats: FighterStats = null, font_size := 15, forced_met := false) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	if not reqs.is_empty():
		var lead := Label.new()
		lead.text = "Needs"
		lead.add_theme_font_size_override("font_size", font_size)
		lead.add_theme_color_override("font_color", STYLE.staggered)
		lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(lead)
	for pair in reqs:
		box.add_child(chip(pair[0], pair[1], stats, font_size, forced_met))


## The icon of the stat at `index` of CharacterSheet.STAT_NAMES (Strength,
## Intelligence, Dexterity, Spirit, Speed), a Control to put in front of its
## name; null for Carry Weight and Health.
static func icon_rect(index: int, size := ICON_SIZE) -> TextureRect:
	if index < 0 or index >= KEYS.size() or icon(KEYS[index]) == null:
		return null
	var rect := TextureRect.new()
	rect.texture = icon(KEYS[index])
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## A stat's name with its icon in front and its color on the text, `width` wide.
static func named(index: int, text: String, width := 220.0) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(width, 0)
	var rect := icon_rect(index)
	if rect:
		box.add_child(rect)
	else:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(ICON_SIZE, 0)
		box.add_child(gap)
	var label := Label.new()
	label.text = text
	if index >= 0 and index < KEYS.size():
		label.add_theme_color_override("font_color", color(KEYS[index]).lerp(Color.WHITE, 0.35))
	box.add_child(label)
	return box
