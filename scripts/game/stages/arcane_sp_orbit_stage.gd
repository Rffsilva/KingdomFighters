extends ArcaneStage
## The arcane orbiters (Arcane Funnels, Ember Motes, Orbital Shards, Swarm of Wasps, Lexicon Storm, Page Wisp,
## Familiar Tome): a faint wheel on the floor under the caster marks the orbit, and each live orbiter is a bold
## motif a little over the floor with a shadow under it: upright cones pointing down, flames, ice shards, wasps,
## torn pages, a small closed book. The shared projectile look is hidden; the wheel lasts as long as the orbit.
## Variant keys: motif (funnel, mote, shard, wasp, page, tome), size (px), lift (px over the floor), spokes.

const LOOK := &"arcane_sp_orbit"
const AFTER_TICKS := 340
const SIZE_DEFAULT := 12.0
const LIFT_DEFAULT := 34.0
## Variant sizes are written for a small piece; this makes them read at play distance.
const SIZE_BOOST := 1.6
const TAIL_SHARE := 3.0
const GLOW_SHARE := 1.8
const GLOW_ALPHA := 0.22
const WHEEL_ALPHA := 0.8
const WHEEL_WIDTH := 5.0
const SPOKE_ALPHA := 0.3
const DRAW_CAP_SP := 60


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func _radius(run: Dictionary) -> float:
	var a: ActionData = run.action
	if a != null and a.projectile != null and a.projectile.orbit_radius > 0:
		return float(a.projectile.orbit_radius)
	return 70.0


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	sp_flourish(run, feet, al)
	var live_p := live(run)
	if live_p.is_empty():
		return
	var r := _radius(run)
	solid_ring(feet, r, WHEEL_WIDTH + 1.5, Color(run.colors[0], 1.0), WHEEL_ALPHA * al)
	# The orbiters behind the caster draw under it.
	_orbiters(run, live_p, al, true)


func draw_over(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_orbiters(run, live(run), al, false)


func _orbiters(run: Dictionary, live_p: Array, al: float, back: bool) -> void:
	var motif := StringName(vk(run, "motif", &"orb"))
	var size: float = float(vk(run, "size", SIZE_DEFAULT)) * SIZE_BOOST
	var lift: float = float(vk(run, "lift", LIFT_DEFAULT))
	var feet := to_screen(run.pos)
	var t := tick() - int(run.start)
	for k in live_p.size():
		var p: ProjectileState = live_p[k]
		var foot := to_screen(p.pos)
		if (foot.y < feet.y) != back:
			continue
		var fade := clampf(life_left(p) * 8.0, 0.0, 1.0)
		drop_shadow(foot, lift, size * 1.1, al * fade)
		var at := foot - Vector2(0, lift)
		# A glow round it and a streak behind it along the way it circles, so the swarm reads as one wheel of things.
		var rel := foot - feet
		var tang := Vector2(-rel.y, rel.x).normalized() if rel.length() > 1.0 else Vector2.RIGHT
		facet(at, size * GLOW_SHARE, Color(run.colors[0], GLOW_ALPHA * al * fade))
		light_tube(at - tang * size * TAIL_SHARE, at, size * 0.5, Color(run.colors[0], 1.0), Color(run.colors[1], 1.0), 0.6 * al * fade)
		sp_motif(motif, at, size, Vector2.RIGHT, run.colors, al * fade, t, int(run.seed) + k * 7)
