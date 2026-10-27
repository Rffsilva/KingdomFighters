class_name OddsGauge
extends Control
## The Celestial Blacksmith's chance of a upgrade level, drawn as a bar: the success
## share in gold on the left with its percent, the failure share in red on the
## right, and the failure's outcome at the red end (a short mark: it stays, it
## goes back down, or the piece is destroyed). Display only.

enum Fail { STAYS, DROPS, DESTROYED }

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var percent := 100
var fail := Fail.STAYS
## The level a failure goes back to (shown for DROPS).
var back_to := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(320, 34)


## Shows a `percent` chance whose failure is `outcome` (going back to `level`).
func set_odds(chance: int, outcome: Fail, level := 0) -> void:
	percent = clampi(chance, 0, 100)
	fail = outcome
	back_to = level
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var bar := Rect2(Vector2.ZERO, Vector2(size.x - size.y - 8.0, size.y))
	draw_rect(bar.grow(2.0), STYLE.ink)
	var win_w := bar.size.x * percent / 100.0
	if percent > 0:
		draw_rect(Rect2(bar.position, Vector2(win_w, bar.size.y)), STYLE.grace.darkened(0.15))
		draw_rect(Rect2(bar.position, Vector2(win_w, bar.size.y * 0.4)), STYLE.grace.lightened(0.1))
	if percent < 100:
		draw_rect(Rect2(bar.position + Vector2(win_w, 0.0), Vector2(bar.size.x - win_w, bar.size.y)), STYLE.health.darkened(0.3))
	var px := int(size.y * 0.55)
	var text := "%d%%" % percent
	var at := Vector2(8.0, (size.y + px * 0.7) / 2.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, STYLE.ink)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, STYLE.grace_pale)
	_draw_outcome(Rect2(Vector2(size.x - size.y, 0.0), Vector2(size.y, size.y)))


## The failure's mark in a square: "=" it stays, an arrow down with its level
## it goes back, a skull-like cross it is destroyed.
func _draw_outcome(box: Rect2) -> void:
	var c := box.get_center()
	var r := box.size.x * 0.28
	draw_rect(box, STYLE.ink)
	draw_rect(box.grow(-1.5), STYLE.health.darkened(0.55))
	match fail:
		Fail.STAYS:
			draw_line(c + Vector2(-r, -r * 0.4), c + Vector2(r, -r * 0.4), STYLE.bone, 3.0)
			draw_line(c + Vector2(-r, r * 0.4), c + Vector2(r, r * 0.4), STYLE.bone, 3.0)
		Fail.DROPS:
			var arrow := PackedVector2Array([c + Vector2(-r, -r * 0.2), c + Vector2(r, -r * 0.2), c + Vector2(0, r * 1.1)])
			draw_colored_polygon(arrow, STYLE.bone)
			draw_line(c + Vector2(0, -r * 1.1), c + Vector2(0, -r * 0.2), STYLE.bone, 4.0)
		Fail.DESTROYED:
			draw_line(c + Vector2(-r, -r), c + Vector2(r, r), STYLE.health.lightened(0.3), 4.0)
			draw_line(c + Vector2(r, -r), c + Vector2(-r, r), STYLE.health.lightened(0.3), 4.0)
