extends SceneTree
## Writes, for every melee Combo hit, Unique and unarmed Skill, how far forward the drawn weapon head
## (hand, foot or head) is on the first active frame: {resource path: px}. The shortest over the
## weapons that share a move. Read by tools/gen_strike_steps.py.
##   godot --headless --path . --script res://tools/dump_strike_tips.gd -- out=/tmp/tips.json
const Audit := preload("res://tools/animation_audit.gd")
const RIG: SpriteRig = preload("res://art/human/rig.tres")


func _initialize() -> void:
	var out := "user://tips.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var painter := CharacterPainter.new(RIG)
	var tips := {}
	var dir := DirAccess.open("res://data/weapons")
	var ids := Array(dir.get_directories())
	ids.sort()
	for id in ids:
		var path := "res://data/weapons/%s/%s.tres" % [id, id]
		if not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		if w.is_shield or w.family_id() in RIG.books or w.family_id() in RIG.off_hand_held or RIG.dangling.has(w.family_id()):
			continue
		for a: ActionData in [w.light_attack, w.medium_attack, w.heavy_attack, w.unique]:
			if a == null or not a.has_melee_hitbox() or a.area_radius > 0 or a.projectile != null:
				continue
			var row := Audit.audit_action(w, a, 0, painter)
			var key := a.resource_path
			tips[key] = minf(tips.get(key, 9999.0), float(row.first_fwd))
	for folder in ["specials", "supers"]:
		for fn in DirAccess.get_files_at("res://data/" + folder):
			if not fn.ends_with(".tres"):
				continue
			var a = load("res://data/%s/%s" % [folder, fn])
			if a is ActionData and a.kind == ActionData.Kind.ATTACK and a.area_radius <= 0 and a.projectile == null \
					and a.has_melee_hitbox() and RIG.attack_motions.get(a.id, "") != "dash":
				# Bare handed Skills by their hand, foot or head; the others by the best of the common weapons.
				var row := Audit._longest(a, Audit.SKILL_WEAPONS, painter, -1)
				tips[a.resource_path] = float(row.first_fwd)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(tips, "\t", true))
	print("wrote ", tips.size(), " moves to ", out)
	quit()
