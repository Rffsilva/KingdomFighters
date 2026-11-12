extends "res://scripts/game/stages/wild_parts.gd"
## The trophy lanes (Dread Rend, Bomb Line). Blade: a giant spectral blade rises behind the caster through the
## startup and thrusts down the lane to the reach, its shadow running along the floor under it, and leaves a
## rent in the floor. Bombs: the Bomb King's lit bombs set down in a line ahead, joined by a burning fuse that
## runs from the caster's hand to each in turn; each bursts in a ring of fire and leaves a scorch mark.

const LOOK := &"wild_lane"
const AFTER_TICKS := 110
## The spectral blade: its length and width (px), how high it rides over the floor.
const BLADE := 120.0
const BLADE_W := 22.0
const BLADE_HEIGHT := 30.0
## The bombs: the spark's size, the burst's size (times the bomb's burst radius), ticks it shows.
const SPARK := 7.0
const BURST_TICKS := 16
const BURST_SHARE := 1.0
const FUSE_HEIGHT := 6.0


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), 110.0)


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
	band_line(a, b, Color(colors[0], 0.5 * al * fade), 10.0 * grand(run), 3.0, 0.4)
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
		var shade := PackedVector2Array([ground(feet, d * maxf(reach * u + 10.0 - length / ArenaView.Y_SCALE * 0.9, 0.0)), far])
		band_line(shade[0], shade[1], Color(style().ink, SHADOW_ALPHA * fade), BLADE_W * g * 0.6, 0.0, 0.0)
	var axis := (tip - hilt).normalized()
	var side := axis.orthogonal() * BLADE_W * g * 0.5
	var blade := PackedVector2Array([hilt + side, tip - axis * BLADE_W * g + side * 0.6, tip, tip - axis * BLADE_W * g - side * 0.6, hilt - side])
	v._inked(blade, Color(colors[0], 0.85 * fade), 3.0)
	band_line(hilt + axis * 6.0, tip - axis * BLADE_W * g, Color(colors[1], fade), 3.0, 0.0, 0.0)
	# Crossguard and grip.
	band_line(hilt + side * 1.8, hilt - side * 1.8, Color(style().iron, fade), 6.0)
	band_line(hilt, hilt - axis * 22.0 * g, Color(style().ink, fade), 6.0, 0.0, 0.0)
	if since >= 0 and since < 6:
		for k in 3:
			var back := hilt - axis * (16.0 + 18.0 * k) * g
			band_line(back + side, back - side, Color(colors[1], 0.5 * fade * (1.0 - k / 3.0)), 3.0, 0.0, 0.0)


# --- Bombs ---

## The live bombs of the run, in the order they lie from the caster.
func _bombs(run: Dictionary, feet: Vector2) -> Array:
	var out := run_projectiles(run)
	out.sort_custom(func(a, b) -> bool: return to_screen(a.pos).distance_to(feet) < to_screen(b.pos).distance_to(feet))
	return out


## Remembers where each bomb lies and when it went, so the burst shows where it was.
func _track(run: Dictionary, live: Array) -> void:
	var seen: Dictionary = run.get("bomb_spots", {})
	var now := tick()
	var keys := {}
	for p in live:
		var key := "%d,%d" % [p.pos.x, p.pos.y]
		keys[key] = true
		if not seen.has(key):
			seen[key] = {"pos": p.pos, "gone": -1, "burst": float(p.action.projectile.burst_radius) if p.action.projectile != null else 60.0}
	for key: String in seen:
		if not keys.has(key) and int(seen[key].gone) < 0:
			seen[key].gone = now
	run.bomb_spots = seen


func _bombs_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var live := _bombs(run, feet)
	_track(run, live)
	# The fuse runs along the floor from the caster to each bomb in turn, burning back from the hand.
	var fuse := PackedVector2Array([feet])
	for p in live:
		fuse.append(to_screen(p.pos))
	if fuse.size() > 1:
		band_polyline(fuse, Color(style().wood_dark, al), 3.0, 2.0, 0.6)
	for p in live:
		shadow(to_screen(p.pos), 16.0 * grand(run), al)
	var now := tick()
	for key: String in run.get("bomb_spots", {}):
		var e: Dictionary = run.bomb_spots[key]
		if int(e.gone) < 0:
			continue
		var age := now - int(e.gone)
		if age > BURST_TICKS:
			continue
		var u := ease_out(float(age) / BURST_TICKS)
		var at := to_screen(e.pos)
		var r := float(e.burst) * BURST_SHARE * (0.4 + 0.6 * u)
		wash(at, r, Color(colors[0], 0.25 * al * (1.0 - u)))
		floor_ring(at, r, Color(colors[0], al * (1.0 - u)), 6.0 * (1.0 - u) + 2.0)
		if age == 0:
			light(at, r * 2.0, colors[0])


func _bombs_air(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var now := tick()
	var live := _bombs(run, feet)
	# A spark on each live bomb's fuse; the nearest burns brightest.
	for n in live.size():
		var at := to_screen(live[n].pos) - Vector2(0, 26.0 * g + FUSE_HEIGHT)
		var flick := 0.7 + 0.3 * sin(now * 0.9 + n)
		star(at, SPARK * g * flick * (1.3 if n == 0 else 1.0), 5, Color(colors[1], al), Color(style().bone, al), now * 0.3 + n, 1.5)
	# Bursts standing up: flame tongues round each spot as it goes.
	for key: String in run.get("bomb_spots", {}):
		var e: Dictionary = run.bomb_spots[key]
		if int(e.gone) < 0:
			continue
		var age := now - int(e.gone)
		if age > BURST_TICKS:
			continue
		var u := float(age) / BURST_TICKS
		var at := to_screen(e.pos)
		var r := float(e.burst) * 0.6 * ease_out(u)
		for k in count(6):
			var foot := ground(at, Vector2.from_angle(TAU * k / 6.0 + noise(k, int(run.seed))) * r)
			v._draw_flame(foot, 34.0 * g * (1.0 - u), colors, al * (1.0 - u), k + now / 3)
		v._facet(at - Vector2(0, 20.0 * g), 22.0 * g * (1.0 - u), Color(colors[1], al * (1.0 - u)))


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.origin)
	var tone := (colors[0] as Color).darkened(0.6)
	if mode(run) == &"bombs":
		for key: String in run.get("bomb_spots", {}):
			var e: Dictionary = run.bomb_spots[key]
			var at := to_screen(e.pos)
			v.draw_colored_polygon(ellipse_pts(at, float(e.burst) * 0.4, 12), Color(style().ink, 0.3 * al))
			cracks(at, float(e.burst) * 0.5, 5, int(run.seed) + int(at.x), tone, al * 0.5)
		return
	var d := _dir(run)
	var reach := _reach(run)
	band_line(ground(feet, d * 20.0), ground(feet, d * reach), Color(tone, 0.6 * al), 6.0, 2.0, 0.5)
	cracks(ground(feet, d * reach), reach * 0.3, 5, int(run.seed), tone, al * 0.5)
