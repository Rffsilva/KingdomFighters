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
				snowflake(at, SIGIL_RADIUS, spin, colors, 0.85 * al, ArenaView.Y_SCALE, 3.0)
				floor_arc(at, SIGIL_RADIUS * 1.15, 0.0, TAU, Color(colors[0], 0.9 * al), 2.0)
			&"jaws":
				floor_arc(at, JAW_RADIUS, 0.0, TAU, Color(colors[1], 0.8 * al), 3.0)
				for t in TEETH:
					var ang := TAU * t / TEETH
					var base := ground(at, Vector2.from_angle(ang) * JAW_RADIUS)
					var tip := ground(at, Vector2.from_angle(ang + 0.3) * JAW_RADIUS * 0.45)
					band_line(base, tip, Color(style().arrowhead, al), 3.0, 2.0, 0.8)
			&"fall":
				floor_arc(at, 20.0, 0.0, TAU, Color(colors[1], 0.9 * al), 2.0)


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
				shadow(at, CALTROP, al)
				for k in 3:
					var ang := PI * (1.2 + 0.3 * k)
					band_line(at, at + Vector2.from_angle(ang) * CALTROP, Color(style().arrowhead, al), 2.5, 2.0, 0.8)
				v.draw_line(at, at + Vector2(0, -2), Color(colors[0], al), 3.0)
			&"jaws":
				for b in BUBBLES:
					var u := fposmod(float(age) * 0.02 + float(b) / BUBBLES, 1.0)
					var c := at + Vector2((noise(b, 1) - 0.5) * 16.0, -4.0 - 22.0 * u)
					v._inked(_disc(c, 3.0 * (1.0 - u * 0.4), 6), Color(colors[0], al * (1.0 - u)), 1.5)
			&"wire":
				shadow(at, 5.0, al)
				band_line(at, at - Vector2(0, POST_HEIGHT), Color(style().wood_light, al), 3.0, 2.0, 0.85)
				v.draw_line(at - Vector2(0, POST_HEIGHT), at - Vector2(0, POST_HEIGHT) + Vector2(10, 6), Color(colors[0], al), 1.5)
			&"cloud":
				for c_i in CLOUD_PUFFS:
					var ang := age * 0.03 + TAU * c_i / CLOUD_PUFFS
					var c := ground(at, Vector2.from_angle(ang) * CLOUD_RADIUS * 0.8) - Vector2(0, 12.0 + 4.0 * sin(age * 0.07 + c_i))
					facet(c, CLOUD_RADIUS * (0.8 + 0.2 * noise(c_i, 2)), Color(colors[0], 0.9 * al))
			&"fall":
				var u := clampf(float(age) / FALL_TICKS, 0.0, 1.0)
				if u < 1.0:
					var head := at - Vector2(0, FALL_HEIGHT * (1.0 - u * u))
					shadow(at, 12.0, al * u, u)
					var down := Vector2(0, 1)
					if variant(run).get("missile", &"arrow") == &"kunai":
						knife(head + down * FALL_LENGTH * 0.6, down, FALL_LENGTH * 0.7, colors, al, true)
					else:
						arrow(head + down * FALL_LENGTH, down, FALL_LENGTH, colors, al, 2.5)
				else:
					stuck(at, 0.15 * (noise(n, 1) - 0.5), 30.0, colors, al * clampf(1.0 - float(age - FALL_TICKS) / 120.0, 0.0, 1.0))
