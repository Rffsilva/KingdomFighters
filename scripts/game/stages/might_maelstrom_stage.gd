extends "res://scripts/game/stages/might_parts.gd"
## Cataclysm and Bloodstorm: a storm round the caster that drags everything in. Before: the floor cracks out
## to the reach (Cataclysm) or a blood pool spreads (Bloodstorm) while pieces lift off the rim. Peak: the
## pieces spiral inward round the caster, in the air over their squashed shadows (boulders and torn slabs for
## Cataclysm round a dark pit; crescent blades and flung blood for Bloodstorm), a pulse at every rehit. After:
## a cracked crater strewn with rubble, or a blood splatter. Variants (VARIANTS in group_might.gd): `rubble`,
## `blood`.

const LOOK := &"might_maelstrom"
const AFTER_TICKS := 130
## Pieces in the spiral, turns a second, how far in they spiral before they come round again (share of reach).
const PIECES := {&"rubble": 12, &"blood": 8}
const SPIN := 0.11
const SPIRAL_IN := 0.75
## Ticks one piece takes to spiral in.
const SPIRAL_TICKS := 34
## How high pieces fly over the floor (px) and their size.
const LIFT := 60.0
const ROCK_R := 19.0
const BLADE_R := 30.0
## Cracks across the floor in the gather and their width; the pit's share of the reach.
const CRACKS := 7
const CRACK_WIDTH := 5.0
const PIT := 0.32
## Chevrons pointing in; the rehit pulse's ticks.
const CHEVRONS := 8
const PULSE_TICKS := 6
## Blood drops flung a pulse and their size.
const DROPS := 6
const DROP_R := 5.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var colors: Array = run.colors
	var reach: float = maxf(float(run.reach), 60.0)
	var g := startup_share(run)
	var blood: bool = run.v == &"blood"
	var red := style().health
	# The floor: a wash, the true reach ring, cracks or a blood pool, the pit, chevrons pulling in.
	wash(feet, reach, Color(red if blood else colors[0], 0.18 * al))
	reach_ring(feet, run, al * (0.5 + 0.5 * g))
	if blood:
		var pool := reach * (0.25 + 0.45 * ease_out(g))
		_pool(feet, pool, red, al)
		v.draw_set_transform(feet, -tick() * SPIN, Vector2(1.0, ArenaView.Y_SCALE))
		for k in 3:
			v._arc(Vector2.ZERO, reach * (0.35 + 0.2 * k), TAU * k / 3.0, TAU * k / 3.0 + 2.2, 16, Color(red.darkened(0.3), 0.8 * al), 4.0)
		v.draw_set_transform(Vector2.ZERO)
	else:
		for k in CRACKS:
			var dir := Vector2.from_angle(TAU * (k + noise(int(run.seed), k) * 0.5) / CRACKS)
			crack(feet, dir * reach * 0.12, dir, reach * 0.95, CRACK_WIDTH, colors, al, int(run.seed) + k * 13, ease_out(g * 1.3))
		var pit := reach * PIT * ease_out(g)
		v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v.draw_circle(Vector2.ZERO, pit, Color(style().void_color, 0.85 * al))
		v._arc(Vector2.ZERO, pit, 0.0, TAU, 24, Color(colors[0], al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	if int(run.at) >= a.startup:
		chevrons(feet, reach * 0.9, CHEVRONS, al, [red, colors[1]] if blood else colors, -tick() * SPIN * 0.5)
		# A pulse at every rehit: a ring snapping in from the rim.
		var every := maxi(a.rehit_interval, 1)
		var p := float(since_active(run) % every) / float(mini(every, PULSE_TICKS))
		if p < 1.0 and since_active(run) < a.active:
			ring(feet, reach * (1.0 - 0.5 * p), [red, colors[1]] if blood else colors, al * (1.0 - p), 4.0)
	_pieces(run, feet, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_pieces(run, feet, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.origin)
	var reach: float = maxf(float(run.reach), 60.0)
	if run.v == &"blood":
		_pool(feet, reach * 0.55, style().health.darkened(0.25), al * 0.8)
		for k in 9:
			var dir := Vector2.from_angle(TAU * noise(int(run.seed), k + 20))
			var p := ground(feet, dir * reach * (0.6 + 0.35 * noise(k, 21)))
			v.draw_set_transform(p, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v.draw_circle(Vector2.ZERO, 4.0 + 6.0 * noise(k, 22), Color(style().health.darkened(0.3), 0.8 * al))
			v.draw_set_transform(Vector2.ZERO)
		return
	for k in CRACKS:
		var dir := Vector2.from_angle(TAU * (k + noise(int(run.seed), k) * 0.5) / CRACKS)
		crack(feet, dir * reach * 0.12, dir, reach * 0.95, CRACK_WIDTH * 0.7,
			[style().ink.lerp(run.colors[0], 0.4), run.colors[0]], al * 0.8, int(run.seed) + k * 13, 1.0, false)
	for k in 8:
		var dir := Vector2.from_angle(TAU * noise(int(run.seed), k + 40))
		var p := ground(feet, dir * reach * (0.3 + 0.6 * noise(k, 41)))
		shadow(p + Vector2(0, 3), ROCK_R * 0.8, al)
		rock(p, ROCK_R * (0.5 + 0.5 * noise(k, 42)), k + 40, al, run.colors[0])


# --- Drawing ---

## The spiral's pieces whose floor point lies behind the caster (`back`) or in front.
func _pieces(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var blood: bool = run.v == &"blood"
	var reach: float = maxf(float(run.reach), 60.0)
	var n: int = count(PIECES.get(run.v, 8))
	var at := int(run.at)
	var sz := size_of(run)
	var in_storm := at >= a.startup and at < a.startup + a.active + 4
	for k in n:
		var r: float
		var h: float
		var ang: float
		if in_storm:
			var life := fmod(float(at - a.startup) / SPIRAL_TICKS + float(k) / n, 1.0)
			r = reach * (1.0 - SPIRAL_IN * ease_in(life))
			h = LIFT * (0.6 + 0.6 * noise(k, 3)) * (0.4 + 0.6 * sin(PI * minf(life * 1.4, 1.0)))
			ang = TAU * k / n + tick() * SPIN * (1.0 + life)
		else:
			# The gather: pieces rise off the rim where they lie.
			var g := startup_share(run)
			r = reach * (0.92 + 0.08 * noise(k, 5))
			h = LIFT * 0.6 * ease_out(g) * (0.5 + 0.5 * noise(k, 3))
			ang = TAU * k / n + noise(int(run.seed), k)
			if at >= a.startup:
				break
		var dir := Vector2.from_angle(ang)
		var foot := ground(feet, dir * r)
		if behind(foot, feet) != back:
			continue
		shadow(foot, (BLADE_R * 0.5 if blood else ROCK_R) * sz, al)
		var air := foot - Vector2(0, h)
		if blood:
			var tang := Vector2(-dir.y, dir.x * ArenaView.Y_SCALE).normalized()
			var cut := lune(air, BLADE_R * sz, tang, 0.3)
			inked(cut, Color(style().bone.lerp(run.colors[0], 0.3), al), INK)
			v.draw_polyline(lune(air, BLADE_R * sz * 0.85, tang, 0.08), Color(style().health, al), 2.5)
			if in_storm:
				for d in 2:
					var fly := fmod(float(at) / 10.0 + noise(k, d + 9), 1.0)
					var dp := air + Vector2(dir.x, dir.y * ArenaView.Y_SCALE) * 50.0 * fly + Vector2(0, 30.0 * fly * fly)
					facet(dp, DROP_R * (1.0 - 0.5 * fly), Color(style().health, al * (1.0 - fly)))
		else:
			var rr := ROCK_R * sz * (0.7 + 0.6 * noise(k, 7))
			if k % 3 == 2:
				slab(air, rr * 2.0, ang + tick() * 0.2, 0.0, al, run.colors[0])
			else:
				rock(air, rr, k + int(run.seed), al, run.colors[0])


## A blood pool on the floor: an inked lobed ellipse.
func _pool(feet: Vector2, r: float, red: Color, al: float) -> void:
	var flat := PackedVector2Array()
	for k in 14:
		var ang := TAU * k / 14.0
		flat.append(Vector2.from_angle(ang) * r * (0.82 + 0.25 * noise(k, 77)))
	floor_poly(feet, flat, Color(red.darkened(0.2), 0.75 * al), 3.0)
