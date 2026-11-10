extends SceneTree
## The scene light and the animation springs (art slice 2026-11-10, view only): every dungeon
## theme has an ambient light that darkens the room without hiding it, the light's numbers and
## the rig's spring numbers stay in a sane range, and the spring settles instead of ringing forever.

const LOOKS: DungeonLooks = preload("res://art/style/dungeon_looks.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const CourtyardPainter := preload("res://scripts/game/courtyard_painter.gd")

func _initialize() -> void:
	var failures := 0
	var seen := {}
	for look in LOOKS.looks:
		var a: Color = look.ambient
		var value := maxf(a.r, maxf(a.g, a.b))
		# Dark enough to be a mood, bright enough that a fighter in the dark still reads.
		if value < 0.45 or value > 0.85:
			print("FAIL ", look.theme_id, " ambient light out of range: ", a)
			failures += 1
		if seen.has(a):
			print("FAIL ", look.theme_id, " shares its ambient light with ", seen[a])
			failures += 1
		seen[a] = look.theme_id
	if SceneLight.WASH <= 0.0 or SceneLight.WASH > 0.5 or SceneLight.OCCLUDER_SHARE > 1.0 \
			or SceneLight.CARRIED_REACH < 200.0 or SceneLight.DOWNSCALE < 1.0:
		print("FAIL the scene light's numbers are out of range")
		failures += 1
	# The other scenes: every ambient light keeps a fight readable, the open world's night is its darkest
	# hour and its day is close to white (the light map tops out at white, so day lights fade by themselves).
	for a in [ArenaView.ARENA_AMBIENT, CourtyardPainter.AMBIENT, WorldAlive.LIGHT_DAY, WorldAlive.LIGHT_DUSK,
			WorldAlive.LIGHT_NIGHT, WorldAlive.LIGHT_ARENA]:
		var value := maxf(a.r, maxf(a.g, a.b))
		if value < 0.45 or value > 1.0:
			print("FAIL an ambient light is out of range: ", a)
			failures += 1
	if WorldAlive.LIGHT_NIGHT.get_luminance() >= WorldAlive.LIGHT_DUSK.get_luminance() \
			or WorldAlive.LIGHT_DUSK.get_luminance() >= WorldAlive.LIGHT_DAY.get_luminance() or WorldAlive.LIGHT_DAY.get_luminance() < 0.85:
		print("FAIL the open world's light does not fall from day to dusk to night")
		failures += 1
	# The closer camera: a zoomed view shows less of the world, and a point's window position scales with it.
	var view = ArenaView.new()
	var spot := Vector2i(120, -80) * CombatSim.UNITS_PER_PX
	var plain: Vector2 = view.window_pos(spot)
	view.zoom = ArenaView.CLOSE_ZOOM
	if ArenaView.CLOSE_ZOOM <= 1.0 or ArenaView.CLOSE_ZOOM > 1.4 or not view.view_size().is_equal_approx(Vector2(1280, 720) / ArenaView.CLOSE_ZOOM) \
			or not view.window_pos(spot).is_equal_approx(plain * ArenaView.CLOSE_ZOOM) or not view._hud_apart():
		print("FAIL the closer camera's numbers are off")
		failures += 1
	view.free()
	for tick in [0, 7, 100, 1234]:
		if absf(SceneLight.flicker(tick, 3)) > 1.0001:
			print("FAIL the flicker leaves -1 .. 1")
			failures += 1
	# The spring: under-damped (it overshoots) and stable (it settles within a second).
	if RIG.spring_stiffness <= 0.0 or RIG.spring_stiffness > 0.6 or RIG.spring_damping <= 0.0 or RIG.spring_damping >= 1.0 \
			or RIG.head_stiffness <= 0.0 or RIG.head_damping >= 1.0 or RIG.spring_carry < 0.0 or RIG.spring_carry > 1.0:
		print("FAIL the rig's spring numbers are out of range")
		failures += 1
	var x := 0.0
	var v := 0.0
	var peak := 0.0
	for k in 60:
		v = v * RIG.spring_damping + (1.0 - x) * RIG.spring_stiffness
		x += v
		peak = maxf(peak, x)
	if peak <= 1.01:
		print("FAIL the spring does not overshoot (peak %.3f)" % peak)
		failures += 1
	if peak > 1.4 or absf(x - 1.0) > 0.01:
		print("FAIL the spring rings too far or too long (peak %.3f, after a second %.3f)" % [peak, x])
		failures += 1
	if RIG.dodge_ghosts < 0 or RIG.dodge_ghosts > 8 or RIG.dodge_ghost_life <= 0 or RIG.dodge_ghost_color.a > 0.6:
		print("FAIL the dodge afterimages' numbers are out of range")
		failures += 1
	# The hit knock: a jolt that a spring pulls back to rest within a second, never past its cap; a heavier
	# hit weighs more; the walk lean and the hair trail stay small.
	var knock := 0.0
	var knock_v := RIG.hit_knock * RIG.hit_weight_max
	var far := 0.0
	for k in 60:
		knock_v = knock_v * RIG.hit_knock_damping - knock * RIG.hit_knock_stiffness
		knock = clampf(knock + knock_v, -RIG.hit_knock_max, RIG.hit_knock_max)
		far = maxf(far, absf(knock))
	if far < 2.0 or far > RIG.hit_knock_max or absf(knock) > 0.2:
		print("FAIL the hit knock does not jolt and settle (far %.2f, after a second %.2f)" % [far, knock])
		failures += 1
	if RIG.hit_weight_min <= 0.0 or RIG.hit_weight_min > 1.0 or RIG.hit_weight_max < 1.0 or RIG.hit_weight_max > 2.5 \
			or RIG.hit_knock_max > 16.0 or RIG.hit_knock_head < 1.0 or RIG.impact_lean < 1.0 or RIG.impact_lean > 2.0 \
			or RIG.walk_lean < 0.0 or RIG.walk_lean > 6.0 or RIG.hair_trail < 0.0 or RIG.hair_trail_max > 5.0:
		print("FAIL the hit and walk animation numbers are out of range")
		failures += 1
	# The rim light is a thin edge on the side the scene's light comes from (shadows fall the other way).
	var style: ArtStyle = load("res://art/style/kingdom.tres")
	if RIG.rim_color.a <= 0.0 or RIG.rim_color.a > 0.8 or RIG.rim_offset.length() > 3.0 \
			or RIG.rim_offset.x * style.shadow_dir.x >= 0.0:
		print("FAIL the rim light is not a thin edge on the lit side")
		failures += 1
	print("scene light: ", "ok" if failures == 0 else "%d failures" % failures)
	quit(1 if failures else 0)
