class_name TempestStage
extends SkillStage
## Eye of the Storm, then Harvest of Heaven (its _reap follow-up): a storm cloud gathers overhead and gusts
## spiral in; a wall of wind turns round the caster with bolts striking down into it and a calm eye of gold;
## the reap bursts the wall out as golden blades under a column of light; spiral scratches stay.
## Moved unchanged from SuperStages (stage every Skill, 2026-11-12); look and numbers from the skill look pass V6.

const LOOK := &"tempest"
## Ticks the after stays once the Skill is over (decals and settling pieces).
const AFTER_TICKS := 120
## The cloud: its height over the feet, radius in times the reach, how many puffs.
const CLOUD_HEIGHT := 215.0
const CLOUD_SCALE := 1.05
const CLOUD_PUFFS := 16
## How flat a billow of the cloud is.
const CLOUD_SQUASH := 0.55
## The cloud ring lies level over the floor (perspective pass 2026-11-12): its ellipse is the floor's
## (Y_SCALE) flattened this much more, because it is seen from nearer its own height; its shadow on the floor
## is a dark ring this wide at the cloud's radius, this dark.
const CLOUD_RING_SQUASH := 0.55
const CLOUD_SHADOW_WIDTH := 26.0
const CLOUD_SHADOW_ALPHA := 0.28
## The reap's blades fly this high over their floor point (their shadow lies under them).
const REAP_LIFT := 26.0
## A bolt's strike on the floor: a squashed star this big.
const BOLT_STRIKE := 18.0
## The wall of wind: levels, the rise between them, how much wider each one is, segments a level and
## their length (radians), its spin a tick.
const WALL_LEVELS := 3
const WALL_STEP := 46.0
const WALL_FLARE := 0.12
const WALL_SEGMENTS := 2
const WALL_SEGMENT := 2.1
const WALL_SPIN := 0.33
## The gust spirals of the startup: arms, how far out they start (times the reach), how far they turn.
const GUST_ARMS := 4
const GUST_FROM := 1.6
const GUST_TURN := 2.4
## A bolt into the wall lives this many ticks; the calm eye's ring in times the reach.
const BOLT_TICKS := 5
const EYE_RING := 0.28
## The reap: blades thrown out, their size, how far out they fly (times the reach), extra ticks it lasts.
const REAP_BLADES := 6
const REAP_BLADE := 36.0
const REAP_REACH := 1.7
const REAP_EXTRA := 14


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_tempest_floor(run, feet, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_tempest_floor(run, feet, al, true)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_tempest_after(run, al)


## The cloud's shadow and the bolts' strikes lie on the floor under every fighter.
func draw_floor(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var feet := to_screen(run.pos)
	var reach := float(run.reach)
	var colors: Array = run.colors
	if _reaping(run):
		var holy: Array = ArenaView.STYLE.type_colors(&"holy")
		var u := clampf(float(at + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0)
		light_pool(feet, reach * 0.6, holy[0], al * (1.0 - u))
		for k in REAP_BLADES:
			var dir := Vector2.from_angle(TAU * k / REAP_BLADES + u * 2.2)
			contact_shadow(ground(feet, dir * reach * (0.45 + (REAP_REACH - 0.45) * ease_out(u))),
				REAP_BLADE * 0.6 * (1.0 - 0.3 * u), al * (1.0 - u * 0.7))
		return
	var grow := ease_out(float(at + 1) / a.startup)
	var cr := reach * CLOUD_SCALE * (0.4 + 0.6 * grow)
	floor_arc(feet, cr, 0.0, TAU, Color(ArenaView.STYLE.ink, CLOUD_SHADOW_ALPHA * al), CLOUD_SHADOW_WIDTH, 0.0)
	if at < a.startup:
		return
	var since := at - a.startup
	var every := maxi(a.rehit_interval, 3)
	var n := since / every
	var age := since % every
	if age < BOLT_TICKS:
		var fade := 1.0 - float(age) / BOLT_TICKS
		for b in 2:
			var ang := TAU * v._hash(n * 2 + b, int(run.seed) + 7)
			var foot: Vector2 = ground(feet, Vector2.from_angle(ang) * reach)
			v.draw_set_transform(foot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			star(Vector2.ZERO, BOLT_STRIKE * fade, 6, Color(colors[0], al * fade), Color(colors[1], al * fade), ang, 2.5)
			v.draw_set_transform(Vector2.ZERO)


## The reap's golden blades fly low over the floor and sort with every fighter.
func standing(run: Dictionary, al: float) -> void:
	if ended(run) or not _reaping(run):
		return
	var a: ActionData = run.action
	var feet := to_screen(run.pos)
	var reach := float(run.reach)
	var holy: Array = ArenaView.STYLE.type_colors(&"holy")
	var u := clampf(float(int(run.at) + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0)
	for k in REAP_BLADES:
		var ang := TAU * k / REAP_BLADES + u * 2.2
		var foot := ground(feet, Vector2.from_angle(ang) * reach * (0.45 + (REAP_REACH - 0.45) * ease_out(u)))
		stand(foot, func():
			var c := foot - Vector2(0, REAP_LIFT)
			var size := REAP_BLADE * (1.0 - 0.3 * u)
			var face := Vector2.from_angle(ang + PI * 0.5)
			v._inked(lune(c, size, face, 0.32), Color(holy[0], al * (1.0 - u * 0.7)), 3.0)
			v.draw_polyline(lune(c, size * 0.92, face, 0.1), Color(holy[1], al * (1.0 - u)), 1.5))


func draw_air(run: Dictionary, al: float) -> void:
	_tempest_air(run, al)


# --- Drawing ---

func _reaping(run: Dictionary) -> bool:
	var a: ActionData = run.action
	return a != null and String(a.id).ends_with("_reap")


## The floor and the wall: `front` draws the half of the wall in front of the body (else the back half
## and everything on the floor).
func _tempest_floor(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var reach := float(run.reach)
	var holy: Array = ArenaView.STYLE.type_colors(&"holy")
	if _reaping(run):
		if front:
			return
		# The reap: golden blades thrown out from the eye, spinning, past the reach (standing: they sort with
		# every fighter).
		var u := clampf(float(at + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0)
		reach_ring(feet, run, al * (1.0 - u))
		return
	if not front:
		var gust := clampf(float(at + 1) / a.startup, 0.0, 1.0)
		wash(feet, reach, Color(colors[0], 0.14 * al))
		reach_ring(feet, run, al * 0.8)
		# Gusts spiral in from beyond the reach while it gathers, and stay as the floor's swirl.
		for k in GUST_ARMS:
			var pts := PackedVector2Array()
			var n_pts := 14
			for n in n_pts:
				var u := float(n) / (n_pts - 1)
				if u > gust:
					break
				var ang := TAU * k / GUST_ARMS + (1.0 - u) * GUST_TURN + v.sim.tick * 0.07
				pts.append(v._ground(feet, Vector2.from_angle(ang) * reach * lerpf(GUST_FROM, 0.3, u)))
			if pts.size() >= 2:
				v.draw_polyline(pts, Color(ArenaView.STYLE.ink, 0.55 * al), 7.0)
				v.draw_polyline(pts, Color(colors[0], 0.85 * al), 4.0)
				v.draw_polyline(pts, Color(colors[1], al), 1.5)
		# The calm eye under the caster, in the reap's gold.
		var pulse := 0.9 + 0.1 * sin(v.sim.tick * 0.25)
		v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, reach * EYE_RING * pulse, 0.0, TAU, 24, Color(ArenaView.STYLE.ink, 0.6 * al), 6.0)
		v._arc(Vector2.ZERO, reach * EYE_RING * pulse, 0.0, TAU, 24, Color(holy[0], al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	if at < a.startup:
		return
	# The wall of wind: bands turning round the caster at each level, wider as they rise.
	var since := at - a.startup
	var rise := clampf(float(since + 1) / 6.0, 0.0, 1.0)
	for l in WALL_LEVELS:
		var r := reach * (1.0 + WALL_FLARE * l)
		var h := WALL_STEP * l * rise
		var spin := v.sim.tick * WALL_SPIN * (1.0 + 0.15 * l) + l * 0.7
		v.draw_set_transform(feet - Vector2(0, h), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		for s in WALL_SEGMENTS:
			var from := spin + TAU * s / WALL_SEGMENTS
			for part in halves(from, from + WALL_SEGMENT, front):
				v._arc(Vector2.ZERO, r, part[0], part[1], 16, Color(ArenaView.STYLE.ink, 0.65 * al), 15.0)
				v._arc(Vector2.ZERO, r, part[0], part[1], 16, Color(colors[0], 0.85 * al), 10.0)
				v._arc(Vector2.ZERO, r, part[0] + (part[1] - part[0]) * 0.4, part[1], 10, Color(colors[1], al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	# Debris whirled up the wall.
	if front:
		for k in 10:
			var up := fmod(v.sim.tick / 40.0 + v._hash(k, 61), 1.0)
			var ang := v.sim.tick * WALL_SPIN * 1.2 + TAU * v._hash(k, 63)
			if sin(ang) < 0.0:
				continue
			var at_pt: Vector2 = v._ground(feet, Vector2.from_angle(ang) * reach * (1.0 + WALL_FLARE * WALL_LEVELS * up)) \
				- Vector2(0, WALL_STEP * WALL_LEVELS * up)
			v._facet(at_pt, 3.5, Color(ArenaView.STYLE.bone, 0.8 * al * (1.0 - up)))


func _tempest_air(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.pos)
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var reach := float(run.reach)
	var ended := int(run.ended) >= 0
	var center := feet - Vector2(0, CLOUD_HEIGHT)
	var grow := 1.0
	var spread := 0.0
	if ended:
		spread = clampf(float(v.sim.tick - int(run.ended)) / 30.0, 0.0, 1.0) + 0.6
	elif _reaping(run):
		spread = clampf(float(at + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0) * 0.6
	else:
		grow = ease_out(float(at + 1) / a.startup)
	var cloud_al := al * (1.0 - clampf(spread - 0.6, 0.0, 1.0))
	if cloud_al <= 0.01:
		return
	# The cloud: a ring of dark puffs with a lit top, round a hole (the eye) the light comes through.
	var cr := reach * CLOUD_SCALE * (0.4 + 0.6 * grow) * (1.0 + spread * 0.6)
	for k in CLOUD_PUFFS:
		var ang := TAU * k / CLOUD_PUFFS + v.sim.tick * 0.01
		var at_pt := center + Vector2(cos(ang) * cr, sin(ang) * cr * ArenaView.Y_SCALE * CLOUD_RING_SQUASH)
		var r := (22.0 + 12.0 * v._hash(k, int(run.seed))) * (0.5 + 0.5 * grow)
		# A flat billow, not a rock: squashed, dark, its underside lit by the storm's own light.
		v.draw_set_transform(at_pt, 0.0, Vector2(1.25, CLOUD_SQUASH))
		v._facet(Vector2.ZERO, r + 3.0, Color(ArenaView.STYLE.ink, 0.8 * cloud_al))
		v._facet(Vector2.ZERO, r, Color(ArenaView.STYLE.void_color.lerp(colors[0], 0.22), 0.95 * cloud_al))
		v._arc(Vector2.ZERO, r * 0.8, 0.3, PI - 0.3, 10, Color(colors[0], 0.8 * cloud_al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	if ended:
		return
	if _reaping(run):
		# A column of light comes down through the eye onto the caster.
		var holy: Array = ArenaView.STYLE.type_colors(&"holy")
		var u := clampf(float(at + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0)
		var w := 46.0 * (1.0 - u) + 8.0
		v.draw_line(center, feet, Color(ArenaView.STYLE.ink, 0.4 * al * (1.0 - u)), w + 6.0)
		v.draw_line(center, feet, Color(holy[0], 0.7 * al * (1.0 - u)), w)
		v.draw_line(center, feet, Color(holy[1], al * (1.0 - u)), w * 0.35)
		if at == 0:
			v.note_light(v, feet, reach * 2.0, holy[0])
		return
	# Flickers inside the cloud through the startup; through the storm, a bolt down into the wall every rehit.
	if at < a.startup:
		if v.sim.tick % 5 < 2:
			var ang := TAU * v._hash(v.sim.tick / 5, 71)
			var p0 := center + Vector2(cos(ang) * cr * 0.8, sin(ang) * cr * 0.25)
			v._draw_bolt(p0, p0 + Vector2(cr * 0.5, 14.0), Color(colors[1], 0.7 * al), 2.5, v.sim.tick)
		return
	var since := at - a.startup
	var every := maxi(a.rehit_interval, 3)
	var n := since / every
	var age := since % every
	if age < BOLT_TICKS:
		for b in 2:
			var ang := TAU * v._hash(n * 2 + b, int(run.seed) + 7)
			var foot: Vector2 = v._ground(feet, Vector2.from_angle(ang) * reach)
			# Straight down from the cloud's ring over the strike's floor point.
			var top := foot - Vector2(0, CLOUD_HEIGHT)
			var fade := 1.0 - float(age) / BOLT_TICKS
			v._draw_bolt(top, foot, Color(ArenaView.STYLE.ink, 0.8 * al * fade), 13.0, n * 5 + b)
			v._draw_bolt(top, foot, Color(colors[0], al * fade), 8.0, n * 5 + b)
			v._draw_bolt(top, foot, Color(colors[1], al * fade), 3.0, n * 5 + b)
			if age == 0:
				v.note_light(v, foot, 120.0, colors[0])


func _tempest_after(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.pos)
	var reach := float(run.reach)
	for k in GUST_ARMS:
		var pts := PackedVector2Array()
		for n in 12:
			var u := float(n) / 11.0
			var ang := TAU * k / GUST_ARMS + (1.0 - u) * GUST_TURN + int(run.seed)
			pts.append(v._ground(feet, Vector2.from_angle(ang) * reach * lerpf(1.2, 0.35, u)))
		v.draw_polyline(pts, Color(ArenaView.STYLE.ink, 0.45 * al), 5.0)
		v.draw_polyline(pts, Color(run.colors[0], 0.35 * al), 2.0)
