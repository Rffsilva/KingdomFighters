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
const REACH := 150.0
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
const BLADES := 10
const BLADE := 54.0
const BLADE_HEIGHT := 60.0
const BLADE_SPIN := 0.14
const BLADE_WIDTH := 24.0
## The singularity pit's depth (px).
const PIT_DEPTH := 12.0
## Storm: rune stones, their height; bolts alive at once.
const STONES := 8
const STONE_HEIGHT := 60.0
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
			floor_pit(c, r * HOLE * 1.3, r * HOLE * 1.3 * ArenaView.Y_SCALE, PIT_DEPTH, style().void_color.lerp(colors[0], 0.2), al * 0.8)
			solid_ring(c, r * HOLE * 1.3, 3.0, Color(colors[0], 1.0), al * 0.7)
		&"blades":
			_spirals(c, r, colors, al * 0.6, 0.0)
		&"runes":
			solid_ring(c, r * 0.9, 3.0, Color(colors[1], 1.0), al * 0.7)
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
	floor_pit(c, r * HOLE * g, r * HOLE * g * ArenaView.Y_SCALE, PIT_DEPTH * g, style().void_color.lerp(colors[0], 0.2), al)
	solid_ring(c, r * HOLE * g, 4.0, Color(colors[0], 1.0), al)
	# Chips of stone dragged in along the spiral.
	for k in count(CHIPS):
		var life := fmod(float(tick()) / 40.0 + float(k) / CHIPS, 1.0)
		var ang := TAU * k / CHIPS + life * 3.0
		var p := ground(c, Vector2.from_angle(ang) * r * 1.2 * (1.0 - life))
		var s := 5.0 + 3.0 * noise(k, 141)
		solid_rock(p, s, k, style().stone_light, al * life)


## The accretion ring at waist height: `front` draws the half in front of the body.
func _ring(run: Dictionary, c: Vector2, al: float, front: bool) -> void:
	if _burst(run):
		return
	var r := _reach(run) * RING_SIZE * _grow(run)
	var colors: Array = run.colors
	var turn := tick() * 0.15
	var mid := c - Vector2(0, RING_HEIGHT)
	solid_loop(mid, r, r * ArenaView.Y_SCALE * 0.45, sin(turn) * 0.05, 9.0, Color(colors[0], 1.0), al, RING_PART_NEAR if front else RING_PART_FAR)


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
		drop_shadow(foot, BLADE_HEIGHT + 10.0 * (k % 3), BLADE * 0.8, al)
		var tangent := Vector2(-d.y, d.x * ArenaView.Y_SCALE).normalized()
		var edge := tangent.rotated(-PI * 0.5) * BLADE
		solid_blade(at - edge, at + edge, BLADE_WIDTH, Color(colors[0], 1.0), al)
		solid_blade(at - edge * 0.7, at + edge * 0.7, BLADE_WIDTH * 0.4, Color(colors[1], 1.0), al)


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
		rune_stone(foot, h, 18.0 * g, k, colors[1], al, turn + k)
	if back or (run.action as ActionData).startup > int(run.at):
		return
	for k in STONES:
		if (tick() / 3 + k) % 3 != 0:
			continue
		bolt(tops[k], tops[(k + 1) % STONES], Color(colors[1], al), 2.5, tick() + k)
