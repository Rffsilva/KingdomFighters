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
const MARK_W := 4.5
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
const RING_W := 3.0
const FLAKE_R := 3.0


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
				floor_crack(PackedVector2Array([feet, tip]), 3.0, MARK_DEPTH, Color(colors[1], 1.0), al, MARK_GLOW)
		&"lotus":
			for n in PETALS:
				var ang := TAU * n / PETALS + u * 1.2
				var tip := ground(feet, Vector2.from_angle(ang) * PETAL_REACH * ease_out(u))
				var mid := ground(feet, Vector2.from_angle(ang + 0.35) * PETAL_REACH * 0.55 * ease_out(u))
				inked_thick(PackedVector2Array([feet, mid, tip]), Color(colors[n % 2], 0.9 * al), 2.0)


func draw_after_floor(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) < 0 or reduced():
		return
	var s := v.sim.tick - int(run.hit_tick)
	if s < 0 or s > HIT_TICKS:
		return
	var fade := 1.0 - float(s) / HIT_TICKS
	var feet := prey_feet(run)
	solid_ring(feet, HIT_RADIUS * (0.6 + 0.6 * float(s) / HIT_TICKS), RING_W, Color(run.colors[0], 1.0), al * fade)
	if StringName(variant(run).get("trail", &"")) == &"mark":
		for n in 2:
			var at := feet - Vector2(0, 6.0 * n) - Vector2(0, 8.0)
			floor_crack(PackedVector2Array([at + Vector2(-14, -4), at + Vector2(0, 4), at + Vector2(14, -4)]), MARK_W,
				MARK_DEPTH, Color(run.colors[n], 1.0), al * fade, MARK_GLOW)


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
		match trail:
			&"ghost":
				for s in [-1.0, 1.0]:
					_missile(missile, head + d.orthogonal() * GHOST_GAP * float(s) - d * 10.0, d, spin, colors, 0.45 * al, lift.y)
			&"drips":
				for n in DRIPS:
					var at := head - d * (10.0 + 14.0 * n) + Vector2(0, 5.0 * n + 3.0 * sin(spin + n))
					solid_ball(at, 3.0, Color(colors[0], al * (1.0 - 0.25 * n)), 1.0, false)
			&"flakes":
				for n in FLAKES:
					var at := head - d * (14.0 + 16.0 * n) + Vector2(0, 7.0 * sin(spin + n * 2.0))
					solid_ball(at, FLAKE_R, Color(colors[1], al * (1.0 - 0.25 * n)))
			&"blur":
				streak(head, d, TRAIL_LENGTH * 0.6, 10.0, Color(colors[1], 0.6 * al))
				streak(head + Vector2(0, 5), d, TRAIL_LENGTH * 0.4, 6.0, Color(colors[0], 0.5 * al))
			_:
				streak(head, d, TRAIL_LENGTH, 8.0, Color(colors[1], 0.5 * al))
		_missile(missile, head, d, spin, colors, al, lift.y)
	# Death Lotus: the knives leave in every direction, at the hit; Thousand Needles: a blur of needles.
	if int(run.hit_tick) >= 0:
		var s := v.sim.tick - int(run.hit_tick)
		if s >= 0 and s < HIT_TICKS:
			var fade := 1.0 - float(s) / HIT_TICKS
			var c := chest(prey_feet(run))
			if missile == &"needle":
				for n in NEEDLES:
					var off := Vector2(noise(n, int(run.seed)) - 0.5, noise(n, int(run.seed) + 5) - 0.5) * NEEDLE_SPREAD
					needle(c + off, d.rotated((noise(n, 3) - 0.5) * 0.6), 22.0, colors, al * fade, CHEST_LIFT)


func _missile(kind_of: StringName, head: Vector2, d: Vector2, spin: float, colors: Array, al: float, lift: float) -> void:
	match kind_of:
		&"axe":
			axe(head, AXE_RADIUS, spin, colors, al, lift)
		&"needle":
			needle(head, d, KNIFE_LENGTH * 0.9, colors, al, lift)
		&"kunai":
			drop_shadow(head + Vector2(0, lift), lift, KNIFE_LENGTH * 0.3, al)
			knife(head, d, KNIFE_LENGTH, colors, al, false)
			v._inked(PackedVector2Array([head - d * KNIFE_LENGTH * 0.95 + d.orthogonal() * 4.0, head - d * KNIFE_LENGTH * 1.25,
				head - d * KNIFE_LENGTH * 0.95 - d.orthogonal() * 4.0]), Color(colors[1], al), 1.5)
		_:
			drop_shadow(head + Vector2(0, lift), lift, KNIFE_LENGTH * 0.3, al)
			knife(head, d, KNIFE_LENGTH, colors, al, false)
