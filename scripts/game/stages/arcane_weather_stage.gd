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
const CLOUD_HEIGHT := 215.0
const CLOUD_PUFFS := 9
const PUFF := 28.0
const FLAKES := 60
const FLAKE_SIZE := 6.0
const SHARDS := 14
const SHARD_LEN := 26.0
const SHARD_W := 9.0
const CLOUD_SPREAD := 1.15
## The cloud's lit top is a soft wide wash on each puff, not a ball.
const CLOUD_TOP_ALPHA := 0.55
const SNOW_SLANT := 0.45
const SNOW_TICKS := 18
## Hurricane: bands, the funnel's height, its foot and top in times the field, its turn a tick, debris.
const BANDS := 9
const FUNNEL_HEIGHT := 150.0
const FUNNEL_FOOT := 0.25
const FUNNEL_TOP := 0.85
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
## A drift's height, the funnel's body alpha, a slash blade's width, the moon's corona (share of its radius, flat).
const DRIFT_HEIGHT := 5.0
const FUNNEL_BODY := 0.28
const SLASH_WIDTH := 10.0
const CORONA := 1.5
const CORONA_FLAT := 0.3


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
			drop_shadow(c, CLOUD_HEIGHT, r * 0.9, al)
			wash(c, r, Color(colors[1], 0.18 * al))
			solid_ring(c, r, 4.0, Color(colors[0], 1.0), al)
			# Drifts: pale banks lying on the floor, more as the snow keeps falling.
			wash(c, r * 0.9, Color(colors[1].lerp(style().bone, 0.4), 0.3 * al))
			for k in count(4):
				var d := Vector2.from_angle(TAU * noise(int(run.seed) + k, 91)) * r * (0.3 + 0.5 * noise(k, 93))
				var p := ground(c, d)
				for q in 3:
					var w := 22.0 + 12.0 * noise(k + q, 95)
					solid_rock(p + Vector2(q * 10.0 - 10.0, 0), w * 0.5, k * 3 + q, Color(colors[1], 1.0).lerp(style().bone, 0.5), al)
		&"funnel":
			floor_arc(c, r * FUNNEL_FOOT * 2.0, tick() * 0.1, tick() * 0.1 + PI * 1.5, Color(colors[0], al), 3.0)
			for k in 4:
				var a0 := tick() * 0.12 + TAU * k / 4.0
				floor_arc(c, r * (0.55 + 0.12 * k), a0, a0 + 1.4, Color(colors[1], 0.7 * al), 2.0, 2.0)
		&"dark":
			floor_pit(c, r, r * ArenaView.Y_SCALE, DRIFT_HEIGHT * 2.0, style().void_color.lerp(colors[0], 0.2), al)
			solid_ring(c, r, 4.0, Color(colors[0], 1.0), al)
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
			var sway := Vector2(sin(float(tick()) * 0.2 + k) * 4.0, 0)
			v.draw_circle(at + sway, FLAKE_SIZE, Color(style().ink, 0.5 * al))
			v.draw_circle(at + sway, FLAKE_SIZE * 0.75, Color(colors[1].lerp(style().bone, 0.6), al))
			v.draw_circle(land + Vector2(0, 2), FLAKE_SIZE * 0.6, Color(style().ink, 0.18 * al * life))
		# Thick ice shards falling with the snow, each a faceted blade that lands frosted on the floor.
		for k in count(SHARDS):
			var life2 := fmod(float(tick() + k * 11) / (SNOW_TICKS * 1.3), 1.0)
			var land2 := ground(c, Vector2.from_angle(TAU * noise(k, 197)) * r * noise(k, 199) * 0.95)
			var at2 := (land2 + Vector2(-CLOUD_HEIGHT * SNOW_SLANT, -CLOUD_HEIGHT * 0.9)).lerp(land2, life2)
			var dir := Vector2(SNOW_SLANT, 1.0).normalized()
			solid_blade(at2 - dir * SHARD_LEN, at2 + dir * SHARD_LEN * 0.4, SHARD_W, colors[0].lerp(style().bone, 0.45), al)
	# The cloud: one soft clump of overlapping puffs (shaded underside, body, lit tops), a flat slab under it.
	_cloud(sky, r * g, colors, al, int(run.seed))


## A cloud as a clump, not a row: dark underside puffs, body puffs, lit upper-left caps, no ink between puffs.
func _cloud(sky: Vector2, half: float, colors: Array, al: float, seed: int) -> void:
	if half < 4.0:
		return
	var dark := style().ink.lerp(colors[0], 0.3)
	var mid := style().bone.lerp(colors[1], 0.35).darkened(0.12)
	var top := style().bone.lerp(colors[1], 0.7)
	half *= CLOUD_SPREAD
	var n := CLOUD_PUFFS
	var puffs := []
	for k in n:
		var ang := TAU * k / n
		var ring := 0.55 + 0.45 * noise(seed + k, 101)
		var p := Vector2(cos(ang) * half * 0.9 * ring, sin(ang) * half * 0.28 * ring)
		puffs.append([p, PUFF * (0.75 + 0.5 * noise(seed + k, 103)) * (1.3 - 0.5 * absf(cos(ang)) * 0.6)])
	puffs.append([Vector2.ZERO, PUFF * 1.45])
	# Flat soft underside slab.
	v.draw_set_transform(sky + Vector2(0, PUFF * 0.7), 0.0, Vector2(1.0, 0.28))
	v.draw_circle(Vector2.ZERO, half * 1.05, Color(dark, 0.9 * al))
	v.draw_set_transform(Vector2.ZERO)
	for pass_i in 3:
		for pf in puffs:
			var p: Vector2 = pf[0]
			var sz: float = pf[1]
			var c := sky + p
			match pass_i:
				0:
					v.draw_circle(c + Vector2(0, sz * 0.3), sz, Color(dark, al))
				1:
					v.draw_circle(c, sz * 0.92, Color(mid, al))
				2:
					v.draw_circle(c + Vector2(-sz * 0.15, -sz * 0.2), sz * 0.8, Color(top, CLOUD_TOP_ALPHA * al))


# --- Hurricane ---

func _funnel(run: Dictionary, al: float, front: bool) -> void:
	var c := zone_screen(run)
	var r := _r(run)
	var g := _grow(run)
	var colors: Array = run.colors
	if not front:
		var profile := []
		for b in BANDS:
			var uu := float(b) / (BANDS - 1)
			profile.append(Vector2(r * lerpf(FUNNEL_FOOT, FUNNEL_TOP, uu) * g, FUNNEL_HEIGHT * uu * g))
		solid_lathe(c, profile, Color(colors[0], 1.0), al * FUNNEL_BODY, Vector2.ZERO, 0.0, false, false)
	for b in BANDS:
		var u := float(b) / (BANDS - 1)
		var rad := r * lerpf(FUNNEL_FOOT, FUNNEL_TOP, u) * g
		var y := -FUNNEL_HEIGHT * u * g
		# Each band is a tilted loop at its height, the far half behind the prey, the near half in front.
		var centre := c + Vector2(sin(tick() * 0.05 + u * 2.0) * 10.0 * u, y)
		solid_loop(centre, rad, rad * ArenaView.Y_SCALE * 0.5, sin(tick() * FUNNEL_SPIN * 0.2 + b) * 0.08, 6.0 + 3.0 * u,
			Color(colors[0] if b % 2 == 0 else colors[1], 1.0), al, RING_PART_NEAR if front else RING_PART_FAR)
	# Debris riding the funnel: chips of stone climbing and turning.
	for k in count(DEBRIS):
		var life := fmod(float(tick()) / 60.0 + float(k) / DEBRIS, 1.0)
		var ang := tick() * FUNNEL_SPIN * 1.2 + TAU * k / DEBRIS
		if (sin(ang) >= 0.0) != front:
			continue
		var rad := r * lerpf(FUNNEL_FOOT, FUNNEL_TOP, life) * g
		var p := c + Vector2(cos(ang) * rad, sin(ang) * rad * ArenaView.Y_SCALE * 0.5 - FUNNEL_HEIGHT * life * g)
		var s := 6.0 + 4.0 * noise(k, 103)
		solid_rock(p, s, k, style().stone_light, al * (1.0 - life))


# --- Moonless Night ---

func _night(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var r := _r(run)
	var g := _grow(run)
	var colors: Array = run.colors
	var sky := c - Vector2(0, MOON_HEIGHT)
	var mr := MOON_RADIUS * g
	facet(sky, mr * 1.9, Color(colors[0], 0.25 * al))
	drop_shadow(c, MOON_HEIGHT, mr * 1.2, al)
	solid_loop(sky, mr * CORONA, mr * CORONA * CORONA_FLAT, 0.0, 3.0, Color(colors[1], 1.0), al, RING_PART_FAR)
	solid_ball(sky, mr, style().void_color.lerp(colors[0], 0.25), al)
	solid_loop(sky, mr * CORONA, mr * CORONA * CORONA_FLAT, 0.0, 3.0, Color(colors[1], 1.0), al, RING_PART_NEAR)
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
		var sd := Vector2.from_angle(turn) * SLASH_SIZE * (0.6 + 0.4 * u)
		drop_shadow(foot, 30.0, SLASH_SIZE * 0.4, al * (1.0 - u))
		solid_blade(p - sd, p + sd, SLASH_WIDTH, Color(colors[1], 1.0), al * (1.0 - u))
		floor_glyph(foot, 10.0, k, colors[0], al * (1.0 - u))
