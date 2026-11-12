class_name QuestIcons
extends RefCounted
## The pictures of a quest (polish round 7, pictures over text): the emblem of
## the stop it sends you to, read from `QuestGuide.spot_of` so the row's icon
## and the courtyard's guide arrow always agree (a dungeon's floors show that
## dungeon's emblem: the Gatekeeper's door, refined), and its reward as chips
## (the gold coin, the Jewels of Power, Chance and Chaos). View only.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

## Each courtyard stop's emblem (art/icons/menu/<key>.png). The Helper, the
## pen, the Herald, the Duel Pit and the Skill book reuse main menu emblems;
## the rest are `stop_*` glyphs in tools/lowpoly/menu_glyphs.py.
const SPOT_EMBLEMS := {
	&"helper": &"tutorial",
	&"pen": &"training",
	&"online": &"online",
	&"duel_pit": &"versus",
	&"book": &"info",
	&"armory": &"stop_armory",
	&"kingdom_bank": &"stop_kingdom_bank",
	&"blacksmith": &"stop_blacksmith",
	&"trainer": &"stop_trainer",
	&"gatekeeper": &"stop_gatekeeper",
	&"arena": &"stop_arena",
	&"open_world": &"stop_open_world",
}

## The reward kinds a quest can pay (QuestBook.Quest: gold, then jewels[0..2]).
const REWARD_KINDS: Array[StringName] = [&"gold", &"jewel_power", &"jewel_chance", &"jewel_chaos"]
## Jewel kinds in QuestBook's order (QuestBook.JEWEL_NAMES).
const JEWELS := [ChestLoot.Jewel.POWER, ChestLoot.Jewel.CHANCE, ChestLoot.Jewel.CHAOS]
## A goal whose progress is in seconds (shown as minutes:seconds).
const SECONDS_KEYS := ["survivors_best_seconds"]
## Goals whose count is better as a bar than as pips (a level, points).
const BAR_GOALS := ["level", "spent", "worn_level", "gear_level", "worn_tier"]
## The most pips a count is drawn as; more is a bar.
const MOST_PIPS := 6


## The emblem of courtyard stop `spot` (null when it has none).
static func spot_texture(spot: StringName) -> Texture2D:
	if not SPOT_EMBLEMS.has(spot):
		return null
	return ItemIcons.menu_texture(SPOT_EMBLEMS[spot])


## The picture of quest `q`: the dungeon's emblem for its floors, else its stop's.
static func texture(q: QuestBook.Quest) -> Texture2D:
	if q == null:
		return null
	if q.goal == "floors":
		var t := ItemIcons.dungeon_texture(StringName(q.key))
		if t != null:
			return t
	return spot_texture(QuestGuide.spot_of(q))


## The reward of `q` as [[kind, amount], ...], gold first.
static func rewards(q: QuestBook.Quest) -> Array:
	var out := []
	if q.gold > 0:
		out.append([&"gold", q.gold])
	for k in mini(q.jewels.size(), 3):
		if q.jewels[k] > 0:
			out.append([REWARD_KINDS[k + 1], q.jewels[k]])
	return out


## The icon of reward kind `kind` (one of REWARD_KINDS; null when unknown).
static func reward_texture(kind: StringName) -> Texture2D:
	if kind == &"gold":
		return ItemIcons.gold_texture()
	var i := REWARD_KINDS.find(kind)
	if i < 1:
		return null
	return ItemIcons.jewel_texture(JEWELS[i - 1])


## What a reward kind is called, for tooltips.
static func reward_name(kind: StringName, n: int) -> String:
	if kind == &"gold":
		return "%d gold" % n
	var i := REWARD_KINDS.find(kind)
	return "%d Jewel%s of %s" % [n, "s" if n > 1 else "", QuestBook.JEWEL_NAMES[i - 1]]


## A row of reward chips: each an icon `size` px and its amount ("x2" for a
## jewel, "150" for gold), the numbers second.
static func reward_row(q: QuestBook.Quest, size := 26, font_size := 16) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r in rewards(q):
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 2)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.tooltip_text = reward_name(r[0], r[1])
		var rect := TextureRect.new()
		rect.texture = reward_texture(r[0])
		rect.custom_minimum_size = Vector2(size, size)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(rect)
		var label := Label.new()
		label.text = str(r[1]) if r[0] == &"gold" else "x%d" % r[1]
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", STYLE.grace_pale if r[0] == &"gold" else STYLE.bone)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(label)
		box.add_child(chip)
	return box


## The reward chips' icon side and number size in a row: bigger on a phone (to-do sweep, 2026-11-12: 34 px
## read as about 18 px on a phone's screen). Proposed.
const CHIP := 26
const CHIP_PHONE := 46
const CHIP_FONT := 16
const CHIP_FONT_PHONE := 24


static func chip_size() -> int:
	return CHIP_PHONE if UiTheme.small_screen() else CHIP


static func chip_font() -> int:
	return CHIP_FONT_PHONE if UiTheme.small_screen() else CHIP_FONT


## (have, need) toward `q`'s goal, have capped at need.
static func progress(sheet: CharacterSheet, q: QuestBook.Quest, ctx: QuestBook.Context) -> Vector2i:
	return Vector2i(mini(QuestBook.value(sheet, q, ctx), q.target), q.target)


## "2 / 5", "3:20 / 5:00" for seconds; "" for a yes or no quest.
static func progress_text(sheet: CharacterSheet, q: QuestBook.Quest, ctx: QuestBook.Context) -> String:
	if QuestBook.progress_text(sheet, q, ctx) == "":
		return ""
	var p := progress(sheet, q, ctx)
	if q.key in SECONDS_KEYS:
		return "%s / %s" % [clock(p.x), clock(p.y)]
	return "%d / %d" % [p.x, p.y]


static func clock(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


## Whether a count reads better as pips than as a bar.
static func as_pips(q: QuestBook.Quest) -> bool:
	return q.target > 1 and q.target <= MOST_PIPS and q.goal not in BAR_GOALS and q.key not in SECONDS_KEYS
