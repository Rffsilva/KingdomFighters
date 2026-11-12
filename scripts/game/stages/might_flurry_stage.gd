extends "res://scripts/game/stages/might_parts.gd"
## The flurries on one enemy: Bone Crusher, Templar Storm and Hundred Cuts. Everything happens round the prey.
## Variants (VARIANTS in group_might.gd):
## - `bones`: a great bone hangs over the prey (over its shadow); each blow of the chain cracks it, the
##   Finisher snaps it in two and the halves fly apart.
## - `templar`: spiked flail heads swing in on their chains from every side, one at each hit; the Blast bursts
##   a holy cross over the prey.
## - `cuts`: a cut line slashes across the prey at every hit and they pile up round it; the throw sends a
##   spinning axe after it; the tally of cuts stays scored on the floor.

const LOOK := &"might_flurry"
const AFTER_TICKS := 110
## The bone: length, knob size, height over the prey's feet; how far the halves fly.
const BONE := 120.0
const KNOB := 18.0
const BONE_LIFT := 110.0
const SNAP_FLY := 70.0
## The flail heads: size, chain length, ticks a strike shows.
const FLAIL := 22.0
const CHAIN := 110.0
const STRIKE_TICKS := 5
## The cross of the Blast: size and ticks.
const CROSS := 90.0
const CROSS_TICKS := 16
## Cuts: the most kept, their length; the thrown axe's size.
const CUTS_MAX := 14
const CUT_LEN := 90.0
const AXE_SIZE := 46.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, 200.0)


func _chest(run: Dictionary) -> Vector2:
	return prey_feet(run, 50.0) - Vector2(0, ArenaView.RIG.hip_height + 12.0)


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	var prey := prey_feet(run, 50.0)
	var a: ActionData = run.action
	if part(run) == 0 and int(run.at) < a.startup:
		var u := startup_share(run)
		ring(prey, 54.0 * (1.4 - 0.4 * u), run.colors, al * u, 3.0)
	if run.v == &"templar" and part(run) == 1 and int(run.at) >= a.startup:
		var u := clampf(float(since_active(run)) / CROSS_TICKS, 0.0, 1.0)
		ring(prey, CROSS * (0.6 + 1.2 * ease_out(u)), [style().grace, style().grace_pale], al * (1.0 - u), 6.0)


func draw_air(run: Dictionary, al: float) -> void:
	match run.v:
		&"bones":
			_bone(run, al)
		&"templar":
			_flails(run, al)
		_:
			_cuts(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var prey := prey_feet(run, 50.0)
	if run.v == &"cuts":
		for k in 6:
			var x := -40.0 + 16.0 * k
			band_line(ground(prey, Vector2(x, -22)), ground(prey, Vector2(x + (24.0 if k == 5 else 6.0), 22)),
				Color(style().ink.lerp(style().health, 0.4), 0.7 * al), 4.0, 2.0, 0.5)
	else:
		dust(prey, 50.0, 0.6, al, 3, 6)


# --- Bone Crusher ---

func _bone(run: Dictionary, al: float) -> void:
	var prey := prey_feet(run, 50.0)
	var p := part(run)
	var a: ActionData = run.action
	var hit_now := int(run.at) >= a.startup
	var cracks := p + (1 if hit_now else 0)
	var snap := 0.0
	if p == 2 and hit_now:
		snap = clampf(float(since_active(run)) / 18.0, 0.0, 1.0)
	elif ended(run):
		snap = 1.0
	var fade := 1.0 - snap * snap
	if fade <= 0.01:
		return
	var c := prey - Vector2(0, BONE_LIFT)
	var len := BONE * size_of(run)
	var shake := (2.0 if hit_now and since_active(run) < 4 else 0.0) * sin(tick() * 2.0)
	shadow(prey, len * 0.3, al * fade)
	var st := style()
	for half in [-1.0, 1.0]:
		var off := Vector2(half * SNAP_FLY * ease_out(snap), -30.0 * sin(PI * snap) + 60.0 * snap * snap)
		var turn: float = half * snap * 1.2
		v.draw_set_transform(c + off + Vector2(shake, 0), turn, Vector2.ONE)
		var x0: float = half * len * 0.5
		inked(PackedVector2Array([Vector2(0 if snap > 0.0 else -half * 2.0, -KNOB * 0.45), Vector2(x0, -KNOB * 0.45),
			Vector2(x0, KNOB * 0.45), Vector2(0 if snap > 0.0 else -half * 2.0, KNOB * 0.45)]), Color(st.bone, al * fade), INK)
		for sgn in [-1.0, 1.0]:
			v.draw_circle(Vector2(x0, sgn * KNOB * 0.5), KNOB * 0.62 + INK, Color(st.ink, 0.85 * al * fade))
		for sgn in [-1.0, 1.0]:
			v.draw_circle(Vector2(x0, sgn * KNOB * 0.5), KNOB * 0.62, Color(st.bone, al * fade))
		v.draw_set_transform(Vector2.ZERO)
	# The cracks so far, red at the heart.
	for k in mini(cracks, 3):
		var x := (k - 1) * len * 0.18
		var pts := PackedVector2Array([c + Vector2(x - 4, -KNOB * 0.45), c + Vector2(x + 5, -3), c + Vector2(x - 3, 3),
			c + Vector2(x + 4, KNOB * 0.45)])
		v.draw_polyline(pts, Color(st.ink, al * fade), 3.0)
	if snap > 0.0 and snap < 0.6:
		shards(prey - Vector2(0, BONE_LIFT * 0.6), 40.0, [st.bone, st.health], snap / 0.6, al, 6, 2.0, 40.0, 0.35)


# --- Templar Storm ---

func _flails(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var chest := _chest(run)
	var st := style()
	if part(run) == 0:
		var since := since_active(run)
		if since < 0 or ended(run):
			return
		var every := maxi(a.rehit_interval, 1)
		for back in 2:
			var n := since / every - back
			if n < 0:
				continue
			var t := since - n * every
			var u := clampf(float(t) / STRIKE_TICKS, 0.0, 1.0)
			if back == 1 and u >= 1.0 and t > every + 2:
				continue
			var ang := TAU * noise(n, int(run.seed))
			var dir := Vector2(cos(ang), sin(ang) * 0.7)
			var head := chest + dir * (CHAIN * (1.0 - ease_in(u)) + FLAIL)
			var hand := chest + dir * (CHAIN + 60.0)
			var fade := 1.0 if t < every else clampf(1.0 - float(t - every) / 4.0, 0.0, 1.0)
			band_line(hand, head, Color(st.stone_light, al * fade), 3.0, 2.0, 0.8)
			_spiked(head, FLAIL * size_of(run), run.colors, al * fade, n)
			if u >= 1.0 and t < every:
				star(chest + dir * FLAIL, 26.0, 6, Color(run.colors[0], al), Color(run.colors[1], al), n, INK_FINE)
		return
	# The Blast: a holy cross bursting over the prey.
	var since := since_active(run)
	if since < -2 or ended(run):
		return
	var u := clampf(float(since + 2) / CROSS_TICKS, 0.0, 1.0)
	var s := CROSS * size_of(run) * (0.5 + 0.5 * ease_out(u))
	var t2 := s * 0.22
	var holy := [st.grace, st.grace_pale]
	inked(PackedVector2Array([chest + Vector2(-t2, -s), chest + Vector2(t2, -s), chest + Vector2(t2, -t2), chest + Vector2(s * 0.7, -t2),
		chest + Vector2(s * 0.7, t2), chest + Vector2(t2, t2), chest + Vector2(t2, s * 0.9), chest + Vector2(-t2, s * 0.9),
		chest + Vector2(-t2, t2), chest + Vector2(-s * 0.7, t2), chest + Vector2(-s * 0.7, -t2), chest + Vector2(-t2, -t2)]),
		Color(holy[0], al * (1.0 - u * u)), INK_HEAVY)
	facet(chest, t2 * 1.2, Color(holy[1], al * (1.0 - u)))
	if since == 0:
		light(chest, 200.0, holy[0])


## A spiked flail head: an iron ball with eight spikes.
func _spiked(c: Vector2, r: float, colors: Array, al: float, seed: int) -> void:
	var pts := PackedVector2Array()
	for k in 16:
		var ang := TAU * k / 16.0 + seed
		pts.append(c + Vector2.from_angle(ang) * (r * 1.45 if k % 2 == 0 else r * 0.9))
	inked(pts, Color(style().stone_light.lerp(colors[0], 0.25), al), INK)
	facet(c - Vector2(r * 0.25, r * 0.25), r * 0.3, Color(style().bone, al))


# --- Hundred Cuts ---

func _cuts(run: Dictionary, al: float) -> void:
	var chest := _chest(run)
	var a: ActionData = run.action
	var st := style()
	if part(run) == 0 and not ended(run):
		var since := since_active(run)
		if since < 0:
			return
		var every := maxi(a.rehit_interval, 1)
		var n := mini(since / every + 1, CUTS_MAX)
		for k in n:
			var ang := TAU * noise(k, int(run.seed))
			var d := Vector2.from_angle(ang)
			var fresh := k == n - 1
			var u := clampf(float(since - k * every) / 3.0, 0.0, 1.0)
			var a2 := chest - d * CUT_LEN * 0.5
			band_line(a2, a2 + d * CUT_LEN * ease_out(u), Color(st.bone if fresh else st.health, al * (1.0 if fresh else 0.75)),
				5.0 if fresh else 3.0, 3.0, 0.8)
		return
	# The throw: the cuts fall away and a spinning axe flies after the prey.
	var s := shot(run)
	if s.seen and s.alive:
		var head: Vector2 = s.pos - Vector2(0, ArenaView.RIG.shoulder_height)
		shadow(s.pos, 12.0, al)
		var spin := float(s.age) * 0.9
		axe(head, Vector2.from_angle(spin), AXE_SIZE * size_of(run), run.colors, al)
		v.draw_line(head - ahead(run) * 60.0, head, Color(run.colors[1], 0.5 * al), 4.0)
