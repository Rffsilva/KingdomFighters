extends HuntStage
## The Ranger's and Assassin's thrown blades (Fan of Blades, Volley of Axes, Hatchet Toss, Hunter's Mark, Viper
## Knife, Ghost Kunai, Skirmish Throw, Thousand Needles, Rime Knife, Death Lotus): the variant's `missile`
## (knife, axe, kunai, needle) is drawn spinning or flying through every live projectile with the variant's
## `trail` (a ghost twin, drips, frost flakes, a streak, a blur), and a landing mark where it hits. The caster's
## flourish is a small sweep of the hand through the startup (`fan` draws the five-knife wedge on the floor,
## `lotus` the petals). Spaces: the missile at shoulder height with a squashed shadow below; the wedge, petals
## and landing rings on the floor; the hit marks standing at the prey's chest.

const LOOK := &"hunt_sp_throw"
const AFTER_TICKS := 40
const KNIFE_LENGTH := 45.0
const AXE_RADIUS := 19.5
const SPIN_RATE := 0.5
const TRAIL_LENGTH := 105.0
const GHOST_GAP := 14.0
const DRIPS := 3
const FLAKES := 3
const WEDGE_REACH := 120.0
const WEDGE_HALF := 0.7
const PETALS := 8
const PETAL_REACH := 70.0
const NEEDLES := 8
const NEEDLE_SPREAD := 34.0
const HIT_TICKS := 36
const HIT_RADIUS := 26.0


func after_ticks() -> int:
	return AFTER_TICKS


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	if ended(run) or int(run.at) > a.startup + 6:
		return
	var colors: Array = run.colors
	var u := clampf(float(int(run.at) + 1) / maxf(a.startup, 1.0), 0.0, 1.0)
	match StringName(variant(run).get("flourish", &"")):
		&"fan":
			var base := atan2(sim_dir(int(run.facing)).y, sim_dir(int(run.facing)).x)
			for s in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var tip := ground(feet, Vector2.from_angle(base + float(s) * WEDGE_HALF) * WEDGE_REACH * ease_out(u))
				band_line(feet, tip, Color(colors[1], 0.9 * al), 2.0, 2.0, 0.5)
		&"lotus":
			for n in PETALS:
				var ang := TAU * n / PETALS + u * 1.2
				var tip := ground(feet, Vector2.from_angle(ang) * PETAL_REACH * ease_out(u))
				var mid := ground(feet, Vector2.from_angle(ang + 0.35) * PETAL_REACH * 0.55 * ease_out(u))
				v._inked(PackedVector2Array([feet, mid, tip]), Color(colors[n % 2], 0.9 * al), 2.0)


func draw_after_floor(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) < 0 or reduced():
		return
	var s := v.sim.tick - int(run.hit_tick)
	if s < 0 or s > HIT_TICKS:
		return
	floor_arc(prey_feet(run), HIT_RADIUS * (0.6 + 0.6 * float(s) / HIT_TICKS), 0.0, TAU,
		Color(run.colors[0], al * (1.0 - float(s) / HIT_TICKS)), 3.0)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var d := _dir(run)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var missile := StringName(variant(run).get("missile", &"knife"))
	var trail := StringName(variant(run).get("trail", &"streak"))
	var k := 0
	for p in shots(run):
		var ps := p as ProjectileState
		var head := to_screen(ps.pos) - lift
		var spin := age_of(ps) * SPIN_RATE + k
		k += 1
		shadow(head + lift, 6.0, al, 0.6)
		match trail:
			&"ghost":
				for s in [-1.0, 1.0]:
					_missile(missile, head + d.orthogonal() * GHOST_GAP * float(s) - d * 10.0, d, spin, colors, 0.45 * al)
			&"drips":
				for n in DRIPS:
					var at := head - d * (10.0 + 14.0 * n) + Vector2(0, 5.0 * n + 3.0 * sin(spin + n))
					v._inked(PackedVector2Array([at + Vector2(0, -4), at + Vector2(3, 1), at + Vector2(0, 5), at + Vector2(-3, 1)]),
						Color(colors[0], al * (1.0 - 0.25 * n)), 1.5)
			&"flakes":
				for n in FLAKES:
					var at := head - d * (14.0 + 16.0 * n) + Vector2(0, 7.0 * sin(spin + n * 2.0))
					band_line(at + Vector2(-5, 0), at + Vector2(5, 0), Color(colors[1], al * (1.0 - 0.25 * n)), 2.0, 1.5)
					band_line(at + Vector2(0, -5), at + Vector2(0, 5), Color(colors[1], al * (1.0 - 0.25 * n)), 2.0, 1.5)
			&"blur":
				streak(head, d, TRAIL_LENGTH * 0.6, 10.0, Color(colors[1], 0.6 * al))
				streak(head + Vector2(0, 5), d, TRAIL_LENGTH * 0.4, 6.0, Color(colors[0], 0.5 * al))
			_:
				streak(head, d, TRAIL_LENGTH, 8.0, Color(colors[1], 0.5 * al))
		_missile(missile, head, d, spin, colors, al)
	# Death Lotus: the knives leave in every direction, at the hit; Thousand Needles: a blur of needles.
	if int(run.hit_tick) >= 0:
		var s := v.sim.tick - int(run.hit_tick)
		if s >= 0 and s < HIT_TICKS:
			var fade := 1.0 - float(s) / HIT_TICKS
			var c := chest(prey_feet(run))
			if missile == &"needle":
				for n in NEEDLES:
					var off := Vector2(noise(n, int(run.seed)) - 0.5, noise(n, int(run.seed) + 5) - 0.5) * NEEDLE_SPREAD
					needle(c + off, d.rotated((noise(n, 3) - 0.5) * 0.6), 22.0, colors, al * fade)
			elif trail == &"mark":
				for n in 2:
					var at := c - Vector2(0, 50.0 - 10.0 * n)
					band_polyline(PackedVector2Array([at + Vector2(-8, -5), at + Vector2(0, 3), at + Vector2(8, -5)]),
						Color(colors[n], al * fade), 3.0)


func _missile(kind_of: StringName, head: Vector2, d: Vector2, spin: float, colors: Array, al: float) -> void:
	match kind_of:
		&"axe":
			axe(head, AXE_RADIUS, spin, colors, al)
		&"needle":
			needle(head, d, KNIFE_LENGTH * 0.9, colors, al)
		&"kunai":
			knife(head, d, KNIFE_LENGTH, colors, al, false)
			v._inked(PackedVector2Array([head - d * KNIFE_LENGTH * 0.95 + d.orthogonal() * 4.0, head - d * KNIFE_LENGTH * 1.25,
				head - d * KNIFE_LENGTH * 0.95 - d.orthogonal() * 4.0]), Color(colors[1], al), 1.5)
		_:
			knife(head, d, KNIFE_LENGTH, colors, al, false)
