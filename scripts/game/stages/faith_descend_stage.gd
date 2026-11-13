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
const HEAD_W := 170.0
const HEAD_H := 84.0
const HAFT := 210.0
const HEAD_D := 60.0
const HAFT_W := 20.0
const GLOW_TICKS := 90
const WIND_UP := 1.1
## Crater rays.
const CRATER_RAYS := 10
## The crater's depth, the shock wave's height, the maul head's thickness, the palm's length (share of its size).
const CRATER_DEPTH := 4.0
const SHOCK_HEIGHT := 8.0
const HEAD_DEPTH := 18.0
const HAND_SCALE := 2.4
## The floor y under the falling piece (set before it is drawn).
var _ground_y := 0.0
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
		floor_ring(c, r, colors, al * gather(run) * 0.7, 3.0)
		return
	var u := clampf(float(age) / SHOCK_TICKS, 0.0, 1.0)
	if u < 1.0:
		floor_wave(c, r * (0.6 + 0.8 * ease_out(u)), 9.0, SHOCK_HEIGHT, Color(colors[0], 1.0), al * (1.0 - u))
		floor_wave(c, r * (0.3 + 1.2 * ease_out(u)), 5.0, SHOCK_HEIGHT * 0.6, Color(colors[1], 1.0), al * (1.0 - u))
		wash(c, r * 1.2, Color(colors[0], 0.3 * al * (1.0 - u)))
	var glow := clampf(1.0 - float(age) / GLOW_TICKS, 0.0, 1.0)
	floor_oval(c, r * 0.9, colors, al * glow * 0.8)
	light_pool(c, r * 1.2, colors[0], al * glow)
	if _form(run) == &"hammer":
		_crater(c, r, colors, al)
	else:
		_hand(c, r * PALM_SHARE, ArenaView.Y_SCALE, colors, al * (0.85 if age > REST_TICKS else 1.0), true)


## The hammer's crater: a dark pit, a broken rim and rays.
func _crater(c: Vector2, r: float, colors: Array, al: float) -> void:
	floor_pit(c, r * 0.55, r * 0.55 * ArenaView.Y_SCALE, CRATER_DEPTH, ArenaView.STYLE.ink.lerp(colors[0], 0.15), al)
	for k in CRATER_RAYS:
		var d := Vector2.from_angle(TAU * (k + 0.5 * noise(k, 3)) / CRATER_RAYS)
		var mid := d * r * (0.75 + 0.2 * noise(k, 5))
		floor_crack(PackedVector2Array([ground(c, d * r * 0.5), ground(c, mid + d.orthogonal() * 8.0), ground(c, d * r * 1.05)]),
			4.0, CRATER_DEPTH, Color(colors[0], 1.0), al, 0.5)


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
		_ground_y = c.y
		_hammer(head, swing, colors, a)
		if age == 0:
			light(c, r * 2.5, colors[0])
	else:
		var lift := SKY_HEIGHT * (1.0 - fall)
		var squash := lerpf(1.0, ArenaView.Y_SCALE, fall)
		_ground_y = c.y
		_hand(c - Vector2(0, lift), r * PALM_SHARE * (0.7 + 0.3 * fall), squash, colors, a, false)


## A maul of light: a haft (a blade of wood) up and back from its head, a block head with thickness and a lit
## top, a sunburst on its face, a drop shadow under it.
func _hammer(head: Vector2, swing: float, colors: Array, al: float) -> void:
	var up := Vector2(0, -1).rotated(-swing)
	var side := up.orthogonal()
	var grip := head + up * (HEAD_H * 0.5 + HAFT)
	drop_shadow(Vector2(head.x, _ground_y), _ground_y - head.y, HEAD_W * 0.6, al)
	solid_blade(grip, head, HAFT_W, Color(ArenaView.STYLE.wood_light, 1.0), al)
	var hw := HEAD_W * 0.5
	var hh := HEAD_H * 0.5
	var pts := PackedVector2Array([head + side * hw + up * hh, head - side * hw + up * hh, head - side * hw - up * hh,
		head + side * hw - up * hh])
	var gold := Color(colors[0], 1.0)
	solid_box(head + Vector2(0, hh), HEAD_W, HEAD_D, hh * 2.0, gold, al, 0.0)
	for band in [-0.8, 0.8]:
		solid_box(head + Vector2(band * hw, hh), HEAD_W * 0.12, HEAD_D * 1.08, hh * 2.0 * 1.04, Color(colors[1], 1.0), al, 0.0)
	v._facet(head + Vector2(0, hh * 0.9), hh * 0.5, Color(colors[1], 0.9 * al))


## An open hand of light: a flat box palm with blade fingers (`palm`) coming down onto its shadow; once it has
## struck (`burnt`) its print is sunk into the floor: a pit for the palm and one for each finger.
func _hand(c: Vector2, size: float, squash: float, colors: Array, al: float, burnt: bool) -> void:
	if al <= 0.01:
		return
	if not burnt:
		palm(c, size * HAND_SCALE, -PI * 0.5, colors, al, Vector2(c.x, _ground_y))
		return
	var ink := ArenaView.STYLE.ink.lerp(colors[0], 0.15)
	floor_pit(c + Vector2(0, size * 0.1 * squash), size * 0.36, size * 0.38 * squash, CRATER_DEPTH, ink, al)
	for k in 4:
		var fx := (float(k) - 1.5) * size * 0.2
		floor_pit(c + Vector2(fx, -size * (0.42 + 0.06 * (1.0 if k == 1 or k == 2 else 0.0)) * squash), size * 0.085,
			size * 0.2 * squash, CRATER_DEPTH * 0.7, ink, al)
	floor_ring(c, size * 0.5, colors, al * 0.8, 3.0)
