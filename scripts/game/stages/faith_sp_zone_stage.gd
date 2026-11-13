extends "res://scripts/game/stages/faith_parts.gd"
## What the Cleric and Crusader leave on the ground for a few seconds, as a Special (Special motif,
## 2026-11-13): a warding circle with a cross and rising motes (consecrate), a patch of paving with four
## candle flames (consecrated ground), a burning cross standing on the foe (sacred brand), a hexagram seal
## that flares once (sacred seal), three turning rings with runes (sanctified ground), a pyre of crossed logs
## (pyre of faith), scattered embers (hallowed embers) and a ring of flames round the caster (burning ground).
## Perspective: rings, glyphs, paving and embers on the floor; flames, pyre, cross and motes stand on their
## foot and sort with the fighters; nothing lies above a fighter's head.

const LOOK := &"faith_sp_zone"
const AFTER_TICKS := 30
const FADE_TICKS := 20
const FALLBACK_R := 60.0
const MOTES := 16
const PLATE_SHARE := 0.95
const WAVE_BAND := 12.0
const WAVE_RISE := 6.0
const TILE_RISE := 9.0
const MOTE_SIZE := 4.5
const EMBER_SIZE := 8.0
const BRAND_ARM := 0.8
const MOTE_RISE := 100.0
const CANDLES := 4
const FLAME_RING := 10
const FLAME_HEIGHT := 60.0
const EMBERS := 9
const CROSS_HEIGHT := 117.0
const LOGS := 4
## A pyre log's thickness in px: pale wood with an ink rim so it reads against the stone.
const LOG_WIDTH := 15.0
const LOG_LENGTH := 0.8
const PYRE_FLAMES := 5
const SEAL_POINTS := 6
## Seal walls' height, the candle's height, the brand cross's spin per tick.
const WALL_HEIGHT := 12.0
const CANDLE_HEIGHT := 14.0
const CROSS_TURN := 0.03
const RING_TURN := 0.012

## Per Special: form.
const VARIANTS := {
	&"consecrate": {"form": &"circle"},
	&"consecrated_ground": {"form": &"patch"},
	&"sacred_brand": {"form": &"brand"},
	&"sacred_seal": {"form": &"seal"},
	&"sanctified_ground": {"form": &"rings"},
	&"pyre_of_faith": {"form": &"pyre"},
	&"hallowed_embers": {"form": &"embers"},
	&"burning_ground": {"form": &"flames"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"circle")


func _live(s: Dictionary) -> float:
	var age := int(s.age)
	if age < 0:
		return 0.0
	return clampf(float(int(s.life) - age + FADE_TICKS) / FADE_TICKS, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	for s in ground_strikes(run):
		var foot: Vector2 = s.foot
		var r: float = float(s.r) if float(s.r) > 0.0 else FALLBACK_R
		if int(s.age) < 0:
			var p := float(s.warn)
			floor_ring(foot, r * (1.4 - 0.4 * p), colors, al * (0.35 + 0.5 * p), 3.0)
			continue
		var live := _live(s)
		if live <= 0.0:
			continue
		var a := al * live
		var u := ease_out(float(int(s.age) + 1) / 6.0)
		var turn := float(int(s.age)) * RING_TURN * TAU
		wash(foot, r * u, Color(colors[0], 0.3 * a))
		if form not in [&"patch", &"flames"]:
			floor_oval(foot, r * u * PLATE_SHARE, colors, a)
			floor_wave(foot, r * u, WAVE_BAND, WAVE_RISE, Color(colors[0], 1.0), a)
		match form:
			&"circle":
				floor_ring(foot, r * u, colors, a, 4.0)
				var arm := r * 0.7 * u
				seal_walls(foot, r * u, WALL_HEIGHT, colors, a)
				floor_crack(PackedVector2Array([ground(foot, Vector2(0, -arm)), ground(foot, Vector2(0, arm))]), 5.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), a, 0.6)
				floor_crack(PackedVector2Array([ground(foot, Vector2(-arm * 0.6, -arm * 0.3)), ground(foot, Vector2(arm * 0.6, -arm * 0.3))]), 5.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), a, 0.6)
			&"patch":
				var h := r * 0.95 * u
				solid_slab(foot + Vector2(0, TILE_RISE), h * 2.0, h * 2.0, TILE_RISE, Color(colors[0], 1.0), a, 0.0)
				var top := foot - Vector2(0, 0)
				floor_oval(foot - Vector2(0, TILE_RISE), h * 0.7, colors, a)
				for q in 4:
					var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * q)
					floor_crack(PackedVector2Array([ground(foot - Vector2(0, TILE_RISE), d * h * 0.35), ground(foot - Vector2(0, TILE_RISE), d * h * 0.9)]), 5.0, 1.0, Color(colors[1], 1.0), a, 0.9)
			&"brand":
				floor_ring(foot, r * u, colors, a, 4.0)
				var arm := r * BRAND_ARM * u
				floor_crack(PackedVector2Array([ground(foot, Vector2(0, -arm)), ground(foot, Vector2(0, arm))]), 9.0, 2.0, Color(colors[1], 1.0), a, 0.95)
				floor_crack(PackedVector2Array([ground(foot, Vector2(-arm * 0.7, -arm * 0.2)), ground(foot, Vector2(arm * 0.7, -arm * 0.2))]), 9.0, 2.0, Color(colors[1], 1.0), a, 0.95)
			&"seal":
				floor_ring(foot, r * u, colors, a, 4.0)
				seal_walls(foot, r * u, WALL_HEIGHT, colors, a)
				for k in 2:
					var tri := PackedVector2Array()
					for n in 3:
						tri.append(Vector2.from_angle(TAU * n / 3.0 + k * PI + turn - PI * 0.5) * r * 0.9 * u)
					tri.append(tri[0])
					var out := PackedVector2Array()
					for q in tri:
						out.append(ground(foot, q))
					floor_crack(out, 4.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), a, 0.6)
			&"rings":
				floor_ring(foot, r * u, colors, a, 4.0)
				floor_ring(foot, r * 0.66 * u, colors, a * 0.8, 3.0)
				seal_walls(foot, r * u, WALL_HEIGHT, colors, a)
				for n in SEAL_POINTS:
					var d := Vector2.from_angle(turn + TAU * n / SEAL_POINTS)
					floor_crack(PackedVector2Array([ground(foot, d * r * 0.66 * u), ground(foot, d * r * u)]), 4.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), a, 0.6)
			&"pyre":
				floor_ring(foot, r * 0.6 * u, colors, a * 0.8, 3.0)
			&"embers":
				for n in count(EMBERS):
					var at := ground(foot, Vector2.from_angle(TAU * noise(n, int(run.seed))) * r * sqrt(noise(n, 5)) * 1.2)
					var blink := 0.6 + 0.4 * sin(tick() * 0.3 + n)
					solid_rock(at, EMBER_SIZE, n, Color(colors[1], 1.0), a * blink)
			&"flames":
				floor_ring(foot, r * u, colors, a * 0.8, 3.0)


func stands_itself() -> bool:
	return true


func stand_layer(run: Dictionary, al: float, _front: bool) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	for s in ground_strikes(run):
		var age := int(s.age)
		var live := _live(s)
		if age < 0 or live <= 0.0:
			continue
		var foot: Vector2 = s.foot
		var r: float = float(s.r) if float(s.r) > 0.0 else FALLBACK_R
		var a := al * live
		var seed := int(run.seed)
		var rise := ease_out(float(age + 1) / 6.0)
		match form:
			&"circle", &"rings", &"seal":
				_motes(foot, r, a, seed, colors, form == &"seal")
			&"patch":
				for n in CANDLES:
					var corner := Vector2(1.0 if n % 2 == 0 else -1.0, 1.0 if n < 2 else -1.0) * r * 0.95
					var p := ground(foot, corner)
					stand(p, func():
						shadow(p, 8.0, a)
						solid_post(p, CANDLE_HEIGHT * rise, 7.0, Color(style().bone, 1.0), a)
						flame(p - Vector2(0, CANDLE_HEIGHT * rise), 30.0 * rise, colors, a, n))
			&"brand":
				stand(foot, func():
					shadow(foot, 18.0, a)
					cross(foot - Vector2(0, CROSS_HEIGHT * 0.5 * rise), CROSS_HEIGHT * rise, colors, a, tick() * CROSS_TURN)
					for n in 3:
						tongue(foot + Vector2((n - 1) * 14.0, 0), 28.0 * rise, 14.0, colors, a, n))
			&"pyre":
				stand(foot, func():
					shadow(foot, r * 0.45, a)
					for n in LOGS:
						var ang := PI * n / LOGS + 0.4
						var wood := Color(ArenaView.STYLE.wood_light.lerp(colors[0], 0.2), 1.0)
						solid_box(foot - Vector2(0, (n % 2) * LOG_WIDTH * 0.9), r * LOG_LENGTH, LOG_WIDTH, LOG_WIDTH, wood, a, ang)
					for n in PYRE_FLAMES:
						var d := (float(n) / (PYRE_FLAMES - 1) - 0.5) * r * 0.7
						tongue(foot + Vector2(d, -4 - 6 * absf(d) / r), (FLAME_HEIGHT + 16.0 * (1.0 - absf(d) / r * 2.0)) * rise, 30.0, colors, a, n))
			&"flames":
				for n in count(FLAME_RING):
					var ang := TAU * n / count(FLAME_RING) + 0.2
					var p := ground(foot, Vector2.from_angle(ang) * r)
					stand(p, func():
						tongue(p, FLAME_HEIGHT * rise * (0.8 + 0.4 * noise(n, seed)), 22.0, colors, a, n))
			&"embers":
				for n in 4:
					var p := ground(foot, Vector2.from_angle(TAU * n / 4.0 + 0.7) * r * 0.55)
					stand(p, func():
						tongue(p, 40.0 * rise, 24.0, colors, a, n))


func _motes(foot: Vector2, r: float, a: float, seed: int, colors: Array, burst: bool) -> void:
	for n in count(MOTES):
		var life := fmod(tick() * 0.025 + noise(n, seed), 1.0)
		var p := ground(foot, Vector2.from_angle(TAU * noise(n, seed + 7)) * r * 0.8 * sqrt(noise(n, seed + 9)))
		var top := p - Vector2(0, life * MOTE_RISE * (1.6 if burst else 1.0))
		stand(p, func():
			solid_ball(top, MOTE_SIZE, Color(colors[1], 1.0), a * (1.0 - life), false))
