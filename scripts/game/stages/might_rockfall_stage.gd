extends "res://scripts/game/stages/might_parts.gd"
## Avalanche: a snow-capped mountain slope rises behind the caster through the wind-up and spills rocks down
## its face; the rolling wave of rocks tumbles forward as a cluster of boulders round the projectile's head,
## each bouncing over its shadow, a snow and dust cloud behind; pebbles and a snow drift stay along the way.

const LOOK := &"might_rockfall"
const AFTER_TICKS := 140
## The slope: its height, width and how far behind the caster its foot stands.
## A peak's front point (share of its width) and the snow cap's share of its height.
const PEAK_FRONT_X := 0.08
const PEAK_FRONT_Y := 0.16
const PEAK_SNOW := 0.34
const SLOPE_H := 190.0
const SLOPE_W := 260.0
const SLOPE_BACK := 30.0
## The massif is at most this many times the hit's half width wide (its height stays).
const SLOPE_PER_HALF := 4.2
## Rocks spilling down the face in the wind-up.
const SPILL := 6
## The boulders round the head: count, size, spread (flat px) and bounce height.
const BOULDERS := 8
const BOULDER := 40.0
const SPREAD := 40.0
const BOUNCE := 26.0
## Pebbles left along the way.
const PEBBLE_EVERY := 30.0
## The snow patch left at the end (radius, px).
const SNOW_R := 34.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_slope(run, feet, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var s := shot(run)
	if not s.seen:
		return
	var start := ground(to_screen(run.origin), flat_dir(run) * 30.0)
	var head: Vector2 = s.pos
	var n := int(start.distance_to(head) / PEBBLE_EVERY)
	for k in n:
		var c := start.lerp(head, (k + 0.5) / maxf(n, 1)) + Vector2((noise(k, 3) - 0.5) * 30.0, (noise(k, 4) - 0.5) * 20.0)
		rock(c, 5.0 + 4.0 * noise(k, 5), k + 60, al, run.colors[0])
	floor_plate(head, SNOW_R, SNOW_R * ArenaView.Y_SCALE, 3.0, style().bone, 0.5 * al)


func draw_air(run: Dictionary, al: float) -> void:
	var s := shot(run)
	if not s.seen:
		return
	var fade := 1.0 if s.alive else clampf(1.0 - float(tick() - int(run.get("shot_end", tick()))) / 12.0, 0.0, 1.0)
	if fade <= 0.0:
		return
	var head: Vector2 = s.pos
	var dir := flat_dir(run)
	var side := dir.orthogonal()
	var age: int = s.age
	var sz := size_of(run)
	# Snow and dust rolling behind.
	dust(ground(head, -dir * 30.0), 50.0, fmod(float(age) / 7.0, 1.0), al * fade, age / 7, 6)
	var order := []
	for k in BOULDERS:
		var off := side * (noise(k, 7) - 0.5) * 2.0 * SPREAD + dir * (noise(k, 9) - 0.5) * SPREAD
		var foot := ground(head, off)
		order.append([foot.y, k, foot])
	order.sort()
	for o in order:
		var k: int = o[1]
		var foot: Vector2 = o[2]
		var hop := absf(sin(float(age) * 0.3 + k * 1.9)) * BOUNCE * (0.5 + 0.5 * noise(k, 11))
		var r := BOULDER * sz * (0.7 + 0.6 * noise(k, 13))
		drop_shadow(foot, hop + r * 0.8, r * 1.8, al * fade)
		v.draw_set_transform(foot - Vector2(0, hop + r * 0.8), float(age) * 0.25 * (1.0 if k % 2 == 0 else -0.8), Vector2.ONE)
		rock(Vector2.ZERO, r, k + 70, al * fade, run.colors[0])
		v.draw_set_transform(Vector2.ZERO)


## One faceted peak standing on `foot`: `w` wide, `h` high, its summit leaning `lean` px, in `tone`.
func _peak(foot: Vector2, w: float, h: float, lean: float, tone: Color, al: float) -> void:
	var st := style()
	var left := foot + Vector2(-w * 0.5, 0)
	var right := foot + Vector2(w * 0.5, 0)
	var front := foot + Vector2(w * PEAK_FRONT_X, w * PEAK_FRONT_Y)
	var tip := foot + Vector2(lean, -h)
	var ridge := tip.lerp(front, 0.5) + Vector2(-w * 0.05, 0)
	var faces := [[PackedVector2Array([left, tip, ridge, front]), lit_tone(tone)],
		[PackedVector2Array([tip, right, front, ridge]), shade_tone(tone)]]
	for f in faces:
		v.draw_colored_polygon(f[0], Color(f[1], al))
		v.draw_polyline(f[0] + PackedVector2Array([f[0][0]]), Color(st.ink, al * 0.9), 2.5)
	var snow := PackedVector2Array([tip.lerp(left, PEAK_SNOW), tip.lerp(left, PEAK_SNOW * 1.5).lerp(tip.lerp(ridge, PEAK_SNOW), 0.5),
		tip.lerp(ridge, PEAK_SNOW * 1.6), tip.lerp(right, PEAK_SNOW * 1.4), tip.lerp(right, PEAK_SNOW), tip])
	v.draw_colored_polygon(PackedVector2Array([tip.lerp(left, PEAK_SNOW), tip.lerp(ridge, PEAK_SNOW * 1.6), tip, ]), Color(lit_tone(st.bone), al))
	v.draw_colored_polygon(PackedVector2Array([tip, tip.lerp(ridge, PEAK_SNOW * 1.6), tip.lerp(right, PEAK_SNOW)]), Color(st.bone.darkened(0.12), al))


## The mountain slope behind the caster: rises through the wind-up, rocks spill down its face, then it sinks.
func _slope(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var rise := ease_out(startup_share(run))
	var sink := clampf(float(at - a.startup - 6) / 16.0, 0.0, 1.0)
	var h := SLOPE_H * size_of(run) * rise * (1.0 - sink)
	if h < 2.0:
		return
	var st := style()
	var dir := ahead(run)
	var sx := -1.0 if dir.x < -0.05 else 1.0
	var foot := ground(feet, -flat_dir(run) * SLOPE_BACK) - Vector2(0, 10.0)
	var w := minf(SLOPE_W * size_of(run), hit_half(run, SLOPE_W) * SLOPE_PER_HALF)
	var peak := foot + Vector2(-sx * w * 0.15, -h)
	cast(foot, w * 0.3, h, al * rise * (1.0 - sink))
	var rock_tone := st.stone_light.lerp(run.colors[0], 0.3).lightened(0.05)
	var gal := al
	# A massif: two lower flanking peaks behind and the great peak in front, each a lit left face, a shaded right
	# face and a snow cap with a ragged edge.
	_peak(foot + Vector2(-w * 0.42, -6.0), w * 0.6, h * 0.66, -sx * w * 0.05, rock_tone.darkened(0.1), gal)
	_peak(foot + Vector2(w * 0.4, -4.0), w * 0.55, h * 0.58, sx * w * 0.05, rock_tone.darkened(0.1), gal)
	_peak(foot, w, h, -sx * w * 0.15, rock_tone, gal)
	# Rocks spill down the forward face.
	for k in count(SPILL):
		var u := fmod(float(at) / 14.0 + float(k) / SPILL, 1.0)
		var p := peak.lerp(foot + Vector2(sx * w * 0.5, 0), u) + Vector2(0, -6.0 * sin(PI * u * 3.0))
		rock(p, 8.0 + 6.0 * noise(k, 3), k + 80, al * (1.0 - sink), run.colors[0])
