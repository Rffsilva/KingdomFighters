extends "res://scripts/game/stages/faith_parts.gd"
## A colossal thing of light comes down on the foe (Hammer of Dawn, Palm of Heaven). Before: its shadow
## spreads on the floor under the foe while it hangs high in the sky, winding up (the hammer swings back, the
## palm turns flat). Peak: it drops onto its shadow and slams; shock rings run out to its radius. After: a
## crater with rays (the hammer) or a burnt palm print (the palm) stays on the floor.
## Perspective: the shadow, rings and the print lie on the floor; the hammer and the palm are in the air over
## their shadow, which grows as they near it.

const LOOK := &"faith_descend"
const AFTER_TICKS := 140
## How high it hangs at the start of the gather (px over its spot) and the ticks of the final drop.
const SKY_HEIGHT := 260.0
const DROP_TICKS := 6
## Ticks it rests on the floor after the slam, and the shock rings' life.
const REST_TICKS := 16
const REST_FADE := 8
const SHOCK_TICKS := 18
## Hammer: head width and height, haft length, wind-up angle (radians).
const HEAD_W := 120.0
const HEAD_H := 62.0
const HAFT := 150.0
const WIND_UP := 1.1
## Crater rays.
const CRATER_RAYS := 10
## Palm: its size (share of the projectile's radius).
const PALM_SHARE := 0.95

## The falling piece sorts this many px in front of its spot (over the foe it lands on).
const DESCEND_SORT := 1.0
## Per Super: form (hammer, palm).
const VARIANTS := {
	&"hammer_of_dawn": {"form": &"hammer"},
	&"buddhas_palm": {"form": &"palm"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"hammer")


func _r(run: Dictionary) -> float:
	var a: ActionData = run.head
	return float(a.projectile.radius) if a.projectile != null else 100.0


func _spot(run: Dictionary) -> Vector2:
	var me := int(run.get("me", -1))
	var f: FighterState = v.sim.fighters[me] if not ended(run) and me >= 0 and me < v.sim.fighters.size() else null
	return track_spot(run, f)


## 0 high in the sky .. 1 on the floor (the drop comes in the last DROP_TICKS of the startup).
func _fall(run: Dictionary) -> float:
	var to_peak := -since_peak(run)
	if to_peak <= 0:
		return 1.0
	if to_peak > DROP_TICKS:
		return 0.15 * gather(run)
	return lerpf(0.15, 1.0, ease_in(1.0 - float(to_peak) / DROP_TICKS))


func floor_layer(run: Dictionary, al: float) -> void:
	var c := _spot(run)
	var r := _r(run)
	var colors: Array = run.colors
	var fall := _fall(run)
	var age := since_peak(run)
	if age < 0:
		# The shadow, growing and darkening as it nears; a warning ring at its radius.
		shadow(c, r * (0.4 + 0.6 * fall), al * (0.4 + 0.6 * fall))
		floor_arc(c, r, 0.0, TAU, Color(colors[0], 0.5 * al * gather(run)), 3.0)
		return
	var u := clampf(float(age) / SHOCK_TICKS, 0.0, 1.0)
	if u < 1.0:
		floor_arc(c, r * (0.6 + 0.8 * ease_out(u)), 0.0, TAU, Color(colors[0], al * (1.0 - u)), 6.0)
		floor_arc(c, r * (0.3 + 1.2 * ease_out(u)), 0.0, TAU, Color(colors[1], al * (1.0 - u)), 3.0)
		wash(c, r * 1.2, Color(colors[0], 0.3 * al * (1.0 - u)))
	if _form(run) == &"hammer":
		_crater(c, r, colors, al)
	else:
		_hand(c, r * PALM_SHARE, ArenaView.Y_SCALE, colors, al * (0.85 if age > REST_TICKS else 1.0), true)


## The hammer's crater: a dark pit, a broken rim and rays.
func _crater(c: Vector2, r: float, colors: Array, al: float) -> void:
	v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._facet(Vector2.ZERO, r * 0.55, Color(ArenaView.STYLE.ink, 0.55 * al))
	v.draw_set_transform(Vector2.ZERO)
	for k in CRATER_RAYS:
		var d := Vector2.from_angle(TAU * (k + 0.5 * noise(k, 3)) / CRATER_RAYS)
		var mid := d * r * (0.75 + 0.2 * noise(k, 5))
		band_polyline(PackedVector2Array([ground(c, d * r * 0.5), ground(c, mid + d.orthogonal() * 8.0), ground(c, d * r * 1.05)]),
			Color(colors[0], al), 3.0)
	floor_arc(c, r * 0.55, 0.0, TAU, Color(colors[1], al), 3.0)


## The hammer's head and the palm come down onto the foe's spot: they sort with every fighter at that spot
## (in front of the foe, behind anyone nearer the camera), their shadow on the floor (floor_layer).
func standing(run: Dictionary, al: float) -> void:
	if since_peak(run) > REST_TICKS:
		return
	stand(_spot(run) + Vector2(0, DESCEND_SORT), func(): _descend(run, al))


func _descend(run: Dictionary, al: float) -> void:
	var age := since_peak(run)
	if age > REST_TICKS:
		return
	var c := _spot(run)
	var r := _r(run)
	var colors: Array = run.colors
	var fall := _fall(run)
	var rest := clampf(float(REST_TICKS - age) / REST_FADE, 0.0, 1.0)
	var a := al * ease_out(gather(run) * 2.0) * rest
	if _form(run) == &"hammer":
		# The head over its shadow, swung back through the gather and brought upright by the drop.
		var lift := SKY_HEIGHT * (1.0 - fall)
		var swing := WIND_UP * (1.0 - fall)
		var head := c - Vector2(0, HEAD_H * 0.5 + lift)
		_hammer(head, swing, colors, a)
		if age == 0:
			light(c, r * 2.5, colors[0])
	else:
		if age >= 0:
			return
		var lift := SKY_HEIGHT * (1.0 - fall)
		var squash := lerpf(1.0, ArenaView.Y_SCALE, fall)
		_hand(c - Vector2(0, lift), r * PALM_SHARE * (0.7 + 0.3 * fall), squash, colors, a, false)


## A maul of light: a haft up and back from its head, an inked block head with a sunburst on its face.
func _hammer(head: Vector2, swing: float, colors: Array, al: float) -> void:
	var up := Vector2(0, -1).rotated(-swing)
	var side := up.orthogonal()
	var grip := head + up * (HEAD_H * 0.5 + HAFT)
	band_line(head, grip, Color(ArenaView.STYLE.wood_light, al), 10.0)
	var hw := HEAD_W * 0.5
	var hh := HEAD_H * 0.5
	var pts := PackedVector2Array([head + side * hw + up * hh, head - side * hw + up * hh, head - side * hw - up * hh,
		head + side * hw - up * hh])
	inked(pts, Color(colors[0], al), 4.0)
	inked(PackedVector2Array([head + side * hw * 0.8 + up * hh * 0.6, head - side * hw * 0.8 + up * hh * 0.6,
		head - side * hw * 0.8 - up * hh * 0.6, head + side * hw * 0.8 - up * hh * 0.6]), Color(colors[1], 0.6 * al), 2.0)
	sun(head + side * 0.0, hh * 0.45, 8, 1.6, colors, al, tick() * 0.05)


## An open hand of light: the palm and five fingers, `size` across; `squash` lays it toward the floor.
func _hand(c: Vector2, size: float, squash: float, colors: Array, al: float, burnt: bool) -> void:
	if al <= 0.01:
		return
	var fill := Color(ArenaView.STYLE.ink, 0.45 * al) if burnt else Color(colors[0], 0.9 * al)
	var palm := PackedVector2Array()
	for k in 10:
		var ang := TAU * k / 10.0
		palm.append(Vector2(cos(ang) * size * 0.36, sin(ang) * size * 0.38 + size * 0.1))
	_poly(c, palm, squash, fill, 3.0)
	# Fingers: four fanned up, the thumb out to the side.
	var fingers := [[-0.27, 0.34, -0.12], [-0.09, 0.42, -0.04], [0.09, 0.4, 0.04], [0.26, 0.32, 0.12]]
	for fd in fingers:
		var base := Vector2(size * float(fd[0]), -size * 0.18)
		var dir := Vector2(0, -1).rotated(float(fd[2]))
		var flen := size * float(fd[1])
		var o := dir.orthogonal() * size * 0.07
		_poly(c, PackedVector2Array([base + o, base + dir * flen + o * 0.8, base + dir * (flen + size * 0.05),
			base + dir * flen - o * 0.8, base - o]), squash, fill, 3.0)
	var tb := Vector2(-size * 0.32, size * 0.05)
	var td := Vector2(-1, -0.6).normalized()
	var to := td.orthogonal() * size * 0.08
	_poly(c, PackedVector2Array([tb + to, tb + td * size * 0.32 + to, tb + td * size * 0.36, tb + td * size * 0.32 - to, tb - to]),
		squash, fill, 3.0)
	if not burnt:
		_poly(c, PackedVector2Array([Vector2(-size * 0.12, 0), Vector2(0, -size * 0.12), Vector2(size * 0.12, 0),
			Vector2(0, size * 0.12)]), squash, Color(colors[1], al), 2.0)
	else:
		v.draw_set_transform(c, 0.0, Vector2(1.0, squash))
		v._arc(Vector2(0, size * 0.1), size * 0.5, 0.0, TAU, 24, Color(colors[0], 0.8 * al), 3.0)
		v.draw_set_transform(Vector2.ZERO)


func _poly(c: Vector2, pts: PackedVector2Array, squash: float, fill: Color, w: float) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(p.x, p.y * squash))
	inked(out, fill, w)
