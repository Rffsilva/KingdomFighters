class_name ArchetypeBadge
extends Control
## An archetype's badge that reads at a glance even small (to-do sweep 2026-11-12: the weapon icon alone was thin
## at 26 px on a Versus character tile): an ink disc ringed in the archetype's stat colour (both colours, half and
## half, for a hybrid: StatMarks.COLORS), its icon weapon inside. View only.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## The ring's width as a share of the side, and how much of the disc the art fills.
const RING_SHARE := 0.12
const ART_SHARE := 0.78

var archetype: ArchetypeData:
	set(value):
		archetype = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The archetype's stats by weight: its main stat first, then a hybrid's second (StatMarks keys).
static func stats_of(a: ArchetypeData) -> Array[StringName]:
	var order: Array[StringName] = []
	if a == null:
		return order
	var pairs := []
	for k in mini(a.starting_stats.size(), StatMarks.KEYS.size()):
		if a.starting_stats[k] > 0:
			pairs.append([a.starting_stats[k], k])
	pairs.sort_custom(func(x, y): return x[0] > y[0] or (x[0] == y[0] and x[1] < y[1]))
	for p in pairs:
		order.append(StatMarks.KEYS[p[1]])
	return order


func _draw() -> void:
	if archetype == null:
		return
	var side := minf(size.x, size.y)
	var c := size / 2.0
	var r := side / 2.0
	var ring := maxf(2.0, side * RING_SHARE)
	draw_circle(c, r, STYLE.ink)
	var stats := stats_of(archetype)
	var colors: Array[Color] = []
	for s in stats.slice(0, 2):
		colors.append(StatMarks.color(s))
	if colors.is_empty():
		colors.append(STYLE.grace)
	var width := ring
	if colors.size() == 1:
		draw_arc(c, r - width / 2.0, 0.0, TAU, 32, colors[0], width, true)
	else:
		draw_arc(c, r - width / 2.0, PI / 2.0, PI * 1.5, 24, colors[0], width, true)
		draw_arc(c, r - width / 2.0, -PI / 2.0, PI / 2.0, 24, colors[1], width, true)
	var tex := ItemIcons.archetype_texture(archetype)
	if tex:
		var a := (r - width) * 2.0 * ART_SHARE
		draw_texture_rect(tex, Rect2(c - Vector2(a, a) / 2.0, Vector2(a, a)), false)
