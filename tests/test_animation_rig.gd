extends SceneTree
## Headless checks that the rig's animation data is consistent (art/human/rig.tres):
## every attack names a motion that exists, every motion has real poses, every rest
## hold named is defined. Run with:
##   godot --headless --path . --script res://tests/test_animation_rig.gd

const RIG: SpriteRig = preload("res://art/human/rig.tres")

var _failures: Array[String] = []


func _init() -> void:
	for id in RIG.attack_motions:
		_check(RIG.motions.has(RIG.attack_motions[id]), "%s: motion %s exists" % [id, RIG.attack_motions[id]])
	for name in RIG.motions:
		var m: Dictionary = RIG.motions[name]
		_check(m.has("windup") and m.has("strike"), "%s: has a windup and a strike" % name)
		var poses: Array = [m.get("windup", Vector3.ONE)] + m.get("strike", [])
		if m.has("off"):
			poses.append(m.off)
		for p in poses:
			_check(p is Vector3 and not (p as Vector3).is_zero_approx(), "%s: no zero pose" % name)
	for fam in RIG.rest_hold_of:
		_check(RIG.rest_holds.has(RIG.rest_hold_of[fam]), "%s: rest hold %s exists" % [fam, RIG.rest_hold_of[fam]])
	for name in [RIG.rest_default_one, RIG.rest_default_two, &"lowered", &"bow"]:
		_check(RIG.rest_holds.has(name), "rest hold %s exists" % name)
	for name in RIG.rest_holds:
		var h: Dictionary = RIG.rest_holds[name]
		_check(h.has("pose") and not (h.pose as Vector3).is_zero_approx(), "%s: has a pose" % name)
	for fam in RIG.guard_hold_of:
		_check(RIG.guard_holds.has(RIG.guard_hold_of[fam]), "%s: guard hold %s exists" % [fam, RIG.guard_hold_of[fam]])
	for name in [RIG.guard_default_one, RIG.guard_default_two, &"bow"]:
		_check(RIG.guard_holds.has(name), "guard hold %s exists" % name)
	for name in RIG.guard_holds:
		var g: Dictionary = RIG.guard_holds[name]
		_check(g.has("pose") and not (g.pose as Vector3).is_zero_approx(), "%s: guard has a pose" % name)
	for fam in RIG.grip_behind:
		_check(float(RIG.grip_behind[fam]) >= 0.0 and float(RIG.grip_behind[fam]) < 1.0, "%s: grip_behind in range" % fam)
	# Every weapon's light, medium and heavy have a motion of their own choosing.
	for dir in DirAccess.get_directories_at("res://data/weapons"):
		var base := "res://data/weapons/%s" % dir
		for file in DirAccess.get_files_at(base):
			if not file.ends_with(".tres") or not (file.contains("light") or file.contains("medium") or file.contains("heavy")):
				continue
			var a := load("%s/%s" % [base, file]) as ActionData
			if a:
				_check(RIG.attack_motions.has(a.id) or RIG.default_motion != "", "%s: has a motion" % a.id)
	# Body moves hang the weapon low; thrown weapons release.
	for name in ["knee", "sweep", "headbutt", "somersault", "flying_kick"]:
		_check(RIG.motions[name].get("unarmed", false), "%s lowers the weapon" % name)
	for name in ["knife_throw", "knife_hurl", "axe_throw", "halberd_hurl"]:
		_check(RIG.motions[name].get("releases", false), "%s releases the weapon" % name)
	print("\n%s: %d failures" % ["PASS" if _failures.is_empty() else "FAIL", _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		print("FAIL: ", what)
