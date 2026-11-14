extends ArcaneStage
## The arcane buffs with no hitbox (Grand Grimoire, Mana Surge): a short emblem on the caster and one ring.
## Grand Grimoire: the last chapter's book rises open over the head, its pages flickering, with three runes
## turning above it. Mana Surge: blue crystals fly in to the chest from the floor round the caster and a ring
## of mana pulses out once. Nothing lingers.
## Variant keys: kind (grimoire, mana).

const LOOK := &"arcane_sp_aura"
const AFTER_TICKS := 40
const BOOK_W := 66.0
## The book floats beside the caster's shoulder, under the health bars, not over the head.
const BOOK_LIFT := 80.0
const BOOK_SIDE := -64.0
const RUNES := 3
const CRYSTALS := 6
const RING_R := 90.0
const DRAW_CAP_SP := 40


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"grimoire"))


func _u(run: Dictionary) -> float:
	var a: ActionData = run.action
	var total := float(a.startup + a.active + a.recovery)
	return clampf(float(at_now(run)) / total, 0.0, 1.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var u := _u(run)
	var fade := al * (1.0 - u * u)
	solid_ring(feet, RING_R * (0.5 + 0.5 * ease_out(u)), 11.0, Color(run.colors[0], 1.0), fade)
	floor_arc(feet, RING_R * 0.5, u * TAU, u * TAU + PI, Color(run.colors[1], fade), 2.0, 2.0)


func draw_air(run: Dictionary, al: float) -> void:
	var u := _u(run)
	var feet := to_screen(run.pos)
	var fade := al * clampf(1.5 - u, 0.0, 1.0)
	if _kind(run) == &"grimoire":
		var c := feet + Vector2(BOOK_SIDE, -BOOK_LIFT * ease_out(u * 2.0))
		light_pool(feet, BOOK_W, run.colors[0], fade)
		drop_shadow(Vector2(c.x, feet.y), BOOK_LIFT * ease_out(u * 2.0), BOOK_W, fade)
		book(c, BOOK_W, clampf(u * 3.0, 0.1, 1.0), run.colors, fade, 4)
		for k in RUNES:
			var ang := TAU * k / RUNES + u * 5.0
			rune_tablet(c + Vector2(cos(ang) * BOOK_W * 1.3, -BOOK_W - 4.0 + sin(ang) * 5.0), 22.0, int(run.seed) + k, Color(run.colors[1], 1.0), fade, ang)
	else:
		var chest := feet - Vector2(0, SP_CHEST)
		for k in count(CRYSTALS):
			var from := ground(feet, Vector2.from_angle(TAU * k / CRYSTALS) * RING_R * 1.4)
			var at := from.lerp(chest, ease_in(clampf(u * 1.6, 0.0, 1.0)))
			sp_motif(&"shard", at, 6.0, Vector2.UP, run.colors, fade, tick(), int(run.seed) + k)
		solid_ball(chest, 10.0 * sin(u * PI), Color(run.colors[1], 1.0), fade)
