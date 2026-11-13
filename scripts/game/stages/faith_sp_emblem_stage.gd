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
const SIZE := 60.0
const HANG := 150.0
const RISE := 26.0
const FADE_TICKS := 30
## The floor ring (a fighter's size) and the ticks it takes to open.
const RING_RADIUS := 69.0
const RING_TICKS := 12
const POOL_ALPHA := 0.9
## Plates, drops, notes and arcs.
const PLATES := 4
const PLATE_ORBIT := 45.0
const DROPS := 5
const NOTES := 3
const ARCS := 3
const SCEPTRE_HEIGHT := 117.0
const SCEPTRE_AHEAD := 30.0
## The drop shadow's width (share of the emblem), the cross's spin per tick, the plates' height over the feet.
## How far in front of the caster the shield stands (flat px) and how far it floats over the floor.
const SHIELD_FRONT := 44.0
const SHIELD_FLOAT := 8.0
const SHADOW_SIZE := 0.9
const CROSS_TURN := 0.03
const PLATE_HEIGHT := 38.0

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
		wash(c, RING_RADIUS * g, Color(colors[0], 0.18 * al * g))
		floor_ring(c, RING_RADIUS * 0.5 * g, colors, al * g * 0.8, 3.0)
		return
	var u := ease_out(float(age) / RING_TICKS)
	var fade := clampf(1.0 - float(age) / (RING_TICKS + FADE_TICKS), 0.0, 1.0)
	light_pool(c, RING_RADIUS * 0.7, colors[0], al * fade * POOL_ALPHA)
	floor_ring(c, RING_RADIUS * u, colors, al * fade, 4.0)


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
	elif form in [&"book", &"cross", &"sun", &"prayer", &"flame"]:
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
			cross(at, s * 1.4, colors, a, tick() * CROSS_TURN)
		&"drops":
			_drops(at, s, colors, a, int(run.seed))
		&"sun":
			sun(at, s * 0.5, 12, 1.7, colors, a, tick() * 0.04)
		&"prayer":
			halo(at - Vector2(0, s * 0.5), s * 0.42, colors, a, 0.35, 3.0)
			palm(at + Vector2(-s * 0.1, s * 0.1), s * 0.9, -PI * 0.5 - 0.2, colors, a)
			palm(at + Vector2(s * 0.1, s * 0.1), s * 0.9, -PI * 0.5 + 0.2, colors, a)
		&"notes":
			for k in NOTES:
				var u := float(k) / NOTES
				var p := at + Vector2((u - 0.33) * s * 1.7, -sin(u * PI) * s * 0.4 + sin(tick() * 0.15 + k) * 4.0)
				note(p, s * 0.8, colors, a, c)
		&"arcs":
			for k in ARCS:
				var rise := fmod(tick() * 0.02 + float(k) / ARCS, 1.0)
				var ring_a := a * sin(rise * PI)
				halo(c - Vector2(0, 14.0 + rise * 80.0), PLATE_ORBIT * (1.3 - 0.3 * rise), colors, ring_a, 0.3, 3.0)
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
		shield(p, 20.0 * orbit_scale(ang), colors, a * (0.7 if sin(ang) < 0.0 else 1.0))


func _drops(at: Vector2, s: float, colors: Array, a: float, seed: int) -> void:
	for k in DROPS:
		var life := fmod(tick() * 0.025 + noise(k, seed), 1.0)
		var p := at + Vector2((noise(k, seed + 3) - 0.5) * s * 1.6, s * 0.5 - life * s * 1.2)
		var h := s * 0.32
		var col := Color(colors[0], 1.0)
		solid_spike(p + Vector2(0, h * 0.2), h * 0.9, h * 0.7, col, a * (1.0 - life))
		solid_ball(p + Vector2(0, h * 0.1), h * 0.34, col, a * (1.0 - life))
		v._facet(p + Vector2(-h * 0.08, h * 0.02), h * 0.12, Color(colors[1], a * (1.0 - life)))


func _sceptre(run: Dictionary, c: Vector2, colors: Array, a: float) -> void:
	var dir := screen_dir(int(run.facing))
	var foot := c + dir * SCEPTRE_AHEAD
	var rise := ease_out(gather(run))
	var top := foot - Vector2(0, SCEPTRE_HEIGHT * rise)
	cast(foot, 8.0, SCEPTRE_HEIGHT * rise, a)
	solid_pillar(foot, SCEPTRE_HEIGHT * rise, 8.0, Color(colors[0], 1.0), a)
	cross(top - Vector2(0, 14), 28.0 * rise, colors, a, tick() * CROSS_TURN)
