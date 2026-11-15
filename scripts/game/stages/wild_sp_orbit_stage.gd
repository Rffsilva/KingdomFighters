extends "res://scripts/game/stages/wild_parts.gd"
## The spinners and the standing rings (Briar Ward, Harvest Moon, Whirling Reap, Hurricane Kick, Bladestorm, Ritual
## Ring): things go round the caster on a ring of the area's size while the Skill runs. The ring is a circle on
## the floor (an ellipse) and every piece has a foot or a shadow on it: the pieces behind the caster are drawn
## under its body and those in front over it. Thorns stand in a ring and turn slowly; a scythe skims low with a
## moon rising overhead; two scythes go round the chest with swirl trails; three kicking feet go round with
## wind rings; two cleavers spin as a steel ring; ritual flames stand round and lean with the turn.

const LOOK := &"wild_sp_orbit"
const AFTER_TICKS := 20
const MIN_REACH := 90.0
## Pieces and turn speed (radians a tick) and the share of the reach they ride at, by mode.
const SPEC := {
	&"thorns": {"n": 12, "speed": 0.05, "ring": 0.85},
	&"moon": {"n": 1, "speed": 0.4, "ring": 0.8},
	&"scythe": {"n": 2, "speed": 0.45, "ring": 0.75},
	&"kicks": {"n": 3, "speed": 0.5, "ring": 0.7},
	&"cleavers": {"n": 2, "speed": 0.6, "ring": 0.8},
	&"flames": {"n": 10, "speed": 0.04, "ring": 0.9},
}
## The ring's grow time at the start of the run (ticks).
const GROW_TICKS := 6


func after_ticks() -> int:
	return AFTER_TICKS


func _spec(run: Dictionary) -> Dictionary:
	return SPEC.get(mode(run), SPEC[&"thorns"])


func _reach(run: Dictionary) -> float:
	return hit_radius(run, maxf(float(run.reach), MIN_REACH))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	if tl(run) < (run.action as ActionData).startup:
		gather_ring(run, feet, al)
		return
	var grow := ease_out(clampf(float(since_strike(run) + 1) / GROW_TICKS, 0.0, 1.0))
	var m := mode(run)
	floor_ring(feet, reach * grow, Color(colors[0], 0.95 * al), 3.5)
	wash(feet, reach * grow, Color(colors[0], 0.3 * al))
	if m == &"moon":
		var a0 := tick() * float(_spec(run).speed)
		floor_arc(feet, reach * 0.8, a0 - 2.4, a0, Color(colors[1], 0.9 * al), 9.0)
	_ring(run, feet, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if tl(run) < (run.action as ActionData).startup:
		gather_over(run, feet, {&"thorns": &"leaf", &"moon": &"moon", &"scythe": &"blade", &"kicks": &"foot",
			&"cleavers": &"axe", &"flames": &"flame"}.get(mode(run), &"orb"), al)
		return
	_ring(run, feet, al, true)
	if mode(run) == &"moon":
		drop_shadow(feet, 110.0, 26.0, al * 0.6)
		emblem(&"moon", feet - Vector2(0, 110.0), 26.0, run.colors, 0.9 * al, Vector2.RIGHT, 0.0, false)
		light_pool(feet, 30.0, run.colors[1], al * 0.6)


func _ring(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var sp := _spec(run)
	var n: int = sp.n if mode(run) in [&"moon", &"scythe", &"kicks", &"cleavers"] else count(int(sp.n))
	var reach := _reach(run) * float(sp.ring)
	var grow := ease_out(clampf(float(since_strike(run) + 1) / GROW_TICKS, 0.0, 1.0))
	var a0 := tick() * float(sp.speed) + float(run.seed)
	for k in n:
		var ang := a0 + TAU * k / n
		var pos := ground(feet, Vector2.from_angle(ang) * reach * grow)
		if in_front(pos, feet) != front:
			continue
		match mode(run):
			&"thorns":
				contact_shadow(pos, 7.0, al)
				spike(pos, 38.0 * grow, 12.0, colors[0], al, cos(ang) * -8.0)
			&"flames":
				contact_shadow(pos, 9.0, al)
				flame(pos, 30.0 * grow, colors, al, k + int(run.seed) + tick() / 3)
			&"moon":
				drop_shadow(pos, 16.0, 16.0, al * 0.8)
				emblem(&"blade", pos - Vector2(0, 16.0), 38.0, colors, al, Vector2(-sin(ang), cos(ang)), ang + PI * 0.5, false)
			&"scythe":
				drop_shadow(pos, 40.0, 16.0, al * 0.8)
				emblem(&"swirl", pos - Vector2(0, 40.0), 24.0, colors, al * 0.6, Vector2.RIGHT, ang, false)
				emblem(&"blade", pos - Vector2(0, 40.0), 36.0, colors, al, Vector2(-sin(ang), cos(ang)), ang + PI * 0.5, false)
			&"kicks":
				var lift := 28.0 + 8.0 * sin(ang * 2.0)
				drop_shadow(pos, lift, 14.0, al * 0.8)
				emblem(&"foot", pos - Vector2(0, lift), 26.0, colors, al, Vector2(-sin(ang), cos(ang)), 0.0, false)
			&"cleavers":
				drop_shadow(pos, 34.0, 14.0, al * 0.8)
				emblem(&"axe", pos - Vector2(0, 34.0), 30.0, colors, al, Vector2(-sin(ang), cos(ang)), ang * 2.0 + PI * 0.5, false)
	if front and mode(run) == &"kicks":
		for k in 3:
			var r := reach * (0.45 + 0.1 * k)
			var c := feet - Vector2(0, 14.0 + 16.0 * k)
			solid_loop(c, r, r * ArenaView.Y_SCALE * 0.5, a0 * 0.3, 3.0, Color(colors[1], 0.55), al, RING_PART_NEAR)
