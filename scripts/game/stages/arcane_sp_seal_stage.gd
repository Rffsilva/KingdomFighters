extends ArcaneStage
## The arcane seals and circles on the floor (Sacred Rune, Arcane Rune, Creeping Sigil, Circle of Warding,
## Inscribed Ward, Frost Circle, Erratum): a flat shape lies on the floor squashed by the camera, its outline
## a polygon of `sides` (0 a circle), a star inside, a ring of glyphs turning slowly, for as long as the
## Skill's zone lives; it flares open in the startup (a reticle at the spot) and shrinks away in the zone's
## last ticks. The Creeping Sigil is a small seal that crawls with the live projectile; the Ward pushes
## chevrons outward; the Frost Circle has six ice arms; Erratum is a ruled page with lines struck through.
## Variant keys: sides, star (points, 0 none), glyphs (count), spin (radians a tick), extra (chevrons, arms,
## ruled, crawl), size (a share of the zone radius).

const LOOK := &"arcane_sp_seal"
const AFTER_TICKS := 260
const RADIUS_DEFAULT := 60.0
## A rune zone is drawn at least this wide so it reads beside a fighter.
const RADIUS_MIN := 64.0
const OUTLINE_WIDTH := 4.0
const INNER_SHARE := 0.62
const GLYPH_SHARE := 0.82
const GLYPH_SIZE := 26.0
const FILL_ALPHA := 0.16
const FADE_SHARE := 0.1
const CHEVRONS := 8
const ARMS := 6
const RULED := 4
const WARD_TICKS := 26.0
const FLARE_TICKS := 24.0
## Rune posts standing round the rim: how many, how tall, how wide (px).
const POSTS := 6
const POST_H := 52.0
const POST_W := 20.0
## A bright raised rim round the seal (px wide), the wash inside it, ice spikes on the rim (Frost Circle) and the ward dome.
const RIM_W := 9.0
const WASH_SHARE := 1.1
const WASH_ALPHA := 0.3
const ICE_H := 62.0
const ICE_W := 22.0
const ICE_COUNT := 12
const DOME_ALPHA := 0.55
## A centre flame (the ward's lit heart): its height and the rim's brightening toward bone.
const CENTRE_FLAME := 70.0
const RIM_BONE := 0.45
const DRAW_CAP_SP := 90
## A seal is at most the hit's radius plus this (px) wide.
const FIT_MARGIN := 30.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	sp_flourish(run, feet, al)


func _fit(run: Dictionary, radius: float) -> float:
	var r := hit_radius(run, 0.0)
	return radius if r <= 0.0 else minf(radius, r + FIT_MARGIN)


func draw_floor(run: Dictionary, al: float) -> void:
	var live_p := live(run)
	var radius := RADIUS_DEFAULT
	var open := 1.0
	var spot := zone_screen(run)
	if live_p.is_empty() and float(run.reach) > 0.0:
		# An area ward (no projectile): lies round the caster through its active frames and a little after.
		var w := float(at_now(run) - (run.action as ActionData).startup) / WARD_TICKS
		if w >= 0.0 and w <= 1.0:
			_seal(run, to_screen(run.pos), _fit(run, float(run.reach)) * (0.5 + 0.5 * ease_out(w)), al * (1.0 - w * w))
		return
	if live_p.is_empty() and int(run.hit_tick) >= 0:
		# The zone was sprung (a rune goes at a touch): the seal flares once on the spot it hit.
		var h := float(tick() - int(run.hit_tick)) / FLARE_TICKS
		if h <= 1.0:
			var rr := _fit(run, maxf(zone_radius(run, RADIUS_DEFAULT), RADIUS_MIN) * float(vk(run, "size", 1.0)))
			_seal(run, to_screen(run.hit_pos), rr * (1.0 + 0.3 * ease_out(h)), al * (1.0 - h * h))
		return
	if live_p.is_empty():
		if ended(run):
			return
		# The reticle before the zone exists: a thin ring closing in on the spot.
		var u := startup_share(run)
		solid_ring(spot, _fit(run, zone_radius(run, RADIUS_DEFAULT)) * (1.6 - 0.6 * u), 2.5, Color(run.colors[0], 1.0), 0.6 * al * u)
		return
	var p: ProjectileState = live_p[0]
	radius = zone_radius(run, RADIUS_DEFAULT) if float(run.reach) <= 0.0 else float(run.reach)
	if p.action.projectile != null and p.action.projectile.radius > 0:
		radius = float(p.action.projectile.radius)
	if p.action.projectile != null and p.action.projectile.speed == 0 and p.action.projectile.spawn_distance == 0:
		spot = to_screen(run.pos)
	elif p.action.projectile != null and p.action.projectile.speed > 0:
		spot = to_screen(p.pos)
	radius = _fit(run, maxf(radius, RADIUS_MIN) * float(vk(run, "size", 1.0)))
	open = ease_out(clampf((float(tick() - int(run.start)) - (run.action as ActionData).startup) / 8.0, 0.0, 1.0))
	open *= clampf(life_left(p) / FADE_SHARE, 0.0, 1.0)
	_seal(run, spot, radius * (0.4 + 0.6 * open), al * open)


func standing(run: Dictionary, _al: float) -> void:
	if not run.has("_seal"):
		return
	var info: Array = run["_seal"]
	run.erase("_seal")
	var c: Vector2 = info[0]
	var r: float = info[1]
	var a: float = info[2]
	var spin: float = info[3]
	if StringName(vk(run, "extra", &"")) == &"arms":
		for k in count(ICE_COUNT):
			var ang := spin + TAU * (k + 0.5) / ICE_COUNT
			var foot2 := ground(c, Vector2.from_angle(ang) * r * 0.97)
			var h := ICE_H * (0.7 + 0.5 * noise(int(run.seed), k))
			var kk2 := k
			stand(foot2, func(): solid_spike(foot2, h, ICE_W, run.colors[0].lerp(style().bone, 0.4), a, 0.0), h)
	if StringName(vk(run, "extra", &"")) == &"chevrons":
		solid_shell(c - Vector2(0, 8), r * 0.95, r * 0.95 * 0.7, Color(run.colors[0], 1.0), a * DOME_ALPHA, true)
	if int(vk(run, "flame", 0)) == 1:
		stand(c, func(): flame(c, CENTRE_FLAME, run.colors, a, tick() / 3), CENTRE_FLAME)
	for k in count(POSTS):
		var foot := ground(c, Vector2.from_angle(spin + TAU * k / POSTS) * r)
		var kk := k
		stand(foot, func(): rune_stone(foot, POST_H, POST_W, int(run.seed) + kk, Color(run.colors[1], 1.0), a), POST_H)


func _seal(run: Dictionary, c: Vector2, r: float, al: float) -> void:
	var t := tick() - int(run.start)
	var spin: float = float(vk(run, "spin", 0.02)) * t
	var sides: int = int(vk(run, "sides", 0))
	var colors: Array = run.colors
	var star_pts: int = int(vk(run, "star", 5))
	seal_circle(c, r, colors, al, t, sides, star_pts, float(vk(run, "spin", 0.02)), FILL_ALPHA)
	wash(c, r * WASH_SHARE, Color(colors[0], WASH_ALPHA * al))
	solid_ring(c, r, RIM_W, Color(colors[0].lerp(style().bone, RIM_BONE if int(vk(run, "flame", 0)) == 1 else 0.25), 1.0), al)
	run["_seal"] = [c, r, al, spin]
	var g: int = count(int(vk(run, "glyphs", 6)))
	for k in g:
		floor_glyph(ground(c, Vector2.from_angle(spin + TAU * k / g) * r * GLYPH_SHARE), GLYPH_SIZE, int(run.seed) + k, Color(colors[1], al), al)
	match StringName(vk(run, "extra", &"")):
		&"chevrons":
			for k in count(CHEVRONS):
				var ang := TAU * k / CHEVRONS
				var out := (t * 0.9 + k * 7.0)
				var rr := r * (0.4 + 0.6 * fmod(out / 40.0, 1.0))
				var d := Vector2.from_angle(ang)
				var tip := ground(c, d * (rr + 8.0))
				band_line(ground(c, d.rotated(0.18) * rr), tip, Color(colors[1], al), 3.0, 2.0, 0.5)
				band_line(ground(c, d.rotated(-0.18) * rr), tip, Color(colors[1], al), 3.0, 2.0, 0.5)
		&"arms":
			for k in ARMS:
				var d2 := Vector2.from_angle(spin + TAU * k / ARMS)
				band_line(c, ground(c, d2 * r * 0.95), Color(colors[1], al), 3.0, 2.0, 0.5)
		&"ruled":
			for k in RULED:
				var off := (float(k) / (RULED - 1) - 0.5) * r * 1.3
				var a := ground(c, Vector2(-r * 0.8, off))
				var b := ground(c, Vector2(r * 0.8, off))
				band_line(a, b, Color(colors[0], 0.8 * al), 2.0, 2.0, 0.4)
				if k % 2 == 0:
					band_line(a.lerp(b, 0.2), a.lerp(b, 0.8), Color(colors[1], al), 4.0, 2.0, 0.6)
