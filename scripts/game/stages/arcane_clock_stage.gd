extends ArcaneStage
## The arcane clocks (Frozen Hour, Stop the Clock): a clock face is laid on the floor over the field, squashed
## with it. Frozen Hour: the dial is black ice, its hands frozen still; at the peak ice crystals snap up round
## the rim (standing on the floor, each with its shadow, the ones behind the caster under it) and cracks run
## out over the field; the cracks stay. Stop the Clock: a bright dial whose hands race backward through the
## startup and stop dead at the peak with a ring of shock; a great page turns back in the air over it, its
## shadow on the dial; the dial fades in the after.
## Variant keys: kind (ice, page).

const LOOK := &"arcane_clock"
const AFTER_TICKS := 110
## The dial's radius when the zone has none; the hands' turns a tick racing back.
const DIAL_RADIUS := 150.0
const HAND_RACE := 0.45
## Frozen Hour: crystals round the rim, their height, cracks and their reach (times the radius).
const CRYSTALS := 12
const CRYSTAL_HEIGHT := 46.0
const CRYSTAL_RISE := 6
const CRACKS := 9
const CRACK_REACH := 1.25
## Stop the Clock: the page in the air (height, size), the shock ring's ticks.
const PAGE_HEIGHT := 150.0
const PAGE_SIZE := 70.0
const SHOCK_TICKS := 16
## The upright clock face: how far behind the dial's centre (share of its radius), its height, band, post and hand widths.
const FACE_BACK := 0.9
const FACE_H := 150.0
const FACE_TILT := 0.5
const FACE_RING_W := 9.0
const FACE_POST_W := 14.0
const FACE_HAND_W := 8.0


func after_ticks() -> int:
	return AFTER_TICKS


func _ice(run: Dictionary) -> bool:
	return StringName(vk(run, "kind", &"ice")) == &"ice"


func _r(run: Dictionary) -> float:
	return zone_radius(run, DIAL_RADIUS)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var c := zone_screen(run)
	var a: ActionData = run.action
	var at := int(run.at)
	var r := _r(run) * ease_out(startup_share(run))
	var colors: Array = run.colors
	if _ice(run):
		v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v.draw_circle(Vector2.ZERO, r, Color(style().void_color, 0.55 * al))
		v.draw_set_transform(Vector2.ZERO)
		dial(c, r, PI * 0.33, -PI * 0.2, colors, al)
		if at >= a.startup:
			_cracks(run, c, al, clampf(float(at - a.startup + 1) / 8.0, 0.0, 1.0))
		_crystals(run, c, feet, al, true)
	else:
		wash(c, r, Color(colors[0], 0.18 * al))
		var stop := float(mini(at, a.startup))
		var hour := -stop * HAND_RACE * 0.25
		var minute := -stop * HAND_RACE
		dial(c, r, hour, minute, colors, al, 5.0)
		var since := at - a.startup
		if since >= 0 and since < SHOCK_TICKS:
			var u := float(since) / SHOCK_TICKS
			ring(c, r * (1.0 + 0.4 * ease_out(u)), colors, al * (1.0 - u), 4.0)
			if since == 0:
				light(c, r * 1.6, colors[0])


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if _ice(run):
		_crystals(run, zone_screen(run), feet, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	if _ice(run):
		_cracks(run, c, al, 1.0)
	else:
		dial(c, _r(run), 0.0, 0.0, run.colors, al * 0.6, 3.0)


func draw_air(run: Dictionary, al: float) -> void:
	if _ice(run) or int(run.ended) >= 0:
		return
	# A great clock face stands upright at the dial's far edge, its hands racing back, its shadow on the dial.
	var c := zone_screen(run)
	var a: ActionData = run.action
	var u := ease_out(clampf(float(int(run.at) + 1) / float(a.startup + 6), 0.0, 1.0))
	var foot := ground(c, Vector2(0, -_r(run) * FACE_BACK))
	var h := FACE_H * u
	var colors: Array = run.colors
	var rad := h * 0.5
	var mid := foot - Vector2(0, h * 0.62)
	var sq := cos(FACE_TILT)
	# A thick clock standing on a short post, tipped back toward the camera: a rim disc, a pale face, ticks and hands
	# laid on the face (squashed with the tilt), a cast shadow on the dial.
	cast(foot, rad * 0.9, h * 0.6, al * 0.7)
	drop_shadow(foot, h * 0.4, rad * 1.1, al)
	solid_post(foot, h * 0.3, FACE_POST_W, Color(style().ink.lerp(colors[0], 0.6), 1.0), al)
	solid_disc(mid, rad, FACE_TILT, Color(colors[0], 1.0), al)
	solid_disc(mid - Vector2(0, rad * 0.06), rad * 0.84, FACE_TILT, Color(style().bone.lerp(colors[1], 0.25), 1.0), al)
	var t := float(mini(int(run.at), a.startup))
	for k in 12:
		var d2 := Vector2.from_angle(TAU * k / 12.0)
		var e2 := Vector2(d2.x, d2.y * sq)
		v.draw_line(mid + e2 * rad * 0.66, mid + e2 * rad * 0.8, Color(style().ink, al), 4.0 if k % 3 == 0 else 2.0)
	for hand in [[-t * HAND_RACE * 0.25, 0.45], [-t * HAND_RACE, 0.7]]:
		var d := Vector2.from_angle(float(hand[0]) - PI * 0.5)
		var tip := mid + Vector2(d.x, d.y * sq) * rad * float(hand[1])
		solid_blade(mid, tip, FACE_HAND_W, Color(style().ink.lerp(colors[0], 0.5), 1.0), al)
	solid_ball(mid, rad * 0.1, Color(colors[1], 1.0), al)


func _crystals(run: Dictionary, c: Vector2, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var since := int(run.at) - a.startup
	if since < 0:
		return
	var up := ease_out(float(since + 1) / CRYSTAL_RISE)
	var r := _r(run)
	for k in count(CRYSTALS):
		var d := Vector2.from_angle(TAU * k / count(CRYSTALS) + 0.13)
		var foot := ground(c, d * r * (0.95 + 0.1 * noise(k, 71)))
		if behind(foot, feet) != back:
			continue
		var h := CRYSTAL_HEIGHT * up * (0.7 + 0.6 * noise(k, 73))
		var w := h * 0.28
		var lean := (noise(k, 75) - 0.5) * w
		cast(foot, w * 1.2, h, al)
		solid_spike(foot, h, w * 2.0, Color(run.colors[0], 1.0).lerp(style().bone, 0.2), al, lean)
		solid_spike(foot + Vector2(w * 1.2, 2.0), h * 0.5, w * 1.1, Color(run.colors[0], 1.0), al, lean * 0.5)


## Cracks of ice running out over the floor from the dial's centre (u 0 to 1 how far they have run).
func _cracks(run: Dictionary, c: Vector2, al: float, u: float) -> void:
	var r := _r(run) * CRACK_REACH * u
	for k in CRACKS:
		var ang := TAU * (k + noise(int(run.seed), k) * 0.7) / CRACKS
		var pts := PackedVector2Array([c])
		for n in 4:
			var jag := ang + (noise(k, n + 80) - 0.5) * 0.6
			pts.append(ground(c, Vector2.from_angle(jag) * r * (n + 1) / 4.0))
		floor_crack(pts, 3.0, 3.0, Color(run.colors[1], 1.0), al)
