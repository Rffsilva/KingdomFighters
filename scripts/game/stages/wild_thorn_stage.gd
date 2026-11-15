extends "res://scripts/game/stages/wild_parts.gd"
## The thorns (Heartwood Impaler and its Thornburst, Strangling Briars). Lance: a spear of grained heartwood
## grows out ahead of the lunge along the floor's line, its shadow under it; on the burst, thorns stand out
## along its whole length and a ring of roots binds at its tip; splinters stay. Thicket: a dome of briars rises
## at the spot ahead (its shadow on the floor), vines lash out and curl back in, then it withers to a bramble
## ring.

const LOOK := &"wild_thorn"
const AFTER_TICKS := 110
## The lance: its length past the reach (px), its thickness, its height over the floor, thorns along it.
const LANCE_LONG := 150.0
const LANCE_W := 26.0
const LANCE_HEIGHT := 40.0
const LANCE_THORNS := 9
const THORN := 46.0
## The thicket: its radius (px), briar arches, lashing vines and their reach.
const THICKET_R := 70.0
const ARCHES := 7
const LASHES := 5
const LASH := 110.0
## The lashes reach this share of the thicket's radius past its edge at most; the lance ends a body's radius short of
## the hit's far end.
const LASH_SHARE := 0.5
const BODY_R := 20.0


func after_ticks() -> int:
	return AFTER_TICKS


## The thicket's radius: the true radius of what it hits, never more than THICKET_R.
func _tr(run: Dictionary, g: float) -> float:
	return minf(THICKET_R * g, hit_radius(run, THICKET_R * g))


func _spot(run: Dictionary) -> Vector2:
	for p in run_projectiles(run):
		run.spot = to_screen(p.pos)
		return run.spot
	if run.has("spot"):
		return run.spot
	var a: ActionData = run.action
	var ahead := float(a.projectile.spawn_distance) if a.projectile != null else 130.0
	return to_screen(run.origin) + screen_dir(int(run.facing)) * ahead


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	if mode(run) == &"lance":
		var dir := screen_dir(int(run.facing))
		var tip := feet + dir * _lance_len(run)
		drop_shadow(feet + dir * _lance_len(run) * 0.5, LANCE_HEIGHT, _lance_len(run) * 0.5, al * 0.6)
		if part(run) != &"":
			floor_ring(tip, 50.0 * g * active_share(run), Color(colors[0], al), 4.0)
			for k in 6:
				var ang := TAU * k / 6.0 + tick() * 0.03
				blade_arc(tip, 40.0 * g, ang, ang + 0.6, 8.0, style().wood, al, ArenaView.Y_SCALE, 4)
		return
	var spot := _spot(run)
	var grow := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	wash(spot, _tr(run, g) * 1.4, Color(colors[0], 0.2 * al))
	floor_wave(spot, _tr(run, g) * (1.4 - 0.4 * grow), 8.0, 4.0, colors[0], al)
	cracks(spot, _tr(run, g) * 1.1, 6, int(run.seed), style().wood_dark, al, grow)
	shadow(spot, _tr(run, g) * 0.8 * grow, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if mode(run) == &"lance":
		_lance(run, feet, al)


func draw_air(run: Dictionary, al: float) -> void:
	if mode(run) == &"thicket":
		_thicket(run, al)


# --- The lance (Heartwood Impaler) ---

func _lance_len(run: Dictionary) -> float:
	var a: ActionData = run.action
	var g := grand(run)
	var most := hit_far(run, 10000.0) - BODY_R
	if part(run) != &"":
		return minf((float(a.reach) * 0.5 + LANCE_LONG) * g, most)
	return minf((float(a.reach) + LANCE_LONG) * g, most) * ease_out(clampf(float(int(run.at) + 1) / (a.startup + a.active), 0.0, 1.0))


func _lance(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var dir := screen_dir(int(run.facing))
	var length := _lance_len(run)
	if length < 4.0:
		return
	var base := feet - Vector2(0, LANCE_HEIGHT) - dir * 10.0
	var tip := base + dir * length
	var side := dir.orthogonal()
	var w := LANCE_W * g * 0.5
	# The shaft of heartwood (a long lit prism), its grain, a leaf-blade point.
	var head := tip - dir * 22.0 * g
	solid_blade(base, head, w * 3.6, style().wood, al)
	solid_blade(base, head, w * 0.5, style().wood_light, al)
	solid_blade(head - dir * 8.0 * g, tip + dir * 10.0 * g, w * 7.0, colors[0], al)
	if part(run) != &"":
		# The thorns burst out along it, alternating sides.
		var u := ease_out(clampf(float(int(run.at) + 1) / 6.0, 0.0, 1.0))
		for k in LANCE_THORNS:
			var at := base.lerp(head, (k + 0.5) / LANCE_THORNS)
			var out := side * (1.0 if k % 2 == 0 else -1.0)
			var t := THORN * g * u * (0.7 + 0.3 * noise(k, int(run.seed)))
			solid_blade(at, at + out * t, 8.0, colors[0], al)
		if int(run.at) == 0:
			light(tip, 160.0 * g, colors[0])


# --- The thicket (Strangling Briars) ---

func _thicket(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var spot := _spot(run)
	var grow := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var wither := clampf(float(since_end(run)) / 40.0, 0.0, 1.0)
	var fade := al * (1.0 - wither)
	if fade <= 0.01:
		return
	var vine: Color = style().leaf_dark.lerp(colors[0], 0.35)
	var r := _tr(run, g) * grow
	# Arches of briar standing from the ring's edge over the spot: a dome.
	for k in ARCHES:
		var ang := TAU * k / ARCHES + 0.3
		var a0 := ground(spot, Vector2.from_angle(ang) * r)
		var a1 := ground(spot, Vector2.from_angle(ang + PI * 0.8) * r)
		var pts := PackedVector2Array()
		for n in 9:
			var u := float(n) / 8.0
			pts.append(a0.lerp(a1, u) - Vector2(0, sin(u * PI) * r * 1.1 * (1.0 - wither * 0.7)))
		chain_blades(pts, 7.0 * g, vine, fade)
		for n in range(1, 8, 2):
			var at := pts[n]
			solid_blade(at, at + Vector2(0, -10.0 * g), 5.0, colors[0], fade)
	# Lashing vines whipping out and curling back in.
	for k in LASHES:
		var ang := TAU * k / LASHES + tick() * 0.02
		var u := 0.5 + 0.5 * sin(tick() * 0.25 + k * 1.7)
		var pts := PackedVector2Array()
		for n in 7:
			var s := float(n) / 6.0
			var curl := ang + s * s * 2.0 * (1.0 - u)
			pts.append(ground(spot, Vector2.from_angle(curl) * (r * 0.5 + minf(LASH * g, r * LASH_SHARE) * s * u * grow)) - Vector2(0, 30.0 * g * s))
		chain_blades(pts, 5.0 * g, vine.lightened(0.15), fade, true)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	if mode(run) == &"lance":
		var feet := to_screen(run.pos)
		var dir := screen_dir(int(run.facing))
		for k in 7:
			var at := feet + dir * (40.0 + 25.0 * k) * g + Vector2((noise(k, 3) - 0.5) * 30.0, (noise(k, 5) - 0.5) * 16.0)
			floor_crack(PackedVector2Array([at, at + Vector2.from_angle(TAU * noise(k, 7)) * 14.0 * Vector2(1, ArenaView.Y_SCALE)]), 3.5, 3.0, style().wood, al, 0.0)
		return
	var spot: Vector2 = run.get("spot", to_screen(run.origin))
	floor_wave(spot, _tr(run, g) * 0.8, 7.0, 3.0, style().leaf_dark, 0.9 * al)
