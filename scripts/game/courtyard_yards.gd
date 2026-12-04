extends RefCounted
## The work yards of the courtyard (Trades steps 1 and 3, view only, procedural: no art files): a threshing floor with
## sheaves, a woodyard with logs and a chopping block, a stoneyard with cut blocks, a scaffold for the builder, the Angler's pond
## with a jetty, the Merchant's stall and cart, and the Armourer's bench with a grindstone and a rack.
## Every function takes the painter (`CourtyardPainter`) and draws with its helpers; `props` gives the depth-sorted pieces.

const FLOOR_BACK := -1
const LOG_COUNT := 6
const SHEAF_COUNT := 7
const SHEAF_HEIGHT := 30.0
const BLOCK_HEIGHT := 22.0
const SCAFFOLD_HEIGHT := 78.0


## The yards' props: each yard's floor (drawn first, at its back edge) and what stands on it.
static func props(p) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pond := Rect2(p.layout.pond_water)
	out.append({"y": int(pond.position.y) * CombatSim.UNITS_PER_PX + FLOOR_BACK, "draw": func(c): _water(p, c, pond)})
	for id in CourtyardLayout.WORK_YARDS:
		var r := Rect2(p.layout.get(id))
		out.append({"y": int(r.position.y) * CombatSim.UNITS_PER_PX + FLOOR_BACK, "draw": func(c): _floor(p, c, id, r)})
		out.append({"y": int(r.end.y - 4.0) * CombatSim.UNITS_PER_PX, "draw": func(c): _stand(p, c, id, r)})
	return out


static func _floor(p, canvas: CanvasItem, id: StringName, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var color: Color = style.hay.darkened(0.25) if id == &"work_farm" else (style.dirt_dark if id == &"work_lumber" else
		(style.stone.lerp(style.dirt, 0.4) if id == &"work_quarry" or id == &"work_stall" else style.dirt))
	p._earth(canvas, r.grow(10.0), color)
	var pts: PackedVector2Array = p._ground_rect(r)
	if p.highlight == id:
		var closed := pts.duplicate()
		closed.append(pts[0])
		canvas.draw_polyline(closed, style.grace, 2.5)


static func _stand(p, canvas: CanvasItem, id: StringName, r: Rect2) -> void:
	if not p._on_screen(canvas, p.at(r.get_center())):
		return
	match id:
		&"work_farm":
			_farm(p, canvas, r)
		&"work_lumber":
			_lumber(p, canvas, r)
		&"work_quarry":
			_quarry(p, canvas, r)
		&"work_build":
			_scaffold(p, canvas, r)
		&"work_pond":
			_jetty(p, canvas, r)
		&"work_stall":
			_stall(p, canvas, r)
		&"work_bench":
			_bench(p, canvas, r)
		&"work_forge":
			_forge(p, canvas, r)


## A sheaf: a tied bundle of straw standing on `foot` (screen).
static func _sheaf(p, canvas: CanvasItem, foot: Vector2, lean: float) -> void:
	var style: ArtStyle = p.style
	Depth.cast(canvas, style, foot, 11.0, SHEAF_HEIGHT * 0.8)
	var top := foot + Vector2(lean, -SHEAF_HEIGHT)
	p._poly(canvas, PackedVector2Array([foot + Vector2(-11, 0), foot + Vector2(11, 0), top + Vector2(5, 0), top + Vector2(-5, 0)]),
		style.hay, 1.5)
	canvas.draw_colored_polygon(PackedVector2Array([foot + Vector2(-11, 0), foot.lerp(top, 0.5) + Vector2(-2, 0), top + Vector2(-5, 0)]),
		Color(style.bone, 0.16))
	var band := foot.lerp(top, 0.4)
	canvas.draw_line(band + Vector2(-8, 0), band + Vector2(8, 0), style.wood_dark, 2.5)
	for k in 3:
		canvas.draw_line(top + Vector2(-4 + k * 4, 0), top + Vector2(-7 + k * 7, -9), style.hay.lightened(0.15), 1.5)


static func _farm(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	for k in SHEAF_COUNT:
		var x := r.position.x + 12.0 + (k % 4) * (r.size.x - 24.0) / 3.0
		var y := r.position.y + (14.0 if k < 4 else 40.0)
		_sheaf(p, canvas, p.at(Vector2(x + float(k >= 4) * 20.0, y)), (k % 3 - 1) * 3.0)
	# The flail leaning on the floor's edge.
	var foot: Vector2 = p.at(Vector2(r.end.x - 10.0, r.end.y - 6.0))
	p._beam(canvas, foot, foot + Vector2(-8, -40), style.wood_dark, 3.5, "prop_wood_face")
	p._beam(canvas, foot + Vector2(-8, -40), foot + Vector2(-26, -36), style.wood, 3.0, "prop_wood_face")


static func _lumber(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	# A stack of logs along the back, ends toward the camera in rows.
	for k in LOG_COUNT:
		var row := k / 3
		var col := k % 3
		var foot: Vector2 = p.at(Vector2(r.position.x + 10.0 + col * 17.0 + row * 8.0, r.position.y + 14.0))
		var c := foot + Vector2(0, -10.0 - row * 13.0)
		p._beam(canvas, c, c + Vector2(34, -4), style.wood_dark, 12.0)
		canvas.draw_circle(c, 6.5, style.wood_light)
		canvas.draw_arc(c, 6.5, 0.0, TAU, 14, style.ink, 1.2)
		canvas.draw_arc(c, 3.0, 0.0, TAU, 10, style.wood, 1.0)
	# The chopping block and its axe.
	var block := Rect2(r.end.x - 42.0, r.end.y - 36.0, 22.0, 18.0)
	p._block(canvas, block, 20.0, style.wood_light, style.wood, 0.0, true)
	var top: Vector2 = p.at(block.get_center()) + Vector2(0, -20)
	p._beam(canvas, top + Vector2(0, 2), top + Vector2(16, -26), style.wood_dark, 3.5, "prop_wood_face")
	p._poly(canvas, PackedVector2Array([top + Vector2(10, -20), top + Vector2(24, -26), top + Vector2(20, -12)]), style.iron, 1.2)


static func _quarry(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var blocks := [Rect2(r.position.x + 8, r.position.y + 6, 34, 22), Rect2(r.position.x + 52, r.position.y + 10, 30, 20),
		Rect2(r.position.x + 20, r.position.y + 38, 28, 20), Rect2(r.position.x + 62, r.position.y + 40, 34, 22)]
	for k in blocks.size():
		p._block(canvas, blocks[k], BLOCK_HEIGHT - (k % 2) * 6.0, style.stone_light, style.stone, 1.0 + k)
	# A pick stuck in the ground and a heap of rubble.
	var foot: Vector2 = p.at(Vector2(r.end.x - 8.0, r.end.y - 4.0))
	p._beam(canvas, foot, foot + Vector2(-4, -32), style.wood_dark, 3.5, "prop_wood_face")
	canvas.draw_line(foot + Vector2(-16, -36), foot + Vector2(10, -34), style.iron, 3.5)
	for k in 5:
		var c: Vector2 = p.at(Vector2(r.position.x + 56.0 + k * 6.0, r.end.y - 6.0 - (k % 2) * 4.0))
		canvas.draw_circle(c, 3.5, style.stone_light.darkened(0.1 * (k % 3)))


static func _scaffold(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	# An unfinished wall of stone under a frame of poles and planks.
	var wall := Rect2(r.position.x + 14, r.position.y + 14, r.size.x - 28, 22)
	p._block(canvas, wall, 36.0, style.stone_light, style.stone, 3.0)
	var h := SCAFFOLD_HEIGHT
	for x in [r.position.x + 6.0, r.end.x - 6.0]:
		for y in [r.position.y + 8.0, r.end.y - 8.0]:
			var foot: Vector2 = p.at(Vector2(x, y))
			p._beam(canvas, foot, foot + Vector2(0, -h), style.wood_dark, 5.0, "prop_wood_face")
	for level in [0.45, 0.85]:
		var a: Vector2 = p.at(Vector2(r.position.x + 6.0, r.end.y - 8.0)) + Vector2(0, -h * level)
		var b: Vector2 = p.at(Vector2(r.end.x - 6.0, r.end.y - 8.0)) + Vector2(0, -h * level)
		p._beam(canvas, a, b, style.wood, 7.0)
	var a2: Vector2 = p.at(Vector2(r.position.x + 6.0, r.end.y - 8.0)) + Vector2(0, -h * 0.45)
	var b2: Vector2 = p.at(Vector2(r.end.x - 6.0, r.position.y + 8.0)) + Vector2(0, -h * 0.85)
	p._beam(canvas, a2, b2, style.wood_dark, 3.5, "prop_wood_face")
	# A hammer left on the plank.
	var hp: Vector2 = a2.lerp(b2, 0.1) + Vector2(10, -8)
	canvas.draw_line(hp, hp + Vector2(14, -4), style.wood_light, 3.0)
	canvas.draw_rect(Rect2(hp + Vector2(12, -12), Vector2(10, 8)), style.iron)


## The pond's water: a dark pool with a lighter ring and a few ripples (it is solid, the jetty stands on its bank).
static func _water(p, canvas: CanvasItem, r: Rect2) -> void:
	if not p._on_screen(canvas, p.at(r.get_center())):
		return
	var style: ArtStyle = p.style
	p._earth(canvas, r.grow(14.0), style.dirt_dark)
	var pts: PackedVector2Array = p._ground_rect(r)
	canvas.draw_colored_polygon(pts, style.water_light.lightened(0.15))
	var inner: PackedVector2Array = p._ground_rect(r.grow(-6.0))
	canvas.draw_colored_polygon(inner, style.mana.darkened(0.45))
	var t := float(Time.get_ticks_msec() % 3000) / 3000.0
	for k in 3:
		var c: Vector2 = p.at(r.position + Vector2(r.size.x * (0.25 + 0.25 * k), r.size.y * (0.35 + 0.2 * ((k + 1) % 2))))
		canvas.draw_arc(c, 6.0 + 7.0 * fposmod(t + k * 0.33, 1.0), 0.0, TAU, 16, Color(style.water_light, 0.6 * (1.0 - fposmod(t + k * 0.33, 1.0))), 1.5)


## The jetty on the pond's bank: planks on two posts running toward the water, a rod and a bucket of fish at its end.
static func _jetty(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var plank := Rect2(r.position.x + 20.0, r.position.y - 6.0, 26.0, r.size.y + 6.0)
	p._block(canvas, plank, 6.0, style.wood_light, style.wood, 0.0, true)
	for dx in [0.0, 26.0]:
		var foot: Vector2 = p.at(Vector2(plank.position.x + dx, plank.position.y + 4.0))
		p._beam(canvas, foot, foot + Vector2(0, -16), style.wood_dark, 4.0, "prop_wood_face")
	# A rod leaning out over the water and a bucket of fish on the bank.
	var hand: Vector2 = p.at(Vector2(plank.get_center().x, plank.end.y - 8.0)) + Vector2(0, -8)
	p._beam(canvas, hand, hand + Vector2(10, -44), style.wood_dark, 2.5, "prop_wood_face")
	canvas.draw_line(hand + Vector2(10, -44), hand + Vector2(14, -52 + 40), Color(style.bone, 0.7), 1.0)
	var bucket: Vector2 = p.at(Vector2(r.end.x - 14.0, r.end.y - 8.0))
	p._poly(canvas, PackedVector2Array([bucket + Vector2(-8, -12), bucket + Vector2(8, -12), bucket + Vector2(6, 0), bucket + Vector2(-6, 0)]), style.wood, 1.2)
	canvas.draw_colored_polygon(PackedVector2Array([bucket + Vector2(-5, -14), bucket + Vector2(1, -18), bucket + Vector2(6, -13)]), style.mana.lightened(0.3))


## The merchant's stall: a counter under a striped awning on two poles, crates of wares and a cart beside it.
static func _stall(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var counter := Rect2(r.position.x + 8.0, r.position.y + 22.0, r.size.x * 0.55, 20.0)
	p._block(canvas, counter, 18.0, style.wood_light, style.wood, 0.0, true)
	var h := 56.0
	for x in [counter.position.x + 2.0, counter.end.x - 2.0]:
		var foot: Vector2 = p.at(Vector2(x, counter.position.y + 2.0))
		p._beam(canvas, foot, foot + Vector2(0, -h), style.wood_dark, 4.0, "prop_wood_face")
	var a: Vector2 = p.at(Vector2(counter.position.x - 4.0, counter.position.y + 2.0)) + Vector2(0, -h)
	var b: Vector2 = p.at(Vector2(counter.end.x + 4.0, counter.position.y + 2.0)) + Vector2(0, -h)
	for k in 5:
		var s0 := a.lerp(b, k / 5.0)
		var s1 := a.lerp(b, (k + 1) / 5.0)
		p._poly(canvas, PackedVector2Array([s0, s1, s1 + Vector2(0, 14), s0 + Vector2(0, 14)]), style.health.darkened(0.15) if k % 2 == 0 else style.bone, 1.0)
	# Wares on the counter: three coloured heaps.
	var top: Vector2 = p.at(counter.get_center()) + Vector2(0, -20)
	for k in 3:
		canvas.draw_circle(top + Vector2(-16 + 16 * k, 0), 5.0, [style.hay, style.mana.lightened(0.2), style.grace][k])
	# The cart: a box on a wheel with its shaft down.
	var cart := Rect2(r.end.x - 36.0, r.position.y + 28.0, 30.0, 18.0)
	p._block(canvas, cart, 12.0, style.wood_light, style.wood, 0.0, true)
	var wheel: Vector2 = p.at(Vector2(cart.get_center().x, cart.end.y)) + Vector2(0, -6)
	canvas.draw_circle(wheel, 7.0, style.wood_dark)
	canvas.draw_arc(wheel, 7.0, 0.0, TAU, 14, style.ink, 1.2)
	canvas.draw_circle(wheel, 2.0, style.iron)


## The armourer's bench: a long bench with a hammer and tongs, a grindstone wheel on a frame and a rack of shields and spears.
static func _bench(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var bench := Rect2(r.position.x + 6.0, r.position.y + 30.0, r.size.x * 0.55, 18.0)
	p._block(canvas, bench, 20.0, style.wood_light, style.wood, 0.0, true)
	var top: Vector2 = p.at(bench.get_center()) + Vector2(0, -22)
	canvas.draw_line(top + Vector2(-14, 2), top + Vector2(-2, -4), style.wood_light, 3.0)
	canvas.draw_rect(Rect2(top + Vector2(-4, -10), Vector2(12, 7)), style.iron)
	canvas.draw_line(top + Vector2(8, 2), top + Vector2(20, -6), style.iron, 2.0)
	# The grindstone: a wheel in a frame, with a spark.
	var stone: Vector2 = p.at(Vector2(r.end.x - 22.0, r.position.y + 40.0)) + Vector2(0, -16)
	for dx in [-12.0, 12.0]:
		p._beam(canvas, stone + Vector2(dx, 18), stone + Vector2(dx, -2), style.wood_dark, 3.5, "prop_wood_face")
	canvas.draw_circle(stone, 13.0, style.stone)
	canvas.draw_arc(stone, 13.0, 0.0, TAU, 18, style.ink, 1.5)
	canvas.draw_circle(stone, 4.0, style.stone_light)
	var t := float(Time.get_ticks_msec() % 600) / 600.0
	canvas.draw_circle(stone + Vector2(14.0 + 6.0 * t, 8.0 - 8.0 * t), 1.6, Color(style.grace_pale, 1.0 - t))
	# The rack at the back: two shields and a spear.
	for k in 2:
		var c: Vector2 = p.at(Vector2(r.position.x + 18.0 + 30.0 * k, r.position.y + 14.0)) + Vector2(0, -24)
		canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -10), c + Vector2(9, -10), c + Vector2(9, 2), c + Vector2(0, 12), c + Vector2(-9, 2)]),
			style.iron.lightened(0.15 + 0.15 * k))
		canvas.draw_line(c + Vector2(-9, -10), c + Vector2(9, -10), style.grace_dark, 2.0)
	var spear: Vector2 = p.at(Vector2(r.position.x + 82.0, r.position.y + 16.0))
	p._beam(canvas, spear, spear + Vector2(0, -46), style.wood_dark, 3.0, "prop_wood_face")
	canvas.draw_colored_polygon(PackedVector2Array([spear + Vector2(-4, -44), spear + Vector2(0, -56), spear + Vector2(4, -44)]), style.iron.lightened(0.3))


## The forge (Trades step 4): a stone hearth with a glowing mouth and a chimney, an anvil on a stump and a quench trough.
static func _forge(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var hearth := Rect2(r.position.x + 6.0, r.position.y + 6.0, r.size.x * 0.42, 22.0)
	p._block(canvas, hearth, 26.0, style.stone_light, style.stone, 2.0)
	var mouth: Vector2 = p.at(Vector2(hearth.get_center().x, hearth.end.y)) + Vector2(0, -16)
	var flick := 0.75 + 0.25 * sin(float(Time.get_ticks_msec()) / 130.0)
	canvas.draw_rect(Rect2(mouth + Vector2(-9, -8), Vector2(18, 12)), style.ink)
	canvas.draw_circle(mouth + Vector2(0, 0), 6.0 * flick, style.grace)
	canvas.draw_circle(mouth + Vector2(0, 1), 3.0 * flick, style.grace_pale)
	var chimney: Vector2 = p.at(Vector2(hearth.position.x + 10.0, hearth.position.y + 6.0)) + Vector2(0, -30)
	canvas.draw_rect(Rect2(chimney + Vector2(-5, -18), Vector2(10, 20)), style.stone)
	# The anvil on a stump, a hammer leaning on it.
	var stump: Vector2 = p.at(Vector2(r.end.x - 52.0, r.position.y + 40.0))
	Depth.cast(canvas, style, stump, 12.0, 14.0)
	canvas.draw_rect(Rect2(stump + Vector2(-8, -14), Vector2(16, 14)), style.wood)
	canvas.draw_colored_polygon(PackedVector2Array([stump + Vector2(-14, -22), stump + Vector2(14, -22), stump + Vector2(8, -14), stump + Vector2(-8, -14)]), style.iron.lightened(0.2))
	canvas.draw_line(stump + Vector2(-14, -22), stump + Vector2(-20, -24), style.iron.lightened(0.3), 2.5)
	canvas.draw_line(stump + Vector2(6, -22), stump + Vector2(18, -34), style.wood_light, 2.5)
	canvas.draw_rect(Rect2(stump + Vector2(14, -38), Vector2(9, 6)), style.iron)
	# The quench trough: a wooden box of dark water.
	var trough := Rect2(r.end.x - 34.0, r.position.y + 12.0, 30.0, 16.0)
	p._block(canvas, trough, 9.0, style.wood_light, style.wood, 0.0, true)
	var water: Vector2 = p.at(trough.get_center()) + Vector2(0, -9)
	canvas.draw_rect(Rect2(water + Vector2(-10, -3), Vector2(20, 5)), style.water_light)
