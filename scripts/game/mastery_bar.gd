class_name MasteryBar
extends Control
## A weapon's mastery at the Weapon Master (2026-11-12): a bar in ink and gold
## with a pip for each rank. The bar fills evenly from pip to pip (each rank
## takes the same width, whatever its points), an earned pip is a gold diamond
## and one still to earn a dim diamond. View only.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var points := 0
var ranks: Array[int] = []
var rank := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func setup(p: int, rank_points: Array[int], r: int) -> void:
	points = p
	ranks = rank_points
	rank = r
	queue_redraw()


## The share of the bar filled, 0 to 1: whole ranks plus the way to the next.
func fill() -> float:
	if ranks.is_empty():
		return 0.0
	if rank >= ranks.size():
		return 1.0
	var low := ranks[rank - 1] if rank > 0 else 0
	var part := float(points - low) / maxf(float(ranks[rank] - low), 1.0)
	return (float(rank) + clampf(part, 0.0, 1.0)) / float(ranks.size())


func _draw() -> void:
	var h := size.y
	var pip := h * 0.42
	var bar := Rect2(Vector2(0, h * 0.3), Vector2(size.x - pip, h * 0.4))
	draw_rect(bar.grow(2), STYLE.ink)
	draw_rect(bar, STYLE.stone_dark)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill(), bar.size.y)), STYLE.grace_dark)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill(), bar.size.y * 0.35)), Color(STYLE.grace, 0.6))
	draw_rect(bar.grow(2), STYLE.grace_dark, false, 1.0)
	for k in ranks.size():
		var c := Vector2(bar.position.x + bar.size.x * float(k + 1) / ranks.size(), h * 0.5)
		var earned := k < rank
		var d := PackedVector2Array([c + Vector2(0, -pip), c + Vector2(pip, 0), c + Vector2(0, pip), c + Vector2(-pip, 0)])
		draw_colored_polygon(d, STYLE.grace if earned else STYLE.stone_light)
		d.append(d[0])
		draw_polyline(d, STYLE.ink, 2.0)
		var font := get_theme_default_font()
		var px := int(pip * 0.95)
		var label := str(k + 1)
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, c + Vector2(-w / 2.0, px * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			STYLE.ink if earned else STYLE.lock_color)
