extends "res://scripts/game/stages/might_parts.gd"
## Godhand Strike: a war cry stops time (rings of the shout roll off the caster's head, the floor round it
## goes still and pale, frozen dust hangs in the air), a god's gold fist descends out of the sky over the spot
## in front (its shadow grows as it nears) and lands: a crater, gold rays fanning ahead and a wedge of force
## throwing everything in front away. A fist-shaped crater and the scorched rays stay.

const LOOK := &"might_godhand"
const AFTER_TICKS := 150
## The fist: size, how high it falls from, how far ahead it lands (flat px).
const FIST := 170.0
const FIST_FROM := 240.0
## The fist lands this far (px) up the screen from the target, so its knuckles end above the health bars.
const FIST_SETBACK := 130.0
const FIST_AHEAD := 96.0
## How deep the crater is (px).
const CRATER_DEPTH := 12.0
## The war cry: rings off the head and their spacing.
const CRY_RINGS := 3
const CRY_GAP := 22.0
## Frozen dust motes hanging round the caster.
const MOTES := 14
## The rays: how many, spread (radians), length (share of the reach).
const RAYS := 7
const RAY_FAN := 1.0
const RAY_LEN := 2.2
## The wedge of force: ticks it flies, how far.
const WEDGE_TICKS := 16
const WEDGE_LEN := 300.0
## Everything on the floor stays inside the hit's circle: the rays and the wedge reach this share of its radius, the field, motes and
## landing ring too; the fist lands this share of the radius ahead; the crater and ring are at most this share of it wide.
const RAY_SHARE := 1.0
const WEDGE_SHARE := 0.9
const FIELD_SHARE := 1.0
const LAND_SHARE := 0.4
const FOOT_SHARE := 0.9


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	return hit_radius(run, 100.0)


## The fist's footprint (px): its size, at most this share of the hit's radius.
func _foot(run: Dictionary) -> float:
	return minf(FIST, _reach(run) * FOOT_SHARE)


func _land(run: Dictionary) -> Vector2:
	return ground(hit_center(run), flat_dir(run) * minf(FIST_AHEAD, _reach(run) * LAND_SHARE)) - Vector2(0, FIST_SETBACK)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var gold := [style().grace, style().grace_pale]
	var land := _land(run)
	var reach := _reach(run)
	var fs := _foot(run)
	if at < a.startup:
		var u := startup_share(run)
		# Time stops: a still pale field round the caster, motes frozen in the air.
		wash(feet, reach * FIELD_SHARE, Color(style().bone, 0.18 * al * u))
		ring(feet, reach * FIELD_SHARE, [style().stone_light, style().bone], al * u * 0.6, 2.0)
		for k in count(MOTES):
			var p := ground(feet, Vector2.from_angle(TAU * noise(k, int(run.seed))) * reach * FIELD_SHARE * (0.3 + 0.6 * noise(k, 2)))
			p -= Vector2(0, 20.0 + 70.0 * noise(k, 3))
			facet(p, 3.0, Color(style().bone, 0.8 * al * u))
		ring(land, fs * 0.45 * (1.6 - 0.6 * u), gold, al * u, 4.0)
		return
	var since := since_active(run)
	var hit := clampf(float(since) / 16.0, 0.0, 1.0)
	wash(land, reach, Color(gold[0], 0.3 * al * (1.0 - hit)))
	_rays(run, land, al, 1.0)
	_wedge(run, land, al)
	ring(land, fs * (0.4 + 0.8 * ease_out(hit)), gold, al * (1.0 - hit), 8.0)
	dust(land, fs * 0.9, hit, al, int(run.seed), 12)
	_crater(land, fs, al)


func draw_air(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var land := _land(run)
	if ended(run):
		return
	var sz := size_of(run)
	if at < a.startup:
		# The war cry rolling off the caster's head.
		var me := caster(run)
		if me != null:
			var head := to_screen(me.pos) - Vector2(0, head_top(me))
			for k in CRY_RINGS:
				var r := fmod(float(at) * 3.0 + k * CRY_GAP, CRY_GAP * CRY_RINGS) + 12.0
				solid_loop(head, r, r * ArenaView.Y_SCALE, 0.0, 4.0, style().bone, al * (1.0 - r / (CRY_GAP * CRY_RINGS + 12.0)))
	var h: float
	var fade := 1.0
	if at < a.startup:
		h = FIST_FROM * (1.0 - ease_in(startup_share(run)))
	else:
		h = 0.0
		fade = clampf(1.0 - float(since_active(run) - 10) / 12.0, 0.0, 1.0)
	var near := 1.0 - h / FIST_FROM
	drop_shadow(land, h + FIST * 0.3 * sz, FIST * 1.15, al * (0.3 + 0.7 * near))
	if h > 2.0:
		speed_lines(land - Vector2(0, h + FIST * 0.6), Vector2.DOWN, 6, 80.0, FIST * 0.9, al, [style().grace, style().grace_pale], 7)
	fist_front(land - Vector2(0, h + FIST * 0.3 * sz), FIST * sz, style().grace, al * fade)
	if at == a.startup:
		light(land, FIST * 3.0, style().grace)


## Gold rays fanning ahead from the impact, on the floor.
func _rays(run: Dictionary, land: Vector2, al: float, grow: float) -> void:
	var dir := flat_dir(run)
	var reach := _reach(run)
	for k in RAYS:
		var d := dir.rotated((float(k) / (RAYS - 1) - 0.5) * RAY_FAN * 2.0)
		var o := d.orthogonal()
		var len := reach * RAY_SHARE * grow * (0.7 + 0.3 * noise(k, 5))
		floor_crack(PackedVector2Array([ground(land, d * len * 0.1), ground(land, d * len * 0.5 + o * 6.0), ground(land, d * len)]), 14.0, 5.0, style().grace, al * 0.8, 0.8)


## The wedge of force: a gold chevron racing ahead along the floor.
func _wedge(run: Dictionary, land: Vector2, al: float) -> void:
	var since := since_active(run)
	var u := clampf(float(since) / WEDGE_TICKS, 0.0, 1.0)
	if u >= 1.0:
		return
	var dir := flat_dir(run)
	var o := dir.orthogonal()
	var reach := _reach(run)
	var at := dir * minf(WEDGE_LEN, reach * WEDGE_SHARE) * ease_out(u)
	var w := minf(90.0, reach * 0.4) * (1.0 + u)
	floor_poly(land, PackedVector2Array([at - dir * 40.0 + o * w, at + dir * 20.0, at - dir * 40.0 - o * w, at - dir * 10.0]),
		Color(style().grace_pale, al * (1.0 - u)), INK)


## The god's knuckles pressed into the floor.
func _crater(c: Vector2, fist: float, al: float) -> void:
	floor_pit(c, fist * 0.55, fist * 0.38, CRATER_DEPTH, style().void_color.lerp(style().grace_dark, 0.2), al)
	for k in 4:
		var x := -fist * 0.33 + fist * 0.22 * k
		floor_pit(c + Vector2(x, -fist * 0.03), fist * 0.08, fist * 0.1, CRATER_DEPTH * 0.5, style().grace_dark, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var land := _land(run)
	_rays(run, land, al * 0.6, 1.0)
	_crater(land, _foot(run), al)
