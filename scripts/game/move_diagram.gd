class_name MoveDiagram
extends Control
## A weapon move drawn as its job (the Weapon Master's tiles, 2026-11-12): the
## fighter seen from above, facing right, the ground its hit covers (a box in
## front, a cone, a circle all around), how far it carries the fighter (a ghost
## where it starts and an arrow), a thrown shot, a pull or a shove, the status
## it leaves, and a burst sized by its damage. Read from the ActionData, never
## drawn by hand, so every family's six moves get a picture and a retuned move
## stays true. View only.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The ground is seen at the game's camera angle.
const Y_SCALE := 0.8
## The body's radius in the picture's world pixels.
const BODY := 18.0
## A thrown shot is drawn this far at most.
const SHOT_MAX := 220.0
## A move that carries the fighter further than this shows its start.
const MOVE_SHOWN := 100
## A shove at least this long is drawn; a negative one is a pull.
const PUSH_SHOWN := 50
## The jobs a move can have, in the words of the move sets' purposes.
const JOBS := [&"balanced", &"single target", &"reach", &"mobility", &"crowd", &"control",
	&"damage over time", &"space"]

var action: ActionData
## The world pixels the picture's width holds: each move fills its tile, down
## to MIN_SPAN so a short jab is not blown up (the shapes tell the moves apart;
## the numbers say how far).
var span := 300.0
const MIN_SPAN := 100.0
var job: StringName = &"balanced"
var dim := false
## The chip at the bottom ("Rank 2" on a locked move), empty for none.
var chip := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func show_move(a: ActionData, move_job: StringName) -> void:
	action = a
	job = move_job
	var e := extent_of(a)
	span = maxf(maxf(e[0] + e[1], e[2] * 2.0 * Y_SCALE * 1.1), MIN_SPAN)
	queue_redraw()


## The color of a job: its caption, its hit area's rim.
static func job_color(j: StringName) -> Color:
	match j:
		&"single target":
			return STYLE.health.lightened(0.25)
		&"reach":
			return STYLE.mana.lightened(0.2)
		&"mobility":
			return STYLE.parry
		&"crowd":
			return STYLE.timing
		&"control":
			return STYLE.barrier
		&"damage over time":
			return STYLE.stamina.lightened(0.25)
		&"space":
			return STYLE.lock_color
	return STYLE.grace_pale


## The job word of move `i` of `kind` (&"ender" or &"unique") in set `ms`:
## its purpose's lead word when it has one ("reach: ..."), else read from the
## move (an area is a crowd move, a long carry mobility, a pull control...).
static func job_of(ms: WeaponMoveSet, kind: StringName, i: int) -> StringName:
	var purposes: PackedStringArray = ms.ender_purposes if kind == &"ender" else ms.unique_purposes
	var purpose := purposes[i] if i < purposes.size() else ""
	var lead := purpose.get_slice(":", 0).strip_edges().to_lower() if ":" in purpose else ""
	if StringName(lead) in JOBS:
		return StringName(lead)
	var a: ActionData = ms.ender(i) if kind == &"ender" else ms.unique(i)
	return job_from_move(a)


static func job_from_move(a: ActionData) -> StringName:
	if a == null:
		return &"balanced"
	if a.area_radius > 0 or a.cone_percent >= 60:
		return &"crowd"
	if a.move_distance >= 100:
		return &"mobility"
	if a.push_distance < 0:
		return &"control"
	if a.hit_status != null:
		return &"damage over time" if _is_dot(a.hit_status) else &"control"
	if a.projectile != null or a.reach >= 90:
		return &"reach"
	return &"balanced"


## The move's purpose as one plain sentence ("A slower, harder last hit.").
static func sentence_of(ms: WeaponMoveSet, kind: StringName, i: int) -> String:
	var purposes: PackedStringArray = ms.ender_purposes if kind == &"ender" else ms.unique_purposes
	var purpose := purposes[i] if i < purposes.size() else ""
	if ":" in purpose and StringName(purpose.get_slice(":", 0).strip_edges().to_lower()) in JOBS:
		purpose = purpose.substr(purpose.find(":") + 1).strip_edges()
	if purpose == "":
		return ""
	purpose = purpose.substr(0, 1).to_upper() + purpose.substr(1)
	return purpose if purpose.ends_with(".") else purpose + "."


## How many world pixels move `a`'s picture needs, ahead of and behind the
## fighter's start: [behind, ahead, side].
static func extent_of(a: ActionData) -> Array:
	if a == null:
		return [BODY, BODY, BODY]
	var carry := float(maxi(a.move_distance, 0)) if a.move_distance >= MOVE_SHOWN else 0.0
	var ahead := carry + BODY + float(a.reach)
	var behind := BODY
	var side := float(a.half_width)
	var cone := _cone(a)
	if cone > 0:
		side = maxf(side, float(a.reach) * cone / 100.0)
	if a.area_radius > 0:
		ahead = maxf(ahead, carry + BODY + a.area_radius)
		behind = maxf(behind, BODY + a.area_radius - carry)
		side = maxf(side, BODY + a.area_radius)
	if a.projectile != null:
		ahead = maxf(ahead, carry + BODY + minf(_shot_range(a), SHOT_MAX))
	if a.push_distance >= PUSH_SHOWN:
		ahead += a.push_distance * 0.5
	return [behind, ahead, side]


## What tells two moves of one job apart, read from the data: how many times the hit lands
## (a barrage's `rehit_interval`), the startup in frames, the carry, the hyperarmor that stands through
## hits, and the reach (already the size of the ground drawn). `tests/test_weapon_master_window.gd`.
static func marks_of(a: ActionData) -> Dictionary:
	if a == null:
		return {"hits": 1, "startup": 0, "armor": 0, "reach": 0, "carry": 0}
	var hits := 1
	if a.rehit_interval > 0:
		hits = clampi(1 + maxi(a.active - 1, 0) / a.rehit_interval, 1, HITS_SHOWN)
	return {"hits": hits, "startup": a.startup, "armor": a.hyperarmor_percent, "reach": a.reach,
			"carry": a.move_distance if a.move_distance >= MOVE_SHOWN else 0}


## Startup is drawn as a bar this long at the most (frames); a longer wind-up fills it.
const TEMPO_FRAMES := 40
## The most hit stars drawn on one move.
const HITS_SHOWN := 6


static func _cone(a: ActionData) -> int:
	if a.cone_percent != 0:
		return maxi(a.cone_percent, 0)
	if a.area_radius <= 0 and a.projectile == null:
		return CONFIG.normal_cone_percent
	return 0


static func _shot_range(a: ActionData) -> float:
	var p := a.projectile
	return float(p.speed) * float(p.lifetime) / 60.0 if p else 0.0


static func _is_dot(b: BuffData) -> bool:
	var id := String(b.id).to_lower()
	return "burn" in id or "poison" in id or "bleed" in id or "wound" in id


func _draw() -> void:
	if action == null:
		return
	var a := action
	var s := minf(size.x, size.y)
	var box := Rect2((size - Vector2(s, s)) / 2.0, Vector2(s, s))
	var e := extent_of(a)
	var k := s * 0.84 / span
	var top_pad := 0.0 if chip == "" else s * 0.08
	# The picture is centered on its own width, so a short move isn't stuck on the left.
	var width: float = (e[0] + e[1]) * k
	var origin := Vector2(box.position.x + (s - width) / 2.0 + e[0] * k, box.get_center().y - top_pad)
	var tint := job_color(job)
	var fade := 0.45 if dim else 1.0
	var carry := float(a.move_distance) if a.move_distance >= MOVE_SHOWN else 0.0
	var at := origin + Vector2(carry * k, 0)
	var to_px := func(x: float, y: float) -> Vector2:
		return at + Vector2(x * k, y * k * Y_SCALE)
	# The ground the hit covers.
	var fill := Color(STYLE.hitbox_active, STYLE.hitbox_active.a * fade)
	var rim := Color(tint, 0.95 * fade)
	if a.area_radius > 0:
		var r := (BODY + a.area_radius) * k
		_ellipse(at, r, fill, rim)
	if a.reach > 0 and a.area_radius <= 0:
		var near := BODY
		var far := BODY + float(a.reach)
		var hw := float(a.half_width)
		var quad := PackedVector2Array([to_px.call(near, -hw), to_px.call(far, -hw), to_px.call(far, hw), to_px.call(near, hw)])
		var cone := _cone(a)
		if cone > 0:
			var spread := float(a.reach) * cone / 100.0
			quad = PackedVector2Array([to_px.call(near, -hw), to_px.call(far, -maxf(hw, spread)),
				to_px.call(far, maxf(hw, spread)), to_px.call(near, hw)])
		draw_colored_polygon(quad, fill)
		quad.append(quad[0])
		draw_polyline(quad, rim, maxf(1.5, s * 0.022))
	# A thrown shot: a dotted trail and a dart at its far end.
	if a.projectile != null:
		var from: Vector2 = to_px.call(BODY + 6.0, 0.0)
		var to: Vector2 = to_px.call(BODY + minf(_shot_range(a), SHOT_MAX), 0.0)
		var dots := int(from.distance_to(to) / maxf(s * 0.06, 4.0))
		for d in dots:
			draw_circle(from.lerp(to, float(d) / maxf(dots, 1)), maxf(1.2, s * 0.012), Color(tint, 0.8 * fade))
		_arrow_head(to, Vector2.RIGHT, s * 0.09, Color(tint, fade))
	# Where the move starts, and the carry.
	if carry > 0:
		_body(origin, s, Color(STYLE.bone, 0.28 * fade), Color(STYLE.bone, 0.4 * fade))
		var from := origin + Vector2(BODY * k + s * 0.02, 0)
		var to := at - Vector2(BODY * k + s * 0.03, 0)
		if to.x > from.x:
			_dashes(from, to, Color(STYLE.parry, 0.95 * fade), maxf(2.0, s * 0.03))
			_arrow_head(to + Vector2(s * 0.03, 0), Vector2.RIGHT, s * 0.08, Color(STYLE.parry, fade))
	# The burst where the hit lands, sized by its damage.
	var land: Vector2 = to_px.call(BODY + float(a.reach) * 0.6, 0.0) if a.area_radius <= 0 else at
	if a.area_radius > 0:
		land = at + Vector2(0, -s * 0.0)
	var burst := s * (0.035 + clampf(a.damage_percent / 300.0, 0.2, 1.4) * 0.07)
	var marks := marks_of(a)
	if a.area_radius <= 0 and a.reach > 0:
		var hits: int = marks.hits
		if hits <= 1:
			_star(land, burst, Color(STYLE.grace_pale, 0.95 * fade))
		else:
			# A barrage: a small star for each hit, in a row along the ground the move covers.
			var from_hit: Vector2 = to_px.call(BODY + float(a.reach) * 0.25, 0.0)
			var to_hit: Vector2 = to_px.call(BODY + float(a.reach) * 0.9, 0.0)
			for h in hits:
				_star(from_hit.lerp(to_hit, float(h) / float(hits - 1)), burst * 0.62, Color(STYLE.grace_pale, 0.95 * fade))
	# A pull (toward the fighter) or a shove (away).
	if a.push_distance < 0 or a.push_distance >= PUSH_SHOWN:
		var tip: Vector2 = to_px.call(BODY + float(a.reach) + 6.0, float(a.half_width) + 10.0)
		var length := s * 0.2
		var dir := Vector2.LEFT if a.push_distance < 0 else Vector2.RIGHT
		var start := tip - dir * length if a.push_distance >= 0 else tip
		var end := start + dir * length
		draw_line(start, end, Color(STYLE.ink, fade), maxf(4.0, s * 0.05))
		draw_line(start, end, Color(STYLE.barrier, fade), maxf(2.0, s * 0.028))
		_arrow_head(end, dir, s * 0.08, Color(STYLE.barrier, fade))
	# The fighter, facing right.
	_body(at, s, Color(STYLE.bone, fade), Color(STYLE.ink, fade))
	if int(marks.armor) > 0:
		# Hyperarmor: a thick ring around the fighter, the hits it stands through.
		var ring := maxf(BODY * k, s * 0.07) * 1.55
		_ellipse_ring(at, ring, Color(STYLE.parry, 0.95 * fade), maxf(2.5, s * 0.035) * (1.0 + float(marks.armor) / 100.0))
	if a.area_radius > 0:
		_star(at + Vector2(0, -BODY * k * 0.2), burst * 0.9, Color(STYLE.grace_pale, 0.8 * fade))
	# The status it leaves.
	if a.hit_status != null:
		var tex := SkillIcons.status_colored(STYLE, a.hit_status.id)
		var side := s * 0.26
		var spot := box.position + Vector2(s - side - s * 0.06, s - side - s * 0.06)
		if tex:
			draw_texture_rect(tex, Rect2(spot, Vector2(side, side)), false, Color(1, 1, 1, fade))
		else:
			draw_circle(spot + Vector2(side, side) / 2.0, side * 0.3, Color(tint, fade))
	_tempo(box, s, a, Color(tint, fade))
	_emblem(box.position + Vector2(s * 0.82, s * 0.17), s * 0.11, Color(tint, fade))
	if chip != "":
		_chip(box, s)


## The job's mark at the top right: a target for single target, a long arrow
## for reach, chevrons for mobility, a ring of dots for crowd, a hook for
## control, a drop for damage over time, arrows out for space, a diamond for
## balanced.
func _emblem(c: Vector2, r: float, color: Color) -> void:
	var w := maxf(2.0, r * 0.28)
	var ink := Color(STYLE.ink, color.a)
	match job:
		&"single target":
			draw_arc(c, r, 0, TAU, 20, ink, w + 2.5)
			draw_arc(c, r, 0, TAU, 20, color, w)
			draw_circle(c, r * 0.35, color)
		&"reach":
			draw_line(c - Vector2(r * 1.1, 0), c + Vector2(r * 0.5, 0), ink, w + 2.5)
			draw_line(c - Vector2(r * 1.1, 0), c + Vector2(r * 0.5, 0), color, w)
			_arrow_head(c + Vector2(r * 1.1, 0), Vector2.RIGHT, r * 0.8, color)
		&"mobility":
			for k in 2:
				var o := c + Vector2((k - 0.5) * r * 0.9, 0)
				var v := PackedVector2Array([o + Vector2(-r * 0.4, -r * 0.7), o + Vector2(r * 0.35, 0), o + Vector2(-r * 0.4, r * 0.7)])
				draw_polyline(v, ink, w + 2.5)
				draw_polyline(v, color, w)
		&"crowd":
			for k in 6:
				var o := c + Vector2.from_angle(TAU * k / 6.0) * r
				draw_circle(o, r * 0.32, ink)
				draw_circle(o, r * 0.24, color)
		&"control":
			draw_arc(c + Vector2(0, -r * 0.1), r * 0.7, 0.0, PI, 10, ink, w + 2.5)
			draw_arc(c + Vector2(0, -r * 0.1), r * 0.7, 0.0, PI, 10, color, w)
			draw_line(c + Vector2(r * 0.7, -r * 0.1), c + Vector2(r * 0.7, -r * 1.0), ink, w + 2.5)
			draw_line(c + Vector2(r * 0.7, -r * 0.1), c + Vector2(r * 0.7, -r * 1.0), color, w)
			_arrow_head(c + Vector2(-r * 0.7, -r * 0.5), Vector2.UP, r * 0.6, color)
		&"damage over time":
			var drop := PackedVector2Array([c + Vector2(0, -r * 1.1)])
			for k in 9:
				drop.append(c + Vector2(0, r * 0.25) + Vector2.from_angle(-PI * 0.15 + PI * 1.3 * k / 8.0) * r * 0.65)
			draw_colored_polygon(drop, color)
			drop.append(drop[0])
			draw_polyline(drop, ink, 1.5)
		&"space":
			for d in [Vector2.LEFT, Vector2.RIGHT]:
				_arrow_head(c + d * r * 1.1, d, r * 0.7, color)
			draw_line(c - Vector2(r * 0.5, 0), c + Vector2(r * 0.5, 0), color, w)
		_:
			var d := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
			draw_colored_polygon(d, color)
			d.append(d[0])
			draw_polyline(d, ink, 2.0)


func _body(c: Vector2, s: float, color: Color, line: Color) -> void:
	var k := s * 0.84 / span
	var r := maxf(BODY * k, s * 0.07)
	_ellipse(c, r, color, line)
	# A nose: the way the fighter faces.
	var nose := PackedVector2Array([c + Vector2(r * 1.55, 0), c + Vector2(r * 0.55, -r * 0.55 * Y_SCALE),
		c + Vector2(r * 0.55, r * 0.55 * Y_SCALE)])
	draw_colored_polygon(nose, color)
	nose.append(nose[0])
	draw_polyline(nose, line, 1.5)


func _ellipse(c: Vector2, r: float, color: Color, line: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		pts.append(c + Vector2(cos(t) * r, sin(t) * r * Y_SCALE))
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, line, maxf(1.5, r * 0.08))


## The wind-up as a bar at the top, beside the equipped check: its length is the startup (a quick move a short
## stub, a slow one the whole bar), a tick at its end where the hit lands.
func _tempo(box: Rect2, s: float, a: ActionData, color: Color) -> void:
	var full := s * 0.36
	var len := maxf(full * clampf(float(a.startup) / float(TEMPO_FRAMES), 0.0, 1.0), s * 0.04)
	var h := maxf(4.0, s * 0.045)
	var at := box.position + Vector2(s * 0.34, s * 0.11)
	draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(full + 3.0, h + 3.0)), Color(STYLE.ink, color.a * 0.8))
	draw_rect(Rect2(at, Vector2(len, h)), color)
	draw_rect(Rect2(at + Vector2(len - 1.0, -h * 0.5), Vector2(2.0, h * 2.0)), Color(STYLE.grace_pale, color.a))


func _ellipse_ring(c: Vector2, r: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var t := TAU * i / 32.0
		pts.append(c + Vector2(cos(t) * r, sin(t) * r * Y_SCALE))
	draw_polyline(pts, color, width)


func _star(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var t := TAU * i / 16.0 - PI / 2.0
		var len := r if i % 2 == 0 else r * 0.42
		pts.append(c + Vector2(cos(t), sin(t)) * len)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(STYLE.ink, color.a), 3.0)
	draw_colored_polygon(pts, color)


func _arrow_head(tip: Vector2, dir: Vector2, length: float, color: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	var head := PackedVector2Array([tip, tip - dir * length + side * length * 0.6, tip - dir * length - side * length * 0.6])
	var outline := head.duplicate()
	outline.append(head[0])
	draw_polyline(outline, Color(STYLE.ink, color.a), 3.0)
	draw_colored_polygon(head, color)


func _dashes(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var step := maxf(width * 3.0, 6.0)
	var d := from.distance_to(to)
	var dir := (to - from) / maxf(d, 0.001)
	var x := 0.0
	while x < d:
		draw_line(from + dir * x, from + dir * minf(x + step * 0.6, d), color, width)
		x += step


## A small ink pill with a padlock word at the bottom ("Rank 2").
func _chip(box: Rect2, s: float) -> void:
	var font := get_theme_default_font()
	# On a phone no larger than the tile allows, but as near touch size as fits.
	var px := int(maxf(13.0, s * 0.18))
	if UiTheme.small_screen():
		px = int(minf(maxf(px, UiTheme.touch_min_text() * 0.8), s * 0.22))
	var lock := px * 0.8
	var w := font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + s * 0.14 + lock
	var h := px + s * 0.05
	var r := Rect2(Vector2(box.get_center().x - w / 2.0, box.end.y - h - s * 0.05), Vector2(w, h))
	draw_rect(r, STYLE.ink)
	draw_rect(r, STYLE.lock_color, false, 1.5)
	# A small padlock before the words.
	var lc := Vector2(r.position.x + s * 0.05 + lock * 0.5, r.get_center().y + lock * 0.12)
	draw_arc(lc + Vector2(0, -lock * 0.18), lock * 0.28, PI, TAU, 8, STYLE.lock_color, maxf(1.5, lock * 0.14))
	draw_rect(Rect2(lc + Vector2(-lock * 0.42, -lock * 0.18), Vector2(lock * 0.84, lock * 0.6)), STYLE.lock_color)
	draw_string(font, Vector2(r.position.x + s * 0.09 + lock, r.end.y - h * 0.24), chip,
		HORIZONTAL_ALIGNMENT_LEFT, -1, px, STYLE.lock_color)
