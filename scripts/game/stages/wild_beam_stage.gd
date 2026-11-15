extends "res://scripts/game/stages/wild_parts.gd"
## The beams and the gale (Spirit Cannon, Sunfall Palm, Gale of the Ninth Heaven): the picture follows the
## Skill's projectile. Cannon: a ball of ki swells between the hands with streaks rushing in, then a thick beam
## with rings running down it to the projectile's head, its shadow on the floor, a scorched line stays. Sun: a
## rayed sun rises over the caster (its light pool below), a sunbeam from the palm with rays from the sun to its
## head. Gale: nine rings of cloud stack over the caster, then a funnel stands on the tornado up to a cloud that
## follows it.

const LOOK := &"wild_beam"
const AFTER_TICKS := 100
## The ki ball between the hands (px), how far ahead of the chest, streaks rushing in and their start radius.
const BALL := 40.0
const BALL_AHEAD := 30.0
const STREAKS := 10
const STREAK_FROM := 120.0
## The beam's width (px), rings running down it (spacing px, speed px a tick).
const BEAM_W := 54.0
## Widths follow the hit: at most this many px per px of its half width (the beam, a cloud ring, the funnel's top).
const BEAM_PER_HALF := 1.4
const HEAVEN_PER_HALF := 1.3
const FUNNEL_PER_HALF := 1.1
const SUN_PER_HALF := 0.55
const BEAM_RING_GAP := 70.0
const BEAM_RING_SPEED := 9.0
## The sun: height over the feet, radius, rays, how far it leans behind.
const SUN_HEIGHT := 190.0
const SUN_R := 40.0
const SUN_RAYS := 12
const SUN_LEAN := 0.0
## The gale's heavens: rings of cloud, the lowest ring's height, the step, radius; the funnel's height and
## its rings, the cloud's puffs.
const HEAVENS := 9
const HEAVEN_FROM := 110.0
const HEAVEN_STEP := 13.0
const HEAVEN_R := 95.0
const FUNNEL_H := 210.0
const FUNNEL_RINGS := 9
const FUNNEL_SKIN := 0.85
const FUNNEL_TOP := 70.0
const CLOUD_PUFFS := 9


func after_ticks() -> int:
	return AFTER_TICKS


func _hand(run: Dictionary, feet: Vector2) -> Vector2:
	return chest(feet) + screen_dir(int(run.facing)) * BALL_AHEAD


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var m := mode(run)
	var a: ActionData = run.action
	if m == &"sun":
		var sun_feet := feet + Vector2(SUN_LEAN, 0)
		wash(sun_feet, minf(120.0 * g, hit_half(run, 120.0 * g) * 2.0), Color(colors[0], 0.22 * al * ease_out(startup_share(run))))
	if m != &"gale" and int(run.at) < a.startup + 2:
		# The light pool under the ball in the hands.
		var under := _hand(run, feet) + Vector2(0, chest(Vector2.ZERO).y * -1.0)
		shadow(under, BALL * 0.8 * g * startup_share(run), al)
		wash(under, BALL * 2.5 * g, Color(colors[0], 0.25 * al * startup_share(run)))
	_beam_floor(run, al)


## The beam's or the funnel's shadow on the floor, from the caster to each projectile.
func _beam_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var from := to_screen(run.origin)
	for p in run_projectiles(run):
		var to := to_screen(p.pos)
		if mode(run) == &"gale":
			var floor_w := minf(FUNNEL_TOP * g, hit_half(run, FUNNEL_TOP * g) * FUNNEL_PER_HALF)
			shadow(to, floor_w * 0.45, al)
			wash(to, floor_w, Color(colors[0], 0.2 * al))
			continue
		band_line(from, to, Color(style().ink, 0.3 * al), BEAM_W * 0.7 * g, 0.0, 0.0)
		band_line(from, to, Color(colors[0], 0.25 * al), BEAM_W * 0.25 * g, 0.0, 0.0)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.pos)
	var a: ActionData = run.action
	var m := mode(run)
	var gather := ease_out(startup_share(run)) if int(run.ended) < 0 and part(run) == &"" else 1.0
	# Keeps how far the beam reached, for the scorch it leaves.
	var origin := to_screen(run.origin)
	for p in run_projectiles(run):
		var s := to_screen(p.pos)
		if s.distance_to(origin) > (run.get("far", origin) as Vector2).distance_to(origin):
			run.far = s
	if m == &"sun":
		_sun(run, feet, al, g, gather)
	if m == &"gale":
		_heavens(run, feet, al, g, gather)
		for p in run_projectiles(run):
			_funnel(run, to_screen(p.pos), al, g)
		return
	var hand := _hand(run, feet)
	if int(run.ended) < 0 and int(run.at) < a.startup + 3:
		# The ball swells; streaks rush in.
		for n in count(STREAKS):
			var ang := TAU * n / STREAKS + noise(n, int(run.seed)) * 0.5
			var u := fmod(gather * 2.0 + float(n) / STREAKS, 1.0)
			var r := STREAK_FROM * g * (1.0 - u)
			var p0 := hand + Vector2.from_angle(ang) * r
			solid_blade(p0, p0 - Vector2.from_angle(ang) * 22.0 * g, 4.0, Color(colors[0], 0.9), al * u)
		var br := BALL * g * gather
		solid_ball(hand, br * 1.5, Color(colors[0], 0.3), al, false)
		solid_ball(hand, br, colors[0], al)
		solid_ball(hand, br * 0.55, colors[1], al, false)
	for p in run_projectiles(run):
		_beam(run, hand if int(run.ended) < 0 else chest(to_screen(run.origin)) + screen_dir(int(run.facing)) * BALL_AHEAD,
			chest(to_screen(p.pos)), al, g)


func _beam(run: Dictionary, from: Vector2, head: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	if from.distance_to(head) < 4.0:
		return
	var along := (head - from).normalized()
	var w := minf(BEAM_W * g, hit_half(run, BEAM_W * g) * BEAM_PER_HALF) * (0.85 + 0.15 * sin(tick() * 0.9))
	if mode(run) == &"sun":
		w *= 0.75
	# A beam is a round volume: a prism along its length (lit and shaded facets), a hot core, rings round it.
	solid_blade(from, head, w * 1.25, colors[0], al)
	solid_blade(from, head, w * 0.5, colors[1], al)
	var span := from.distance_to(head)
	var off := fmod(tick() * BEAM_RING_SPEED, BEAM_RING_GAP)
	var d := off
	while d < span:
		solid_loop(from + along * d, w * 0.3, w * 0.8, along.angle(), 2.5, colors[1], al)
		d += BEAM_RING_GAP
	solid_ball(head, w * 0.9, colors[0], al)
	solid_ball(head, w * 0.45, colors[1], al, false)


# --- The sun (Sunfall Palm) ---

func _sun(run: Dictionary, feet: Vector2, al: float, g: float, gather: float) -> void:
	var colors: Array = run.colors
	var c := feet + Vector2(SUN_LEAN, -SUN_HEIGHT * (0.5 + 0.5 * gather))
	# The sun sets once the beam has gone.
	var a: ActionData = run.action
	var past := int(run.at) - a.startup - a.active if int(run.ended) < 0 else a.recovery + since_end(run)
	al *= 1.0 - clampf(float(past) / 30.0, 0.0, 1.0)
	c.y += maxf(0.0, past) * 1.5
	var r := minf(SUN_R * g, hit_half(run, SUN_R * g) * SUN_PER_HALF) * gather
	if r < 1.0:
		return
	for near in [false, true]:
		if near:
			solid_ball(c, r, colors[0], al)
			solid_ball(c, r * 0.6, colors[1], al, false)
		for k in SUN_RAYS:
			var ang := TAU * k / SUN_RAYS + tick() * 0.02
			if (sin(ang) >= 0.0) != near:
				continue
			var long := 1.9 if k % 2 == 0 else 1.5
			var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
			solid_blade(c + d * r * 0.85, c + d * r * long, r * 0.4, colors[0], al)
	# Rays slant down from the sun onto each beam's head.
	for p in run_projectiles(run):
		var head := chest(to_screen(p.pos))
		var side := (head - c).normalized().orthogonal() * r * 0.6
		v.draw_colored_polygon(PackedVector2Array([c + side, head, c - side]), Color(colors[1], 0.22 * al))


# --- The gale (Gale of the Ninth Heaven) ---

## Nine rings of cloud stacked over the caster, each higher and smaller, drawn in as it gathers.
func _heavens(run: Dictionary, feet: Vector2, al: float, g: float, gather: float) -> void:
	var colors: Array = run.colors
	var shown := int(ceil(gather * HEAVENS))
	for k in shown:
		var h := (HEAVEN_FROM + HEAVEN_STEP * k) * g
		var r := minf(HEAVEN_R * g, hit_half(run, HEAVEN_R * g) * HEAVEN_PER_HALF) * (1.0 - 0.085 * k)
		var c := feet - Vector2(0, h)
		var turn := tick() * 0.05 * (1.0 if k % 2 == 0 else -1.0)
		solid_loop(c, r, r * ArenaView.Y_SCALE * 0.5, 0.0, 7.0, Color(colors[0], 0.9), al)
		solid_loop(c + Vector2(cos(turn) * r * 0.3, 0), r * 0.9, r * ArenaView.Y_SCALE * 0.45, 0.0, 3.0, colors[1], al, RING_PART_NEAR)


## The funnel standing on a tornado at `foot`: rings of wind widening as they rise to a cloud.
func _funnel(run: Dictionary, foot: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var prof := []
	var top_w := minf(FUNNEL_TOP * g, hit_half(run, FUNNEL_TOP * g) * FUNNEL_PER_HALF) / g
	for k in FUNNEL_RINGS:
		var u := float(k) / (FUNNEL_RINGS - 1)
		prof.append(Vector2(lerpf(18.0, top_w, u * u) * g, FUNNEL_H * g * u))
	var lean := Vector2(sin(tick() * 0.15 + 1.5) * 14.0 / maxf(FUNNEL_H * g, 1.0), 0.0)
	solid_lathe(foot, prof, Color(colors[0], FUNNEL_SKIN), al, lean, 0.0, false, true)
	for k in FUNNEL_RINGS:
		var u2 := float(k) / (FUNNEL_RINGS - 1)
		var sway := sin(tick() * 0.15 + u2 * 3.0) * 14.0 * u2
		var turn := tick() * 0.4 + u2 * 2.0
		solid_loop(foot + Vector2(sway, -FUNNEL_H * g * u2), lerpf(18.0, top_w, u2 * u2) * g * 1.06,
			lerpf(18.0, top_w, u2 * u2) * g * ArenaView.Y_SCALE * 0.5, turn * 0.2, 3.0, Color(colors[1], 0.7), al, RING_PART_NEAR)
	var top := foot + Vector2(sin(tick() * 0.15 + 3.0) * 14.0, -FUNNEL_H * g)
	drop_shadow(Vector2(top.x, foot.y), FUNNEL_H * g, top_w * g * 1.4, al * 0.7)
	v.draw_colored_polygon(ellipse_pts(top + Vector2(0, 4.0), top_w * g * 1.25, 14), Color(style().ink, 0.4 * al))
	for near in [false, true]:
		for n in count(CLOUD_PUFFS):
			var ang := TAU * n / CLOUD_PUFFS
			if (sin(ang) >= 0.0) != near:
				continue
			var pc := top + Vector2(cos(ang) * top_w * g * 1.1, sin(ang) * top_w * g * 0.3)
			solid_ball(pc, 14.0 * g, style().stone_light.lerp(colors[0], 0.3).lightened(0.3), 0.9 * al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var from := to_screen(run.origin)
	var far: Vector2 = run.get("far", from)
	if mode(run) == &"gale":
		cracks(far, 60.0 * grand(run), 5, int(run.seed), (colors[0] as Color).darkened(0.5), al * 0.6)
		return
	# The scorched line the beam burnt along the floor.
	if from.distance_to(far) > 4.0:
		floor_crack(PackedVector2Array([from, far]), BEAM_W * 0.4 * grand(run), 3.0, colors[0], 0.7 * al, 0.35)

