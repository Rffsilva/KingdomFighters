extends "res://scripts/game/stages/might_parts.gd"
## Avalanche: a snow-capped mountain slope rises behind the caster through the wind-up and spills rocks down
## its face; the rolling wave of rocks tumbles forward as a cluster of boulders round the projectile's head,
## each bouncing over its shadow, a snow and dust cloud behind; pebbles and a snow drift stay along the way.

const LOOK := &"might_rockfall"
const AFTER_TICKS := 140
## The slope: its height, width and how far behind the caster its foot stands.
const SLOPE_H := 190.0
const SLOPE_W := 260.0
const SLOPE_BACK := 60.0
## Rocks spilling down the face in the wind-up.
const SPILL := 6
## The boulders round the head: count, size, spread (flat px) and bounce height.
const BOULDERS := 5
const BOULDER := 22.0
const SPREAD := 40.0
const BOUNCE := 26.0
## Pebbles left along the way.
const PEBBLE_EVERY := 30.0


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
	v.draw_set_transform(head, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v.draw_circle(Vector2.ZERO, 34.0, Color(style().bone, 0.35 * al))
	v.draw_set_transform(Vector2.ZERO)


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
		shadow(foot, r * 0.9, al * fade)
		v.draw_set_transform(foot - Vector2(0, hop + r * 0.8), float(age) * 0.25 * (1.0 if k % 2 == 0 else -0.8), Vector2.ONE)
		rock(Vector2.ZERO, r, k + 70, al * fade, run.colors[0])
		v.draw_set_transform(Vector2.ZERO)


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
	var w := SLOPE_W * size_of(run)
	var peak := foot + Vector2(-sx * w * 0.15, -h)
	var face := PackedVector2Array([foot + Vector2(-sx * w * 0.55, 0), peak, foot + Vector2(sx * w * 0.5, 0)])
	shadow(foot, w * 0.3, al * rise * (1.0 - sink))
	inked(face, Color(st.stone.lerp(run.colors[0], 0.2), al), INK_HEAVY)
	v.draw_colored_polygon(PackedVector2Array([peak, foot + Vector2(sx * w * 0.5, 0), foot + Vector2(sx * w * 0.05, 0)]),
		Color(st.stone_light.lerp(run.colors[0], 0.25), al))
	# The snow cap.
	var cap := PackedVector2Array([peak, peak + Vector2(sx * w * 0.16, h * 0.3), peak + Vector2(sx * w * 0.04, h * 0.22),
		peak + Vector2(-sx * w * 0.06, h * 0.32), peak + Vector2(-sx * w * 0.14, h * 0.25)])
	inked(cap, Color(st.bone, al), INK)
	# Rocks spill down the forward face.
	for k in count(SPILL):
		var u := fmod(float(at) / 14.0 + float(k) / SPILL, 1.0)
		var p := peak.lerp(foot + Vector2(sx * w * 0.5, 0), u) + Vector2(0, -6.0 * sin(PI * u * 3.0))
		rock(p, 8.0 + 6.0 * noise(k, 3), k + 80, al * (1.0 - sink), run.colors[0])
