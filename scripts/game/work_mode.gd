class_name WorkMode
extends RefCounted
## Hands-on trade work in the courtyard (Trades, step 1, docs/design/trades.md; view side, never the combat sim). The
## courtyard drives it one physics tick at a time: Interact at a work yard starts it, a stroke cycle of STROKE_TICKS
## runs with a ring that closes, a second Interact press inside the clean window makes the stroke clean (the desk pays
## it better), the fighter swings (the courtyard sends one Combo press) as each stroke lands, and moving or Dodge
## stops it and flushes the desk. What the desk paid floats up as the good's icon with +N. All pay rules are the desk's
## (`TradeDesk`); only the feel's numbers are here.

const GoodIcons := preload("res://scripts/game/good_icons.gd")

## One stroke, in ticks (60 a second): about 2 seconds.
const STROKE_TICKS := 120
## The clean window: a press on these ticks of a stroke (first inclusive, last exclusive) is a clean stroke.
const WINDOW_OPEN := 84
const WINDOW_CLOSE := 108
## How long a float lives, how far it rises (screen pixels), and how long a missed press flashes.
const FLOAT_TICKS := 110
const FLOAT_RISE := 54.0
const MISS_TICKS := 14
## The ring's size at the start of a stroke and where it ends (screen pixels).
const RING_START := 50.0
const RING_END := 16.0
## The sound of each yard's stroke and the pitch of a clean one (a step up).
const SOUNDS := {&"work_farm": &"castle_goods", &"work_lumber": &"castle_build_wood", &"work_quarry": &"castle_build_stone",
	&"work_build": &"castle_build_wood", &"hearth": &"castle_goods", &"work_pond": &"castle_goods", &"work_stall": &"gold_pickup",
	&"work_bench": &"castle_build_stone", &"work_forge": &"castle_build_stone"}
const CLEAN_PITCH := 1.19
const CLEAN_VOLUME := 1.0
const PLAIN_VOLUME := 0.75

var desk
var yard := &""
var active := false
## Ticks into the stroke, whether a press inside the window was seen, how many strokes this session, how many clean.
var tick := 0
var clean := false
var strokes := 0
var clean_strokes := 0
## Ticks left of the missed-press flash.
var miss := 0
## What floats: {good (StringName or &""), text, age}.
var floats: Array[Dictionary] = []
var _pending_press := false


func _init(trade_desk = null) -> void:
	desk = trade_desk
	if desk != null and desk.has_signal("paid"):
		desk.paid.connect(_on_paid)


## Whether `id` is one of the desk's yards.
func is_yard(id: StringName) -> bool:
	return desk != null and (id in desk.yards() or id == TradeConfig.HEARTH)


## Starts work at `yard_id`. False when it is no yard or work is already going.
func start(yard_id: StringName) -> bool:
	if active or not is_yard(yard_id):
		return false
	yard = yard_id
	active = true
	tick = 0
	clean = false
	strokes = 0
	clean_strokes = 0
	miss = 0
	return true


## Stops working and tells the desk to send what it holds.
func stop() -> void:
	if not active:
		return
	active = false
	tick = 0
	clean = false
	desk.flush()


## Whether the clean window is open now.
func in_window() -> bool:
	return active and tick >= WINDOW_OPEN and tick < WINDOW_CLOSE


## One tick. `press` is Interact pressed this tick, `moving` the stick or keys walk, `dodge` the Dodge press, `away`
## that the character left the yard or a menu took over. Returns what happened: `&"stroke"` (the stroke landed, the
## fighter swings and the sound plays; `clean` says which), `&"clean"` (a press in the window was taken) and `&"stopped"`.
## Floats and the flash age whether or not work is going.
func step(press: bool, moving: bool, dodge: bool, away := false) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_age()
	if not active:
		return events
	if moving or dodge or away:
		stop()
		events.append({"kind": &"stopped"})
		return events
	if press:
		if in_window():
			if not clean:
				clean = true
				events.append({"kind": &"clean"})
		else:
			miss = MISS_TICKS
	tick += 1
	if tick >= STROKE_TICKS:
		events.append({"kind": &"stroke", "clean": clean, "yard": yard})
		desk.stroke(yard, clean)
		strokes += 1
		clean_strokes += int(clean)
		tick = 0
		clean = false
	return events


func _age() -> void:
	if miss > 0:
		miss -= 1
	for f in floats:
		f.age += 1
	floats = floats.filter(func(f): return f.age < FLOAT_TICKS)


## The desk paid for a batch of strokes: float what it gave.
func _on_paid(yard_id: StringName, result: Dictionary) -> void:
	var good: StringName = desk.preview(yard_id).get("good", &"")
	if int(result.get("goods", 0)) > 0:
		floats.append({"good": good, "text": "+%d" % int(result.goods), "age": 0, "row": floats.size() % 3})
	if int(result.get("seconds", 0)) > 0:
		floats.append({"good": &"time", "text": "-%s" % clock_text(int(result.seconds)), "age": 0, "row": floats.size() % 3})
	if int(result.get("food", 0)) > 0:
		floats.append({"good": &"food", "text": "-%d" % int(result.food), "age": 0, "row": floats.size() % 3})
	if int(result.get("feasts", 0)) > 0:
		floats.append({"good": &"", "text": "A feast is ready!", "age": 0, "row": floats.size() % 3})
	if int(result.get("gold", 0)) > 0:
		floats.append({"good": &"gold", "text": "+%d" % int(result.gold), "age": 0, "row": floats.size() % 3})
	if int(result.get("kits", 0)) > 0:
		floats.append({"good": &"kit", "text": "Siege kit made!", "age": 0, "row": floats.size() % 3})
	if int(result.get("steel", 0)) > 0:
		floats.append({"good": &"steel", "text": "Tempered steel made!", "age": 0, "row": floats.size() % 3})
	if int(result.get("renown", 0)) > 0:
		floats.append({"good": &"renown", "text": "+%d" % int(result.renown), "age": 0, "row": floats.size() % 3})
	if bool(result.get("level_up", false)):
		floats.append({"good": &"", "text": "Level up!", "age": 0, "row": floats.size() % 3})


## The ring's radius at `t` ticks into a stroke.
static func ring_radius(t: int) -> float:
	return lerpf(RING_START, RING_END, clampf(float(t) / STROKE_TICKS, 0.0, 1.0))


## "12:05" for a number of seconds (or "1:02:03" past an hour).
static func clock_text(seconds: int) -> String:
	seconds = maxi(seconds, 0)
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]
	return "%d:%02d" % [seconds / 60, seconds % 60]


## What a shift has waiting, as a line: goods, order time.
static func waiting_text(waiting) -> String:
	if waiting is Dictionary:
		var parts := PackedStringArray()
		if int(waiting.get("goods", 0)) > 0:
			parts.append("%d goods" % int(waiting.goods))
		if int(waiting.get("seconds", 0)) > 0:
			parts.append("%s off the order" % clock_text(int(waiting.seconds)))
		if int(waiting.get("renown", 0)) > 0:
			parts.append("%d Renown" % int(waiting.renown))
		return ", ".join(parts)
	return ""


## The text of the "leave a hand" button for the shift state `s` (the desk's `shift()`) at `now` and yard `yard_id`.
## `at_yard` is the yard the character stands at (&"" away from one).
static func shift_text(s: Dictionary, now: int, at_yard: StringName) -> String:
	var running: StringName = StringName(str(s.get("yard", "")))
	if running == &"":
		return "Leave a hand here (up to 8 hours)"
	var left := int(s.get("ends", 0)) - now
	var wait := waiting_text(s.get("waiting", {}))
	var base := "A hand works here" if running == at_yard else "A hand works elsewhere"
	var line := "%s, %s left" % [base, clock_text(left)] if left > 0 else "%s: finished" % base
	if wait != "":
		line += "  (%s waits)" % wait
	return line + ".  Call it back"


# --- Drawing ---

## The working picture: the ring at `ring_at` (screen, over the head), the plate under the feet at `plate_at` with
## the good, the trade's level bar and the friends, the scaffold's order, and the floats.
func draw(canvas: CanvasItem, ring_at: Vector2, plate_at: Vector2, font: Font, style: ArtStyle) -> void:
	if not active and floats.is_empty():
		return
	if active:
		_draw_ring(canvas, ring_at, style)
		_draw_plate(canvas, plate_at, font, style)
	for f in floats:
		var t := float(f.age) / FLOAT_TICKS
		var p: Vector2 = ring_at + Vector2(-30.0 + 30.0 * int(f.row), -20.0 - FLOAT_RISE * t)
		var alpha := 1.0 - maxf(0.0, (t - 0.6) / 0.4)
		_draw_float(canvas, p, f, font, style, alpha)


func _draw_ring(canvas: CanvasItem, at: Vector2, style: ArtStyle) -> void:
	var window_in := Color(style.grace_pale, 1.0) if in_window() or clean else Color(style.grace, 0.7)
	canvas.draw_circle(at, RING_START + 6.0, Color(style.ink, 0.35))
	# The band the closing ring passes through: its width is the clean window.
	var near := ring_radius(WINDOW_CLOSE)
	var far := ring_radius(WINDOW_OPEN)
	var mid := (near + far) / 2.0
	canvas.draw_arc(at, mid, 0.0, TAU, 40, window_in, far - near + 2.0, true)
	canvas.draw_arc(at, ring_radius(tick), 0.0, TAU, 40, Color(style.bone, 0.95), 3.0, true)
	if miss > 0:
		canvas.draw_arc(at, RING_START + 3.0, 0.0, TAU, 40, Color(style.health, miss / float(MISS_TICKS)), 3.0, true)
	if clean:
		canvas.draw_circle(at, 6.0, style.grace_pale)


func _draw_plate(canvas: CanvasItem, at: Vector2, font: Font, style: ArtStyle) -> void:
	var info: Dictionary = desk.preview(yard)
	var trade: StringName = desk.trade_of(yard)
	if yard == TradeConfig.HEARTH:
		_draw_hearth_plate(canvas, at, info, trade, font, style)
		return
	if yard == TradeConfig.STALL or yard == TradeConfig.BENCH or yard == TradeConfig.FORGE:
		_draw_market_plate(canvas, at, info, trade, font, style)
		return
	var rect := Rect2(at - Vector2(110, 0), Vector2(220, 74 if yard == &"work_build" else 52))
	canvas.draw_rect(rect, Color(style.ink, 0.85))
	canvas.draw_rect(rect, style.grace_dark, false, 2.0)
	# The good (or the hammer), with the strokes' pay.
	var icon := Rect2(rect.position + Vector2(8, 6), Vector2(30, 30))
	var good: StringName = info.get("good", &"")
	if good != &"" and GoodIcons.texture(good) != null:
		canvas.draw_texture_rect(GoodIcons.texture(good), icon, false)
	else:
		_hammer(canvas, icon.get_center(), 1.0, style.bone, style)
	canvas.draw_string(font, rect.position + Vector2(46, 28), ("-%s a minute" % clock_text(int(info.get("per_minute", 0))) if yard == &"work_build" else "+%d a minute" % int(info.get("per_minute", 0))),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, style.bone)
	# The friends, as heads.
	var others := int(info.get("others", 0))
	for k in mini(others, 4):
		var c := Vector2(rect.end.x - 16.0 - 16.0 * k, rect.position.y + 20.0)
		canvas.draw_circle(c, 6.0, Color(style.ink, 1.0))
		canvas.draw_circle(c, 4.5, style.grace_pale)
	# The trade's level bar.
	var level: int = desk.level(trade)
	var prog: Vector2i = desk.level_progress(trade)
	var bar := Rect2(rect.position + Vector2(46, 38), Vector2(rect.size.x - 100, 8))
	canvas.draw_rect(bar, style.ink)
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(prog.x) / maxf(prog.y, 1.0), 0.0, 1.0), bar.size.y)), style.grace)
	canvas.draw_rect(bar, style.grace_dark, false, 1.0)
	canvas.draw_string(font, Vector2(bar.end.x + 8, bar.position.y + 9), "Lv %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, style.grace_pale)
	if yard == &"work_build":
		_draw_order(canvas, rect, info, font, style)


## The hearth's plate (Trades step 2): the dish's picture, the pot's bar, the Food a pot takes, the trade's level bar, and the
## "no food" or "table full" picture when the stroke cannot be taken.
func _draw_hearth_plate(canvas: CanvasItem, at: Vector2, info: Dictionary, trade: StringName, font: Font, style: ArtStyle) -> void:
	var rect := Rect2(at - Vector2(110, 0), Vector2(220, 66))
	canvas.draw_rect(rect, Color(style.ink, 0.85))
	canvas.draw_rect(rect, style.grace_dark, false, 2.0)
	DishIcons.draw(canvas, rect.position + Vector2(24, 22), 30.0, StringName(str(info.get("dish", ""))), style)
	var blocked := str(info.get("blocked", ""))
	var pot := Rect2(rect.position + Vector2(48, 8), Vector2(rect.size.x - 60, 12))
	canvas.draw_rect(pot, style.ink)
	canvas.draw_rect(Rect2(pot.position, Vector2(pot.size.x * clampf(int(info.get("pot_percent", 0)) / 100.0, 0.0, 1.0), pot.size.y)), style.hay.darkened(0.1))
	canvas.draw_rect(pot, style.grace_dark, false, 1.0)
	var food := GoodIcons.texture(&"food")
	if food != null:
		canvas.draw_texture_rect(food, Rect2(rect.position + Vector2(48, 24), Vector2(18, 18)), false)
	if blocked == "":
		canvas.draw_string(font, rect.position + Vector2(70, 38), "-%d a pot  (%d in store)" % [int(info.get("food_per_pot", 0)), int(info.get("food", 0))],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, style.bone)
	else:
		# A crossed-out Food, or a full table: the stroke is not taken.
		var red := Color(style.health, 0.95)
		canvas.draw_line(rect.position + Vector2(46, 42), rect.position + Vector2(68, 24), red, 3.0)
		canvas.draw_string(font, rect.position + Vector2(74, 38), "No Food in the stores" if blocked == "food" else "The long table is full",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, red.lightened(0.3))
	var level: int = desk.level(trade)
	var prog: Vector2i = desk.level_progress(trade)
	var bar := Rect2(rect.position + Vector2(8, 52), Vector2(rect.size.x - 60, 6))
	canvas.draw_rect(bar, style.ink)
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(prog.x) / maxf(prog.y, 1.0), 0.0, 1.0), bar.size.y)), style.grace)
	canvas.draw_rect(bar, style.grace_dark, false, 1.0)
	canvas.draw_string(font, Vector2(bar.end.x + 8, bar.position.y + 7), "Lv %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, style.grace_pale)


## The stall's and the bench's plates (Trades step 3). The stall: a coin, the gold a minute and the market towns that raise it.
## The bench: a kit's bar, the Timber and Stone a kit takes, the kits waiting, and the crossed-out "no goods" or "rack full" picture.
func _draw_market_plate(canvas: CanvasItem, at: Vector2, info: Dictionary, trade: StringName, font: Font, style: ArtStyle) -> void:
	var bench := yard == TradeConfig.BENCH or yard == TradeConfig.FORGE
	var forge := yard == TradeConfig.FORGE
	var rect := Rect2(at - Vector2(110, 0), Vector2(220, 66))
	canvas.draw_rect(rect, Color(style.ink, 0.85))
	canvas.draw_rect(rect, style.grace_dark, false, 2.0)
	var red := Color(style.health, 0.95)
	if not bench:
		_coin(canvas, rect.position + Vector2(24, 22), 1.0, style)
		canvas.draw_string(font, rect.position + Vector2(46, 20), "+%d gold a minute" % int(info.get("per_minute", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, style.bone)
		canvas.draw_string(font, rect.position + Vector2(46, 38), "%d market towns held" % int(info.get("towns", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, style.grace_pale)
	else:
		var blocked := str(info.get("blocked", ""))
		var bar := Rect2(rect.position + Vector2(8, 8), Vector2(rect.size.x - 16, 10))
		canvas.draw_rect(bar, style.ink)
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(int(info.get("kit_percent", 0)) / 100.0, 0.0, 1.0), bar.size.y)), style.iron.lightened(0.2))
		canvas.draw_rect(bar, style.grace_dark, false, 1.0)
		for k in int(info.get("cap", 3)):
			var slot := rect.position + Vector2(rect.size.x - 24.0 - (26.0 if not forge else 20.0) * k, 36)
			if forge:
				draw_steel(canvas, slot, k < int(info.get("kits", 0)), style)
			else:
				_kit(canvas, slot, k < int(info.get("kits", 0)), style)
		var t := GoodIcons.texture(&"timber")
		var st := GoodIcons.texture(&"stone")
		if t != null:
			canvas.draw_texture_rect(t, Rect2(rect.position + Vector2(8, 24), Vector2(18, 18)), false)
		canvas.draw_string(font, rect.position + Vector2(28, 38), "-%d" % int(info.get("timber", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, style.bone)
		if st != null:
			canvas.draw_texture_rect(st, Rect2(rect.position + Vector2(58, 24), Vector2(18, 18)), false)
		canvas.draw_string(font, rect.position + Vector2(78, 38), "-%d" % int(info.get("stone", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, style.bone)
		if blocked != "":
			canvas.draw_line(rect.position + Vector2(6, 44), rect.position + Vector2(100, 22), red, 3.0)
			canvas.draw_string(font, rect.position + Vector2(8, 60), "No Timber or Stone in the stores" if blocked == "goods" else "The rack is full" if not forge else "The steel rack is full",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, red.lightened(0.3))
	var level: int = desk.level(trade)
	var prog: Vector2i = desk.level_progress(trade)
	var lv := Rect2(rect.position + Vector2(8, 54 if bench and str(info.get("blocked", "")) != "" else 52), Vector2(rect.size.x - 60, 6))
	if bench and str(info.get("blocked", "")) != "":
		lv.position.y += 6.0
	canvas.draw_rect(lv, style.ink)
	canvas.draw_rect(Rect2(lv.position, Vector2(lv.size.x * clampf(float(prog.x) / maxf(prog.y, 1.0), 0.0, 1.0), lv.size.y)), style.grace)
	canvas.draw_rect(lv, style.grace_dark, false, 1.0)
	canvas.draw_string(font, Vector2(lv.end.x + 8, lv.position.y + 7), "Lv %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, style.grace_pale)
	var others := int(info.get("others", 0))
	for k in mini(others, 4):
		var c := Vector2(rect.end.x - 16.0 - 16.0 * k, rect.position.y + 30.0)
		canvas.draw_circle(c, 6.0, Color(style.ink, 1.0))
		canvas.draw_circle(c, 4.5, style.grace_pale)


## A coin, centered on `c`.
func _coin(canvas: CanvasItem, c: Vector2, alpha: float, style: ArtStyle) -> void:
	canvas.draw_circle(c, 9.0, Color(style.ink, alpha))
	canvas.draw_circle(c, 7.5, Color(style.grace, alpha))
	canvas.draw_arc(c, 4.5, 0.0, TAU, 12, Color(style.grace_dark, alpha), 1.5)


## A siege kit's picture (a small shield with a bolt across it), lit when it is waiting.
func _kit(canvas: CanvasItem, c: Vector2, lit: bool, style: ArtStyle) -> void:
	var body := style.iron.lightened(0.25) if lit else Color(style.ink, 1.0).lightened(0.15)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -10), c + Vector2(9, -10), c + Vector2(9, 2), c + Vector2(0, 11), c + Vector2(-9, 2)]), body)
	canvas.draw_polyline(PackedVector2Array([c + Vector2(-9, -10), c + Vector2(9, -10), c + Vector2(9, 2), c + Vector2(0, 11), c + Vector2(-9, 2), c + Vector2(-9, -10)]), style.grace_dark, 1.5)
	if lit:
		canvas.draw_line(c + Vector2(-5, -2), c + Vector2(5, -2), style.grace, 2.0)


## A tempered steel's picture (a bar with a bevelled top and a glint), lit when one is waiting. Also the Blacksmith's and the
## throne's "This week" mark.
static func draw_steel(canvas: CanvasItem, c: Vector2, lit: bool, style: ArtStyle) -> void:
	var body := style.iron.lightened(0.35) if lit else Color(style.ink, 1.0).lightened(0.15)
	var pts := PackedVector2Array([c + Vector2(-9, 2), c + Vector2(-5, -6), c + Vector2(9, -6), c + Vector2(5, 2)])
	canvas.draw_colored_polygon(pts, body)
	canvas.draw_rect(Rect2(c + Vector2(-9, 2), Vector2(14, 5)), body.darkened(0.25))
	canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), style.grace_dark, 1.5)
	if lit:
		canvas.draw_line(c + Vector2(-3, -3), c + Vector2(4, -3), style.grace_pale, 1.5)


## The scaffold's running order: its name and the time left, or an empty scaffold picture when nothing is building.
func _draw_order(canvas: CanvasItem, rect: Rect2, info: Dictionary, font: Font, style: ArtStyle) -> void:
	var y := rect.position.y + 62.0
	var name := str(info.get("order_name", ""))
	if name == "":
		# Nothing to build: a scaffold of three poles and a plank with a bar across it.
		var c := Vector2(rect.position.x + 110, y - 4)
		for dx in [-18.0, 0.0, 18.0]:
			canvas.draw_line(c + Vector2(dx, -8), c + Vector2(dx, 6), Color(style.wood, 0.6), 3.0)
		canvas.draw_line(c + Vector2(-22, -2), c + Vector2(22, -2), Color(style.wood_light, 0.6), 3.0)
		canvas.draw_line(c + Vector2(-26, 8), c + Vector2(26, -12), Color(style.health, 0.8), 3.0)
		return
	canvas.draw_string(font, Vector2(rect.position.x + 10, y), name, HORIZONTAL_ALIGNMENT_LEFT, 130, 15, style.bone)
	canvas.draw_string(font, Vector2(rect.end.x - 10, y), clock_text(int(info.get("order_left", 0))), HORIZONTAL_ALIGNMENT_RIGHT, 70,
		15, style.grace_pale)


func _draw_float(canvas: CanvasItem, p: Vector2, f: Dictionary, font: Font, style: ArtStyle, alpha: float) -> void:
	var good: StringName = f.good
	var x := p.x
	if good == &"time":
		_hammer(canvas, Vector2(x, p.y - 6), alpha, style.bone, style)
		x += 16.0
	elif good == &"renown":
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, p.y - 16), Vector2(x + 7, p.y - 6), Vector2(x, p.y + 4),
			Vector2(x - 7, p.y - 6)]), Color(style.grace, alpha))
		x += 14.0
	elif good == &"gold":
		_coin(canvas, Vector2(x, p.y - 8), alpha, style)
		x += 16.0
	elif good == &"kit":
		_kit(canvas, Vector2(x, p.y - 8), true, style)
		x += 16.0
	elif good == &"steel":
		draw_steel(canvas, Vector2(x, p.y - 8), true, style)
		x += 16.0
	elif good != &"" and GoodIcons.texture(good) != null:
		canvas.draw_texture_rect(GoodIcons.texture(good), Rect2(Vector2(x - 12, p.y - 24), Vector2(26, 26)), false, Color(1, 1, 1, alpha))
		x += 18.0
	var plain: bool = good == &"" or good == &"time" or good == &"renown" or good == &"gold" or good == &"kit" or good == &"steel"
	canvas.draw_string(font, Vector2(x, p.y), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(style.grace_pale if plain else GoodIcons.color_of(good).lightened(0.3), alpha))


## A small hammer picture, centered on `c`.
func _hammer(canvas: CanvasItem, c: Vector2, alpha: float, color: Color, style: ArtStyle) -> void:
	canvas.draw_line(c + Vector2(-7, 8), c + Vector2(5, -4), Color(style.wood_light, alpha), 3.0)
	canvas.draw_rect(Rect2(c + Vector2(-1, -10), Vector2(14, 8)), Color(color, alpha))
	canvas.draw_rect(Rect2(c + Vector2(-1, -10), Vector2(14, 8)), Color(style.ink, alpha), false, 1.5)
