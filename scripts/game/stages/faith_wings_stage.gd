extends "res://scripts/game/stages/faith_parts.gd"
## Winged flight that comes down in light (Angelic Descent, Seraph's Descent). Before: wings unfurl on the
## caster's back (two great wings for the angel; six, in three pairs, for the seraph) and a pool of light marks
## where it will land. Peak: it flies there trailing afterimages, beating its wings, and comes down: a column of
## light (the angel) or a burning cross struck into the floor with flames on its arms (the seraph); a ring runs
## out to the true reach. After: feathers lie round the landing (the angel) or the cross smoulders (the seraph).
## Perspective: the pool, cross, ring and feathers lie on the floor; the wings stand on the caster's back
## (behind its body), the column and the flames stand on their foot.

const LOOK := &"faith_wings"
const AFTER_TICKS := 110
## Wing span (angel, seraph), where the wings root on the body, ticks to unfurl, the beat while flying.
const ANGEL_SPAN := 120.0
const SERAPH_SPAN := 130.0
const UNFURL_TICKS := 10
const BEAT := 0.35
## The landing: the column's height and width, the ring's life.
const LAND_COLUMN_HEIGHT := 220.0
const LAND_COLUMN_WIDTH := 120.0
## Ticks the column stands and fades, ticks the wings stay spread before folding, extra bright pool at the landing.
const COLUMN_TICKS := 40
const WING_FOLD_TICKS := 44
const WING_HOLD_TICKS := 14
const LAND_RING_TICKS := 28
## Feathers left by the angel; the seraph's cross (share of the reach) and flames on it.
const FEATHERS := 12
const CROSS_SHARE := 1.0
const CROSS_FLAMES := 7

## Per Super: form (angel, seraph).
const VARIANTS := {
	&"angelic_descent": {"form": &"angel"},
	&"seraphs_descent": {"form": &"seraph"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"angel")


func begin(run: Dictionary, _sim: CombatSim, _i: int, f: FighterState) -> void:
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	run.land = f.pos + Vector2i(dir * float(f.action.move_distance) * CombatSim.UNITS_PER_PX)


func _land(run: Dictionary) -> Vector2:
	return to_screen(run.land if since_peak(run) < 0 else run.pos)


func _reach(run: Dictionary) -> float:
	return float(run.reach) if float(run.reach) > 0.0 else float((run.head as ActionData).area_radius)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.55 * yield_share()), "every": 2, "most": 6, "life": 14}


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var age := since_peak(run)
	var r := _reach(run)
	if age < 0:
		var land := _land(run)
		var g := gather(run)
		wash(land, r, Color(colors[0], 0.25 * al * g))
		floor_ring(land, r * (1.4 - 0.4 * g), colors, al * g, 3.0)
		return
	var c := to_screen(run.pos)
	var u := clampf(float(age) / LAND_RING_TICKS, 0.0, 1.0)
	if u < 1.0:
		floor_ring(c, r * (0.4 + 1.0 * ease_out(u)), colors, al * (1.0 - u * 0.6), 10.0)
		wash(c, r * 1.2, Color(colors[0], 0.3 * al * (1.0 - u)))
	if _form(run) == &"angel":
		for k in count(FEATHERS):
			var d := Vector2.from_angle(TAU * noise(k, int(run.seed) + 5))
			var spot := ground(c, d * r * (0.4 + 0.7 * noise(k, 9)))
			_feather_flat(spot, noise(k, 11) * TAU, colors, al)
	else:
		# The burning cross, laid along the facing.
		var dir := Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE
		var size := r * 2.0 * CROSS_SHARE
		var w := size * 0.08
		var pts := PackedVector2Array()
		for p in [Vector2(-w, -size * 0.5), Vector2(w, -size * 0.5), Vector2(w, -size * 0.2), Vector2(size * 0.3, -size * 0.2),
				Vector2(size * 0.3, -size * 0.2 + 2.0 * w), Vector2(w, -size * 0.2 + 2.0 * w), Vector2(w, size * 0.5),
				Vector2(-w, size * 0.5), Vector2(-w, -size * 0.2 + 2.0 * w), Vector2(-size * 0.3, -size * 0.2 + 2.0 * w),
				Vector2(-size * 0.3, -size * 0.2), Vector2(-w, -size * 0.2)]:
			pts.append((p as Vector2).rotated(dir.angle() + PI * 0.5))
		var glow := 1.0 - 0.5 * clampf(float(age) / 40.0, 0.0, 1.0)
		floor_poly(c, pts, Color(ArenaView.STYLE.ink.lerp(colors[0], 0.7 * glow), 0.9 * al), 3.0)
		floor_oval(c, r * 0.7, colors, al * glow * 0.6)


## A feather lying on the floor (squashed).
func _feather_flat(at: Vector2, turn: float, colors: Array, al: float) -> void:
	var d := Vector2.from_angle(turn)
	var o := d.orthogonal() * 4.0
	floor_poly(at, PackedVector2Array([-d * 11.0, o, d * 11.0, -o]), Color(colors[1], 0.9 * al), 2.0)


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var age := since_peak(run)
	if not front and not ended(run):
		_wings(run, al)
	if age < 0:
		return
	var c := to_screen(run.pos)
	if _form(run) == &"angel":
		if front:
			return
		var u := clampf(float(age) / LAND_RING_TICKS, 0.0, 1.0)
		column(c, LAND_COLUMN_HEIGHT, LAND_COLUMN_WIDTH * (1.0 - 0.5 * u), colors, al * (1.0 - u))
		if age == 0:
			light(c, LAND_COLUMN_WIDTH * 3.0, colors[0])
	else:
		var dir := Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE
		var size := _reach(run) * 2.0 * CROSS_SHARE
		var burn := clampf(1.0 - float(age) / 60.0, 0.0, 1.0)
		for k in CROSS_FLAMES:
			var t := (float(k) / (CROSS_FLAMES - 1) - 0.5) * size
			var foot := ground(c, dir * t)
			if k == CROSS_FLAMES / 2:
				foot = ground(c, dir * size * 0.2)
			if is_front(run, foot) != front:
				continue
			tongue(foot, 90.0 * burn * (0.7 + 0.5 * noise(k, 3)), 40.0, colors, al * burn, k)
		if age == 0:
			light(c, size * 1.5, colors[0])


## The wings on the caster's back: unfurling in the startup, beating while it flies, folding as it lands.
func _wings(run: Dictionary, al: float) -> void:
	var me := int(run.get("me", -1))
	if me < 0 or me >= v.sim.fighters.size():
		return
	var feet := to_screen(v.sim.fighters[me].pos)
	var root := feet - Vector2(0, ArenaView.RIG.shoulder_height)
	var colors: Array = run.colors
	var open := ease_out(float(run_tick(run) + 1) / UNFURL_TICKS)
	var age := since_peak(run)
	if age >= 0:
		open *= clampf(1.0 - float(age - WING_HOLD_TICKS) / (WING_FOLD_TICKS - WING_HOLD_TICKS), 0.0, 1.0)
	var dir := screen_dir(int(run.facing))
	var beat := BEAT * sin(run_tick(run) * 0.6) if age < 0 and run_tick(run) > UNFURL_TICKS else 0.0
	if _form(run) == &"angel":
		for side in [-1.0, 1.0]:
			wing(root, side, ANGEL_SPAN, open, beat, colors, al, WING_FEATHERS, dir)
	else:
		var lifts := [0.9, 0.0, -0.9]
		for p in 3:
			for side in [-1.0, 1.0]:
				wing(root + Vector2(0, 8.0 * (p - 1)), side, SERAPH_SPAN * (1.0 if p == 1 else 0.8), open, float(lifts[p]) + beat,
					colors, al, 5, dir)
		halo(root - Vector2(0, 40), 30.0, colors, al * open, 0.35, 6.0)
	drop_shadow(feet, ArenaView.RIG.shoulder_height, ANGEL_SPAN * 0.5, al * open * 0.6)
