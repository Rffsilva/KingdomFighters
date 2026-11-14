extends "res://scripts/game/stages/faith_parts.gd"
## The blessings and heals of the Cleric that hit nothing (Special motif, 2026-11-13): an emblem of the
## Skill gathers over the caster's head through the startup, rings out once on the floor at the peak and
## rises away. One class, one emblem per Skill (shield, open book, armour plates, cross, planted sceptre,
## healing drops, sun, folded hands, notes, rising arcs, a flame, an iron saint's crest).
## Perspective: the ring and the light pool on the floor, the emblem in the air over the caster (its shadow
## and pool anchor it), the sceptre stands on its foot.

const LOOK := &"faith_sp_emblem"
const AFTER_TICKS := 46
## The emblem: its size, how high over the feet it hangs, how far it rises while it fades, the fade.
const SIZE := 78.0
const HANG := 205.0
const RISE := 26.0
const FADE_TICKS := 30
## The floor ring (a fighter's size) and the ticks it takes to open.
const RING_RADIUS := 96.0
const RING_TICKS := 12
const POOL_ALPHA := 0.9
## Plates, drops, notes and arcs.
const PLATES := 4
const PLATE_SIZE := 66.0
## The standing pieces: sceptre width, banner size; floor glow and the rising motes.
const SCEPTRE_WIDTH := 14.0
const BANNER := 46.0
const MOTE_COUNT := 10
const MOTE_RISE := 120.0
const PLATE_ORBIT := 64.0
const DROPS := 9
## The drops: their ring round the caster, fall height, size, speed (per tick), splash ring.
const DROP_RING := 62.0
const DROP_FALL := 110.0
const DROP_SIZE := 30.0
const DROP_SPEED := 0.02
const DROP_SPLASH := 12.0
const DROP_COLUMN := 0.7
const NOTES := 4
const ARCS := 3
const ARC_SPEED := 0.02
const NOTES_SPIRAL := 5
const NOTE_SPEED := 0.012
const NOTE_ORBIT := 56.0
const NOTE_CLIMB := 120.0
const SCEPTRE_HEIGHT := 150.0
const SCEPTRE_AHEAD := 30.0
## The drop shadow's width (share of the emblem), the cross's spin per tick, the plates' height over the feet.
## How far in front of the caster the shield stands (flat px) and how far it floats over the floor.
const SHIELD_FRONT := 44.0
const SHIELD_FLOAT := 8.0
const SHADOW_SIZE := 0.9
const CROSS_TURN := 0.03
## How much lighter the Heal cross is than the faith gold, so it reads bright on the dim floor.
const CROSS_BRIGHT := 0.3
const PLATE_HEIGHT := 60.0

## Per Special: emblem.
const VARIANTS := {
	&"aegis_of_faith": {"emblem": &"shield"},
	&"iron_saint": {"emblem": &"saint"},
	&"benediction": {"emblem": &"book"},
	&"blessed_armor": {"emblem": &"plates"},
	&"heal": {"emblem": &"cross"},
	&"martyrs_stand": {"emblem": &"sceptre"},
	&"mending_light": {"emblem": &"drops"},
	&"miracle_of_mending": {"emblem": &"sun"},
	&"penitent_prayer": {"emblem": &"prayer"},
	&"psalm_of_mending": {"emblem": &"notes"},
	&"renewing_aura": {"emblem": &"arcs"},
	&"vigil_flame": {"emblem": &"flame"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _emblem(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("emblem", &"cross")


## 0..1 strength of the emblem: grows through the gather, fades after the hold.
func _life(run: Dictionary) -> float:
	var age := since_peak(run)
	if age < 0:
		return ease_out(gather(run))
	return clampf(1.0 - float(age - RING_TICKS) / FADE_TICKS, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := feet_of(run)
	var g := gather(run)
	var age := since_peak(run)
	if age < 0:
		wash(c, RING_RADIUS * g, Color(colors[0], 0.25 * al * g))
		floor_oval(c, RING_RADIUS * 0.6 * g, colors, al * g * 0.8)
		floor_ring(c, RING_RADIUS * 0.7 * g, colors, al * g * 0.8, 4.0)
		return
	var u := ease_out(float(age) / RING_TICKS)
	var fade := clampf(1.0 - float(age) / (RING_TICKS + FADE_TICKS), 0.0, 1.0)
	floor_oval(c, RING_RADIUS * 0.8, colors, al * fade)
	light_pool(c, RING_RADIUS * 0.9, colors[0], al * fade * POOL_ALPHA)
	floor_wave(c, RING_RADIUS * u, 12.0, 6.0, Color(colors[0], 1.0), al * fade)
	floor_ring(c, RING_RADIUS * u, colors, al * fade, 5.0)
	motes(c, RING_RADIUS * 0.8, MOTE_COUNT, MOTE_RISE, colors, al * fade, int(run.seed))


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var life := _life(run)
	if life <= 0.01:
		return
	var c := feet_of(run)
	var age := maxi(since_peak(run), 0)
	var at := c - Vector2(0, HANG + RISE * ease_out(float(age) / (RING_TICKS + FADE_TICKS)))
	var a := al * life
	var s := SIZE * (0.5 + 0.5 * ease_out(gather(run)))
	var form := _emblem(run)
	if form == &"sceptre":
		_sceptre(run, c, colors, a)
		return
	var sdir := screen_dir(int(run.facing))
	if form in [&"shield", &"saint"]:
		# The shield stands in front of the caster, floating just over the floor, its shadow under it.
		var front := c + sdir * SHIELD_FRONT
		at = front - Vector2(0, s * 1.3 * 0.55 + SHIELD_FLOAT)
		drop_shadow(front, front.y - at.y, s * SHADOW_SIZE, a)
	elif form in [&"book", &"sun", &"flame"]:
		drop_shadow(c, c.y - at.y, s * SHADOW_SIZE, a)
	else:
		shadow(c + Vector2(0, -2), 12.0 * life, a * 0.8)
	match form:
		&"shield":
			shield(at, s * 1.3, colors, a)
		&"saint":
			shield(at, s * 1.5, colors, a)
			for side in [-1.0, 1.0]:
				solid_blade(at + Vector2(side * s * 0.62, -s * 0.5), at + Vector2(side * s * 0.8, -s * 0.2), 8.0, Color(colors[1], 1.0), a)
		&"book":
			book(at, s * 1.6, colors, a, ease_out(gather(run)))
			sun(at - Vector2(0, s * 0.75), s * 0.18, 8, 1.7, colors, a * 0.8, tick() * 0.05)
		&"plates":
			_plates(c, colors, a)
		&"cross":
			var cp := perch(c, -1.0, s * 1.6, colors, a)
			cross(cp, s * 1.6, [Color(colors[0]).lightened(CROSS_BRIGHT), Color(colors[1]).lightened(CROSS_BRIGHT)], a, tick() * CROSS_TURN)
		&"drops":
			_drops(at, s, colors, a, int(run.seed))
		&"sun":
			sun(at, s * 0.7, 12, 1.8, colors, a, tick() * 0.04)
		&"prayer":
			var pp := perch(c, -1.0, s * 1.4, colors, a)
			halo(pp - Vector2(0, s * 0.8), s * 0.5, colors, a, 0.35, 5.0)
			palm(pp + Vector2(-s * 0.12, s * 0.1), s * 1.4, -PI * 0.5 - 0.2, colors, a)
			palm(pp + Vector2(s * 0.12, s * 0.1), s * 1.4, -PI * 0.5 + 0.2, colors, a)
		&"notes":
			# Notes spiral up round the caster, small solid spheres on stems, each with a glow.
			for k in NOTES_SPIRAL:
				var u := fmod(tick() * NOTE_SPEED + float(k) / NOTES_SPIRAL, 1.0)
				var ang := TAU * (float(k) / NOTES_SPIRAL) + u * TAU * 1.2
				var p := c + Vector2(cos(ang) * NOTE_ORBIT, sin(ang) * NOTE_ORBIT * ArenaView.Y_SCALE - 20.0 - u * NOTE_CLIMB)
				wash(p, s * 0.5, Color(colors[1], 0.3 * a))
				note(p, s * 0.9, colors, a * sin(u * PI), c)
		&"arcs":
			# Bold bright rings climb the caster, near and far halves round the body, sparkles on them.
			for k in ARCS:
				var rise := fmod(tick() * ARC_SPEED + float(k) / ARCS, 1.0)
				var ring_a := minf(1.0, a * sin(rise * PI) * 1.4)
				var rc := c - Vector2(0, 14.0 + rise * 110.0)
				var rr := PLATE_ORBIT * (1.4 - 0.3 * rise)
				wash(rc, rr * 0.9, Color(colors[1], 0.25 * ring_a))
				halo(rc, rr, colors, ring_a, 0.3, 11.0, RING_PART_FAR)
				halo(rc, rr, colors, ring_a, 0.3, 11.0, RING_PART_NEAR)
				for q in 3:
					var ang := TAU * noise(q + k * 3, int(run.seed)) + tick() * 0.05
					solid_ball(rc + Vector2(cos(ang) * rr, sin(ang) * rr * 0.3), 3.5, Color(colors[1], 1.0), ring_a, false)
		&"flame":
			flame(at + Vector2(0, s * 0.6), s * 1.4, colors, a, int(run.seed))
			halo(at + Vector2(0, s * 0.6), s * 0.55, colors, a * 0.8, 0.3, 2.5)


func _plates(c: Vector2, colors: Array, a: float) -> void:
	var turn := tick() * 0.07
	var order := []
	for k in PLATES:
		order.append(turn + TAU * k / PLATES)
	order.sort_custom(func(x, y): return sin(x) < sin(y))
	for ang: float in order:
		var p := c + Vector2(cos(ang) * PLATE_ORBIT, sin(ang) * PLATE_ORBIT * ArenaView.Y_SCALE - PLATE_HEIGHT)
		shield(p, PLATE_SIZE * orbit_scale(ang), colors, a * (0.7 if sin(ang) < 0.0 else 1.0))


func _drops(at: Vector2, s: float, colors: Array, a: float, seed: int) -> void:
	# Healing drops fall in a wide ring round the caster (never on it): each a small shaded teardrop, a faint glass column
	# marking the ring's middle.
	var c := at + Vector2(0, HANG)
	for k in DROPS:
		var life := fmod(tick() * DROP_SPEED + noise(k, seed), 1.0)
		var ang := TAU * (float(k) + noise(k, seed + 3) * 0.5) / DROPS
		var ring := DROP_RING * (0.8 + 0.5 * noise(k, seed + 7))
		var foot := c + Vector2(cos(ang) * ring, sin(ang) * ring * ArenaView.Y_SCALE)
		var p := foot - Vector2(0, DROP_FALL * (1.0 - life))
		var h := DROP_SIZE
		var col := Color(colors[0], 1.0)
		var al := a * sin(life * PI)
		solid_spike(p + Vector2(0, h * 0.2), h * 0.9, h * 0.5, col, al)
		solid_ball(p + Vector2(0, h * 0.1), h * 0.3, col, al)
		v._facet(p + Vector2(-h * 0.08, h * 0.02), h * 0.1, Color(colors[1], al))
		if life > 0.9:
			floor_ring(foot, DROP_SPLASH * (life - 0.9) * 10.0, colors, al * 0.6, 2.0)


func _sceptre(run: Dictionary, c: Vector2, colors: Array, a: float) -> void:
	var dir := screen_dir(int(run.facing))
	var foot := c + dir * SCEPTRE_AHEAD
	var rise := ease_out(gather(run))
	var top := foot - Vector2(0, SCEPTRE_HEIGHT * rise)
	cast(foot, SCEPTRE_WIDTH, SCEPTRE_HEIGHT * rise, a)
	solid_pillar(foot, SCEPTRE_HEIGHT * rise, SCEPTRE_WIDTH, Color(colors[0], 1.0), a)
	var flag := PackedVector2Array([top + Vector2(4, 4), top + Vector2(BANNER * rise, 10), top + Vector2(BANNER * rise * 0.7, BANNER * 0.5 * rise), top + Vector2(BANNER * rise, BANNER * rise), top + Vector2(4, BANNER * rise * 0.9)])
	thick(flag, side_vec(5.0), Color(colors[1], 1.0), a)
	solid_ball(top - Vector2(0, 8), 10.0 * rise, Color(colors[1], 1.0), a)
