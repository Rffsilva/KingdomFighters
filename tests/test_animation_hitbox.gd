extends SceneTree
## Every melee weapon attack is drawn where its hitbox is: the weapon head reaches the hitbox's
## far end (within the audit's tolerance) in the active frames, and already in the first one.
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
		for row in Audit.audit_weapon(load(path), painter):
			checked += 1
			_check(row.flags.is_empty(), "%s: %s drawn %d..%d px (first frame %d) for a %d px hitbox: %s" % [
				id, row.action, row.first_fwd, row.best_fwd, row.first_fwd, row.length, " ".join(row.flags)])
	_check(checked > 60, "the audit covers the melee attacks (%d)" % checked)
	if _failures.is_empty():
		print("test_animation_hitbox: all passed (%d attacks)" % checked)
		quit(0)
	else:
		for message in _failures:
			printerr("FAIL: ", message)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
