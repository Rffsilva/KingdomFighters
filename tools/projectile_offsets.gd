extends SceneTree
## Prints, for every weapon, how far out the hand or weapon tip is drawn when it casts a projectile
## Skill (the median of the audit's `best_fwd` over those Skills), so `WeaponData.projectile_offset` can
## be set from it (tools/gen_projectile_offsets.py reads this). Run with:
##   godot --headless --path . --script res://tools/projectile_offsets.gd

const Audit := preload("res://tools/animation_audit.gd")


func _init() -> void:
	var painter := CharacterPainter.new(preload("res://art/human/rig.tres"))
	var dir := DirAccess.open("res://data/weapons")
	var ids := Array(dir.get_directories())
	ids.sort()
	for id: String in ids:
		var path := "res://data/weapons/%s/%s.tres" % [id, id]
		if not ResourceLoader.exists(path):
			continue
		var reaches: Array[int] = []
		for row in Audit.skill_rows([id], painter, true):
			if row.projectile:
				reaches.append(row.best_fwd)
		reaches.sort()
		print("OFFSET %s %d %d" % [id, reaches[reaches.size() / 2] if not reaches.is_empty() else -1, reaches.size()])
	quit(0)
