extends "res://scripts/game/stages/might_parts.gd"
## The walking blows: March of the Righteous, Holy Crusade, Earthquake Rampage and Wrath of the Mountain. At
## every hit something is planted where the caster stands (kept on the run as sim positions), so the path
## reads as a march. Variants (VARIANTS in group_might.gd):
## - `banners`: a burning standard is planted at every step (pole with a foot and shadow, a red flag, flames on
##   top); the End raises a pillar of fire and a ring; the standards stay a moment.
## - `crusade`: a phalanx of three cross shields marches before the caster; a cross is branded on the floor at
##   every step.
## - `stomps`: a giant footprint at every stomp, a crack star and a ring of slabs lifting out to the reach.
## - `canyon`: a trench is torn behind the caster with rock spires leaning out on both lips; the Eruption
##   throws a ring of spires up round the caster.

const LOOK := &"might_march"
const AFTER_TICKS := 130
## Standards: pole height, flag size, flames on top.
const POLE_H := 110.0
const FLAG := 34.0
const POLE_FLAME := 26.0
## The pillar of fire: flames stacked, its width, ticks it burns.
const PILLAR_FLAMES := 6
const PILLAR_W := 50.0
const PILLAR_TICKS := 26
## Shields: how many, how far ahead, their height and width, the gap between them.
const SHIELDS := 3
const SHIELD_AHEAD := 52.0
const SHIELD_H := 64.0
const SHIELD_W := 38.0
const SHIELD_GAP := 44.0
## A branded cross and a footprint (flat px).
const CROSS := 30.0
const FOOT := 72.0
## Stomp slabs and ticks a stomp rings out.
const STOMP_SLABS := 8
const STOMP_TICKS := 10
## The canyon: spires per lip a step, their height, the trench width (flat px). The eruption's spires.
const LIP_SPIRES := 2
const LIP_H := 66.0
const TRENCH := 46.0
const ERUPT_SPIRES := 10
const ERUPT_H := 90.0
const ERUPT_TICKS := 10


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	run.planted = []


## Records where the caster stood at each hit of the first action (sim positions, once each).
func _plant(run: Dictionary) -> void:
	if part(run) != 0 or ended(run):
		return
	var a: ActionData = run.action
	var since := since_active(run)
	if since < 0 or since >= a.active:
		return
	var k := since / maxi(a.rehit_interval, 1)
	var planted: Array = run.planted
	while planted.size() <= k:
		planted.append(run.pos)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_plant(run)
	var a: ActionData = run.action
	var colors: Array = run.colors
	if int(run.at) < a.startup and part(run) == 0:
		ring(feet, 52.0 * (1.4 - 0.4 * startup_share(run)), colors, al * startup_share(run), 3.0)
	match run.v:
		&"banners":
			_standards(run, feet, al, true)
			_pillar_floor(run, feet, al)
		&"crusade":
			_crosses(run, al)
			_shields(run, feet, al, true)
		&"stomps":
			_stomps(run, al)
		_:
			_canyon(run, feet, al, true)
			_eruption(run, feet, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"banners":
			_standards(run, feet, al, false)
			_pillar(run, feet, al)
		&"crusade":
			_shields(run, feet, al, false)
		&"canyon":
			_canyon(run, feet, al, false)
			_eruption(run, feet, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	match run.v:
		&"banners":
			_standards(run, feet - Vector2(0, 2000), al, false)
		&"crusade":
			_crosses(run, al)
		&"stomps":
			_stomps(run, al)
		&"canyon":
			_canyon(run, feet - Vector2(0, 2000), al, false)


# --- March of the Righteous ---

func _standards(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var st := style()
	var fire: Array = style().type_colors(&"fire")
	var planted: Array = run.planted
	for k in planted.size():
		var foot := ground(to_screen(planted[k]), flat_dir(run).orthogonal() * (26.0 if k % 2 == 0 else -26.0))
		if behind(foot, feet) != back:
			continue
		var age := run_tick(run) - (int(run.action.startup) + k * maxi(run.action.rehit_interval, 1)) if not ended(run) else 99
		var rise := ease_out(clampf(float(age) / 5.0, 0.0, 1.0))
		var top := foot - Vector2(0, POLE_H * rise)
		shadow(foot, 12.0, al)
		band_line(foot, top, Color(st.wood_light, al), 5.0, 3.0, 0.9)
		var sway := sin(tick() * 0.2 + k) * 5.0
		var dir := -1.0 if ahead(run).x > 0.0 else 1.0
		inked(PackedVector2Array([top + Vector2(0, 6), top + Vector2(dir * FLAG + sway, 10), top + Vector2(dir * FLAG * 0.7 + sway, 6 + FLAG * 0.45),
			top + Vector2(dir * FLAG + sway, 6 + FLAG * 0.9), top + Vector2(0, 6 + FLAG * 0.8)]), Color(st.health, al), INK)
		star(top + Vector2(dir * FLAG * 0.45, 6 + FLAG * 0.42), 7.0, 4, Color(st.grace, al), Color(st.grace_pale, al), 0.0, INK_FINE)
		flame(top, POLE_FLAME * rise, fire, al, k * 5)


func _pillar_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	if part(run) != 1:
		return
	var fire: Array = style().type_colors(&"fire")
	var u := clampf(float(int(run.at) + 1) / (run.action.startup + 14.0), 0.0, 1.0)
	var reach := maxf(float(run.reach), 100.0)
	wash(feet, reach, Color(fire[0], 0.25 * al * (1.0 - u)))
	ring(feet, reach * ease_out(u), fire, al * (1.0 - 0.5 * u), 6.0)


## The pillar of fire at the End: flames stacked up round the caster.
func _pillar(run: Dictionary, feet: Vector2, al: float) -> void:
	if part(run) != 1:
		return
	var fire: Array = style().type_colors(&"fire")
	var since := since_active(run)
	if since < -4:
		return
	var u := clampf(float(since + 4) / PILLAR_TICKS, 0.0, 1.0)
	var h := sin(PI * u)
	var w := PILLAR_W * size_of(run)
	inked(PackedVector2Array([feet + Vector2(-w, 0), feet + Vector2(-w * 0.4, -240.0 * h), feet + Vector2(w * 0.4, -240.0 * h),
		feet + Vector2(w, 0)]), Color(fire[0], 0.45 * al * h), INK)
	for k in PILLAR_FLAMES:
		var y := 240.0 * h * float(k) / PILLAR_FLAMES
		flame(feet + Vector2((noise(k, 3) - 0.5) * w, -y), 30.0 * h, fire, al, k + tick())
	if since == 0:
		light(feet, 260.0, fire[0])


# --- Holy Crusade ---

func _shields(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var grow := ease_out(startup_share(run))
	var out := 1.0 if at < a.startup + a.active else clampf(1.0 - float(at - a.startup - a.active) / 8.0, 0.0, 1.0)
	var dir := flat_dir(run)
	var side := dir.orthogonal()
	var st := style()
	var colors: Array = run.colors
	for k in SHIELDS:
		var off := (k - (SHIELDS - 1) * 0.5) * SHIELD_GAP
		var foot := ground(feet, dir * SHIELD_AHEAD * (0.6 + 0.4 * grow) + side * off)
		if behind(foot, feet) != back:
			continue
		var bob := absf(sin(float(at) * 0.35 + k * 1.3)) * 5.0
		var h := SHIELD_H * size_of(run) * grow
		var w := SHIELD_W * size_of(run) * grow
		var b := foot - Vector2(0, bob)
		shadow(foot, w * 0.5, al * out)
		var outline := PackedVector2Array([b + Vector2(-w * 0.5, -h), b + Vector2(w * 0.5, -h), b + Vector2(w * 0.5, -h * 0.4),
			b + Vector2(0, 0), b + Vector2(-w * 0.5, -h * 0.4)])
		inked(outline, Color(st.bone.lerp(colors[0], 0.25), al * out), INK)
		var cx := b + Vector2(0, -h * 0.55)
		band_line(cx + Vector2(0, -h * 0.35), cx + Vector2(0, h * 0.35), Color(st.health, al * out), w * 0.16, 2.0, 0.8)
		band_line(cx + Vector2(-w * 0.32, -h * 0.08), cx + Vector2(w * 0.32, -h * 0.08), Color(st.health, al * out), w * 0.16, 2.0, 0.8)
		v.draw_polyline(PackedVector2Array([b + Vector2(-w * 0.42, -h * 0.94), b + Vector2(w * 0.42, -h * 0.94)]), Color(colors[1], al * out), 2.0)


## A holy cross branded on the floor at every step.
func _crosses(run: Dictionary, al: float) -> void:
	var planted: Array = run.planted
	var colors: Array = run.colors
	for k in planted.size():
		var c := to_screen(planted[k])
		var age := run_tick(run) - (int(run.action.startup) + k * maxi(run.action.rehit_interval, 1)) if not ended(run) else 99
		var flare := clampf(1.0 - float(age) / 8.0, 0.0, 1.0)
		var s := CROSS * (1.0 + 0.4 * flare)
		var t := s * 0.28
		floor_poly(c, PackedVector2Array([Vector2(-t, -s), Vector2(t, -s), Vector2(t, -t), Vector2(s, -t), Vector2(s, t), Vector2(t, t),
			Vector2(t, s), Vector2(-t, s), Vector2(-t, t), Vector2(-s, t), Vector2(-s, -t), Vector2(-t, -t)]),
			Color(colors[0].lerp(colors[1], flare), (0.6 + 0.4 * flare) * al), INK)


# --- Earthquake Rampage ---

func _stomps(run: Dictionary, al: float) -> void:
	var planted: Array = run.planted
	var colors: Array = run.colors
	var reach := maxf(float(run.reach), 80.0)
	var dir := flat_dir(run)
	for k in planted.size():
		var c := to_screen(planted[k])
		var age := run_tick(run) - (int(run.action.startup) + k * maxi(run.action.rehit_interval, 1)) if not ended(run) else 99
		var u := clampf(float(age) / STOMP_TICKS, 0.0, 1.0)
		var side := dir.orthogonal() * (14.0 if k % 2 == 0 else -14.0)
		# The footprint: a sole and five toes, pressed into the floor.
		var sole := PackedVector2Array()
		for n in 10:
			var ang := TAU * n / 10.0
			sole.append(side + dir * cos(ang) * FOOT * 0.5 + dir.orthogonal() * sin(ang) * FOOT * (0.26 if cos(ang) > 0.0 else 0.2))
		floor_poly(c, sole, Color(style().ink.lerp(colors[0], 0.3), 0.75 * al), INK)
		for t in 5:
			var toe := side + dir * FOOT * 0.62 + dir.orthogonal() * (t - 2) * FOOT * 0.12
			var toe_pts := PackedVector2Array()
			for n in 6:
				toe_pts.append(toe + Vector2.from_angle(TAU * n / 6.0) * FOOT * 0.07)
			floor_poly(c, toe_pts, Color(style().ink.lerp(colors[0], 0.3), 0.75 * al), INK_FINE)
		if u < 1.0:
			for n in 5:
				var d := Vector2.from_angle(TAU * (n + noise(k, n)) / 5.0)
				crack(c, d * FOOT * 0.4, d, reach * 0.8, 6.0, colors, al * (1.0 - u * 0.5), k * 11 + n, ease_out(u * 2.0), false)
			ring(c, reach * ease_out(u), colors, al * (1.0 - u), 5.0)
			for n in count(STOMP_SLABS):
				var ang := TAU * (n + noise(n, k)) / STOMP_SLABS
				slab(ground(c, Vector2.from_angle(ang) * reach * (0.5 + 0.4 * ease_out(u))), 26.0, ang, 22.0 * sin(PI * u),
					al * (1.0 - u * u), colors[0])


# --- Wrath of the Mountain ---

## The trench behind the caster and the spires on its lips (back lip under, front lip over the body).
func _canyon(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var planted: Array = run.planted
	if planted.is_empty():
		return
	var dir := flat_dir(run)
	var side := dir.orthogonal()
	var colors: Array = run.colors
	var from := to_screen(run.origin)
	var to := to_screen(planted[planted.size() - 1])
	if back and from.distance_to(to) > 4.0:
		var a1 := ground(from, side * TRENCH * 0.5)
		var a2 := ground(to, side * TRENCH * 0.5)
		var b2 := ground(to, -side * TRENCH * 0.5)
		var b1 := ground(from, -side * TRENCH * 0.5)
		inked(PackedVector2Array([a1, a2, b2, b1]), Color(style().void_color, 0.8 * al), INK)
		band_line(from, to, Color(colors[0], 0.6 * al), 3.0, 0.0, 0.0)
	for k in planted.size():
		var c := to_screen(planted[k])
		var age := run_tick(run) - (int(run.action.startup) + k * maxi(run.action.rehit_interval, 1)) if not ended(run) else 99
		var rise := ease_out(clampf(float(age) / 6.0, 0.0, 1.0))
		for lip in [-1.0, 1.0]:
			for n in LIP_SPIRES:
				var foot := ground(c, side * lip * (TRENCH * 0.6 + 14.0 * n) + dir * (noise(k, n) - 0.5) * 30.0)
				if behind(foot, feet) != back:
					continue
				var h := LIP_H * (0.6 + 0.6 * noise(k + n, 9)) * rise * (1.0 - 0.3 * n)
				shadow(foot, 12.0, al)
				spire(foot, h, 22.0, al, colors[0], lip * h * 0.35 * (side.y if absf(side.y) > 0.3 else side.x))


## The Eruption: a ring of spires bursting up round the caster, back ones under it, front ones over it.
func _eruption(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	if part(run) != 1:
		return
	var reach := maxf(float(run.reach), 100.0)
	var since := since_active(run)
	if since < -2:
		if back:
			ring(feet, reach * (1.3 - 0.3 * startup_share(run)), run.colors, al * startup_share(run), 3.0)
		return
	var u := clampf(float(since + 2) / ERUPT_TICKS, 0.0, 1.0)
	var fall := clampf(float(since - ERUPT_TICKS - 8) / 12.0, 0.0, 1.0)
	if back:
		ring(feet, reach * ease_out(u), run.colors, al * (1.0 - u * 0.6), 6.0)
		dust(feet, reach, u, al, int(run.seed), 10)
	for k in count(ERUPT_SPIRES):
		var ang := TAU * (k + noise(int(run.seed), k) * 0.5) / ERUPT_SPIRES
		var foot := ground(feet, Vector2.from_angle(ang) * reach * (0.55 + 0.35 * noise(k, 2)))
		if behind(foot, feet) != back:
			continue
		var h := ERUPT_H * size_of(run) * ease_out(u) * (0.6 + 0.5 * noise(k, 4)) * (1.0 - fall)
		shadow(foot, 16.0, al)
		spire(foot, h, 30.0, al, run.colors[0], cos(ang) * h * 0.25)
