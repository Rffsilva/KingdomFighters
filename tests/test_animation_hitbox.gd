extends SceneTree
## Every melee weapon attack is drawn where its hitbox is, at all 8 facings: the weapon head reaches
## the hitbox's far end (within the audit's tolerance) in the active frames, already in the first
## one, and on the line the box is cast along. Every melee Skill's hand, foot or head reaches its box too.
## The audit is tools/animation_audit.gd. Run with:
##   godot --headless --path . --script res://tests/test_animation_hitbox.gd

const Audit := preload("res://tools/animation_audit.gd")

var _failures: Array[String] = []


func _init() -> void:
	var painter := CharacterPainter.new(preload("res://art/human/rig.tres"))
	var checked := 0
	var dir := DirAccess.open("res://data/weapons")
	for id in dir.get_directories():
		var path := "res://data/weapons/%s/%s.tres" % [id, id]
		if not ResourceLoader.exists(path):
			continue
		for row in Audit.audit_weapon(load(path), painter, range(8)):
			checked += 1
			_check(row.flags.is_empty(), "%s: %s facing %s drawn %d..%d px (first frame %d, %d to the side) for a %d px hitbox: %s" % [
				id, row.action, Facing.NAMES[row.facing], row.first_fwd, row.best_fwd, row.first_fwd, row.side,
				row.length, " ".join(row.flags)])
	_check(checked > 60 * 8, "the audit covers the melee attacks (%d)" % checked)
	# Skills: a bare fist, foot or head must reach its box (a weapon in hand only reaches farther).
	var sword: WeaponData = load("res://data/weapons/rusted_sword/rusted_sword.tres")
	var skills := Audit.skill_rows(sword, painter)
	for row in skills:
		_check(row.flags.is_empty(), "skill %s (%s) reaches %d px for a %d px hitbox: %s" % [
			row.action, row.motion, row.best_fwd, row.length, " ".join(row.flags)])
	_check(skills.size() > 100, "the audit covers the melee Skills (%d)" % skills.size())
	if _failures.is_empty():
		print("test_animation_hitbox: all passed (%d attacks over 8 facings, %d Skills)" % [checked, skills.size()])
		quit(0)
	else:
		for message in _failures:
			printerr("FAIL: ", message)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
