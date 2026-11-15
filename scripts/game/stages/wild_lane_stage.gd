extends "res://scripts/game/stages/wild_parts.gd"
## The trophy lanes (Dread Rend, Bomb Line). Blade: a giant spectral blade rises behind the caster through the
## startup and thrusts down the lane to the reach, its shadow running along the floor under it, and leaves a
## rent in the floor. Bombs: the Bomb King's lit bombs set down in a line ahead, joined by a burning fuse that
## runs from the caster's hand to each in turn; each bursts in a ring of fire and leaves a scorch mark.

const LOOK := &"wild_lane"
const AFTER_TICKS := 110
## The spectral blade: its length and width (px), how high it rides over the floor.
const BLADE := 150.0
const BLADE_W := 36.0
const BLADE_HEIGHT := 30.0
## The bombs: the spark's size, the burst's size (times the bomb's burst radius), ticks it shows.
const SPARK := 22.0
const BURST_TICKS := 30
const BURST_SHARE := 1.0
const FUSE_HEIGHT := 6.0
## The lit fuse's width and glow opacity, the bomb's size and its shadow (px).
const FUSE_W := 7.0
const FUSE_GLOW := 0.9
const BOMB_R := 20.0
## The row runs on past the farthest live bomb by this share, so the bombs lie apart.
const BOMB_REACH := 1.0
## The least reach of the lane (px) and a body's radius.
const MIN_REACH := 110.0
const BODY_R := 20.0
## Bombs in the row, ticks between one blast and the next, a blast's radius (px).
const BOMB_ROW := 4
const BLAST_STAGGER := 3
const BLAST_R := 90.0
const BOMB_SHADOW := 26.0
## The row zigzags: bombs alternate this many px up and down off the line, so none hides another.
const BOMB_ZIG := 16.0


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	# The lane runs to where the blow really ends (the far end less a body's radius).
	return maxf(hit_far(run, float(run.reach)) - BODY_R, MIN_REACH)


func _since(run: Dictionary) -> int:
	var a: ActionData = run.action
	return since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)


func _dir(run: Dictionary) -> Vector2:
	return (Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE).normalized()


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var since := _since(run)
	var d := _dir(run)
	var reach := _reach(run)
	if mode(run) == &"bombs":
		_bombs_floor(run, feet, al)
		return
	# The lane marked on the floor, filling ahead through the startup.
	var u := ease_out(startup_share(run)) if since < 0 else 1.0
	var fade := 1.0 - clampf(float(since - 10) / 14.0, 0.0, 1.0)
	var a := ground(feet, d * 14.0)
	var b := ground(feet, d * (14.0 + reach * u))
	floor_crack(PackedVector2Array([a, b]), 10.0 * grand(run), 3.0, colors[0], 0.7 * al * fade, 0.5)
	if since >= 0 and since < 12:
		wash(ground(feet, d * reach * 0.5), reach * 0.5, Color(colors[0], 0.2 * al * fade))
	if since == 0:
		light(ground(feet, d * reach * 0.6), reach, colors[0])
	if d.y < 0.0:
		_blade(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if mode(run) == &"bombs":
		_bombs_air(run, feet, al)
	elif _dir(run).y >= 0.0:
		_blade(run, feet, al)


## The spectral blade: rises point up behind the caster, then thrusts flat down the lane, a shadow under it.
func _blade(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var since := _since(run)
	var d := _dir(run)
	var reach := _reach(run)
	var fade := al * (1.0 - clampf(float(since - 8) / 10.0, 0.0, 1.0))
	if fade <= 0.01:
		return
	var sd := ground(Vector2.ZERO, d).normalized()
	var length := BLADE * g
	var hilt: Vector2
	var tip: Vector2
	var foot: Vector2
	if since < 0:
		# Raised: point up over the shoulder, gathering.
		var u := ease_out(startup_share(run))
		foot = ground(feet, -d * 12.0)
		hilt = foot - Vector2(0, 40.0 * g)
		tip = hilt - Vector2(0, length * u)
		shadow(foot, 14.0 * g * u, fade * u)
	else:
		# Thrust: flat over the lane, the hilt past the caster, the point out at the reach.
		var u := ease_out(clampf(float(since + 1) / 4.0, 0.0, 1.0))
		var far := ground(feet, d * (reach * u + 10.0))
		foot = far
		tip = far - Vector2(0, BLADE_HEIGHT * g)
		hilt = tip - sd * length
		drop_shadow(far - sd * length * 0.5, BLADE_HEIGHT * g, length * 0.7, fade)
	var axis := (tip - hilt).normalized()
	var side := axis.orthogonal() * BLADE_W * g * 0.5
	# A sword: a two-faced blade with a lit core, a crossguard bar and a grip with a pommel ball.
	solid_blade(hilt, tip, BLADE_W * g * 1.4, Color(colors[0], 0.95), fade)
	solid_blade(hilt + axis * 6.0, tip - axis * BLADE_W * g, BLADE_W * g * 0.4, colors[1], fade)
	solid_blade(hilt + side * 1.8, hilt - side * 1.8, 7.0, style().iron.lightened(0.2), fade)
	solid_blade(hilt, hilt - axis * 22.0 * g, 7.0, style().wood, fade)
	solid_ball(hilt - axis * 24.0 * g, 5.0, style().iron.lightened(0.2), fade, false)
	if since >= 0 and since < 6:
		for k in 3:
			var back := hilt - axis * (16.0 + 18.0 * k) * g
			solid_blade(back + side, back - side, 4.0, colors[1], 0.5 * fade * (1.0 - k / 3.0))


# --- Bombs ---

## The live bombs of the run, in the order they lie from the caster.
func _bombs(run: Dictionary, feet: Vector2) -> Array:
	var out := run_projectiles(run)
	out.sort_custom(func(a, b) -> bool: return to_screen(a.pos).distance_to(feet) < to_screen(b.pos).distance_to(feet))
	return out


## The row of bombs: BOMB_ROW bombs strung along the line from the caster to the farthest live bomb, remembered in
## run.bomb_row (screen spots), each blasting in turn once the real bombs are gone (run.bomb_gone is that tick).
func _row(run: Dictionary, feet: Vector2) -> Array:
	var live := _bombs(run, feet)
	var now := tick()
	var row: Array = run.get("bomb_row", [])
	if not live.is_empty():
		var far := to_screen(live[live.size() - 1].pos)
		row = []
		for n in BOMB_ROW:
			row.append(feet.lerp(far, float(n + 1) / BOMB_ROW * BOMB_REACH) + Vector2(0, BOMB_ZIG if n % 2 == 0 else -BOMB_ZIG))
		run.bomb_row = row
		run.bomb_gone = -1
	elif not row.is_empty() and int(run.get("bomb_gone", -1)) < 0:
		run.bomb_gone = now
	return row


## Ticks since bomb n blasted (negative while it still lies there, or when nothing is gone yet).
func _blast_age(run: Dictionary, n: int) -> int:
	var gone := int(run.get("bomb_gone", -1))
	return -1 if gone < 0 else tick() - gone - n * BLAST_STAGGER


func _bombs_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var row := _row(run, feet)
	# The fuse runs along the floor from the caster through every bomb, burning bright.
	var fuse := PackedVector2Array([feet])
	for at: Vector2 in row:
		fuse.append(at)
	if fuse.size() > 1 and int(run.get("bomb_gone", -1)) < 0:
		floor_crack(fuse, FUSE_W, 2.0, style().wood_dark, al, 0.0)
		for n in fuse.size() - 1:
			band_line(fuse[n], fuse[n + 1], Color(colors[1], FUSE_GLOW * al), FUSE_W * 0.6, 2.0, 0.6)
	for n in row.size():
		var age := _blast_age(run, n)
		if age < 0:
			shadow(row[n], BOMB_SHADOW * grand(run), al)
			zone_mark(row[n], hit_radius(run, BLAST_R * grand(run)) * ZONE_FIT, colors[0], al)
		elif age <= BURST_TICKS:
			var u := ease_out(float(age) / BURST_TICKS)
			var r := hit_radius(run, BLAST_R * grand(run)) * (0.4 + 0.6 * u)
			wash(row[n], r, Color(colors[0], 0.3 * al * (1.0 - u)))
			floor_ring(row[n], r, Color(colors[0], al * (1.0 - u)), 6.0 * (1.0 - u) + 2.0)
			if age == 0:
				light(row[n], r * 2.0, colors[0])


func _bombs_air(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var now := tick()
	var row := _row(run, feet)
	for n in row.size():
		var age := _blast_age(run, n)
		var at: Vector2 = row[n]
		if age < 0:
			# A dark iron bomb with a lit side and a bright sparking fuse.
			var c := at - Vector2(0, BOMB_R * g)
			solid_ball(c, BOMB_R * g, style().iron.darkened(0.45), al)
			solid_ball(c + Vector2(BOMB_R * 0.3, -BOMB_R * 0.3) * g, BOMB_R * 0.5 * g, colors[0].darkened(0.2), al * 0.8, false)
			var tip := c - Vector2(0, BOMB_R * g * 1.25)
			solid_blade(c - Vector2(0, BOMB_R * g * 0.8), tip, 3.0, style().wood_dark, al)
			var flick := 0.7 + 0.3 * sin(now * 0.9 + n)
			spark(tip - Vector2(0, 4.0), SPARK * g * flick * 1.6, 5, colors[1], style().bone, al, now * 0.3 + n)
		elif age <= BURST_TICKS:
			var u := float(age) / BURST_TICKS
			var r := hit_radius(run, BLAST_R * g) * 0.6 * ease_out(u)
			for k in count(6):
				var foot := ground(at, Vector2.from_angle(TAU * k / 6.0 + noise(k, int(run.seed) + n)) * r)
				flame(foot, 34.0 * g * (1.0 - u), colors, al * (1.0 - u), k + now / 3)
			solid_ball(at - Vector2(0, 20.0 * g), 24.0 * g * (1.0 - u), colors[1], al * (1.0 - u), false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.origin)
	var tone := (colors[0] as Color).darkened(0.6)
	if mode(run) == &"bombs":
		for at: Vector2 in run.get("bomb_row", []):
			floor_pit(at, BLAST_R * 0.4, BLAST_R * 0.4 * ArenaView.Y_SCALE, 4.0, style().ink, 0.7 * al)
			cracks(at, BLAST_R * 0.5, 5, int(run.seed) + int(at.x), tone, al * 0.5)
		return
	var d := _dir(run)
	var reach := _reach(run)
	floor_crack(PackedVector2Array([ground(feet, d * 20.0), ground(feet, d * reach)]), 7.0, 3.0, tone, 0.8 * al, 0.0)
	cracks(ground(feet, d * reach), reach * 0.3, 5, int(run.seed), tone, al * 0.5)
