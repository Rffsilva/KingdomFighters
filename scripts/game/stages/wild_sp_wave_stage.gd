extends "res://scripts/game/stages/wild_parts.gd"
## The waves that run down the line (Reaping Gale, Force Palm, Thunder Clap, Cold Gust, Grave Wail, High Note, Forge
## Wave): each draws one bold thing on the live projectile. A crescent of wind standing on its edge; an open palm
## with rings of force behind it; a clap of two hands that bursts into a bolt and rings; a small tornado (stacked
## squashed rings narrowing up from its foot); a skull whose wail leaves rings; a note with rings; a wall of
## flames standing across the line. Echoes and a floor shadow keep it placed; the landing is a burst of its emblem.

const LOOK := &"wild_sp_wave"
const AFTER_TICKS := 150
## The gust: rings in the funnel, its height (px) and base radius.
const FUNNEL_RINGS := 5
const FUNNEL_H := 120.0
const FUNNEL_R := 36.0
## The flame wall: flames across the line, their spacing and height (px).
const WALL_FLAMES := 7
const WALL_GAP := 26.0
const WALL_H := 90.0
## The wall reaches this far past the hit's half width (px).
const WALL_PAD := 15.0
## The clap: ticks the hands take to meet.
const CLAP_TICKS := 8
## The pressure ring on the floor under a wave's head (share of the head's size).
const FRONT_RING := 2.2
## The crescent rides low and smaller so the foe stays in view: size share, lift (px).
const CRESCENT_SHARE := 1.3
const CRESCENT_LIFT := 16.0


func after_ticks() -> int:
	return AFTER_TICKS


func _burst_kind(run: Dictionary) -> StringName:
	match mode(run):
		&"crescent": return &"crescent"
		&"palm", &"clap": return &"bolt"
		&"gust": return &"swirl"
		&"wail": return &"skull"
		&"note": return &"note"
		&"firewall": return &"flame"
	return &"orb"


## The burst's size: its ring never spreads past the hit's radius plus a little; a thing standing where it struck
## stays within the hit too.
func _burst_size(run: Dictionary) -> float:
	return minf(float(run.get("last_size", 20.0)) * 1.5, (hit_radius(run, 40.0) + SP_BURST_PAD) / SP_BURST_RING)


func _fit_size(run: Dictionary) -> float:
	return (hit_radius(run, 40.0) + SP_SHOT_FIT) / SP_EMBLEM_EXTENT


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var m := mode(run)
	var kind: StringName = {&"crescent": &"crescent", &"palm": &"palm", &"clap": &"palm", &"gust": &"swirl",
		&"wail": &"skull", &"note": &"note", &"firewall": &"flame"}.get(m, &"orb")
	if m == &"clap" and int(run.ended) < 0 and int(run.at) < (run.action as ActionData).startup:
		var u := ease_out(startup_share(run))
		var c := chest(feet) + screen_dir(int(run.facing)) * SP_GATHER_AHEAD
		var gap := 30.0 * (1.0 - u) + 4.0
		emblem(&"palm", c + Vector2(0, -gap), 22.0, run.colors, al, Vector2(0, 1), 0.0)
		emblem(&"palm", c + Vector2(0, gap), 22.0, run.colors, al, Vector2(0, -1), 0.0)
		return
	gather_over(run, feet, kind, al)


func draw_floor(run: Dictionary, al: float) -> void:
	for s in shots(run):
		if mode(run) == &"gust" or mode(run) == &"firewall":
			shadow(s.foot, s.size * 0.9, al * 0.7)
		else:
			drop_shadow(s.foot, SP_SHOT_LIFT, s.size * 1.5, al * 0.9)
		if mode(run) == &"firewall" or mode(run) == &"crescent":
			floor_crack(PackedVector2Array([s.foot - s.dir * minf(60.0, float(s.tail)), s.foot]), 4.0, 2.0, run.colors[0], 0.6 * al, 0.8)
		elif mode(run) != &"gust":
			# The pressure ring the wave pushes along the floor: a raised rim and a ring, the shot riding its front.
			var rr: float = minf(s.size * FRONT_RING, hit_radius(run, 40.0) + SP_BURST_PAD)
			floor_wave(s.foot, rr, 8.0, 7.0, run.colors[0], al * 0.9)
			floor_ring(s.foot, rr * 1.12, Color(run.colors[1], 0.8 * al), 3.0)
	var hit := impact(run)
	if not hit.is_empty():
		burst(_burst_kind(run), hit.foot, int(hit.age), run.colors, _burst_size(run), al, &"ring")


func standing(run: Dictionary, al: float) -> void:
	var m := mode(run)
	if m != &"gust" and m != &"firewall" and m != &"wail":
		return
	for s in shots(run):
		var foot: Vector2 = s.foot
		var dir: Vector2 = s.dir
		var colors: Array = run.colors
		var size: float = s.size
		if m == &"wail":
			stand(foot, func() -> void: _ghost(foot, dir, colors, al), GHOST_H)
		elif m == &"gust":
			stand(foot, func() -> void: _funnel(foot, size, colors, al))
		else:
			var perp := dir.orthogonal().normalized()
			for k in WALL_FLAMES:
				var off := (k - (WALL_FLAMES - 1) * 0.5) * minf(WALL_GAP, (hit_half(run, 60.0) + WALL_PAD) * 2.0 / (WALL_FLAMES - 1))
				var fpos := foot + Vector2(perp.x * off, perp.y * off * ArenaView.Y_SCALE)
				var seed := k + int(run.seed)
				stand(fpos, func() -> void:
					contact_shadow(fpos, 12.0, al)
					flame(fpos, WALL_H * (0.8 + 0.4 * noise(seed, 3)), colors, al, seed + tick() / 3))


## The wail's ghost: a tapering robe that trails to a tail, a skull for a head, two reaching arms; it floats a little
## over the floor, tilted along the line, in the Skill's colours.
const GHOST_H := 96.0
const GHOST_R := 30.0
const GHOST_BOB := 4.0
func _ghost(foot: Vector2, dir: Vector2, colors: Array, al: float) -> void:
	var bob := sin(tick() * 0.2) * GHOST_BOB
	var f := foot - Vector2(0, 8.0 + bob)
	var lean := Vector2(dir.x * 0.25, 0.0)
	var robe: Color = Color(colors[0]).lightened(0.25)
	var prof := [Vector2(5.0, 0.0), Vector2(14.0, 14.0), Vector2(GHOST_R * 0.9, 38.0), Vector2(GHOST_R, 62.0), Vector2(GHOST_R * 0.7, 80.0), Vector2(8.0, GHOST_H - 6.0)]
	solid_lathe(f, prof, Color(robe, 0.92), al, lean, 0.0, false, true)
	for k in 2:
		var sd := -1.0 if k == 0 else 1.0
		var sh := f + Vector2(sd * GHOST_R * 0.8, -58.0)
		solid_blade(sh, sh + dir * 30.0 + Vector2(0, 10.0 * sd), 12.0, robe, al)
	skull_solid(f + Vector2(lean.x * GHOST_H, -GHOST_H + 2.0), 38.0, colors[1], al)


func _funnel(foot: Vector2, size: float, colors: Array, al: float) -> void:
	contact_shadow(foot, FUNNEL_R * 0.8, al)
	var wob := sin(tick() * 0.4) * 4.0
	var rtop := FUNNEL_R + size * 0.3
	var prof := []
	for k in FUNNEL_RINGS:
		var u := float(k) / (FUNNEL_RINGS - 1)
		prof.append(Vector2(rtop * (0.3 + 0.7 * u) * (1.0 + 0.06 * sin(tick() * 0.5 + k * 1.7)), (FUNNEL_H + 6.0) * u))
	solid_lathe(foot, prof, Color(colors[0], 0.8), al, Vector2(wob / FUNNEL_H, 0.0), 0.0, false, true)
	for k in FUNNEL_RINGS - 1:
		var u2 := float(k + 1) / (FUNNEL_RINGS - 1)
		var c := foot - Vector2(-wob * u2, (FUNNEL_H + 6.0) * u2)
		solid_loop(c, rtop * (0.3 + 0.7 * u2) * 1.08, rtop * (0.3 + 0.7 * u2) * ArenaView.Y_SCALE, 0.0, 3.0,
			Color(colors[1], 0.7), al, RING_PART_NEAR)


func draw_air(run: Dictionary, al: float) -> void:
	var m := mode(run)
	var colors: Array = run.colors
	for s in shots(run):
		var dir: Vector2 = s.dir
		var fit: float = s.fit
		var size: float = s.size
		var c: Vector2 = s.foot - Vector2(0, SP_SHOT_LIFT)
		match m:
			&"crescent":
				var low := c + Vector2(0, SP_SHOT_LIFT - CRESCENT_LIFT)
				var cs := minf(size * CRESCENT_SHARE, fit)
				echoes(&"crescent", low, dir, cs, colors, al, 0.0, count(3), 16.0, float(s.tail))
				emblem(&"crescent", low, cs, colors, al, dir, 0.0, false)
			&"palm":
				emblem(&"rings", c - dir * 18.0, minf(size * 1.4, fit), colors, al * 0.8, dir, 0.0, false)
				emblem(&"palm", c, minf(size * 1.5, fit), colors, al, dir, 0.0, false)
			&"clap":
				emblem(&"rings", c - dir * 10.0, minf(size * 1.3, fit), colors, al, dir, 0.0, false)
				emblem(&"bolt", c, minf(size * 1.4, fit), colors, al, dir, 0.0, false)
			&"gust":
				pass
			&"wail":
				emblem(&"rings", c - dir * 22.0, minf(size * 1.5, fit), colors, al * 0.8, dir, 0.0, false)
			&"note":
				emblem(&"rings", c - dir * 16.0, minf(size * 1.4, fit), colors, al * 0.8, dir, 0.0, false)
				emblem(&"note", c + Vector2(0, -4.0 * sin(tick() * 0.4)), minf(size * 1.2, fit), colors, al, dir, 0.0, false)
			&"firewall":
				pass
	var hit := impact(run)
	if not hit.is_empty():
		if m != &"gust" and m != &"firewall":
			linger(_burst_kind(run), hit, minf(float(run.get("last_size", 20.0)) * 1.4, _fit_size(run)), colors, al, run.get("last_dir", Vector2.RIGHT))
		burst(_burst_kind(run), hit.foot, int(hit.age), colors, _burst_size(run), al, &"pieces", 5)
