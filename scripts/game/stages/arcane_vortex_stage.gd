extends ArcaneStage
## The arcane whirls round the caster (Singularity and its burst, Arcane Tempest, Arcane Storm). Singularity:
## a black hole opens on the floor under the caster, spiral arms and chips of stone are dragged into it, and
## an accretion ring turns round the caster at waist height (its back half behind the body, its front half in
## front); the burst throws the ring out as a shock and the floor's stones fly; a black scorch stays.
## Arcane Tempest: crescent blades orbit at waist height in a cyclone, each with its shadow, over spiral
## scratches that stay. Arcane Storm: rune stones stand round the caster on a turning circle, lightning
## leaps between them and frost sparks rise; a frosted ring stays.
## Variant keys: kind (hole, blades, runes).

const LOOK := &"arcane_vortex"
const AFTER_TICKS := 110
## Sizes are shares of the area's reach; this when there is none.
const REACH := 120.0
## Singularity: the hole's size, spiral arms, chips dragged in, the ring's height and size.
const HOLE := 0.35
const ARMS := 5
const CHIPS := 12
const RING_HEIGHT := 30.0
const RING_SIZE := 0.62
## The burst: ticks the shock lasts, its reach, shards.
const BURST_TICKS := 18
const BURST_REACH := 1.5
const BURST_SHARDS := 10
## Tempest: blades, their size, height, spin a tick.
const BLADES := 8
const BLADE := 30.0
const BLADE_HEIGHT := 28.0
const BLADE_SPIN := 0.14
## Storm: rune stones, their height; bolts alive at once.
const STONES := 8
const STONE_HEIGHT := 36.0
const SPARKS := 14


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"hole"))


func _reach(run: Dictionary) -> float:
	return float(run.reach) if float(run.reach) > 0.0 else REACH


func _grow(run: Dictionary) -> float:
	if _burst(run):
		return 1.0
	return ease_out(startup_share(run))


func _burst(run: Dictionary) -> bool:
	var a: ActionData = run.action
	return a != null and String(a.id).ends_with("_burst")


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var c := to_screen(run.origin)
	match _kind(run):
		&"hole":
			_hole_floor(run, c, al)
			_ring(run, c, al, false)
		&"blades":
			_blade_floor(run, c, al)
			_blades(run, c, feet, al, true)
		&"runes":
			_rune_floor(run, c, al)
			_stones(run, c, feet, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var c := to_screen(run.origin)
	match _kind(run):
		&"hole":
			_ring(run, c, al, true)
		&"blades":
			_blades(run, c, feet, al, false)
		&"runes":
			_stones(run, c, feet, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var c := to_screen(run.origin)
	var r := _reach(run)
	var colors: Array = run.colors
	match _kind(run):
		&"hole":
			v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v.draw_circle(Vector2.ZERO, r * HOLE * 1.3, Color(style().void_color, 0.6 * al))
			v.draw_set_transform(Vector2.ZERO)
			floor_arc(c, r * HOLE * 1.3, 0.0, TAU, Color(colors[0], 0.7 * al), 2.0)
		&"blades":
			_spirals(c, r, colors, al * 0.6, 0.0)
		&"runes":
			floor_arc(c, r * 0.9, 0.0, TAU, Color(colors[1], 0.7 * al), 2.0)
			for k in STONES:
				floor_glyph(ground(c, Vector2.from_angle(TAU * k / STONES) * r * 0.9), 14.0, k, colors[0], al)


func draw_air(run: Dictionary, al: float) -> void:
	if _kind(run) == &"hole" and _burst(run) and int(run.ended) < 0:
		var c := to_screen(run.origin)
		var u := clampf(float(int(run.at) + 1) / BURST_TICKS, 0.0, 1.0)
		ring(c, _reach(run) * BURST_REACH * ease_out(u), run.colors, al * (1.0 - u), 6.0)
		shards(c, _reach(run) * 0.5, run.colors, u, al, BURST_SHARDS, 2.6, 70.0, 0.3)
		if int(run.at) == 0:
			light(c, _reach(run) * 2.5, run.colors[0])


# --- Singularity ---

func _hole_floor(run: Dictionary, c: Vector2, al: float) -> void:
	var r := _reach(run)
	var g := _grow(run)
	var colors: Array = run.colors
	if _burst(run):
		return
	wash(c, r, Color(colors[0], 0.14 * al))
	reach_ring(c, run, al * 0.7)
	_spirals(c, r * 1.2, colors, al, tick() * 0.12)
	v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v.draw_circle(Vector2.ZERO, r * HOLE * g + 4.0, Color(colors[0], al))
	v.draw_circle(Vector2.ZERO, r * HOLE * g, Color(style().void_color, al))
	v.draw_set_transform(Vector2.ZERO)
	# Chips of stone dragged in along the spiral.
	for k in count(CHIPS):
		var life := fmod(float(tick()) / 40.0 + float(k) / CHIPS, 1.0)
		var ang := TAU * k / CHIPS + life * 3.0
		var p := ground(c, Vector2.from_angle(ang) * r * 1.2 * (1.0 - life))
		var s := 5.0 + 3.0 * noise(k, 141)
		inked(PackedVector2Array([p + Vector2(-s, 0), p + Vector2(0, -s), p + Vector2(s, s * 0.5)]), Color(style().stone_light, al * life), 1.5)


## The accretion ring at waist height: `front` draws the half in front of the body.
func _ring(run: Dictionary, c: Vector2, al: float, front: bool) -> void:
	if _burst(run):
		return
	var r := _reach(run) * RING_SIZE * _grow(run)
	var colors: Array = run.colors
	var turn := tick() * 0.15
	var mid := c - Vector2(0, RING_HEIGHT)
	for part in halves(turn, turn + TAU, front):
		v.draw_set_transform(mid, 0.0, Vector2(1.0, ArenaView.Y_SCALE * 0.45))
		v._arc(Vector2.ZERO, r, part[0], part[1], 24, Color(style().ink, 0.7 * al), 11.0)
		v._arc(Vector2.ZERO, r, part[0], part[1], 24, Color(colors[0], al), 7.0)
		v._arc(Vector2.ZERO, r, part[0], part[1], 24, Color(colors[1], al), 2.0)
		v.draw_set_transform(Vector2.ZERO)


## Spiral arms on the floor turning in (offset by `turn`).
func _spirals(c: Vector2, r: float, colors: Array, al: float, turn: float) -> void:
	for k in ARMS:
		var pts := PackedVector2Array()
		for n in 12:
			var u := float(n) / 11.0
			var ang := TAU * k / ARMS + turn + (1.0 - u) * 2.2
			pts.append(ground(c, Vector2.from_angle(ang) * r * lerpf(1.0, 0.2, u)))
		band_polyline(pts, Color(colors[0], 0.85 * al), 3.0, 3.0, 0.5)


# --- Arcane Tempest ---

func _blade_floor(run: Dictionary, c: Vector2, al: float) -> void:
	var r := _reach(run)
	wash(c, r, Color(run.colors[0], 0.14 * al))
	reach_ring(c, run, al * 0.7)
	_spirals(c, r * _grow(run), run.colors, al, -tick() * BLADE_SPIN)


func _blades(run: Dictionary, c: Vector2, feet: Vector2, al: float, back: bool) -> void:
	var r := _reach(run) * 0.85 * _grow(run)
	var colors: Array = run.colors
	for k in BLADES:
		var ang := -tick() * BLADE_SPIN + TAU * k / BLADES
		var d := Vector2.from_angle(ang)
		var foot := ground(c, d * r * (0.75 + 0.25 * (k % 2)))
		if behind(foot, feet) != back:
			continue
		var at := foot - Vector2(0, BLADE_HEIGHT + 10.0 * (k % 3))
		shadow(foot, BLADE * 0.6, al)
		var tangent := Vector2(-d.y, d.x * ArenaView.Y_SCALE).normalized()
		var blade := lune(at, BLADE, tangent.rotated(-PI * 0.5), 0.3)
		inked(blade, Color(colors[0], al), 3.0)
		v.draw_polyline(lune(at, BLADE * 0.9, tangent.rotated(-PI * 0.5), 0.08), Color(colors[1], al), 1.5)


# --- Arcane Storm ---

func _rune_floor(run: Dictionary, c: Vector2, al: float) -> void:
	var r := _reach(run)
	var colors: Array = run.colors
	wash(c, r, Color(colors[0], 0.16 * al))
	reach_ring(c, run, al * 0.8)
	floor_arc(c, r * 0.9 * _grow(run), 0.0, TAU, Color(colors[1], al), 2.0)
	var ice: Array = style().type_colors(&"ice")
	for k in count(SPARKS):
		var life := fmod(float(tick()) / 30.0 + float(k) / SPARKS, 1.0)
		var p := ground(c, Vector2.from_angle(TAU * noise(k, 143)) * r * noise(k, 145)) - Vector2(0, life * 60.0)
		facet(p, 4.0 * (1.0 - life) + 1.5, Color(ice[1], al * (1.0 - life)))


func _stones(run: Dictionary, c: Vector2, feet: Vector2, al: float, back: bool) -> void:
	var r := _reach(run) * 0.9
	var g := _grow(run)
	var colors: Array = run.colors
	var turn := tick() * 0.04
	var tops := []
	for k in STONES:
		var foot := ground(c, Vector2.from_angle(turn + TAU * k / STONES) * r)
		var h := STONE_HEIGHT * g
		tops.append(foot - Vector2(0, h + 10.0))
		if behind(foot, feet) != back:
			continue
		shadow(foot, 12.0, al)
		inked(PackedVector2Array([foot + Vector2(-9, 0), foot + Vector2(-7, -h), foot + Vector2(0, -h - 6.0), foot + Vector2(7, -h),
			foot + Vector2(9, 0)]), Color(style().stone_light.lerp(colors[0], 0.3), al), 2.5)
		glyph(foot - Vector2(0, h * 0.5), 14.0 * g, k, colors[1], al)
	if back or (run.action as ActionData).startup > int(run.at):
		return
	for k in STONES:
		if (tick() / 3 + k) % 3 != 0:
			continue
		bolt(tops[k], tops[(k + 1) % STONES], Color(colors[1], al), 2.5, tick() + k)
