extends ArcaneStage
## The arcane familiars (Spirit Grizzly, Hunting Owl, Spirit Owl, Owl Flight, Nightmare Cat, Shadow Cat, Wildcat,
## Wolf Companion, Phoenix, Salamander, Serpent Coil, Viper Nest, Storm Crow): the familiar keeps its own model
## (the shared projectile look stays); the stage is the calling. A rune ring spins in under the caster, the
## beast's emblem rises out of it and leaps to the familiar as it steps out, and while the stage lasts the
## familiar carries an aura of its kind on the floor under it: embers, shadow wisps, storm arcs, leaves, stars.
## Variant keys: beasts (BEASTS kinds, one per familiar), size, aura (ember, shadow, storm, moss, star, none).

const LOOK := &"arcane_sp_beast"
const AFTER_TICKS := 110
const EMBLEM := 38.0
const RISE_TICKS := 16
const LEAP_TICKS := 14
const AURA_R := 38.0
const AURA_PIECES := 6
const GLOW_SHARE := 1.1
const GLOW_ALPHA := 0.16
const AURA_PIECE := 7.0
const AURA_LIFT := 14.0
const DRAW_CAP_SP := 80
## The familiar itself, smaller than a fighter so a field of them does not fill the screen (Ricardo, 2026-11-14): its half size (px), how far a flier hovers, the bob, its shadow size share.
const FAMILIAR := 36.0
const FAMILIAR_MAX_SIZE := 1.25
const FLIER_LIFT := 30.0
const BOB := 3.0
const SHADOW_SHARE := 1.1
const FLIERS := [&"owl", &"raven", &"phoenix"]
const SPAWN_FADE := 6
## The familiar and its aura stay within the hit's radius plus this (px); the emblem rising at the caster is at most EMBLEM_MAX.
const FAMILIAR_MARGIN := 10.0
const EMBLEM_MAX := 24.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func keep_projectiles() -> bool:
	return true


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	sp_flourish(run, feet, al)



func _kinds(run: Dictionary) -> Array:
	return vk(run, "beasts", [&"wolf"])


func draw_air(run: Dictionary, al: float) -> void:
	var kinds := _kinds(run)
	var size: float = minf(EMBLEM * float(vk(run, "size", 1.0)), EMBLEM_MAX)
	var feet := to_screen(run.pos)
	var since := run_tick(run) - (run.action as ActionData).startup
	var live_p := live(run)
	# The emblem rises from the ring, then leaps to its familiar.
	for k in kinds.size():
		var kind: StringName = kinds[k]
		var from := feet + Vector2((float(k) - (kinds.size() - 1) * 0.5) * size * 1.3, -SP_CHEST)
		if since < 0:
			var u := clampf(float(run_tick(run)) / maxf(float((run.action as ActionData).startup), 1.0), 0.0, 1.0)
			drop_shadow(Vector2(from.x, feet.y), SP_CHEST + size, size * 0.9 * u, al * u)
			beast(kind, from + Vector2(0, (1.0 - u) * 20.0), size * u, 1.0, run.colors, al * u, tick() + k * 7)
		elif k < live_p.size() and since < RISE_TICKS + LEAP_TICKS:
			var to: Vector2 = to_screen(live_p[k].pos) - Vector2(0, AURA_LIFT)
			var u2 := clampf(float(since) / (RISE_TICKS + LEAP_TICKS), 0.0, 1.0)
			var gp := Vector2(from.x, feet.y).lerp(to + Vector2(0, AURA_LIFT), ease_out(u2))
			var up := from.lerp(to, ease_out(u2)) - Vector2(0, sin(u2 * PI) * 22.0)
			drop_shadow(gp, gp.y - up.y, size * 0.9 * (1.0 - 0.4 * u2), al * (1.0 - u2))
			beast(kind, up, size * (1.0 - 0.4 * u2), 1.0, run.colors, al * (1.0 - u2), tick() + k * 7)
	for k in live_p.size():
		var foot := to_screen(live_p[k].pos)
		_aura(run, foot, k, al)
		_familiar(run, live_p[k], kinds[k % kinds.size()], foot, k, al)


## The familiar standing (or hovering) where its projectile is, facing along its way, with its shadow.
func _familiar(run: Dictionary, p: ProjectileState, kind: StringName, foot: Vector2, k: int, al: float) -> void:
	var born := float(clampi(tick() - int(run.start) - int((run.action as ActionData).startup) - RISE_TICKS, 0, SPAWN_FADE)) / SPAWN_FADE
	if born <= 0.0:
		return
	var size: float = minf(FAMILIAR * minf(float(vk(run, "size", 1.0)), FAMILIAR_MAX_SIZE), hit_radius(run, FAMILIAR) + FAMILIAR_MARGIN)
	var bob := sin(float(tick()) * 0.2 + k) * BOB
	var lift := bob
	if kind in FLIERS:
		lift += FLIER_LIFT + size * 0.75
	var dx := signf(sp_dir(p).x)
	if dx == 0.0:
		dx = 1.0
	facet(foot - Vector2(0, lift + size * KIT_FOOT), size * GLOW_SHARE, Color(run.colors[0], GLOW_ALPHA * al * born))
	cast(foot, size * 0.5, lift, al * born)
	drop_shadow(foot, lift, size * SHADOW_SHARE, al * born)
	beast(kind, foot - Vector2(0, lift + size * KIT_FOOT), size, dx, run.colors, al * born, tick() + k * 7, foot)


func _aura(run: Dictionary, foot: Vector2, k: int, al: float) -> void:
	var kind := StringName(vk(run, "aura", &"none"))
	var t := tick() - int(run.start)
	var aura_r := minf(AURA_R, hit_radius(run, AURA_R) + FAMILIAR_MARGIN)
	light_pool(foot, aura_r, run.colors[0], al)
	if kind == &"none":
		return
	for n in count(AURA_PIECES):
		var ang := TAU * n / AURA_PIECES + t * 0.08 + k
		var at := ground(foot, Vector2.from_angle(ang) * aura_r) - Vector2(0, AURA_LIFT + 6.0 * sin(t * 0.2 + n))
		match kind:
			&"ember":
				sp_motif(&"mote", at, AURA_PIECE, Vector2.UP, run.colors, al, t, n)
			&"shadow":
				solid_ball(at, AURA_PIECE * 1.5, Color(style().ink.lerp(run.colors[0], 0.3), 1.0), al)
			&"storm":
				bolt(at, at + Vector2(noise(n, t / 4) - 0.5, -0.8) * 40.0, Color(run.colors[0], 0.7 * al), 7.0, n + t / 3 + 5)
				bolt(at, at + Vector2(noise(n, t / 4) - 0.5, -0.8) * 40.0, Color(run.colors[1], al), 3.0, n + t / 3)
			&"moss":
				sp_motif(&"leaf", at, AURA_PIECE, Vector2.UP, run.colors, al, t, n)
			&"wisp":
				solid_ball(at, 5.0, Color(run.colors[0], 1.0), al * 0.7)
				solid_ball(at, 2.5, Color(run.colors[1], 1.0), al, false)
			&"star":
				star_solid(at, 4.5, 4, t * 0.1, run.colors, al)
