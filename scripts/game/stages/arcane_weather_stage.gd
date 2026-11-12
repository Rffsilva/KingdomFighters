extends ArcaneStage
## The arcane weathers laid on the prey (Blizzard, Hurricane, Moonless Night). Blizzard: a snow cloud
## gathers high over the field, its shadow on the floor under it, and snow drives down at a slant onto the
## floor; drifts lie where it falls. Hurricane: a funnel of wind bands stands on the field, narrow at its
## foot and wide at the top, turning, with debris riding it; its foot scours a ring on the floor. Moonless
## Night: the field goes black, an eclipsed moon hangs over it with a pale corona and a light pool under it,
## and blades glint and slash at the floor inside the dark.
## Variant keys: kind (snow, funnel, dark).

const LOOK := &"arcane_weather"
const AFTER_TICKS := 140
## The field's radius when the zone has none.
const FIELD_RADIUS := 120.0
## Blizzard: the cloud's height, puffs, puff size; snow streaks, their length, slant and fall speed.
const CLOUD_HEIGHT := 190.0
const CLOUD_PUFFS := 9
const PUFF := 30.0
const FLAKES := 22
const FLAKE_LENGTH := 16.0
const SNOW_SLANT := 0.45
const SNOW_TICKS := 18
## Hurricane: bands, the funnel's height, its foot and top in times the field, its turn a tick, debris.
const BANDS := 7
const FUNNEL_HEIGHT := 230.0
const FUNNEL_FOOT := 0.25
const FUNNEL_TOP := 1.05
const FUNNEL_SPIN := 0.2
## The funnel's back and front halves sort this many px behind and in front of its foot.
const FUNNEL_SORT := 2.0
const DEBRIS := 8
## Moonless Night: the moon's height and radius, blade slashes (how many alive, their life, size).
const MOON_HEIGHT := 210.0
const MOON_RADIUS := 38.0
const SLASHES := 5
const SLASH_LIFE := 12
const SLASH_SIZE := 46.0


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"snow"))


func _r(run: Dictionary) -> float:
	return zone_radius(run, FIELD_RADIUS)


## 0 to 1 how far the weather has come in: through the startup, then whole; out over the after.
func _grow(run: Dictionary) -> float:
	if int(run.ended) >= 0:
		return 1.0
	return ease_out(startup_share(run))


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	match _kind(run):
		&"snow":
			_blizzard(run, al)
		&"funnel":
			pass  # It stands on the field: standing.
		&"dark":
			_night(run, al)


## Hurricane's funnel stands on the field round the prey: its back half sorts behind the fighter at its foot,
## its front half in front (SkillStage.stand), with a contact shadow at its foot.
func standing(run: Dictionary, al: float) -> void:
	if _kind(run) != &"funnel":
		return
	var c := zone_screen(run)
	stand(c - Vector2(0, FUNNEL_SORT), func():
		contact_shadow(c, _r(run) * FUNNEL_FOOT * _grow(run) * 1.4, al)
		_funnel(run, al, false))
	stand(c + Vector2(0, FUNNEL_SORT), func(): _funnel(run, al, true))


func _floor(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var r := _r(run) * _grow(run)
	var colors: Array = run.colors
	match _kind(run):
		&"snow":
			# The cloud's shadow on the field (the cloud hangs over it in draw_air).
			shadow(c, r * 0.9, al * 0.6)
			wash(c, r, Color(colors[1], 0.18 * al))
			floor_arc(c, r, 0.0, TAU, Color(colors[0], al), 3.0)
			# Drifts: pale banks lying on the floor, more as the snow keeps falling.
			for k in count(7):
				var d := Vector2.from_angle(TAU * noise(int(run.seed) + k, 91)) * r * (0.3 + 0.6 * noise(k, 93))
				var p := ground(c, d)
				v.draw_set_transform(p, 0.0, Vector2(1.0, ArenaView.Y_SCALE * 0.6))
				v.draw_circle(Vector2.ZERO, 16.0 + 10.0 * noise(k, 95), Color(style().ink, 0.35 * al))
				v.draw_circle(Vector2(0, -3), 14.0 + 10.0 * noise(k, 95), Color(colors[1], 0.8 * al))
				v.draw_set_transform(Vector2.ZERO)
		&"funnel":
			floor_arc(c, r * FUNNEL_FOOT * 2.0, tick() * 0.1, tick() * 0.1 + PI * 1.5, Color(colors[0], al), 3.0)
			for k in 4:
				var a0 := tick() * 0.12 + TAU * k / 4.0
				floor_arc(c, r * (0.55 + 0.12 * k), a0, a0 + 1.4, Color(colors[1], 0.7 * al), 2.0, 2.0)
		&"dark":
			v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v.draw_circle(Vector2.ZERO, r, Color(style().void_color, 0.7 * al))
			v.draw_set_transform(Vector2.ZERO)
			floor_arc(c, r, 0.0, TAU, Color(colors[0], al), 3.0)
			# The moon's pale pool on the dark floor under it.
			light_pool(c, r * 0.6, colors[0], al)


# --- Blizzard ---

func _blizzard(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var r := _r(run)
	var g := _grow(run)
	var colors: Array = run.colors
	var sky := c - Vector2(0, CLOUD_HEIGHT)
	# Snow driving down from the cloud to the floor at a slant, each flake landing on its own spot.
	if g > 0.5:
		for k in count(FLAKES):
			var life := fmod(float(tick() + k * 7) / SNOW_TICKS, 1.0)
			var d := Vector2.from_angle(TAU * noise(k, 97)) * r * noise(k, 99)
			var land := ground(c, d)
			var from := land + Vector2(-CLOUD_HEIGHT * SNOW_SLANT, -CLOUD_HEIGHT)
			var at := from.lerp(land, life)
			var along := (land - from).normalized()
			band_line(at - along * FLAKE_LENGTH, at, Color(colors[1], al * 0.9), 2.5, 1.5, 0.5)
	for k in CLOUD_PUFFS:
		var x := (float(k) / (CLOUD_PUFFS - 1) - 0.5) * r * 2.0 * g
		var y := sin(k * 1.7) * 10.0
		var p := sky + Vector2(x, y)
		var s := PUFF * (0.75 + 0.5 * noise(k, 101)) * g
		v.draw_set_transform(p, 0.0, Vector2(1.0, 0.6))
		v.draw_circle(Vector2.ZERO, s + 3.0, Color(style().ink, 0.8 * al))
		v.draw_circle(Vector2.ZERO, s, Color(style().stone_light.lerp(colors[0], 0.45), al))
		v.draw_circle(Vector2(0, -s * 0.3), s * 0.6, Color(colors[1], 0.5 * al))
		v.draw_set_transform(Vector2.ZERO)


# --- Hurricane ---

func _funnel(run: Dictionary, al: float, front: bool) -> void:
	var c := zone_screen(run)
	var r := _r(run)
	var g := _grow(run)
	var colors: Array = run.colors
	for b in BANDS:
		var u := float(b) / (BANDS - 1)
		var rad := r * lerpf(FUNNEL_FOOT, FUNNEL_TOP, u) * g
		var y := -FUNNEL_HEIGHT * u * g
		var a0 := tick() * FUNNEL_SPIN * (1.0 + u * 0.3) + b * 0.9
		# Each band is a squashed ring at its height: an open arc, see-through, so the prey shows inside.
		var centre := c + Vector2(sin(tick() * 0.05 + u * 2.0) * 10.0 * u, y)
		v.draw_set_transform(centre, 0.0, Vector2(1.0, ArenaView.Y_SCALE * 0.5))
		for part in halves(a0, a0 + PI * 1.4, front):
			v._arc(Vector2.ZERO, rad, part[0], part[1], 16, Color(style().ink, 0.55 * al), 7.0)
			v._arc(Vector2.ZERO, rad, part[0], part[1], 16, Color(colors[0], 0.9 * al), 4.0)
		for part in halves(a0, a0 + PI * 0.5, front):
			v._arc(Vector2.ZERO, rad, part[0], part[1], 8, Color(colors[1], al), 1.5)
		v.draw_set_transform(Vector2.ZERO)
	# Debris riding the funnel: chips of stone climbing and turning.
	for k in count(DEBRIS):
		var life := fmod(float(tick()) / 60.0 + float(k) / DEBRIS, 1.0)
		var ang := tick() * FUNNEL_SPIN * 1.2 + TAU * k / DEBRIS
		if (sin(ang) >= 0.0) != front:
			continue
		var rad := r * lerpf(FUNNEL_FOOT, FUNNEL_TOP, life) * g
		var p := c + Vector2(cos(ang) * rad, sin(ang) * rad * ArenaView.Y_SCALE * 0.5 - FUNNEL_HEIGHT * life * g)
		var s := 6.0 + 4.0 * noise(k, 103)
		inked(PackedVector2Array([p + Vector2(-s, 0), p + Vector2(0, -s), p + Vector2(s, s * 0.4)]),
			Color(style().stone_light, al * (1.0 - life)), 2.0)


# --- Moonless Night ---

func _night(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var r := _r(run)
	var g := _grow(run)
	var colors: Array = run.colors
	var sky := c - Vector2(0, MOON_HEIGHT)
	var mr := MOON_RADIUS * g
	facet(sky, mr * 1.9, Color(colors[0], 0.25 * al))
	for k in 12:
		var d := Vector2.from_angle(TAU * k / 12.0 + tick() * 0.01)
		band_line(sky + d * mr * 1.15, sky + d * mr * (1.45 + 0.15 * (k % 2)), Color(colors[1], 0.8 * al), 2.0)
	v.draw_circle(sky, mr + 3.0, Color(colors[1], al))
	v.draw_circle(sky, mr, Color(style().void_color, al))
	# Blades slash at the floor in the dark, one after another, each a crescent with a nick on the floor.
	var a: ActionData = run.action
	if at_now(run) < a.startup:
		return
	for k in count(SLASHES):
		var cycle := (tick() + k * SLASH_LIFE / SLASHES * 2) / SLASH_LIFE
		var u := float((tick() + k * SLASH_LIFE / SLASHES * 2) % SLASH_LIFE) / SLASH_LIFE
		var d := Vector2.from_angle(TAU * noise(cycle, k + 105)) * r * 0.8 * noise(k + cycle, 107)
		var foot := ground(c, d)
		var turn := TAU * noise(cycle, k + 109)
		var p := foot - Vector2(0, 30.0)
		v.draw_colored_polygon(lune(p, SLASH_SIZE * (0.6 + 0.4 * u), Vector2.from_angle(turn), 0.18), Color(colors[1], al * (1.0 - u)))
		floor_glyph(foot, 10.0, k, colors[0], al * (1.0 - u))
