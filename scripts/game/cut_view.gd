class_name CutView
extends RefCounted
## How a gear cut looks in the menus (docs/content/gear-cuts-spec.md, "View"): the play style chip the Skill tree
## screen puts under a capstone (the style's name in the family colour; a cut with no style in
## data/skill_trees.json shows its own name), the two lines as numbers ("Healing +4.0%"), the set bonuses worn and
## the ones a swap gains or loses. Pure helpers, the cards and panels call them; tests read the data.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const TABLE: CutTable = preload("res://data/loot/cut_table.tres")
const LINE_NAMES := {&"damage": "Damage", &"healing": "Healing", &"guard": "Guard", &"threat": "Threat", &"health": "Health",
	&"mana": "Mana", &"haste": "Haste", &"control": "Control", &"summons": "Summons"}


## The cut of `piece` (a LootItem, an ArmorData or null), or null.
static func cut_of(piece) -> CutData:
	return TABLE.of(GearRecut.cut_of(piece))


## The name the chip shows: the play style's name when `data/skill_trees.json` has it, else the cut's own.
static func chip_name(c: CutData) -> String:
	var st := _style(c)
	return str(st.name) if not st.is_empty() else c.display_name


static func _style(c: CutData) -> Dictionary:
	var all: Dictionary = SkillUpgrades.data().get("styles", {})
	for st in all.get(str(c.archetype), []):
		if str(st.id) == str(c.id):
			return st
	return {}


## The chip's colour: the style's place in its class's list picks a family colour (as the Skill tree screen does);
## a cut with no style takes its place among the class's cuts.
static func chip_color(c: CutData) -> Color:
	var i := 0
	var all: Dictionary = SkillUpgrades.data().get("styles", {})
	if all.has(str(c.archetype)):
		for st in all[str(c.archetype)]:
			if str(st.id) == str(c.id):
				break
			i += 1
	else:
		for o in TABLE.of_archetype(c.archetype):
			if o.id == c.id:
				break
			i += 1
	var colors := STYLE.family_colors
	return colors[i % colors.size()] if not colors.is_empty() else STYLE.grace


## "Healing +4.0%" for a line of `hundredths`.
static func line_text(line: StringName, hundredths: int) -> String:
	return "%s +%s%%" % [LINE_NAMES.get(line, str(line)), String.num(hundredths / 100.0, 1)]


## The lines of one piece as [{line, hundredths}] (main, then small; empty for a piece with no cut).
static func piece_lines(piece) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var base = piece.to_instance() if piece is LootItem else piece
	var c := cut_of(base)
	if c == null or not base is ArmorData:
		return out
	out.append({"line": c.main_line, "hundredths": GearCuts.main_hundredths(base)})
	out.append({"line": c.small_line, "hundredths": GearCuts.small_hundredths(base)})
	return out


## "Healing +4.0%, Mana +2.0%" ("" for none).
static func lines_text(piece) -> String:
	return ", ".join(piece_lines(piece).map(func(l): return line_text(l.line, l.hundredths)))


## One small label: the chip (a coloured style name). Null for a piece with no cut.
static func chip(piece, font_size := 14) -> Control:
	var c := cut_of(piece)
	if c == null:
		return null
	var l := Label.new()
	l.name = "CutChip"
	l.text = chip_name(c)
	l.set_meta(&"cut", c.id)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", chip_color(c))
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.tooltip_text = "%s cut: %s" % [chip_name(c), lines_text(piece)]
	return l


## Puts the chip and the two lines of `piece` in `box` after what is there (a cut row from before is removed).
static func fill(box: Container, piece, font_size := 16) -> void:
	for child in box.get_children():
		if child.name == "CutChip" or child.name == "CutLines":
			box.remove_child(child)
			child.queue_free()
	var c := chip(piece, font_size)
	if c == null:
		return
	box.add_child(c)
	var l := Label.new()
	l.name = "CutLines"
	l.text = lines_text(piece)
	l.add_theme_font_size_override("font_size", font_size - 2)
	l.add_theme_color_override("font_color", STYLE.grace_pale)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)


# --- Set bonuses ---

## The set bonuses that are on for `pieces` (ArmorData worn): [{cut (CutData), need (2 or 4), count, text}], in table order.
static func active_bonuses(pieces: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in TABLE.cuts:
		var n := GearCuts.count(pieces, c.id)
		if n >= 2 and c.two_text() != "":
			out.append({"cut": c, "need": 2, "count": n, "text": c.two_text()})
		if n >= 4 and c.four_text() != "":
			out.append({"cut": c, "need": 4, "count": n, "text": c.four_text()})
	return out


static func _key(b: Dictionary) -> String:
	return "%s:%d" % [b.cut.id, b.need]


## What changes from wearing `before` to wearing `after` (both ArmorData lists): [{cut, need, text, gained}].
static func bonus_changes(before: Array, after: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var was := {}
	for b in active_bonuses(before):
		was[_key(b)] = b
	var now := {}
	for b in active_bonuses(after):
		now[_key(b)] = b
		if not was.has(_key(b)):
			out.append({"cut": b.cut, "need": b.need, "text": b.text, "gained": true})
	for k in was:
		if not now.has(k):
			var b: Dictionary = was[k]
			out.append({"cut": b.cut, "need": b.need, "text": b.text, "gained": false})
	return out


## "Shepherd 2: Specials that heal cost 10% less Mana."
static func bonus_text(b: Dictionary) -> String:
	return "%s %d: %s" % [chip_name(b.cut), b.need, b.text]


## The line totals worn on `pieces`: [{line, hundredths}] for the lines that are not nothing, in GearCuts.LINES order.
static func totals(pieces: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line in GearCuts.LINES:
		var v := GearCuts.line_total(pieces, line)
		if v != 0:
			out.append({"line": line, "hundredths": v})
	return out
