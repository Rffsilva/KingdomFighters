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
## A seal or ember bed is drawn at least this wide so it reads (the hit's own reach can be smaller).
const ZONE_MIN_R := 66.0
const MOTES := 22
const PLATE_SHARE := 0.95
const WAVE_BAND := 12.0
const WAVE_RISE := 6.0
const TILE_RISE := 9.0
const MOTE_SIZE := 7.0
const EMBER_SIZE := 13.0
const BRAND_ARM := 0.8
const MOTE_RISE := 130.0
const CANDLES := 4
const FLAME_RING := 10
const FLAME_HEIGHT := 60.0
const EMBERS := 24
const BED_DARK := 0.55
const PULSE_RATE := 0.25
const CROSS_HEIGHT := 150.0
const LOGS := 4
## A pyre log's thickness in px: pale wood with an ink rim so it reads against the stone.
const LOG_WIDTH := 15.0
const LOG_LENGTH := 0.8
const PYRE_FLAMES := 5
const SEAL_POINTS := 6
## Seal walls' height, the candle's height, the brand cross's spin per tick.
const WALL_HEIGHT := 28.0
const CANDLE_HEIGHT := 14.0
const CROSS_TURN := 0.03
const RING_TURN := 0.012
## The raised gold disc under a seal or patch: its height and the share of the reach it covers.
const DISC_HEIGHT := 8.0
const DISC_SHARE := 0.98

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
		var r: float = maxf(float(s.r) if float(s.r) > 0.0 else FALLBACK_R, ZONE_MIN_R if form in [&"seal", &"embers"] else 0.0)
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
		if form in [&"circle", &"seal", &"rings", &"patch"]:
			var dr := r * u * DISC_SHARE
			floor_plate(foot, dr, dr * ArenaView.Y_SCALE, DISC_HEIGHT, Color(colors[0], 1.0).darkened(0.1), a)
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
				floor_ring(foot - Vector2(0, DISC_HEIGHT), h * 0.92, colors, a, 5.0)
				floor_ring(foot - Vector2(0, DISC_HEIGHT), h * 0.6, colors, a * 0.8, 3.0)
				for q in 8:
					var d := Vector2.from_angle(TAU * q / 8.0 + turn)
					floor_crack(PackedVector2Array([ground(foot - Vector2(0, DISC_HEIGHT), d * h * 0.62), ground(foot - Vector2(0, DISC_HEIGHT), d * h * 0.9)]), 6.0, 1.0, Color(colors[1], 1.0), a, 0.9)
			&"brand":
				floor_ring(foot, r * u, colors, a, 4.0)
				var arm := r * BRAND_ARM * u
				floor_crack(PackedVector2Array([ground(foot, Vector2(0, -arm)), ground(foot, Vector2(0, arm))]), 9.0, 2.0, Color(colors[1], 1.0), a, 0.95)
				floor_crack(PackedVector2Array([ground(foot, Vector2(-arm * 0.7, -arm * 0.2)), ground(foot, Vector2(arm * 0.7, -arm * 0.2))]), 9.0, 2.0, Color(colors[1], 1.0), a, 0.95)
			&"seal":
				# A raised rune seal: a bright thick rim, taller lit walls, a pulse breathing through the whole disc.
				var pulse := 0.6 + 0.4 * sin(tick() * PULSE_RATE)
				wash(foot, r * u * 1.15, Color(colors[1], 0.3 * a * pulse))
				floor_ring(foot, r * u, colors, a, 9.0)
				floor_ring(foot, r * u * 0.88, colors, a * 0.8, 4.0)
				seal_walls(foot, r * u, WALL_HEIGHT * 1.4, colors, a)
				for k in 2:
					var tri := PackedVector2Array()
					for n in 3:
						tri.append(Vector2.from_angle(TAU * n / 3.0 + k * PI + turn - PI * 0.5) * r * 0.9 * u)
					tri.append(tri[0])
					var out := PackedVector2Array()
					for q in tri:
						out.append(ground(foot, q))
					floor_crack(out, 8.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), a, 0.6 + 0.4 * pulse)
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
				# A bed of coals: a dark charred plate with a glowing rim, bright coals across it, sparks rising.
				light_pool(foot, r * 1.3 * u, colors[0], a * 0.8)
				floor_plate(foot, r * 0.95 * u, r * 0.95 * u * ArenaView.Y_SCALE, DISC_HEIGHT * 0.6, style().ink.lerp(colors[0], 0.25), a)
				floor_ring(foot, r * 0.95 * u, colors, a, 9.0)
				floor_ring(foot, r * 0.8 * u, [colors[1], colors[0]], a * 0.7, 4.0)
				for n in count(EMBERS):
					var at := ground(foot, Vector2.from_angle(TAU * (n + 0.3 * noise(n, 5)) / count(EMBERS)) * r * (0.75 + 0.3 * noise(n, int(run.seed))))
					var blink := 0.6 + 0.4 * sin(tick() * 0.3 + n)
					wash(at, EMBER_SIZE * 1.6, Color(colors[0], 0.5 * a * blink))
					solid_rock(at, EMBER_SIZE * 0.8, n, Color(colors[1], 1.0).lightened(0.2), a * blink)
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
		var r: float = maxf(float(s.r) if float(s.r) > 0.0 else FALLBACK_R, ZONE_MIN_R if form in [&"seal", &"embers"] else 0.0)
		var a := al * live
		var seed := int(run.seed)
		var rise := ease_out(float(age + 1) / 6.0)
		match form:
			&"circle", &"rings", &"seal", &"patch", &"embers":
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
					var p := ground(foot, Vector2.from_angle(TAU * n / 4.0 + 0.7) * r * 0.75)
					stand(p, func():
						tongue(p, 56.0 * rise, 28.0, colors, a, n))


func _motes(foot: Vector2, r: float, a: float, seed: int, colors: Array, burst: bool) -> void:
	for n in count(MOTES):
		var life := fmod(tick() * 0.025 + noise(n, seed), 1.0)
		var p := ground(foot, Vector2.from_angle(TAU * noise(n, seed + 7)) * r * 0.8 * sqrt(noise(n, seed + 9)))
		var top := p - Vector2(0, life * MOTE_RISE * (1.6 if burst else 1.0))
		stand(p, func():
			solid_ball(top, MOTE_SIZE, Color(colors[1], 1.0), a * (1.0 - life), false))
