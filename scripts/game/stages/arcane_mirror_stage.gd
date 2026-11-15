extends ArcaneStage
## Mirror Step: a tall pane of mirror rises on the floor halfway along the step (its foot on the floor, a
## shadow under it, a glint running down its face); the caster steps through it leaving afterimages and it
## shatters behind them, the glass flying; a nova bursts where they come out; shards of glass lie on the floor.
## Variant keys: none.

const LOOK := &"arcane_mirror"
const AFTER_TICKS := 110
## The pane: its height and width, its frame, ticks it takes to rise.
const PANE_HEIGHT := 190.0
const PANE_WIDTH := 72.0
const FRAME := 9.0
const PANE_RISE := 4.0
## The shatter: pieces, how far they fly, ticks.
const PIECES := 14
## A flying shard's size and its spread (px).
const SHARD_SIZE := 36.0
const SHARD_VAR := 16.0
const GLASS_SIZE := 24.0
const SHARD_EDGE_PX := 5.0
const SHATTER_REACH := 120.0
const SHATTER_TICKS := 38
## The nova at the end: ticks and reach (times the area).
const NOVA_TICKS := 16
const NOVA_REACH := 1.0
## Glass on the floor in the after.
const GLASS := 12
## A shard's least tip and edge (px); the mirror's thickness (px).
const SHARD_TIP_MIN := 0.3
const SHARD_EDGE := 2.0
const PANE_DEPTH := 7.0
const PANE_TURN := 0.7


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	run.pane = f.pos + Vector2i(dir * float(f.action.move_distance) * 0.5 * CombatSim.UNITS_PER_PX)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[1], 0.55 * yield_share()), "every": 2, "most": 5, "life": 14}


## Ticks since the pane broke (the caster reached it), or -1 before.
func _broke(run: Dictionary) -> int:
	var a: ActionData = run.action
	var at := at_now(run)
	var when := a.move_start + a.move_frames / 2
	return at - when if at >= when else -1


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var pane := to_screen(run.pane)
	if _broke(run) < 0 and behind(pane, feet):
		_pane(run, pane, al)
	# A second mirror stands where the step began, its glass holding the caster's reflection.
	if _broke(run) < 0 and run.has("origin"):
		var from := to_screen(run.origin)
		if from.distance_to(pane) > PANE_WIDTH and behind(from, feet):
			_pane(run, from, al)
	_nova(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var pane := to_screen(run.pane)
	if _broke(run) < 0 and not behind(pane, feet):
		_pane(run, pane, al)
	if _broke(run) < 0 and run.has("origin"):
		var from := to_screen(run.origin)
		if from.distance_to(pane) > PANE_WIDTH and not behind(from, feet):
			_pane(run, from, al)


## How far the glass flies: never past the reach of the hit.
func _shatter(run: Dictionary) -> float:
	return minf(SHATTER_REACH, hit_radius(run, SHATTER_REACH))


func draw_air(run: Dictionary, al: float) -> void:
	var b := _broke(run)
	if b < 0 or b >= SHATTER_TICKS:
		return
	var foot := to_screen(run.pane)
	var u := float(b) / SHATTER_TICKS
	var colors: Array = run.colors
	for k in PIECES:
		var d := Vector2.from_angle(TAU * noise(int(run.seed), k + 161))
		var h := PANE_HEIGHT * (0.2 + 0.7 * noise(k, 163))
		var start_pt := foot - Vector2((noise(k, 165) - 0.5) * PANE_WIDTH, h)
		var fly := ground(Vector2.ZERO, d * _shatter(run) * ease_out(u))
		var p := start_pt + fly + Vector2(0, h * u * u)
		var s := SHARD_SIZE + SHARD_VAR * noise(k, 167)
		var turn := u * 6.0 + k
		var tilt := lerpf(SHARD_TIP_MIN, 1.0, absf(sin(turn * 0.7)))
		var tri := PackedVector2Array()
		for q: Vector2 in [Vector2.from_angle(turn) * s, Vector2.from_angle(turn + 2.2) * s * 0.6, Vector2.from_angle(turn + 4.0) * s * 0.8]:
			tri.append(p + Vector2(q.x, q.y * tilt))
		facet(p, s * 1.2, Color(colors[0], 0.22 * al * (1.0 - u)))
		thick(tri, Vector2(0, SHARD_EDGE_PX), colors[1].lerp(style().bone, 0.3), al * (1.0 - u * 0.6), 2.5)
		drop_shadow(ground(foot, d * _shatter(run) * ease_out(u)), maxf(foot.y - p.y, 0.0) * 0.0 + h * (1.0 - u * u), s * 0.7, al * (1.0 - u))
	if b == 0:
		light(foot - Vector2(0, PANE_HEIGHT * 0.5), 160.0, colors[0])


func draw_after_floor(run: Dictionary, al: float) -> void:
	var foot := to_screen(run.pane)
	for k in GLASS:
		var d := Vector2.from_angle(TAU * noise(int(run.seed), k + 161)) * _shatter(run) * (0.4 + 0.6 * noise(k, 169))
		var p := ground(foot, d)
		var s := GLASS_SIZE + 12.0 * noise(k, 167)
		var pts := floor_poly(p, PackedVector2Array([Vector2.from_angle(k) * s, Vector2.from_angle(k + 2.3) * s * 0.6,
			Vector2.from_angle(k + 4.1) * s * 0.8]))
		thick(pts, Vector2(0, 3.0), run.colors[1].lerp(style().bone, 0.3), 0.95 * al, 2.0)


## The mirror standing on the floor at `foot`: frame, glass, a glint running down; it rises through the startup.
func _pane(run: Dictionary, foot: Vector2, al: float) -> void:
	var g := ease_out(clampf(float(run_tick(run) + 1) / PANE_RISE, 0.0, 1.0))
	var colors: Array = run.colors
	var h := PANE_HEIGHT * g
	var w := PANE_WIDTH * (0.6 + 0.4 * g)
	# Turned toward the camera a good way so the glass is never edge on.
	var dir := screen_dir(int(run.facing)).lerp(Vector2.DOWN, PANE_TURN).normalized()
	cast(foot, w * 0.6, h, al)
	# A mirror standing in the plane across the caster's way: a thick frame, the glass set in it, a glint running down.
	var local := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5, -h * 0.85), Vector2(0, -h), Vector2(-w * 0.5, -h * 0.85)])
	thick(turned(foot, dir, local), -dir * PANE_DEPTH, Color(colors[0], 1.0), al, 3.0)
	var k := 1.0 - FRAME * 2.0 / maxf(w, 1.0)
	var inner_local := PackedVector2Array()
	var mid := Vector2(0, -h * 0.5)
	for p in local:
		inner_local.append(mid + (p - mid) * k)
	var inner := turned(foot, dir, inner_local)
	v.draw_colored_polygon(inner, Color(style().stone_light.lerp(colors[1], 0.55), al))
	var span := turn_span(dir)
	var glint := fmod(tick() * 0.04, 1.0)
	var gy := -h * (0.9 - 0.8 * glint)
	v.draw_line(foot + span * -w * 0.35 + Vector2(0, gy + 14.0), foot + span * w * 0.35 + Vector2(0, gy - 14.0), Color(style().bone, al), 4.0)
	v.draw_line(foot + span * -w * 0.3 + Vector2(0, gy + 26.0), foot + span * w * 0.2 + Vector2(0, gy + 8.0), Color(style().bone, 0.6 * al), 2.0)


## The nova where the caster comes out, at the active frames.
func _nova(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var since := int(run.at) - a.startup
	if since < 0 or since >= NOVA_TICKS:
		return
	var u := float(since) / NOVA_TICKS
	var r := hit_radius(run, float(run.reach) if float(run.reach) > 0.0 else 70.0) * NOVA_REACH
	ring(feet, r * ease_out(u), run.colors, al * (1.0 - u), 12.0)
	for k in 8:
		var d := Vector2.from_angle(TAU * k / 8.0 + 0.2)
		band_line(ground(feet, d * r * 0.4 * ease_out(u)), ground(feet, d * r * ease_out(u)), Color(run.colors[1], al * (1.0 - u)), 3.0)
	if since == 0:
		light(feet, r * 2.0, run.colors[0])
