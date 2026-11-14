class_name YardBadge
extends HBoxContainer
## A courtyard building's level and perk as a small badge: the building's picture, "Lv 3" and one number (docs/design/
## castle-management.md, section 4). The Courtyard page's tiles and each stop's menu header use it, and the picture and the
## perk text come from here so they say the same thing. Colours come from the ArtStyle.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
## The existing pictures that stand for the buildings (no new art): the stops' own emblems and item icons.
const ICONS := {
	&"forge": "res://art/icons/menu/stop_blacksmith.png",
	&"vault": "res://art/icons/menu/stop_kingdom_bank.png",
	&"training_yard": "res://art/icons/menu/stop_trainer.png",
	&"school_of_arms": "res://art/icons/menu/stop_school_of_arms.png",
	&"library": "res://art/icons/menu/info.png",
	&"dice_table": "res://art/icons/loot/jewel_chance.png",
}
const ICON_SIZE := 30

var building: StringName = &""
var level := 1
var _icon: TextureRect
var _label: Label


static func icon(id: StringName) -> Texture2D:
	var path: String = ICONS.get(id, "")
	return load(path) if path != "" and ResourceLoader.exists(path) else null


## The perk at `level` as one number with its sign: "-15%", "+30 slots", "+7.5% XP", "+10%".
static func perk_text(id: StringName, at_level: int, castle: CastleConfig = CASTLE) -> String:
	var tenths := (clampi(at_level, 1, CastleConfig.MAX_YARD_LEVEL) - 1) * castle.yard_perk_per_level(id)
	match str(id):
		"vault":
			return "+%d slots" % tenths
		"forge", "dice_table":
			return "-%d%%" % (tenths / 10)
		"training_yard":
			return "+%d.%d%% XP" % [tenths / 10, tenths % 10]
	return "+%d%%" % (tenths / 10)


## What the perk is about, a word or two (a tooltip).
static func perk_word(id: StringName) -> String:
	match str(id):
		"forge": return "upgrade gold"
		"vault": return "Bank room"
		"training_yard": return "XP under level 30"
		"school_of_arms": return "weapon mastery"
		"library": return "Skill quest progress"
		"dice_table": return "the Gambler's price"
	return ""


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", STYLE.grace)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


## Shows building `id` at `at_level`.
func show_building(id: StringName, at_level: int) -> void:
	building = id
	level = clampi(at_level, 1, CastleConfig.MAX_YARD_LEVEL)
	_icon.texture = icon(id)
	_label.text = "Lv %d  %s" % [level, perk_text(id, level)] if level > 1 else "Lv 1"
	tooltip_text = "%s, level %d of %d: %s %s" % [CASTLE.yard_name(id), level, CastleConfig.MAX_YARD_LEVEL, perk_text(id, level), perk_word(id)]
	visible = icon(id) != null
