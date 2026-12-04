extends RefCounted
## The Cookhouse yard's hearth and long table (Trades step 2, view only, procedural): a stone hearth with a fire and a cauldron
## whose broth rises with the pot, and a long wooden table with one plate of the dish's picture for each feast waiting
## (servings as dots). The painter keeps `feasts` ([{dish, servings, cook}]) and `pot` ({dish, percent}).

const HEARTH_HEIGHT := 30.0
const TABLE_HEIGHT := 16.0
const PLATE_SIZE := 24.0


static func props(p) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var h := Rect2(p.layout.hearth)
	var t := Rect2(p.layout.feast_table)
	out.append({"y": int(h.end.y) * CombatSim.UNITS_PER_PX, "draw": func(c): _hearth(p, c, h)})
	out.append({"y": int(t.end.y) * CombatSim.UNITS_PER_PX, "draw": func(c): _table(p, c, t)})
	return out


static func _hearth(p, canvas: CanvasItem, r: Rect2) -> void:
	if not p._on_screen(canvas, p.at(r.get_center())):
		return
	var style: ArtStyle = p.style
	var base := Rect2(r.position.x, r.position.y + 8.0, r.size.x, r.size.y - 8.0)
	p._block(canvas, base, HEARTH_HEIGHT, style.stone_light, style.stone, 2.0)
	# The firebox: a dark mouth with flames, and the cauldron hung over it.
	var foot: Vector2 = p.at(Vector2(r.get_center().x, base.end.y))
	var mouth := Rect2(foot + Vector2(-r.size.x * 0.32, -HEARTH_HEIGHT + 4.0), Vector2(r.size.x * 0.64, HEARTH_HEIGHT - 6.0))
	canvas.draw_rect(mouth, style.ink)
	var t := float(Time.get_ticks_msec() % 900) / 900.0
	for k in 3:
		var fx := mouth.position.x + mouth.size.x * (0.22 + 0.28 * k)
		var rise := 8.0 + 5.0 * sin((t + 0.33 * k) * TAU)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(fx - 6, mouth.end.y), Vector2(fx + 6, mouth.end.y), Vector2(fx, mouth.end.y - rise)]),
			style.health.lerp(style.grace, 0.35 + 0.2 * k))
	var pot_c := foot + Vector2(0, -HEARTH_HEIGHT - 12.0)
	canvas.draw_line(pot_c + Vector2(0, -18), pot_c + Vector2(0, -8), style.iron, 2.0)
	var bowl := PackedVector2Array([pot_c + Vector2(-17, -6), pot_c + Vector2(17, -6), pot_c + Vector2(12, 10), pot_c + Vector2(-12, 10)])
	canvas.draw_colored_polygon(bowl, style.iron.darkened(0.3))
	var percent := int(p.pot.get("percent", 0))
	var broth := Rect2(pot_c + Vector2(-15, 8.0 - 12.0 * percent / 100.0 - 2.0), Vector2(30, 4.0 + 12.0 * percent / 100.0))
	if percent > 0:
		canvas.draw_rect(broth, style.hay.darkened(0.15))
	canvas.draw_polyline(PackedVector2Array([bowl[0], bowl[3], bowl[2], bowl[1]]), style.ink, 1.5)
	if p.highlight == &"hearth":
		p._hall_outline(canvas, r)


static func _table(p, canvas: CanvasItem, r: Rect2) -> void:
	if not p._on_screen(canvas, p.at(r.get_center())):
		return
	var style: ArtStyle = p.style
	p._block(canvas, r, TABLE_HEIGHT, style.wood_light, style.wood, 0.0, true)
	var feasts: Array = p.feasts
	var top: Vector2 = p.at(r.get_center()) + Vector2(0, -TABLE_HEIGHT)
	for k in mini(feasts.size(), 3):
		var c := top + Vector2((k - 1) * (PLATE_SIZE + 12.0), 0.0)
		DishIcons.draw(canvas, c + Vector2(0, -6), PLATE_SIZE, StringName(str(feasts[k].dish)), style)
		for s in int(feasts[k].servings):
			canvas.draw_circle(c + Vector2(-9 + 6 * s, 10), 2.0, style.grace_pale)
	if p.highlight == &"feast":
		p._hall_outline(canvas, r)
