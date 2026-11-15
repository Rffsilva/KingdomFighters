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
const KNIFE_LENGTH := 110.0
const AXE_RADIUS := 46.0
const SPIN_RATE := 0.5
const TRAIL_LENGTH := 250.0
const GHOST_GAP := 26.0
const DRIPS := 5
const FLAKES := 6
const WEDGE_REACH := 150.0
const WEDGE_HALF := 0.7
const PETALS := 8
const PETAL_REACH := 110.0
const NEEDLES := 14
const NEEDLE_SPREAD := 60.0
const HIT_TICKS := 36
const HIT_RADIUS := 44.0
const MARK_W := 7.0
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
const RING_W := 5.0
const FLAKE_R := 7.0
const FLASH_R := 40.0
const TRAIL_W := 26.0
## Sideways gap of the axes in a volley, and how much bigger the view's missiles draw.
const MISSILE_SPREAD := 34.0
const DRIP_R := 6.0


func after_ticks() -> int:
	return AFTER_TICKS


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	move_streak(run, al)
	var a: ActionData = run.action
	if ended(run) or int(run.at) > a.startup + 6:
		return
	var colors: Array = run.colors
	var u := clampf(float(int(run.at) + 1) / maxf(a.startup, 1.0), 0.0, 1.0)
	match StringName(variant(run).get("flourish", &"")):
		&"fan":
			var base := atan2(sim_dir(int(run.facing)).y, sim_dir(int(run.facing)).x)
			for s in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var tip := ground(feet, Vector2.from_angle(base + float(s) * WEDGE_HALF) * mark_r(run, WEDGE_REACH) * ease_out(u))
				floor_crack(PackedVector2Array([feet, tip]), 6.0, MARK_DEPTH, Color(colors[1], 1.0), al, MARK_GLOW)
		&"lotus":
			for n in PETALS:
				var ang := TAU * n / PETALS + u * 1.2
				var tip := ground(feet, Vector2.from_angle(ang) * mark_r(run, PETAL_REACH) * ease_out(u))
				var mid := ground(feet, Vector2.from_angle(ang + 0.35) * mark_r(run, PETAL_REACH) * 0.55 * ease_out(u))
				inked_thick(PackedVector2Array([feet, mid, tip]), Color(colors[n % 2], 0.9 * al), 2.0)


func draw_after_floor(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) < 0 or reduced():
		return
	var s := v.sim.tick - land_tick(run)
	if s < 0 or s > HIT_TICKS:
		return
	var fade := 1.0 - float(s) / HIT_TICKS
	var feet := prey_feet(run)
	solid_ring(feet, mark_r(run, HIT_RADIUS) * (0.6 + 0.6 * float(s) / HIT_TICKS), RING_W, Color(run.colors[0], 1.0), al * fade)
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
	var fl := flight(run)
	if not fl.is_empty():
		var head: Vector2 = fl.head
		var fd: Vector2 = fl.dir
		var lift_px: float = fl.lift
		var spin := float(fl.since) * SPIN_RATE
		var trail_len := minf(TRAIL_LENGTH, tail_len(fl, TRAIL_LENGTH))
		# Axes and needles come as a spread of three, a knife as one (the ghost trail adds its twins).
		var copies := [-1.0, 0.0, 1.0] if missile == &"axe" and trail == &"blur" else [0.0]
		for c in copies:
			var off := fd.orthogonal() * mark_w(run, MISSILE_SPREAD) * float(c)
			var h := head + off
			match trail:
				&"ghost":
					for s in [-1.0, 1.0]:
						_missile(missile, h + fd.orthogonal() * GHOST_GAP * float(s) - fd * 10.0, fd, spin, colors, 0.45 * al, lift_px)
				&"drips":
					for n in DRIPS:
						solid_ball(h - fd * (20.0 + 26.0 * n) + Vector2(0, 9.0 * n + 3.0 * sin(spin + n)), DRIP_R, Color(colors[0], al * (1.0 - 0.15 * n)))
				&"flakes":
					for n in FLAKES:
						solid_ball(h - fd * (24.0 + 30.0 * n) + Vector2(0, 7.0 * sin(spin + n * 2.0)), FLAKE_R, Color(colors[1], al * (1.0 - 0.25 * n)))
				&"blur":
					bold_trail(h, fd, trail_len * 0.8, TRAIL_W, colors, al)
				_:
					bold_trail(h, fd, trail_len, TRAIL_W * 0.8, colors, al)
			_missile(missile, h, fd, spin + float(c), colors, al, lift_px)
	# Death Lotus: the knives leave in every direction, at the hit; Thousand Needles: a blur of needles.
	if int(run.hit_tick) >= 0:
		var s := v.sim.tick - land_tick(run)
		if s >= 0 and s < HIT_TICKS:
			var fade := 1.0 - float(s) / HIT_TICKS
			var c := chest(prey_feet(run))
			impact(c, prey_feet(run), mark_r(run, FLASH_R), colors, al, float(s) / HIT_TICKS, int(run.seed))
			if missile != &"needle" and missile != &"axe":
				for n in 3:
					knife(c + Vector2((n - 1) * 14.0, -6.0 * n), Vector2(0.15 * (n - 1), 1.0).normalized(), KNIFE_LENGTH * 0.7, colors, al * fade, false)
			if missile == &"needle":
				for n in NEEDLES:
					var off := Vector2(noise(n, int(run.seed)) - 0.5, noise(n, int(run.seed) + 5) - 0.5) * mark_w(run, NEEDLE_SPREAD)
					needle(c + off, d.rotated((noise(n, 3) - 0.5) * 0.6), 50.0, colors, al * fade, CHEST_LIFT)


func _missile(kind_of: StringName, head: Vector2, d: Vector2, spin: float, colors: Array, al: float, lift: float) -> void:
	match kind_of:
		&"axe":
			axe(head, AXE_RADIUS, spin, colors, al, lift)
		&"needle":
			needle(head, d, KNIFE_LENGTH, colors, al, lift)
		&"kunai":
			drop_shadow(head + Vector2(0, lift), lift, KNIFE_LENGTH * 0.4, al)
			knife(head, d, KNIFE_LENGTH, colors, al, false)
			v._inked(PackedVector2Array([head - d * KNIFE_LENGTH * 0.95 + d.orthogonal() * 4.0, head - d * KNIFE_LENGTH * 1.25,
				head - d * KNIFE_LENGTH * 0.95 - d.orthogonal() * 4.0]), Color(colors[1], al), 1.5)
		_:
			drop_shadow(head + Vector2(0, lift), lift, KNIFE_LENGTH * 0.4, al)
			knife(head, d, KNIFE_LENGTH, colors, al, false)
