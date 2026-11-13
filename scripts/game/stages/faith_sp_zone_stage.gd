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
const MOTES := 8
const MOTE_RISE := 60.0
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
		wash(foot, r * u, Color(colors[0], 0.22 * a))
		match form:
			&"circle":
				floor_ring(foot, r * u, colors, a, 4.0)
				var arm := r * 0.7 * u
				band_line(ground(foot, Vector2(0, -arm)), ground(foot, Vector2(0, arm)), Color(colors[1], a), 4.0)
				band_line(ground(foot, Vector2(-arm * 0.6, -arm * 0.3)), ground(foot, Vector2(arm * 0.6, -arm * 0.3)), Color(colors[1], a), 4.0)
			&"patch":
				var h := r * 0.95 * u
				floor_poly(foot, PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]), Color(colors[0], 0.4 * a), 3.0)
				floor_poly(foot, PackedVector2Array([Vector2(-h * 0.6, -h * 0.6), Vector2(h * 0.6, -h * 0.6), Vector2(h * 0.6, h * 0.6), Vector2(-h * 0.6, h * 0.6)]), Color(colors[1], 0.25 * a), 2.0)
			&"brand":
				floor_ring(foot, r * u, colors, a, 4.0)
			&"seal":
				floor_ring(foot, r * u, colors, a, 4.0)
				for k in 2:
					var tri := PackedVector2Array()
					for n in 3:
						tri.append(Vector2.from_angle(TAU * n / 3.0 + k * PI + turn - PI * 0.5) * r * 0.9 * u)
					tri.append(tri[0])
					var out := PackedVector2Array()
					for q in tri:
						out.append(ground(foot, q))
					band_polyline(out, Color(colors[1], a), 3.0)
			&"rings":
				floor_ring(foot, r * u, colors, a, 4.0)
				floor_ring(foot, r * 0.66 * u, colors, a * 0.8, 3.0)
				for n in SEAL_POINTS:
					var d := Vector2.from_angle(turn + TAU * n / SEAL_POINTS)
					band_line(ground(foot, d * r * 0.66 * u), ground(foot, d * r * u), Color(colors[1], a), 3.0)
			&"pyre":
				floor_ring(foot, r * 0.6 * u, colors, a * 0.8, 3.0)
			&"embers":
				for n in count(EMBERS):
					var at := ground(foot, Vector2.from_angle(TAU * noise(n, int(run.seed))) * r * sqrt(noise(n, 5)) * 1.2)
					var blink := 0.6 + 0.4 * sin(tick() * 0.3 + n)
					inked(PackedVector2Array([at + Vector2(0, -5), at + Vector2(6, 0), at + Vector2(0, 3), at + Vector2(-6, 0)]),
						Color(colors[1], a * blink), 1.5)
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
						flame(p, 30.0 * rise, colors, a, n))
			&"brand":
				stand(foot, func():
					shadow(foot, 18.0, a)
					cross(foot - Vector2(0, CROSS_HEIGHT * 0.5 * rise), CROSS_HEIGHT * rise, colors, a)
					for n in 3:
						tongue(foot + Vector2((n - 1) * 14.0, 0), 28.0 * rise, 14.0, colors, a, n))
			&"pyre":
				stand(foot, func():
					shadow(foot, r * 0.45, a)
					for n in LOGS:
						var ang := PI * n / LOGS + 0.4
						var d := Vector2(cos(ang), sin(ang) * 0.5) * r * LOG_LENGTH * 0.5
						band_line(foot - d - Vector2(0, 6), foot + d - Vector2(0, 6), Color(ArenaView.STYLE.wood_light.lerp(colors[0], 0.2), a), LOG_WIDTH, 4.0)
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
				for n in 2:
					var p := ground(foot, Vector2(-r * 0.4 + n * r * 0.8, 0.0))
					stand(p, func():
						tongue(p, 24.0 * rise, 14.0, colors, a, n))


func _motes(foot: Vector2, r: float, a: float, seed: int, colors: Array, burst: bool) -> void:
	for n in count(MOTES):
		var life := fmod(tick() * 0.025 + noise(n, seed), 1.0)
		var p := ground(foot, Vector2.from_angle(TAU * noise(n, seed + 7)) * r * 0.8 * sqrt(noise(n, seed + 9)))
		var top := p - Vector2(0, life * MOTE_RISE * (1.6 if burst else 1.0))
		stand(p, func():
			v._facet(top, 3.0, Color(colors[1], a * (1.0 - life))))
