extends Control
## A Skill's star chart (see docs/design/skill-design-guide.md): one spoke per
## axis, each scored 0 to MAX, filled as a star. The scores come from
## data/skill_charts.json, written by tools/skill_chart.py.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CHARTS_PATH := "res://data/skill_charts.json"
## Axes in drawing order (clockwise from the top), and their labels.
const AXES := ["dmg", "cast", "rng", "area", "hs", "dur", "disp", "util", "poise"]
const AXIS_LABELS := {"dmg": "Dmg", "cast": "Cast", "rng": "Range", "area": "Area", "hs": "Hitstun",
	"dur": "Duration", "disp": "Push", "util": "Utility", "poise": "Poise"}
const MAX := 10

static var _charts := {}

## Scores by axis key; the axes it doesn't have aren't drawn (Poise is
## Specials only).
var scores := {}:
	set(value):
		scores = value
		queue_redraw()


## A Skill's scores, by its resource path (empty if it has no chart).
static func scores_for(skill: ActionData) -> Dictionary:
	if _charts.is_empty() and FileAccess.file_exists(CHARTS_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(CHARTS_PATH))
		if data is Dictionary:
			_charts = data
	return _charts.get(skill.data_path(), {}) if skill else {}


func _init() -> void:
	custom_minimum_size = Vector2(170, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var axes: Array = AXES.filter(func(a): return scores.has(a))
	if axes.size() < 3:
		return
	var font := get_theme_default_font()
	var font_size := 11
	var center := size / 2
	var radius := minf(size.x / 2 - 44, size.y / 2 - 16)
	var corners := PackedVector2Array()
	var star := PackedVector2Array()
	for i in axes.size():
		var dir := Vector2.UP.rotated(TAU * i / axes.size())
		corners.append(center + dir * radius)
		star.append(center + dir * radius * clampi(int(scores[axes[i]]), 0, MAX) / MAX)
	for ring in [0.5, 1.0]:
		var loop := PackedVector2Array()
		for c in corners:
			loop.append(center + (c - center) * ring)
		loop.append(loop[0])
		draw_polyline(loop, STYLE.stone_light, 1.0)
	for c in corners:
		draw_line(center, c, STYLE.stone_light, 1.0)
	var fill := STYLE.grace
	fill.a = 0.35
	draw_colored_polygon(star, fill)
	var outline := star.duplicate()
	outline.append(star[0])
	draw_polyline(outline, STYLE.grace, 2.0)
	for i in axes.size():
		var dir := Vector2.UP.rotated(TAU * i / axes.size())
		var text: String = "%s %d" % [AXIS_LABELS[axes[i]], int(scores[axes[i]])]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at := center + dir * (radius + 8) + Vector2(-w / 2 + dir.x * w / 2, font_size / 2.0 + dir.y * 4)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, STYLE.bone)
