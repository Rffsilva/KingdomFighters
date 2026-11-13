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
const FUNNEL_H := 70.0
const FUNNEL_R := 24.0
## The flame wall: flames across the line, their spacing and height (px).
const WALL_FLAMES := 5
const WALL_GAP := 20.0
const WALL_H := 34.0
## The clap: ticks the hands take to meet.
const CLAP_TICKS := 8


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
			floor_crack(PackedVector2Array([s.foot - s.dir * 60.0, s.foot]), 4.0, 2.0, run.colors[0], 0.6 * al, 0.8)
	var hit := impact(run)
	if not hit.is_empty():
		burst(_burst_kind(run), hit.foot, int(hit.age), run.colors, float(run.get("last_size", 20.0)) * 1.5, al, &"ring")


func standing(run: Dictionary, al: float) -> void:
	var m := mode(run)
	if m != &"gust" and m != &"firewall":
		return
	for s in shots(run):
		var foot: Vector2 = s.foot
		var dir: Vector2 = s.dir
		var colors: Array = run.colors
		var size: float = s.size
		if m == &"gust":
			stand(foot, func() -> void: _funnel(foot, size, colors, al))
		else:
			var perp := dir.orthogonal().normalized()
			for k in WALL_FLAMES:
				var off := (k - (WALL_FLAMES - 1) * 0.5) * WALL_GAP
				var fpos := foot + Vector2(perp.x * off, perp.y * off * ArenaView.Y_SCALE)
				var seed := k + int(run.seed)
				stand(fpos, func() -> void:
					contact_shadow(fpos, 12.0, al)
					flame(fpos, WALL_H * (0.8 + 0.4 * noise(seed, 3)), colors, al, seed + tick() / 3))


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
		var size: float = s.size
		var c: Vector2 = s.foot - Vector2(0, SP_SHOT_LIFT)
		match m:
			&"crescent":
				echoes(&"crescent", c, dir, size * 1.3, colors, al, 0.0, count(3), 16.0)
				emblem(&"crescent", c, size * 1.3, colors, al, dir, 0.0, false)
			&"palm":
				emblem(&"rings", c - dir * 18.0, size * 1.4, colors, al * 0.8, dir, 0.0, false)
				emblem(&"palm", c, size * 1.5, colors, al, dir, 0.0, false)
			&"clap":
				emblem(&"rings", c - dir * 10.0, size * 1.3, colors, al, dir, 0.0, false)
				emblem(&"bolt", c, size * 1.4, colors, al, dir, 0.0, false)
			&"gust":
				pass
			&"wail":
				emblem(&"rings", c - dir * 22.0, size * 1.5, colors, al * 0.8, dir, 0.0, false)
				emblem(&"skull", c, size, colors, al, dir, 0.0, false)
			&"note":
				emblem(&"rings", c - dir * 16.0, size * 1.4, colors, al * 0.8, dir, 0.0, false)
				emblem(&"note", c + Vector2(0, -4.0 * sin(tick() * 0.4)), size * 1.2, colors, al, dir, 0.0, false)
			&"firewall":
				pass
	var hit := impact(run)
	if not hit.is_empty():
		burst(_burst_kind(run), hit.foot, int(hit.age), colors, float(run.get("last_size", 20.0)) * 1.5, al, &"pieces", 5)
