class_name CompareCard
extends VBoxContainer
## The one card for the focused piece of gear (docs: the NPC menus spec, "The shared look"), used by the
## Armory, the Gambler's prize and the Kingdom Bank. Top to bottom: the icon, the name in its rarity colour,
## tier and level, a short type line; one number row per number that matters (`worn -> new`, a green up
## mark when better, a red down mark when worse, a dim "=" when equal; lower Weight is better); the
## requirement chips (stat icon, have / need, a tick or a cross); the attributes as AttributeChips; and one
## state line ("Worn", "A: wear", or the lock reason in red). No scrolling text. View only.
## Tests read `rows()` and `chips()`.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const ICON_SIDE := 64
const ROW_FONT := 16
const WEIGHT_LABEL := "Weight carried"

var _icon: ItemIcon
var _name: Label
var _sub: Label
var _type: Label
var _cut_row: HBoxContainer
var _rows_box: VBoxContainer
var _bonus_box: VBoxContainer
var _sentence: Label
var _bonuses: Array[Dictionary] = []
var _chips_box: HFlowContainer
var _attrs: HFlowContainer
var _state: Label
var _rows: Array[Dictionary] = []
var _chips: Array[Dictionary] = []


func _init() -> void:
	name = "CompareCard"
	add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	add_child(head)
	_icon = ItemIcon.new()
	_icon.custom_minimum_size = Vector2(ICON_SIDE, ICON_SIDE)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	_name = Label.new()
	_name.theme_type_variation = &"TitleLabel"
	_name.add_theme_font_size_override("font_size", 20)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_name)
	_sub = Label.new()
	_sub.add_theme_color_override("font_color", STYLE.grace_pale)
	words.add_child(_sub)
	_type = Label.new()
	_type.add_theme_font_size_override("font_size", 14)
	_type.add_theme_color_override("font_color", STYLE.staggered)
	words.add_child(_type)
	_cut_row = HBoxContainer.new()
	_cut_row.name = "CutRow"
	words.add_child(_cut_row)
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 2)
	add_child(_rows_box)
	_sentence = Label.new()
	_sentence.name = "SpellPowerSentence"
	_sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sentence.add_theme_font_size_override("font_size", 14)
	_sentence.add_theme_color_override("font_color", STYLE.grace_pale)
	_sentence.visible = false
	add_child(_sentence)
	_bonus_box = VBoxContainer.new()
	_bonus_box.name = "SetBonuses"
	add_child(_bonus_box)
	_chips_box = HFlowContainer.new()
	_chips_box.add_theme_constant_override("h_separation", 12)
	_chips_box.add_theme_constant_override("v_separation", 2)
	add_child(_chips_box)
	_attrs = AttributeChips.row()
	add_child(_attrs)
	_state = Label.new()
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_state)


## A smaller icon, for the Blacksmith's tight column.
func set_compact() -> void:
	_icon.custom_minimum_size = Vector2(48, 48)


## The number rows as shown: {key, label, old, new, old_value, new_value, delta, better (1, -1, 0), plain}.
func rows() -> Array[Dictionary]:
	return _rows


## The requirement chips as shown: {stat, have, need, met}.
func chips() -> Array[Dictionary]:
	return _chips


## The set bonuses the swap gains or loses, as shown: {cut, need, text, gained}.
func bonus_changes() -> Array[Dictionary]:
	return _bonuses


## The play style chip's text ("" when the piece has no cut).
func cut_chip_text() -> String:
	var chip := _cut_row.get_node_or_null("CutChip")
	return chip.text if chip != null else ""


## The plain Spell power sentence under a weapon's numbers ("" when it has none).
func sentence_text() -> String:
	return _sentence.text if _sentence.visible else ""


## The state line's text.
func state_text() -> String:
	return _state.text


## Whether the state line is red.
func state_is_bad() -> bool:
	return _state.get_theme_color("font_color") == STYLE.health


## The piece shown, set against `worn` (null: the slot is bare). `now_stats` is the character as it is,
## `preview_stats` the character with `item` worn instead of `worn` (the totals). Showing the worn piece
## itself gives plain numbers, no marks.
func show_gear(item, worn, now_stats: FighterStats, preview_stats: FighterStats, state := "", state_bad := false,
		rules: StatRules = null, full := true) -> void:
	var piece = _instance(item)
	var old = _instance(worn)
	_head(piece)
	var r := rules if rules != null else (CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new())
	var same: bool = piece != null and old != null and (piece == old or item == worn)
	_fill_rows(piece, _versus(same, old), now_stats, preview_stats, r, full)
	_fill_bonuses(piece, same or not full, now_stats, preview_stats)
	_fill_chips(piece, now_stats if full else null, full)
	_foot(item, state, state_bad)


## `full` false is the Blacksmith's version: only the piece's own numbers (no weight, health or
## requirement rows), `item` the piece one upgrade level up and `worn` the piece as it is.
## The piece shown on its own: plain numbers (the Gambler's prize, a bank tile with nothing to set it against).
func show_plain(item, stats: FighterStats = null, state := "", state_bad := false, rules: StatRules = null) -> void:
	var piece = _instance(item)
	_head(piece)
	var r := rules if rules != null else (CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new())
	_fill_rows(piece, null, stats, stats, r)
	_fill_bonuses(piece, true, null, null)
	_fill_chips(piece, stats)
	_foot(item, state, state_bad)


## Empties the card (nothing focused).
func clear() -> void:
	_rows.clear()
	_chips.clear()
	_clear(_rows_box)
	_clear(_chips_box)
	_clear(_bonus_box)
	_bonuses.clear()
	_sentence.visible = false
	_sentence.text = ""
	_clear(_cut_row)
	_clear(_attrs)
	_icon.set_empty(0)
	_name.text = ""
	_sub.text = ""
	_type.text = ""
	_state.text = ""


## `old` when it is another piece, else the marker `false` (plain numbers).
static func _versus(same: bool, old):
	return null if same else (old if old != null else &"bare")


## The piece as a wearable copy (a LootItem becomes its instance).
static func _instance(item):
	if item is LootItem:
		return item.to_instance()
	return item


func _head(piece) -> void:
	_clear(_chips_box)
	_clear(_cut_row)
	if piece is ArmorData:
		var chip := CutView.chip(piece, 14)
		if chip != null:
			_cut_row.add_child(chip)
	if piece == null:
		_icon.set_empty(0)
		_name.text = "Empty"
		_name.add_theme_color_override("font_color", STYLE.bone)
		_sub.text = ""
		_type.text = "Nothing worn"
		return
	_icon.set_item(piece)
	_name.text = piece.display_name
	_name.add_theme_color_override("font_color", STYLE.rarity_color(piece.rarity) if piece.rarity > 0 else STYLE.bone)
	var tier := "Tier %d" % piece.tier if piece.tier > 0 else ""
	var plus := "+%d" % piece.gear_level if piece.gear_level > 0 else ""
	_sub.text = ", ".join(([tier, plus] as Array).filter(func(s): return s != ""))
	_type.text = type_line(piece)


## At most 5 words: "Melee, two-handed", "Plate chest".
static func type_line(piece) -> String:
	if piece is WeaponData:
		return "%s%s" % [piece.types_text(), ", two-handed" if piece.two_handed else ", shield: hold Y blocks" if piece.blocks() else ""]
	if piece is ArmorData:
		return "%s %s" % [ArmorData.type_name(piece.armor_type), ["helm", "gloves", "chest", "pants"][clampi(piece.slot, 0, 3)]]
	return ""


func _foot(source, state: String, state_bad: bool) -> void:
	AttributeChips.fill_piece(_attrs, source, 16) if source != null else AttributeChips.fill(_attrs, [])
	_state.text = state
	_state.visible = state != ""
	_state.add_theme_color_override("font_color", STYLE.health if state_bad else STYLE.grace_pale)


# --- Number rows ---

## `old` null: plain numbers; &"bare": the slot is empty (everything counts from 0).
func _fill_rows(piece, old, now_stats: FighterStats, preview: FighterStats, rules: StatRules, full := true) -> void:
	_rows.clear()
	_clear(_rows_box)
	_sentence.visible = false
	_sentence.text = ""
	if piece == null:
		return
	var plain: bool = old == null
	var bare: bool = old is StringName
	var was = null if bare else old
	var s: FighterStats = now_stats if now_stats != null else FighterStats.new()
	var after: FighterStats = preview if preview != null else s
	if piece is WeaponData:
		var now_hits := _hits(piece, s, rules)
		var was_hits := _hits(was, s, rules) if was is WeaponData else [0, 0, 0, 0]
		_row("combo", "Combo", was_hits[0] + was_hits[1] + was_hits[2], now_hits[0] + now_hits[1] + now_hits[2], plain)
		_row("unique", "Unique", was_hits[3], now_hits[3], plain)
		var was_weapon: WeaponData = was if was is WeaponData else null
		var power_was := was_weapon.spell_power if was_weapon else 0
		if piece.spell_power > 0 or power_was > 0:
			_row("spell_power", "Spell power", power_was, piece.spell_power, plain)
		if piece.spell_power > 0:
			_sentence.text = WeaponReadout.spell_power_text(piece, rules)
			_sentence.visible = true
		var weight_was := was_weapon.weight if was_weapon else 0
		if full and (piece.weight > 0 or weight_was > 0):
			_row("weight", "Weight", weight_was, piece.weight, plain, true)
			if not plain:
				_total_weight_row(s, rules, weight_was, piece.weight)
	elif piece is ArmorData:
		var was_armor: ArmorData = was if was is ArmorData else null
		_row("defense", "Defense", _worth(was_armor, was_armor.defense if was_armor else 0, s, rules), _worth(piece, piece.defense, s, rules), plain)
		var barrier_now := _worth(piece, piece.barrier, s, rules)
		var barrier_was := _worth(was_armor, was_armor.barrier if was_armor else 0, s, rules)
		if barrier_now > 0 or barrier_was > 0:
			_row("barrier", "Barrier", barrier_was, barrier_now, plain)
		_cut_rows(piece, was_armor, plain)
		if full:
			_row("weight", "Weight", was_armor.weight if was_armor else 0, piece.weight, plain, true)
		if not plain and full:
			_total_weight_row(s, rules, was_armor.weight if was_armor else 0, piece.weight)
	if full and not plain and preview != null and now_stats != null:
		var hp_now := rules.max_health(now_stats)
		var hp_after := rules.max_health(after)
		if hp_now != hp_after:
			_row("health", "Health", hp_now, hp_after, false)


## The "Weight carried x of y" row: what the fighter carries now (armor and weapon) against with the piece.
func _total_weight_row(s: FighterStats, rules: StatRules, was_weight: int, new_weight: int) -> void:
	var capacity := rules.carry_capacity(s)
	var total := s.equip_weight()
	var with_it := total - was_weight + new_weight
	_row("total_weight", WEIGHT_LABEL, total, with_it, false, true, "%d of %d" % [with_it, capacity], with_it > capacity)


## One row per cut line either piece gives: `piece`'s against `was`'s (hundredths of a percent, shown as percent).
func _cut_rows(piece: ArmorData, was: ArmorData, plain: bool) -> void:
	var lines := {}
	for p in [piece, was]:
		for l in CutView.piece_lines(p):
			lines[l.line] = true
	for line in GearCuts.LINES:
		if not lines.has(line):
			continue
		var a := GearCuts.piece_line(was, line) if was != null else 0
		var b := GearCuts.piece_line(piece, line)
		_row("cut_%s" % line, CutView.LINE_NAMES[line], a, b, plain, false, "+%s" % _pct(b) if b > 0 else "0%", false, "+%s" % _pct(a) if a > 0 else "0%", true)


static func _pct(hundredths: int) -> String:
	return "%s%%" % String.num(hundredths / 100.0, 1)


## The set bonuses `piece` gains or loses against what is worn (nothing for the worn piece itself or a plain card).
func _fill_bonuses(piece, none: bool, now_stats: FighterStats, preview: FighterStats) -> void:
	_bonuses.clear()
	_clear(_bonus_box)
	if none or not piece is ArmorData or now_stats == null or preview == null:
		return
	_bonuses = CutView.bonus_changes(now_stats.active_armor(), preview.active_armor())
	for b in _bonuses:
		var l := Label.new()
		l.name = "Bonus_%s_%d" % [b.cut.id, b.need]
		l.text = "%s %s" % ["Gains" if b.gained else "Loses", CutView.bonus_text(b)]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", STYLE.stamina if b.gained else STYLE.health)
		_bonus_box.add_child(l)


## Piece `p`'s value of one of its stats for a wearer `s`.
static func _worth(p: ArmorData, value: int, s: FighterStats, rules: StatRules) -> int:
	return p.scaled(value, s, rules) if p != null else 0


static func _hits(w: WeaponData, s: FighterStats, rules: StatRules) -> Array:
	return WeaponReadout.attack_damage_list(w, s, rules)


## Adds one row (and its view). `lower_better`: a smaller number is the better one.
func _row(key: String, label: String, old_value: int, new_value: int, plain: bool, lower_better := false,
		new_text := "", over := false, old_text := "", hundredths := false) -> Dictionary:
	var d := new_value - old_value
	var better := 0 if d == 0 or plain else (1 if (d > 0) != lower_better else -1)
	var row := {"key": key, "label": label, "old": old_text if old_text != "" else str(old_value), "new": new_text if new_text != "" else str(new_value), "old_value": old_value,
		"new_value": new_value, "delta": d, "better": better, "plain": plain, "over": over,
		"delta_text": (("%s%s" % ["+" if d > 0 else "-", _pct(absi(d))]) if hundredths else ("%s%d" % ["+" if d > 0 else "-", absi(d)])) if d != 0 else ""}
	_rows.append(row)
	_rows_box.add_child(_row_view(row))
	return row


func _row_view(row: Dictionary) -> Control:
	var box := HBoxContainer.new()
	box.name = "Row_%s" % row.key
	box.add_theme_constant_override("separation", 6)
	box.set_meta(&"key", row.key)
	box.set_meta(&"better", row.better)
	var label := _label(row.label, STYLE.bone)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(label)
	if row.plain:
		box.add_child(_label(row.new, STYLE.grace_pale))
		return box
	box.add_child(_label(row.old, STYLE.staggered))
	var arrow := Mark.new(Mark.Kind.RIGHT, STYLE.staggered)
	box.add_child(arrow)
	var tint: Color = STYLE.health if row.over else STYLE.grace_pale
	box.add_child(_label(row.new, tint))
	var delta := HBoxContainer.new()
	delta.add_theme_constant_override("separation", 2)
	delta.custom_minimum_size.x = 64
	box.add_child(delta)
	if row.better == 0:
		delta.add_child(_label("=", STYLE.staggered))
	else:
		var colour: Color = STYLE.stamina if row.better > 0 else STYLE.health
		delta.add_child(Mark.new(Mark.Kind.UP if row.delta > 0 else Mark.Kind.DOWN, colour))
		delta.add_child(_label(row.delta_text, colour))
	return box


func _label(text: String, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", ROW_FONT)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# --- Requirement chips ---

func _fill_chips(piece, stats: FighterStats, full := true) -> void:
	_chips.clear()
	_clear(_chips_box)
	if piece == null or not full:
		return
	for pair in StatMarks.requirements_of(piece):
		var have: int = int(stats.get(pair[0])) if stats != null else pair[1]
		var met: bool = have >= pair[1]
		_chips.append({"stat": pair[0], "have": have, "need": pair[1], "met": met})
		_chips_box.add_child(_chip(pair[0], have, pair[1], met))


## Stat icon, "have / need" and a tick (green) or a cross (red).
func _chip(stat: StringName, have: int, need: int, met: bool) -> Control:
	var box := HBoxContainer.new()
	box.name = "Chip_%s" % stat
	box.add_theme_constant_override("separation", 4)
	box.set_meta(&"stat", stat)
	box.set_meta(&"met", met)
	box.tooltip_text = "%s %d (you have %d)" % [StatMarks.NAMES[stat], need, have]
	var tex := StatMarks.icon(stat)
	if tex != null:
		var rect := TextureRect.new()
		rect.texture = tex
		rect.custom_minimum_size = Vector2(StatMarks.ICON_SIZE, StatMarks.ICON_SIZE)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(rect)
	var colour: Color = STYLE.stamina if met else STYLE.health
	box.add_child(_label("%d / %d" % [have, need], colour))
	box.add_child(Mark.new(Mark.Kind.TICK if met else Mark.Kind.CROSS, colour))
	return box


static func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## A small drawn mark (arrows, tick, cross): no glyph fonts needed, colours from the caller.
class Mark extends Control:
	enum Kind { UP, DOWN, RIGHT, TICK, CROSS }
	var kind: Kind
	var tint: Color

	func _init(k: Kind, colour: Color) -> void:
		kind = k
		tint = colour
		custom_minimum_size = Vector2(14, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var o := (size - Vector2(s, s)) * 0.5
		match kind:
			Kind.UP:
				draw_colored_polygon(PackedVector2Array([o + Vector2(s * 0.5, s * 0.1), o + Vector2(s * 0.95, s * 0.85), o + Vector2(s * 0.05, s * 0.85)]), tint)
			Kind.DOWN:
				draw_colored_polygon(PackedVector2Array([o + Vector2(s * 0.5, s * 0.9), o + Vector2(s * 0.95, s * 0.15), o + Vector2(s * 0.05, s * 0.15)]), tint)
			Kind.RIGHT:
				draw_polyline(PackedVector2Array([o + Vector2(s * 0.1, s * 0.5), o + Vector2(s * 0.85, s * 0.5)]), tint, 2.0)
				draw_polyline(PackedVector2Array([o + Vector2(s * 0.55, s * 0.2), o + Vector2(s * 0.9, s * 0.5), o + Vector2(s * 0.55, s * 0.8)]), tint, 2.0)
			Kind.TICK:
				draw_polyline(PackedVector2Array([o + Vector2(s * 0.1, s * 0.55), o + Vector2(s * 0.38, s * 0.85), o + Vector2(s * 0.9, s * 0.2)]), tint, 2.5)
			Kind.CROSS:
				draw_line(o + Vector2(s * 0.15, s * 0.15), o + Vector2(s * 0.85, s * 0.85), tint, 2.5)
				draw_line(o + Vector2(s * 0.85, s * 0.15), o + Vector2(s * 0.15, s * 0.85), tint, 2.5)
