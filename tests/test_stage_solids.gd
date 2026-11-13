extends SceneTree
## Headless tests for the Skill depth kit (StageSolids, Skill depth pass D1, 2026-11-13): tones come from the
## ArtStyle (changing lit_side or shade_side changes them), the light is the style's, `lob` starts and ends on
## the ground with its peak at the given height, `depth_scale` stays within its named bound, `drop_shadow` shrinks
## and fades with height, a solid is made of at most SOLID_MAX_FACES polygons, and the shared helpers draw
## through a view without error. View only. Run with:
##   godot --headless --path . --script res://tests/test_stage_solids.gd

const ArenaView := preload("res://scripts/game/arena_view.gd")

var _failures: Array[String] = []


func _init() -> void:
	_tones()
	_light()
	_lob()
	_depth()
	_drop()
	_faces()
	_thick()
	_turned()
	_lathe()
	_draws()
	if _failures.is_empty():
		print("test_stage_solids: all checks passed")
		quit(0)
	else:
		for f in _failures:
			push_error(f)
		print("test_stage_solids: %d failed" % _failures.size())
		quit(1)


func _tones() -> void:
	var st: ArtStyle = ArenaView.STYLE
	var base := Color("808080")
	var lit0 := StageSolids.lit_tone(base)
	var shade0 := StageSolids.shade_tone(base)
	_check(lit0.get_luminance() > base.get_luminance(), "the lit tone is lighter than the base")
	_check(shade0.get_luminance() < base.get_luminance(), "the shaded tone is darker than the base")
	var keep_lit := st.lit_side
	var keep_shade := st.shade_side
	st.lit_side = keep_lit * 2.0
	_check(StageSolids.lit_tone(base).get_luminance() > lit0.get_luminance(), "a bigger lit_side makes the lit tone lighter")
	st.lit_side = 0.0
	_check(is_equal_approx(StageSolids.lit_tone(base).r, base.r), "lit_side 0 leaves the base as it is")
	st.lit_side = keep_lit
	st.shade_side = keep_shade * 1.5
	_check(StageSolids.shade_tone(base).get_luminance() < shade0.get_luminance(), "a bigger shade_side makes the shaded tone darker")
	st.shade_side = keep_shade
	_check(is_equal_approx(StageSolids.lit_tone(Color(base, 0.4)).a, 0.4), "tones keep the alpha")


func _light() -> void:
	var st: ArtStyle = ArenaView.STYLE
	var l := StageSolids.light_dir()
	_check(is_equal_approx(l.length(), 1.0), "the light is a unit vector")
	_check(l.x < 0.0 and l.y < 0.0, "the light comes from the upper left")
	_check(l.dot(st.shadow_dir) < 0.0, "the light is opposite the shadows")
	var keep := st.shadow_dir
	st.shadow_dir = Vector2(-0.7, 0.2)
	_check(StageSolids.light_dir().x > 0.0, "the light follows the style's shadow_dir")
	st.shadow_dir = keep
	# A ball's shaded crescent sits on the side away from the light, its highlight toward it.
	var b := StageSolids.ball_faces(Vector2.ZERO, 20.0, Color("c06040"), 1.0)
	var shade_c := _centroid(b.faces[1][0])
	var shine_c := _centroid(b.faces[3][0])
	_check(shade_c.dot(l) < 0.0, "a ball's shaded crescent is away from the light")
	_check(shine_c.dot(l) > 0.0, "a ball's highlight is toward the light")


func _lob() -> void:
	var a := Vector2(100, 300)
	var b := Vector2(400, 340)
	var h := 120.0
	_check(StageSolids.lob(a, b, 0.0, h).is_equal_approx(a), "a lob starts on the ground")
	_check(StageSolids.lob(a, b, 1.0, h).is_equal_approx(b), "a lob ends on the ground")
	_check(is_equal_approx(StageSolids.lob_height(0.5, h), h), "a lob peaks at the given height")
	_check(is_equal_approx(StageSolids.lob_height(0.0, h), 0.0) and is_equal_approx(StageSolids.lob_height(1.0, h), 0.0),
		"a lob's height is 0 at both ends")
	var mid := StageSolids.lob(a, b, 0.5, h)
	_check(is_equal_approx(StageSolids.lob_ground(a, b, 0.5).y - mid.y, h), "the lob's peak is `height` over its ground point")
	var top := 0.0
	for k in 21:
		top = maxf(top, StageSolids.lob_height(k / 20.0, h))
	_check(top <= h + 0.001, "a lob never rises over its height")


func _depth() -> void:
	for dy in [-1000.0, -240.0, -50.0, 0.0, 50.0, 240.0, 1000.0]:
		var s := StageSolids.depth_scale(300.0 + dy, 300.0)
		_check(absf(s - 1.0) <= StageSolids.DEPTH_SCALE_MAX + 0.0001, "depth_scale %.3f is within the bound at dy %d" % [s, dy])
	_check(StageSolids.DEPTH_SCALE_MAX <= 0.12, "the depth scale bound is at most 12%")
	_check(StageSolids.depth_scale(100.0, 300.0) < 1.0 and StageSolids.depth_scale(500.0, 300.0) > 1.0,
		"far is smaller, near is bigger")
	var c := Color("ffffff")
	_check(StageSolids.depth_tone(c, 0.0, 300.0).get_luminance() < c.get_luminance(), "far is dimmer")
	_check(StageSolids.depth_tone(c, 600.0, 300.0).is_equal_approx(c), "near is not dimmed")
	_check(StageSolids.orbit_scale(-PI * 0.5) < 1.0 and StageSolids.orbit_scale(PI * 0.5) > 1.0, "an orbit's far half is smaller")
	_check(StageSolids.orbit_near(1.0) and not StageSolids.orbit_near(-1.0), "an orbit's near half is the front")


func _drop() -> void:
	var s0 := StageSolids.drop_size(0.0, 30.0)
	var s1 := StageSolids.drop_size(60.0, 30.0)
	var s2 := StageSolids.drop_size(200.0, 30.0)
	_check(is_equal_approx(s0, 30.0), "a drop shadow on the ground is its full size")
	_check(s1 < s0 and s2 < s1, "a drop shadow shrinks as the thing rises")
	_check(StageSolids.drop_alpha(60.0) < StageSolids.drop_alpha(0.0) and StageSolids.drop_alpha(200.0) < StageSolids.drop_alpha(60.0),
		"a drop shadow fades as the thing rises")
	_check(StageSolids.drop_alpha(-5.0) <= 1.0, "a drop shadow is never stronger than on the ground")


func _faces() -> void:
	var cap := StageSolids.SOLID_MAX_FACES
	var col := Color("a07050")
	var all := {
		"ball": StageSolids.ball_faces(Vector2(50, 50), 20.0, col, 1.0),
		"pillar": StageSolids.pillar_faces(Vector2(50, 80), 60.0, 16.0, col, 1.0),
		"cone": StageSolids.cone_faces(Vector2(50, 80), 50.0, 20.0, col, 1.0, 6.0),
		"blade": StageSolids.blade_faces(Vector2(10, 10), Vector2(90, 40), 12.0, col, 1.0),
		"rock": StageSolids.rock_faces(Vector2(50, 50), 18.0, 7, col, 1.0),
		"box": StageSolids.box_faces(Vector2(50, 80), 30.0, 24.0, 20.0, col, 1.0, 0.4),
		"disc": StageSolids.disc_faces(Vector2(50, 50), 18.0, 0.8, col, 1.0),
		"shell": StageSolids.shell_faces(Vector2(50, 50), 30.0, 24.0, col, 0.7, true),
		"pit": StageSolids.pit_faces(Vector2(50, 50), 40.0, 32.0, 10.0, col, 1.0),
		"plate": StageSolids.plate_faces(Vector2(50, 50), 40.0, 32.0, 6.0, col, 1.0),
	}
	for name in all:
		var s: Dictionary = all[name]
		var polys := 0
		for f in s.faces:
			if (f[0] as PackedVector2Array).size() >= 3:
				polys += 1
		_check(polys >= 2 and polys <= cap, "%s is %d polygons (2 to %d)" % [name, polys, cap])
		_check(s.outlines.size() >= 1 and s.outlines.size() <= 2, "%s has one or two ink outlines" % name)
		# A solid draws inside its allowance of a stage's draw cap: its faces and outlines.
		_check(polys + s.outlines.size() + 1 <= SkillStage.DRAW_CAP / 40, "%s fits a stage's draw cap many times over" % name)
	# Alpha from the caller is kept on every face.
	var faint := StageSolids.rock_faces(Vector2.ZERO, 18.0, 3, Color(col, 0.5), 0.5)
	for f in faint.faces:
		_check(f[1].a <= 0.26, "a rock at alpha 0.5 x 0.5 draws faint")
	# A lit left face and a shaded right face on a pillar.
	var p := StageSolids.pillar_faces(Vector2(50, 80), 60.0, 16.0, col, 1.0)
	_check(p.faces[1][1].get_luminance() > p.faces[2][1].get_luminance(), "a pillar's left band is lighter than its right")
	var cone := StageSolids.cone_faces(Vector2(50, 80), 50.0, 20.0, col, 1.0)
	_check(cone.faces[0][1].get_luminance() > cone.faces[1][1].get_luminance(), "a cone's left face is lighter than its right")
	# A pit: the lit far wall lies above the dark hole, over the same centre.
	var pit := StageSolids.pit_faces(Vector2(0, 0), 40.0, 32.0, 10.0, col, 1.0)
	_check(_centroid(pit.faces[2][0]).y < 0.0, "a pit's lit wall is its far (upper) side")
	_check(pit.faces[1][1].get_luminance() < pit.faces[0][1].get_luminance(), "a pit is dark inside")


func _thick() -> void:
	var sq := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 20), Vector2(0, 20)])
	var d := StageSolids.side_vec(5.0)
	_check(d.x > 0.0, "the thickness runs along the shadow, to the right")
	_check(is_equal_approx(d.length(), 5.0), "side_vec is as deep as asked")
	var s := StageSolids.thick_faces(sq, d, Color("c0a060"), 1.0)
	_check(s.faces.size() >= 3 and s.faces.size() <= StageSolids.SOLID_MAX_FACES, "a thick square is a side, a top and a shaded half")
	# A crescent keeps its hollow: its side faces are quads, not one hull.
	var cres := SkillStage.lune(Vector2.ZERO, 30.0, Vector2.RIGHT, 0.22)
	var sides := StageSolids.thick_sides(cres, d)
	_check(sides.size() >= 1 and sides.size() <= StageSolids.THICK_MAX_QUADS, "a crescent's thickness is a few quads")
	var hull_area := absf(StageSolids._area(StageSolids.thick_poly(cres, d)))
	_check(hull_area > absf(StageSolids._area(cres)), "a thick silhouette has more area than its top")


func _turned() -> void:
	var local := PackedVector2Array([Vector2(-50, 0), Vector2(50, 0), Vector2(50, -40), Vector2(-50, -40)])
	var facing_cam := StageSolids.turned(Vector2(200, 200), Vector2(0, 1), local)
	var facing_side := StageSolids.turned(Vector2(200, 200), Vector2(1, 0), local)
	_check(absf(facing_cam[1].x - facing_cam[0].x) > absf(facing_side[1].x - facing_side[0].x),
		"a wall facing the camera spans more of the screen than one facing sideways")
	_check(is_equal_approx(facing_cam[2].y, 160.0), "a turned plane stands on its foot, up is up")


func _lathe() -> void:
	# A lathe (body of revolution): rings bottom to top, the wall in tone bands (lit left of shaded right), seams only
	# where asked, a silhouette that follows the profile (a waist stays narrower than the lip).
	var col := Color("c0a060")
	var prof := [Vector2(30, 0), Vector2(20, 20), Vector2(18, 40), Vector2(10, 55)]
	var s := StageSolids.lathe_faces(Vector2(100, 200), prof, col, 1.0, Vector2.ZERO, 0.0, 0.8, true, true, [1])
	_check(s.faces.size() >= 8, "a lathe's wall is cut into tone bands")
	_check(s.seams.size() == 2, "a lathe has the seam asked for and its lip rim")
	var lum := {}
	for f in s.faces:
		if (f[0] as PackedVector2Array).size() >= 3:
			var c := _centroid(f[0])
			lum[c.x] = f[1].get_luminance()
	var keys := lum.keys()
	keys.sort()
	_check(lum[keys[1]] > lum[keys[keys.size() - 2]], "a lathe's left is lighter than its right")
	var sil: PackedVector2Array = s.outlines[0]
	var waist := 0.0
	for p in sil:
		if absf(p.y - 180.0) < 1.0:
			waist = maxf(waist, absf(p.x - 100.0))
	_check(waist > 0.0 and waist < 30.0, "the silhouette follows the profile")
	var tipped := StageSolids.lathe_faces(Vector2(100, 200), prof, col, 1.0, Vector2(0.2, 0.0), 0.0)
	_check(_centroid(tipped.outlines[0]).x > _centroid(s.outlines[0]).x, "a leaning lathe leans")


func _draws() -> void:
	var view := ArenaView.new()
	var st := SkillStage.new(view)
	_check(st is StageSolids, "SkillStage extends the kit")
	_check(st.count(4) == 4, "the base helpers still work")
	view.free()


func _centroid(pts: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	return c / maxf(pts.size(), 1)


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures.append(msg)
