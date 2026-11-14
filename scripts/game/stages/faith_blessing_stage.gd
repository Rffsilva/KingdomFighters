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
const NOTES := 12
const NOTE_RISE := 150.0
const NOTE_TICKS := 64
const HALO_SIZE := 58.0
const HALO_OVER := 104.0
## Ankh: its size, rise and the beats.
const ANKH_SIZE := 150.0
const ANKH_RISE := 30.0
const ANKH_SIDE := 74.0
const BEATS := 2
## A hymn note's size, the ankh's turn per tick.
const NOTE_SIZE := 62.0
const BEAT_TICKS := 14
## Vow: sword length, ring radius, chain links.
const SWORD := 150.0
const VOW_RING := 78.0
const VOW_LINKS := 16
## How far ahead of the caster the sword is planted.
const VOW_AHEAD := 44.0
## Aegis: crest size and height, circling flames.
const CREST := 104.0
const CREST_OVER := 78.0
## The Super-sized floor: glow plate (share of the reach), floor wave band and rise, rising motes, the crest's distance ahead.
const PLATE_R := 110.0
const WAVE_BAND := 14.0
const WAVE_RISE := 7.0
const MOTE_COUNT := 14
const MOTE_RISE := 140.0
const CREST_AHEAD := 50.0
const SWORD_W := 26.0
const LINK := 12.0
const AURA_FLAMES := 8
const AURA_RADIUS := 68.0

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
	wash(c, PLATE_R, Color(colors[0], 0.3 * al * g * stay))
	floor_oval(c, PLATE_R * 0.8 * ease_out(g), colors, al * stay)
	floor_wave(c, PLATE_R * ease_out(g), WAVE_BAND, WAVE_RISE, Color(colors[0], 1.0), al * stay)
	motes(c, PLATE_R * 0.8, MOTE_COUNT, MOTE_RISE, colors, al * stay * g, int(run.seed))
	match _form(run):
		&"hymn":
			floor_ring(c, PLATE_R * 0.9 * ease_out(g), colors, al * stay, 5.0)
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
				chain(p0, p1, colors, al * stay, 1, LINK)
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
				tongue(c - Vector2(0, 2), 90.0 * g * stay, 64.0, colors, al * stay, 3)
		&"vow":
			var foot := ground(c, Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE * VOW_AHEAD)
			if is_front(run, foot) == front:
				var drive := ease_out(g)
				var top := foot - Vector2(0, SWORD * (0.4 + 0.6 * drive) + (1.0 - drive) * 60.0)
				shadow(foot, 24.0 * drive, al * stay)
				var tip := top + Vector2(0, SWORD)
				var guard := top + Vector2(0, 20)
				var wa := al * stay
				cast(foot, 14.0, SWORD * (0.4 + 0.6 * drive), wa)
				tongue(foot + Vector2(0, 2), 50.0 * drive, 38.0, colors, wa * 0.8, 5)
				solid_blade(guard, tip, SWORD_W, Color(colors[0], 1.0), wa)
				solid_box(guard + Vector2(0, 3), 84.0, 16.0, 14.0, Color(colors[0], 1.0), wa)
				solid_post(guard - Vector2(0, 3), 26.0, 7.0, Color(ArenaView.STYLE.wood_light, 1.0), wa)
				solid_ball(top - Vector2(0, 8), 6.0, Color(colors[1], 1.0), wa)
		&"aegis":
			for k in AURA_FLAMES:
				var d := Vector2.from_angle(tick() * 0.06 + TAU * k / AURA_FLAMES)
				if (d.y >= 0.0) != front:
					continue
				tongue(ground(c, d * AURA_RADIUS), 44.0 * g * stay, 26.0, colors, al * stay, k)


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
				var at := ground(c, Vector2.from_angle(ang) * (78.0 + 34.0 * u)) - Vector2(0, 20.0 + NOTE_RISE * u)
				drop_shadow(at + Vector2(0, 20.0 + NOTE_RISE * u), 20.0 + NOTE_RISE * u, 12.0, al * (1.0 - u))
				_note(at, k, colors, al * (1.0 - u))
			halo(c - Vector2(0, HALO_OVER), HALO_SIZE * ease_out(g), colors, al * stay, 0.35, 5.0)
		&"ankh":
			var rise := ease_out(g) + (clampf(float(age) / 60.0, 0.0, 1.0) if age >= 0 else 0.0)
			# The ankh stands up out of the flame beside the caster: it grows from the floor and then floats a little.
			var grow := clampf(rise, 0.15, 1.0)
			var size := ANKH_SIZE * (0.5 + 0.5 * ease_out(grow))
			var h := size * 0.5 + 8.0 + ANKH_RISE * clampf(rise - 1.0, 0.0, 1.0)
			var side := Vector2(-ANKH_SIDE, -6.0)
			wash(c + side, size * 0.8, Color(colors[1], 0.3 * al * stay))
			ankh(c + side - Vector2(0, h), size, colors, al * stay, c + side)
			v._facet(c + side - Vector2(0, h), ANKH_SIZE * 0.55, Color(colors[1], 0.2 * al * stay * g))
		&"aegis":
			var up := ease_out(g)
			var front := c + screen_dir(int(run.facing)) * CREST_AHEAD
			_crest(front - Vector2(0, CREST_OVER * 0.7 + 20.0 * up), CREST * (0.6 + 0.4 * up), colors, al * up * stay, front)


## A note: a ball head, a post stem and a blade flag (`note`); the odd ones carry a second flag.
func _note(at: Vector2, k: int, colors: Array, al: float) -> void:
	wash(at, NOTE_SIZE * 0.6, Color(colors[1], 0.35 * al))
	note(at, NOTE_SIZE, colors, al)
	if k % 2 == 1:
		var top := at + Vector2(NOTE_SIZE * 0.16, -NOTE_SIZE * 0.7)
		solid_blade(top, top + Vector2(NOTE_SIZE * 0.38, NOTE_SIZE * 0.34), NOTE_SIZE * 0.16, Color(colors[0], 1.0), al)


## A heater shield crest (a turning slab) with a flame on its face.
func _crest(c: Vector2, s: float, colors: Array, al: float, ground_at: Vector2) -> void:
	if al <= 0.01:
		return
	# A bright three-sided heater: gold-lit, a bold rim in the faith's core colour, the flame on its face.
	wash(c, s * 0.9, Color(colors[1], 0.3 * al))
	shield(c, s * 1.25, [Color(colors[0]).lightened(0.2), Color(style().grace)], al, ground_at)
	tongue(c + Vector2(0, s * 0.22), s * 0.55, s * 0.32, colors, al, 11)
