class_name BattlePainter
extends RefCounted
## The siege's field, a PLACEHOLDER (Battles step 1 task B6; the final art is task B4's and replaces this class):
## turf with three trampled lanes in the courtyard's own earth and stone, the castle's outer wall as a band behind the
## gate and the gate as a plain stone gate, never a person. Colors are ArtStyle's. View only: it reads the runner and
## never writes it.
##
## The interface a replacement keeps (BattleScene uses only these):
##   `_init(style, view, run)`; `draw_floor(canvas)` (ArenaView.live_floor); `props()` (ArenaView.props: the gate, as
##   {"y", "draw"} entries); `ambient()` (the scene's light); `gate_screen_pos()` (window pixels, for the edge pointer).

const ArenaView := preload("res://scripts/game/arena_view.gd")

## Field pixels of one ground cell.
const CELL := 64
## The trampled lane's half width in field pixels, and the wall's depth behind the gate and its face's height.
const LANE_HALF := 120
const WALL_DEPTH := 220
const WALL_FACE := 84.0
## The gate: width and height in screen pixels, and its posts' width.
const GATE_WIDTH := 300.0
const GATE_HEIGHT := 170.0
const POST_WIDTH := 56.0
## How much the gate darkens and cracks as its strength falls.
const DAMAGE_DARK := 0.5

var style: ArtStyle
var view: ArenaView
var run: BattleRunner


func _init(art_style: ArtStyle, arena_view: ArenaView, battle_run: BattleRunner) -> void:
	style = art_style
	view = arena_view
	run = battle_run


func ambient() -> Color:
	return ArenaView.ARENA_AMBIENT


## The gate's screen position (the view's canvas, where its feet are).
func gate_screen_pos() -> Vector2:
	return view.to_screen(run.gate_pos_px() * CombatSim.UNITS_PER_PX)


## The things that stand in the field, for ArenaView.props (only the gate).
func props() -> Array[Dictionary]:
	return [{"y": run.gate_pos_px().y * CombatSim.UNITS_PER_PX, "draw": draw_gate}]


## Screen pixels to field pixels (the inverse of view.to_screen).
func _to_field(p: Vector2) -> Vector2:
	var q := p + view.camera - ArenaView.ARENA_CENTER
	return Vector2(q.x, q.y / ArenaView.Y_SCALE)


func _screen_of(field: Vector2) -> Vector2:
	return view.to_screen(Vector2i(field) * CombatSim.UNITS_PER_PX)


static func _hash(x: int, y: int) -> int:
	return absi(x * 73856093 ^ y * 19349663)


## The ground: void past the field, the castle's wall band, turf in cells and the lanes' packed earth, only the cells
## the screen shows.
func draw_floor(canvas: CanvasItem) -> void:
	var cfg := run.config
	var half_x := cfg.field_half_x_px
	var half_y := cfg.field_half_y_px
	canvas.draw_rect(Rect2(-400, -600, 2400, 2400), style.void_color)
	var screen := ArenaView.screen_rect(view).size / view.zoom
	var a := _to_field(Vector2(-CELL, -CELL))
	var b := _to_field(screen + Vector2(CELL, CELL))
	var x0 := clampi(floori(a.x / CELL), -half_x / CELL, half_x / CELL)
	var x1 := clampi(ceili(b.x / CELL), -half_x / CELL, half_x / CELL)
	var wall_front := cfg.gate_y_px + 24
	var y_min := -half_y / CELL
	var y0 := clampi(floori(a.y / CELL), y_min, half_y / CELL)
	var y1 := clampi(ceili(b.y / CELL), y_min, half_y / CELL)
	var lanes: Array[int] = []
	for l in cfg.lanes:
		lanes.append(run.lane_x(l))
	var cell_size := Vector2(CELL, CELL * ArenaView.Y_SCALE)
	for cy in range(y0, y1):
		for cx in range(x0, x1):
			var field_pos := Vector2(cx * CELL, cy * CELL)
			var rect := Rect2(_screen_of(field_pos), cell_size)
			var h := _hash(cx, cy)
			if field_pos.y + CELL <= wall_front:
				# Behind the wall: the castle's flagstones.
				TerrainArt.draw_floor(canvas, rect, h % 11, style.stone_dark.darkened(0.2 + 0.05 * (h % 3)))
				continue
			var across := 99999
			for lx in lanes:
				across = mini(across, absi(cx * CELL + CELL / 2 - lx))
			var color: Color = style.grass.lightened(0.05 * float(h % 3) - 0.04)
			if across < LANE_HALF:
				color = style.dirt.lerp(style.dirt_dark, 0.15 * float(h % 4))
			elif across < LANE_HALF + CELL:
				color = style.grass.lerp(style.dirt, 0.45)
			TerrainArt.draw_earth(canvas, rect, color, cell_size)
	# The wall's face, over the front of the band, the full width of the field.
	var left := _screen_of(Vector2(-half_x, wall_front))
	var right := _screen_of(Vector2(half_x, wall_front))
	var face := Rect2(left - Vector2(0, WALL_FACE), Vector2(right.x - left.x, WALL_FACE))
	TerrainArt.draw_face(canvas, face, 1, style.stone)
	Depth.shade_face(canvas, style, face)


## The gate: two stone posts under a lintel with the iron grille between, cracked and darker as its strength falls.
func draw_gate(canvas: CanvasItem) -> void:
	var base := gate_screen_pos() + Vector2(0, 40)
	var left := base.x - GATE_WIDTH / 2.0
	var top := base.y - GATE_HEIGHT
	var post := Rect2(left, top, POST_WIDTH, GATE_HEIGHT)
	var post2 := Rect2(base.x + GATE_WIDTH / 2.0 - POST_WIDTH, top, POST_WIDTH, GATE_HEIGHT)
	var lintel := Rect2(left, top - 34.0, GATE_WIDTH, 44.0)
	var opening := Rect2(left + POST_WIDTH, top + 10.0, GATE_WIDTH - POST_WIDTH * 2.0, GATE_HEIGHT - 10.0)
	Depth.cast(canvas, style, base, GATE_WIDTH * 0.5, GATE_HEIGHT * 0.5)
	canvas.draw_rect(opening, style.void_color)
	TerrainArt.draw_portcullis(canvas, opening, style.iron)
	for rect in [post, post2, lintel]:
		TerrainArt.draw_face(canvas, rect, 2, style.stone_light)
		Depth.shade_face(canvas, style, rect)
		canvas.draw_rect(rect, style.ink, false, 3.0)
	var ratio := float(run.gate_milli) / maxf(float(run.gate_max) * 1000.0, 1.0)
	var hurt := clampf(1.0 - ratio, 0.0, 1.0)
	if hurt > 0.0:
		canvas.draw_rect(Rect2(left, top - 34.0, GATE_WIDTH, GATE_HEIGHT + 34.0), Color(style.ink, hurt * DAMAGE_DARK))
		var cracks := int(hurt * 8.0)
		for k in cracks:
			var x := left + 14.0 + float((k * 53) % int(GATE_WIDTH - 28.0))
			var y := top - 26.0 + float((k * 37) % 120)
			canvas.draw_polyline(PackedVector2Array([Vector2(x, y), Vector2(x + 9, y + 14), Vector2(x - 4, y + 26),
				Vector2(x + 6, y + 40)]), Color(style.ink, 0.9), 2.0)
