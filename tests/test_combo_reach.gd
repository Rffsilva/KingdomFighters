extends SceneTree
## Headless tests for the Combo chain's data (the old light, medium and heavy):
## every Combo hit is a melee strike sized by its weapon's length (2026-10-28),
## the cone is 22 degrees, and the weapon attack design's rules hold. These
## read the real weapon files (no legacy shims). Run with:
##   godot --headless --path . --script res://tests/test_combo_reach.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_combo_cone_is_22_degrees,
		test_every_weapon_attack_reaches_its_range,
		test_every_weapon_attack_follows_the_attack_design,
	]
	for t in tests:
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for message in _failures:
			printerr("FAIL ", message)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func test_the_combo_cone_is_22_degrees() -> void:
	# The tangent of the half angle in percent: 40 is about 22 degrees.
	_check(CONFIG.normal_cone_percent == 40, "the Combo cone is a 22 degree half angle")


## The Combo chain is melee (2026-10-28): no projectile, hit 1 reaches 90 px
## past the body at most (about 72 for a mid-length weapon, less for small
## ones, more for long ones), no hit more than 150: hitbox plus step-in. An
## area's radius is 1 body length past the body. Off hands have no attacks to
## speak of and are skipped, as are the weapons that keep a ranged Combo: the
## soldiers' bows (enemy archers and the Kingdom army's longbow) and the throwing weapons without a Unique.
const RANGED_COMBOS := ["bone_bow", "scrap_bow", "orc_hornbow", "troll_stakebow", "demon_hellbow", "drake_recurve", "kingdom_longbow"]


func test_every_weapon_attack_reaches_its_range() -> void:
	for dir in DirAccess.get_directories_at("res://data/weapons"):
		var path := "res://data/weapons/%s/%s.tres" % [dir, dir]
		if dir == "training_dummy" or not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		if w.is_off_hand() or dir in RANGED_COMBOS:
			continue
		for slot in ["light_attack", "medium_attack", "heavy_attack"]:
			var a: ActionData = w.get(slot)
			_check(a.projectile == null, "%s %s is melee" % [dir, slot])
			if a.area_radius > 0:
				_check(a.area_radius - PLAYER.body_radius == 90,
					"%s %s area reaches 90 (got %d)" % [dir, slot, a.area_radius - PLAYER.body_radius])
				continue
			var reach := a.reach
			if a.move_distance > 0 and a.move_start < a.startup:
				reach += a.move_distance
			_check(reach <= 150, "%s %s reaches at most 150 (got %d)" % [dir, slot, reach])
		# One hitbox per weapon (2026-11-01): the three hits share a box; their
		# speed, damage, step-in and effects are what tell them apart.
		var l: ActionData = w.light_attack
		for slot in ["medium_attack", "heavy_attack"]:
			var a: ActionData = w.get(slot)
			if a.id in [&"wand_heavy", &"staff_heavy"]:
				continue  # long blasts keep their reach
			_check(a.reach == l.reach and a.half_width == l.half_width and a.cone_percent == l.cone_percent
				and a.area_radius == l.area_radius, "%s's %s has the same hitbox as its first hit" % [dir, slot])


## The weapon attack design (docs/design/weapon-attack-design.md): one hit
## per target, no attack really slow (SF caps, Proposed: tools/weapon_chart.py)
## and each button more committal than the one before (SF and RF go up, at
## least one of them strictly).
func test_every_weapon_attack_follows_the_attack_design() -> void:
	var max_startup := {"light_attack": 10, "medium_attack": 16, "heavy_attack": 24}
	for dir in DirAccess.get_directories_at("res://data/weapons"):
		var path := "res://data/weapons/%s/%s.tres" % [dir, dir]
		if dir == "training_dummy" or not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		if w.is_off_hand():
			continue
		var before: ActionData = null
		for slot in max_startup:
			var a: ActionData = w.get(slot)
			_check(a.rehit_interval == 0 and (a.projectile == null or a.projectile.max_hits == 1),
				"%s %s hits a target once" % [dir, slot])
			_check(a.startup <= max_startup[slot], "%s %s: SF %d, at most %d" % [dir, slot, a.startup, max_startup[slot]])
			if before:
				_check(a.startup >= before.startup and a.recovery >= before.recovery
					and a.startup + a.recovery > before.startup + before.recovery,
					"%s %s is more committal than the button before" % [dir, slot])
			before = a
