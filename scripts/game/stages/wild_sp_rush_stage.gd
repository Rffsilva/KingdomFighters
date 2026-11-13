extends "res://scripts/game/stages/wild_parts.gd"
## The rushes and leaps (Lightning Dash, Zephyr Step, Feral Pounce, Battering Ram, Conqueror's Charge, Bulwark March,
## Duellist's Lunge, Warchief's Leap): a trail on the floor from where the caster began to where it is (a lightning
## zigzag, wind dashes, paw prints, dust puffs, a banner's dust, a steel wall's scrape, a thin blade line, a row of
## dots under a leap) and a bold emblem carried at the front (a bolt, leaves, a paw, a ram's head, a flag, a tower
## shield, a long blade, an axe); where it lands, a burst of its emblem. The trail stays a moment and fades.

const LOOK := &"wild_sp_rush"
const AFTER_TICKS := 36
## Spacing of the marks along the trail (px) and the most marks.
const MARK_GAP := 30.0
const MARKS_MAX := 12
## The front emblem: size (px), how far ahead of the caster's chest, and its height share.
const FRONT := 30.0
const FRONT_AHEAD := 34.0
## The ram's length and thickness, the shield row's spacing, the banner's pole height and flag width (px).
const RAM_LEN := 90.0
const RAM_THICK := 22.0
const WALL_SPACING := 34.0
const BANNER_H := 100.0
const BANNER_W := 46.0
## The leap's arc height (px) for the dots under it.
const LEAP_ARC := 70.0


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	return {&"bolt": &"bolt", &"wind": &"leaf", &"paws": &"paw", &"ram": &"stag", &"banner": &"flag",
		&"shield": &"shield", &"lunge": &"blade", &"leap": &"axe"}.get(mode(run), &"orb")


func _trail(run: Dictionary, a: Vector2, b: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var span := b - a
	var length := span.length()
	if length < 6.0:
		return
	var dir := span / length
	var m := mode(run)
	var marks := mini(int(length / MARK_GAP), count(MARKS_MAX))
	match m:
		&"bolt":
			bolt(a, b, Color(colors[1], al), 9.0, int(run.seed) + tick() / 2)
			bolt(a + Vector2(0, 3), b + Vector2(0, 3), Color(colors[0], 0.7 * al), 5.0, int(run.seed) + 7 + tick() / 2)
		&"wind":
			for k in 3:
				var off := Vector2(0, (k - 1) * 14.0)
				band_line(a + off, b + off + dir * 12.0, Color(colors[0], (0.9 - 0.15 * k) * al), 7.0, 2.0, 0.4)
		&"lunge":
			band_line(a, b, Color(colors[1], 0.95 * al), 6.0, 2.0, 0.5)
			band_line(a, b, Color(colors[0], 0.5 * al), 20.0, 0.0, 0.0)
		&"shield":
			band_line(a, b, Color(style().iron, 0.7 * al), 26.0, 3.0, 0.4)
		&"leap":
			for k in marks:
				var u := (k + 0.5) / maxf(marks, 1)
				var lift := LEAP_ARC * sin(PI * u)
				drop_shadow(a.lerp(b, u), lift, 18.0 * (1.0 - 0.4 * sin(PI * u)), 0.8 * al)
				solid_ball(a.lerp(b, u) - Vector2(0, 14.0 + lift), 5.0 + 6.0 * u, colors[0], 0.85 * al, false)
	for k in marks:
		var at := a.lerp(b, (k + 0.5) / maxf(marks, 1))
		match m:
			&"paws":
				var off2 := Vector2(0, (6.0 if k % 2 == 0 else -6.0))
				v.draw_colored_polygon(ellipse_pts(at + off2, 12.0, 8), Color(colors[0], 0.85 * al))
				for t in 3:
					solid_ball(at + off2 + Vector2((t - 1) * 9.0, -10.0 * ArenaView.Y_SCALE), 4.5, colors[0], 0.9 * al, false)
			&"ram", &"banner":
				var r := 12.0 + 12.0 * noise(k, int(run.seed))
				solid_rock(at + Vector2(0, (noise(k, 4) - 0.5) * 16.0), r * 0.7, k + 3, style().dirt, 0.8 * al)
			&"wind":
				if k % 2 == 0:
					emblem(&"leaf", at + Vector2(0, -8.0 - 6.0 * noise(k, 8)), 9.0, colors, 0.8 * al, dir, tick() * 0.3 + k, false)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)
	tl(run)
	_trail(run, to_screen(run.origin), feet, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var fade := 1.0 - clampf(float(since_end(run)) / AFTER_TICKS, 0.0, 1.0)
	_trail(run, to_screen(run.origin), to_screen(run.pos), al * fade)
	if int(run.hit_tick) >= 0:
		burst(_kind(run), to_screen(run.hit_pos), tick() - int(run.hit_tick), run.colors, 34.0, al, &"ring")


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var dir := screen_dir(int(run.facing))
	var kind := _kind(run)
	var started := int(run.at) >= (run.action as ActionData).startup
	if not started:
		gather_over(run, feet, kind, al)
		return
	var c := chest(feet) + dir * FRONT_AHEAD
	match mode(run):
		&"ram":
			# A battering ram: a log carried at the hip, an iron head at its front, its shadow on the floor.
			var back := c - dir * RAM_LEN * 0.6
			var head := c + dir * RAM_LEN * 0.4
			drop_shadow(c + Vector2(0, 30.0), 30.0, RAM_LEN * 0.5, al * 0.8)
			solid_blade(back, head, RAM_THICK, style().wood, al)
			solid_blade(head - dir * 6.0, head + dir * 20.0, RAM_THICK * 1.4, style().iron.lightened(0.3), al)
			solid_ball(head + dir * 18.0, RAM_THICK * 0.55, style().iron.lightened(0.5), al)
		&"shield":
			for k in 3:
				var off := Vector2(0, (k - 1) * WALL_SPACING)
				emblem(&"shield", c + off + dir * (3 - k) * 4.0, FRONT * 1.0, run.colors, al, dir)
		&"banner":
			var foot := c + Vector2(0, 34.0)
			cast(foot, 8.0, BANNER_H, al)
			solid_post(foot, BANNER_H, 8.0, style().wood, al)
			var top := foot - Vector2(0, BANNER_H - 6.0)
			var wave := sin(tick() * 0.3) * 5.0
			var flag := PackedVector2Array([top, top + Vector2(side_of(run) * BANNER_W, 6.0 + wave), top + Vector2(side_of(run) * BANNER_W * 0.8, 20.0),
				top + Vector2(side_of(run) * BANNER_W, 34.0 - wave), top + Vector2(0, 38.0)])
			thick(flag, Vector2(0, 5.0), run.colors[0], al)
		&"lunge":
			var tip := c + dir * 60.0
			solid_blade(chest(feet), tip, 12.0, style().iron.lightened(0.4), al)
			solid_blade(tip - dir * 16.0, tip + dir * 28.0, 18.0, style().iron.lightened(0.6), al)
			solid_ball(chest(feet), 4.0, run.colors[1], al, false)
		&"leap":
			emblem(&"axe", c + Vector2(0, -26.0), FRONT, run.colors, al, dir, -PI * 0.25 * side_of(run))
		_:
			emblem(kind, c, FRONT, run.colors, al, dir, tick() * 0.2)


func draw_air(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) >= 0 and tick() - int(run.hit_tick) <= SP_IMPACT_TICKS:
		burst(_kind(run) if mode(run) != &"ram" else &"rock", to_screen(run.hit_pos), tick() - int(run.hit_tick),
			run.colors, 34.0, al, &"pieces", 5)
