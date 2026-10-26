extends SceneTree
## Counts how many Skills share each icon glyph, and how many share a glyph and
## a damage type (those look the same). Run with:
##   godot --headless --path . --script res://tools/skill_glyph_stats.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")


func _init() -> void:
	var skills: Array[ActionData] = []
	skills.append_array(CATALOG.specials)
	skills.append_array(CATALOG.supers)
	skills.append_array(CATALOG.ultimates)
	var by_glyph := {}
	var by_look := {}
	for a in skills:
		var g := str(SkillIcons.glyph_key(a))
		by_glyph[g] = by_glyph.get(g, 0) + 1
		var k := "%s/%s" % [g, SkillIcons.damage_type(a)]
		by_look[k] = by_look.get(k, 0) + 1
	var by_status := {}
	var by_stat := {}
	for a in skills:
		var st: String = str(a.hit_status.id) if a.hit_status else ""
		var main := 0
		var best := -1
		for i in 5:
			var v: int = [a.requires_strength, a.requires_intelligence, a.requires_precision, a.requires_spirit, a.requires_dexterity][i]
			if v > best:
				best = v
				main = i
		var k1 := "%s/%s/%s" % [SkillIcons.glyph_key(a), SkillIcons.damage_type(a), st]
		by_status[k1] = by_status.get(k1, 0) + 1
		var bf := ""
		if st == "":
			var b: BuffData = a.contact_buff if a.contact_buff else (a.self_buff if not a.no_hitbox else null)
			bf = "buff%d" % SkillIcons.main_buff_effect(b) if b else ""
		var k2 := "%s/%s" % [k1, bf]
		by_stat[k2] = by_stat.get(k2, 0) + 1
	print("with status: %d looks, with main stat too: %d, largest group now: %d" % [by_status.size(), by_stat.size(), by_stat.values().max()])
	print("skills: %d, glyphs used: %d, distinct looks (glyph + type): %d" % [skills.size(), by_glyph.size(), by_look.size()])
	var keys := by_look.keys()
	keys.sort_custom(func(x, y): return by_look[x] > by_look[y])
	for k in keys.slice(0, 40):
		print("%4d  %s" % [by_look[k], k])
	quit()
