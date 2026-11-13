extends HuntStage
## Marks the hunter leaves on the ground (Caltrop Ring, Hunting Ground, Venom Trap, Wire Trap, Poison Cloud,
## Hoarfrost Sigil, Arrow Rain, Kunai Rain): a piece is drawn on every live projectile's floor point, as long as
## the zone lives (a caltrop of four spikes, a toothed trap with poison bubbles, a post with wire, a cloud of
## puffs, a frost sigil lying flat, arrows or kunai falling onto their point with a growing shadow). Spaces: the
## sigil and the trap's jaws flat on the floor; caltrops, posts and stuck arrows standing with a foot; the cloud
## and falling things in the air over a floor point with a shadow.

const LOOK := &"hunt_sp_trap"
const AFTER_TICKS := 40
const MAX_PIECES := 14
const CALTROP := 10.5
const JAW_RADIUS := 24.0
const TEETH := 6
const BUBBLES := 3
const POST_HEIGHT := 27.0
const CLOUD_PUFFS := 3
const CLOUD_RADIUS := 22.5
const SIGIL_RADIUS := 51.0
const FALL_HEIGHT := 150.0
const FALL_TICKS := 16
const FALL_LENGTH := 66.0
const RING_W := 3.0
const TOOTH_H := 15.0
const TOOTH_W := 6.0
const PLATE_H := 3.0
const CALTROP_LEAN := 0.5
const POST_W := 5.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var kind_of := kind(run)
	var n := 0
	for p in shots(run):
		if n >= count(MAX_PIECES):
			break
		var at := to_screen((p as ProjectileState).pos)
		n += 1
		match kind_of:
			&"sigil":
				var spin := age_of(p as ProjectileState) * 0.03
				floor_plate(at, SIGIL_RADIUS * 1.12, SIGIL_RADIUS * 1.12 * ArenaView.Y_SCALE, PLATE_H, Color(colors[1], 1.0).lerp(style().ink, 0.45), 0.8 * al)
				snowflake(at, SIGIL_RADIUS, spin, colors, 0.85 * al, ArenaView.Y_SCALE, 3.0)
				solid_ring(at, SIGIL_RADIUS * 1.15, RING_W, Color(colors[0], 1.0), 0.9 * al)
			&"jaws":
				floor_pit(at, JAW_RADIUS, JAW_RADIUS * ArenaView.Y_SCALE, 4.0, Color(colors[1], 1.0), al)
				solid_ring(at, JAW_RADIUS, RING_W, Color(colors[1], 1.0), 0.8 * al)
				var order := []
				for t in TEETH:
					order.append(TAU * t / TEETH)
				order.sort_custom(func(x: float, y: float) -> bool: return sin(x) < sin(y))
				for ang in order:
					var base := ground(at, Vector2.from_angle(ang) * JAW_RADIUS)
					solid_spike(base, TOOTH_H, TOOTH_W, Color(style().arrowhead, al), 1.0, -cos(ang) * 0.35 * TOOTH_H)
					cast(base, TOOTH_W * 0.4, TOOTH_H, al)
			&"fall":
				solid_ring(at, 20.0, RING_W, Color(colors[1], 1.0), 0.9 * al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var kind_of := kind(run)
	var n := 0
	for p in shots(run):
		if n >= count(MAX_PIECES):
			break
		n += 1
		var ps := p as ProjectileState
		var at := to_screen(ps.pos)
		var age := age_of(ps)
		match kind_of:
			&"caltrops":
				cast(at, CALTROP * 0.5, CALTROP, al)
				for k in 3:
					solid_spike(at, CALTROP, 4.0, Color(style().arrowhead, al), 1.0, (k - 1) * CALTROP_LEAN * CALTROP)
				solid_ball(at - Vector2(0, CALTROP * 0.9), 2.0, Color(colors[0], al), 1.0, false)
			&"jaws":
				for b in BUBBLES:
					var u := fposmod(float(age) * 0.02 + float(b) / BUBBLES, 1.0)
					var c := at + Vector2((noise(b, 1) - 0.5) * 16.0, -4.0 - 22.0 * u)
					solid_ball(c, 3.0 * (1.0 - u * 0.4), Color(colors[0], al * (1.0 - u)))
			&"wire":
				solid_post(at, POST_HEIGHT, POST_W, Color(style().wood_light, al))
				cast(at, POST_W * 0.6, POST_HEIGHT, al)
				solid_ball(at - Vector2(0, POST_HEIGHT), 3.0, Color(colors[0], al), 1.0, false)
			&"cloud":
				for c_i in CLOUD_PUFFS:
					var ang := age * 0.03 + TAU * c_i / CLOUD_PUFFS
					var c := ground(at, Vector2.from_angle(ang) * CLOUD_RADIUS * 0.8) - Vector2(0, 12.0 + 4.0 * sin(age * 0.07 + c_i))
					solid_ball(c, CLOUD_RADIUS * (0.8 + 0.2 * noise(c_i, 2)), Color(colors[0], 0.8 * al))
			&"fall":
				var u := clampf(float(age) / FALL_TICKS, 0.0, 1.0)
				if u < 1.0:
					var head := at - Vector2(0, FALL_HEIGHT * (1.0 - u * u))
					drop_shadow(at, FALL_HEIGHT * (1.0 - u * u), 12.0, al * u)
					var down := Vector2(0, 1)
					if variant(run).get("missile", &"arrow") == &"kunai":
						knife(head + down * FALL_LENGTH * 0.6, down, FALL_LENGTH * 0.7, colors, al, true)
					else:
						arrow(head + down * FALL_LENGTH, down, FALL_LENGTH, colors, al, 2.5)
				else:
					stuck(at, 0.15 * (noise(n, 1) - 0.5), 30.0, colors, al * clampf(1.0 - float(age - FALL_TICKS) / 120.0, 0.0, 1.0))
