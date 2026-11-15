extends "res://scripts/game/stages/wild_parts.gd"
## The lobs that splat (Mire Spit, Pit Spit, Hoard Glob, Grease Slop, Magma Lob, Slag Lob, Spore Cloud,
## Blightspore): a wobbling glob of its own stuff (mud, bog muck, grease, midden with coins, magma with a hot crack,
## slag with a glowing edge) arcs through the air with its shadow below, and lands as a splat on the floor with
## droplets, which stays a while; the spores are a cloud that drifts and leaves a low haze. Colours per `mode`.

const LOOK := &"wild_sp_glob"
const AFTER_TICKS := 150
const ARC := 30.0
const WOBBLE := 0.18
## The splat: radius share of the glob, droplets, ticks it stays and fades.
const SPLAT_SHARE := 1.5
const DROPLETS := 6
## The puddle's edge (share of the hit's radius) and the droplets' reach (the radius over this times their size).
const PUDDLE_FIT := 0.8
const DROPLET_FIT := 1.6
const SPLAT_TICKS := 60
## The grease and the coins' colour.
const PUDDLE_SIDES := 12
const RIM_WIDTH := 7.0
const RIM_HEIGHT := 4.0
const GREASE := Color(0.78, 0.64, 0.2)


func after_ticks() -> int:
	return AFTER_TICKS


## The glob's [glow, core] by mode.
func _body(run: Dictionary) -> Array:
	var c: Array = run.colors
	match mode(run):
		&"mud":
			return [style().dirt, style().dirt.lightened(0.3)]
		&"bog":
			return [Color(c[0]).darkened(0.35), c[1]]
		&"grease":
			return [GREASE, GREASE.lightened(0.35)]
		&"hoard":
			return [style().dirt, style().grace]
		&"magma":
			return [c[0], c[1]]
		&"slag":
			return [c[0].darkened(0.1), c[1]]
	return c


func _kind(run: Dictionary) -> StringName:
	return &"cloud" if mode(run) == &"spores" else &"glob"


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_over(run, feet, _kind(run), al)


func draw_floor(run: Dictionary, al: float) -> void:
	for s in shots(run):
		var drift := mode(run) == &"spores"
		var up := SP_SHOT_LIFT + (0.0 if drift else ARC * sin(PI * s.u))
		drop_shadow(s.foot, up, s.size * (1.4 if drift else 1.0 + 0.4 * (1.0 - sin(PI * s.u))), al * 0.9)
		if drift and not reduced():
			wash(s.foot, s.size * 1.6, Color(run.colors[0], 0.3 * al))
	var hit := impact(run, SPLAT_TICKS)
	if hit.is_empty():
		landing_zone(run, al)
		return
	var body := _body(run)
	var size := hit_radius(run, float(run.get("last_size", 20.0)) * SPLAT_SHARE) * PUDDLE_FIT
	var age: int = hit.age
	var fade := 1.0 - clampf(float(age - SP_IMPACT_TICKS) / SPLAT_TICKS, 0.0, 1.0)
	var grow := ease_out(minf(float(age) / 8.0, 1.0))
	if mode(run) == &"spores":
		wash(hit.foot, size * 1.4, Color(body[0], 0.3 * al * fade))
		floor_ring(hit.foot, size * (0.6 + 0.5 * grow), Color(body[0], 0.95 * al * fade), 2.5)
		return
	# A puddle: a dark pool, a lit skin on it and a raised rim round its edge (a low wave), the near half bright.
	var pr := size * grow
	var pts := PackedVector2Array()
	for k in PUDDLE_SIDES:
		var ang := TAU * k / PUDDLE_SIDES
		pts.append(hit.foot + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * pr * (0.75 + 0.45 * noise(k, int(run.seed))))
	v._inked(pts, shade_tone(Color(body[0], 0.95 * al * fade)), 2.5)
	v.draw_colored_polygon(ellipse_pts(hit.foot + Vector2(0, -pr * 0.04), pr * 0.62, 10), Color(body[0], 0.9 * al * fade))
	floor_wave(hit.foot, pr * 0.85, RIM_WIDTH, RIM_HEIGHT, Color(body[0].lightened(0.1), 1.0), al * fade)
	v.draw_colored_polygon(ellipse_pts(hit.foot + Vector2(-pr * 0.2, -pr * 0.08), pr * 0.2, 8), Color(body[1], 0.55 * al * fade))
	if mode(run) == &"magma" or mode(run) == &"slag":
		floor_ring(hit.foot, pr * 0.5, Color(body[1], 0.95 * al * fade), 2.5)


func draw_air(run: Dictionary, al: float) -> void:
	var body := _body(run)
	var kind := _kind(run)
	for s in shots(run):
		var rise := sin(PI * s.u) if kind == &"glob" else 0.2
		var c: Vector2 = s.foot - Vector2(0, SP_SHOT_LIFT + ARC * rise)
		var size: float = s.size * (1.0 + WOBBLE * sin(tick() * 0.5))
		size = minf(size, float(s.fit))
		echoes(kind, c, s.dir, size, body, al, 0.0, count(2), 16.0, float(s.tail))
		emblem(kind, c, size, body, al, s.dir, 0.0, false)
		if mode(run) == &"hoard":
			for k in 3:
				solid_ball(c + Vector2.from_angle(tick() * 0.2 + k * 2.1) * size * 0.7, 4.0, style().grace, al, false)
		elif mode(run) == &"magma":
			solid_blade(c + Vector2(-size * 0.3, 0), c + Vector2(size * 0.1, size * 0.3), 4.0, body[1], al)
	var hit := impact(run, SPLAT_TICKS)
	if not hit.is_empty() and int(hit.age) <= SP_IMPACT_TICKS:
		var size2 := hit_radius(run, float(run.get("last_size", 20.0)) * 1.4) / DROPLET_FIT
		var u := float(hit.age) / SP_IMPACT_TICKS
		for k in count(DROPLETS):
			var ang := TAU * (k + noise(k, 9) * 0.5) / DROPLETS
			var at: Vector2 = hit.foot + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * size2 * 1.4 * ease_out(u) \
				- Vector2(0, size2 * 0.9 * sin(PI * u))
			solid_ball(at, size2 * 0.2 * (1.0 - u * 0.5), body[0], al * (1.0 - u), false)
			drop_shadow(hit.foot + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * size2 * 1.4 * ease_out(u), size2 * 0.9 * sin(PI * u), size2 * 0.25, al * (1.0 - u))
