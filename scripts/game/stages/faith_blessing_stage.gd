extends "res://scripts/game/stages/faith_parts.gd"
## Blessings the caster calls on itself and its party (Hymn of the Faithful, Second Life, Unbroken Vow, Aegis
## of Flame). The moment of casting, and a short after that follows the caster:
## - hymn: notes of the hymn rise round the caster in a spiral, a halo forms over its head and stays a while.
## - ankh: a flame kindles at its feet and an ankh rises out of it over its head; the heart beats twice (rings
##   on the floor); the ankh fades upward.
## - vow: a sword is planted point down before the caster and an unbroken chain closes round it on the floor;
##   the heal runs out as a ring to the party.
## - aegis: a shield crest with a flame on it rises behind the caster; a ring of fire bursts to the reach and
##   flames stay circling the caster's feet.
## Perspective: rings, the chain and the heart's beats on the floor; the sword, ankh flame and the circling
## flames stand on their foot; notes, halo, ankh and crest are in the air over the caster (its shadow anchors
## them).

const LOOK := &"faith_blessing"
const AFTER_TICKS := 120
## Hymn: notes, their rise and life, the halo's size and height over the feet.
const NOTES := 9
const NOTE_RISE := 110.0
const NOTE_TICKS := 40
const HALO_SIZE := 30.0
const HALO_OVER := 92.0
## Ankh: its size, rise and the beats.
const ANKH_SIZE := 80.0
const ANKH_RISE := 70.0
const BEATS := 2
const BEAT_TICKS := 14
## Vow: sword length, ring radius, chain links.
const SWORD := 84.0
const VOW_RING := 56.0
const VOW_LINKS := 16
## How far ahead of the caster the sword is planted.
const VOW_AHEAD := 44.0
## Aegis: crest size and height, circling flames.
const CREST := 64.0
const CREST_OVER := 70.0
const AURA_FLAMES := 6
const AURA_RADIUS := 34.0

## Per Super: form (hymn, ankh, vow, aegis).
const VARIANTS := {
	&"hymn_of_the_faithful": {"form": &"hymn"},
	&"second_life": {"form": &"ankh"},
	&"unbroken_vow": {"form": &"vow"},
	&"aegis_of_flame": {"form": &"aegis"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"hymn")


## The caster's feet, following it through the after too.
func _feet(run: Dictionary) -> Vector2:
	var me := int(run.get("me", -1))
	if me >= 0 and me < v.sim.fighters.size():
		return to_screen(v.sim.fighters[me].pos)
	return to_screen(run.pos)


## 1 until the after's last stretch, then fading (the dispatcher fades the very end too).
func _stay(run: Dictionary) -> float:
	return clampf(1.0 - float(since_peak(run) - 60) / 50.0, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := _feet(run)
	var g := gather(run)
	var age := since_peak(run)
	var stay := _stay(run)
	wash(c, 70.0, Color(colors[0], 0.2 * al * g * stay))
	match _form(run):
		&"hymn":
			floor_ring(c, 50.0 * ease_out(g), colors, al * stay, 3.0)
		&"ankh":
			for b in BEATS:
				var t := age - b * BEAT_TICKS
				if t >= 0 and t < BEAT_TICKS * 2:
					var u := float(t) / (BEAT_TICKS * 2)
					floor_ring(c, 30.0 + 90.0 * ease_out(u), colors, al * (1.0 - u), 5.0)
		&"vow":
			# The unbroken chain closing round the sword, link by link through the startup.
			var shown := int(VOW_LINKS * ease_out(g))
			for k in shown:
				var a0 := TAU * k / VOW_LINKS
				var p0 := ground(c, Vector2.from_angle(a0) * VOW_RING)
				var p1 := ground(c, Vector2.from_angle(a0 + TAU / VOW_LINKS) * VOW_RING)
				chain(p0, p1, colors, al * stay, 1, 7.0)
			var hr := float((run.head as ActionData).heal_radius)
			if age >= 0 and hr > 0.0:
				var u := clampf(float(age) / 24.0, 0.0, 1.0)
				floor_ring(c, hr * ease_out(u), colors, al * (1.0 - u), 4.0)
		&"aegis":
			if age >= 0:
				var r := float(run.reach) if float(run.reach) > 0.0 else float((run.head as ActionData).area_radius)
				var u := clampf(float(age) / 16.0, 0.0, 1.0)
				floor_ring(c, r * (0.4 + 0.8 * ease_out(u)), colors, al * (1.0 - u), 6.0)
			floor_ring(c, AURA_RADIUS, colors, 0.6 * al * g * stay, 3.0)


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var c := _feet(run)
	var g := gather(run)
	var stay := _stay(run)
	match _form(run):
		&"ankh":
			if not front:
				tongue(c - Vector2(0, 2), 40.0 * g * stay, 30.0, colors, al * stay, 3)
		&"vow":
			var foot := ground(c, Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE * VOW_AHEAD)
			if is_front(run, foot) == front:
				var drive := ease_out(g)
				var top := foot - Vector2(0, SWORD * (0.4 + 0.6 * drive) + (1.0 - drive) * 60.0)
				shadow(foot, 14.0 * drive, al * stay)
				var tip := top + Vector2(0, SWORD)
				inked(PackedVector2Array([tip, top + Vector2(-8, 20), top + Vector2(8, 20)]), Color(colors[0], al * stay), 3.0)
				band_line(top + Vector2(-24, 20), top + Vector2(24, 20), Color(colors[0], al * stay), 8.0)
				band_line(top + Vector2(0, 20), top - Vector2(0, 6), Color(ArenaView.STYLE.wood_light, al * stay), 7.0)
				v._facet(top - Vector2(0, 8), 6.0, Color(colors[1], al * stay))
		&"aegis":
			for k in AURA_FLAMES:
				var d := Vector2.from_angle(tick() * 0.06 + TAU * k / AURA_FLAMES)
				if (d.y >= 0.0) != front:
					continue
				tongue(ground(c, d * AURA_RADIUS), 32.0 * g * stay, 18.0, colors, al * stay, k)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := _feet(run)
	var g := gather(run)
	var age := since_peak(run)
	var stay := _stay(run)
	match _form(run):
		&"hymn":
			for k in count(NOTES):
				var t := run_tick(run) - k * 3
				var u := float(t) / NOTE_TICKS
				if u < 0.0 or u >= 1.0:
					continue
				var ang := TAU * k / NOTES + u * 2.5
				var at := ground(c, Vector2.from_angle(ang) * (40.0 + 20.0 * u)) - Vector2(0, 20.0 + NOTE_RISE * u)
				_note(at, k, colors, al * (1.0 - u))
			halo(c - Vector2(0, HALO_OVER), HALO_SIZE * ease_out(g), colors, al * stay, 0.35, 5.0)
		&"ankh":
			var rise := ease_out(g) + (clampf(float(age) / 60.0, 0.0, 1.0) if age >= 0 else 0.0)
			_ankh(c - Vector2(0, 50.0 + ANKH_RISE * rise), ANKH_SIZE, colors, al * clampf(2.0 - rise, 0.0, 1.0))
		&"aegis":
			var up := ease_out(g)
			_crest(c - Vector2(0, CREST_OVER + 30.0 * up), CREST * (0.6 + 0.4 * up), colors, al * up * stay)


## A note: an inked oval head with a stem and a flag (one or two by k).
func _note(at: Vector2, k: int, colors: Array, al: float) -> void:
	v.draw_set_transform(at, -0.4, Vector2(1.0, 0.7))
	v._facet(Vector2.ZERO, 9.0, Color(ArenaView.STYLE.ink, 0.85 * al))
	v._facet(Vector2.ZERO, 7.0, Color(colors[0], al))
	v.draw_set_transform(Vector2.ZERO)
	band_line(at + Vector2(7, -2), at + Vector2(7, -28), Color(colors[0], al), 3.0)
	band_line(at + Vector2(7, -28), at + Vector2(16, -20), Color(colors[1], al), 3.0)
	if k % 2 == 1:
		band_line(at + Vector2(7, -20), at + Vector2(16, -12), Color(colors[1], al), 3.0)


## An ankh in the air: loop over a T.
func _ankh(c: Vector2, h: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var w := h * 0.12
	var bar := c - Vector2(0, h * 0.1)
	inked(PackedVector2Array([bar + Vector2(-w * 0.8, 0), bar + Vector2(w * 0.8, 0), c + Vector2(w, h * 0.5),
		c + Vector2(-w, h * 0.5)]), Color(colors[0], al), 3.0)
	inked(PackedVector2Array([bar + Vector2(-h * 0.32, -w), bar + Vector2(h * 0.32, -w), bar + Vector2(h * 0.32, w),
		bar + Vector2(-h * 0.32, w)]), Color(colors[0], al), 3.0)
	v.draw_set_transform(bar - Vector2(0, h * 0.22), 0.0, Vector2(0.75, 1.0))
	v._arc(Vector2.ZERO, h * 0.2, 0.0, TAU, 20, Color(ArenaView.STYLE.ink, 0.85 * al), w * 2.0 + 4.0)
	v._arc(Vector2.ZERO, h * 0.2, 0.0, TAU, 20, Color(colors[0], al), w * 2.0)
	v.draw_set_transform(Vector2.ZERO)


## A heater shield crest with a flame on its face.
func _crest(c: Vector2, s: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	inked(PackedVector2Array([c + Vector2(-s * 0.45, -s * 0.5), c + Vector2(s * 0.45, -s * 0.5), c + Vector2(s * 0.45, 0),
		c + Vector2(0, s * 0.55), c + Vector2(-s * 0.45, 0)]), Color(colors[0], al), 4.0)
	inked(PackedVector2Array([c + Vector2(-s * 0.32, -s * 0.38), c + Vector2(s * 0.32, -s * 0.38), c + Vector2(s * 0.32, -s * 0.02),
		c + Vector2(0, s * 0.38), c + Vector2(-s * 0.32, -s * 0.02)]), Color(ArenaView.STYLE.ink.lerp(colors[0], 0.3), al), 2.0)
	tongue(c + Vector2(0, s * 0.22), s * 0.55, s * 0.32, colors, al, 11)
