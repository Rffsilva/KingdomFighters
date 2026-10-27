extends SceneTree
## Headless tests for the Skill icons (docs/design/item-icons.md): every
## Special, Super and Ultimate has a glyph, the glyph follows its effect look,
## and its kind shows as gauge bars. Run with:
##   godot --headless --path . --script res://tests/test_skill_icons.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const LOOKS: EffectLooks = preload("res://art/style/effects.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_every_skill_has_an_icon()
	_test_glyph_follows_the_look()
	_test_kinds()
	_test_colored_texture()
	_test_marks()
	if _failures.is_empty():
		print("test_skill_icons: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _all_skills() -> Array[ActionData]:
	var out: Array[ActionData] = []
	out.append_array(CATALOG.specials)
	out.append_array(CATALOG.supers)
	out.append_array(CATALOG.ultimates)
	return out


func _test_every_skill_has_an_icon() -> void:
	var skills := _all_skills()
	_check(skills.size() > 400, "found the Skills (%d)" % skills.size())
	var missing := PackedStringArray()
	for a in skills:
		if SkillIcons.texture(a) == null:
			missing.append("%s (%s)" % [a.id, SkillIcons.glyph_key(a)])
	_check(missing.is_empty(), "Skills without a glyph (add it to tools/lowpoly/skill_glyphs.py): %s" % ", ".join(missing))


## A Skill is drawn as the shape its effect has in the arena.
func _test_glyph_follows_the_look() -> void:
	var fireball: ActionData = load("res://data/specials/fireball.tres")
	_check(SkillIcons.glyph_key(fireball) == LOOKS.projectile_shape(fireball.id, fireball.projectile.speed),
		"Fireball takes its projectile's shape")
	_check(SkillIcons.damage_type(fireball) == &"fire", "and its damage type's colors")
	var dash: ActionData = load("res://data/specials/lightning_dash.tres")
	_check(SkillIcons.glyph_key(dash) == &"dash", "a dash is drawn as a dash")
	var heal: ActionData = load("res://data/specials/heal.tres")
	_check(SkillIcons.glyph_key(heal) == &"heal", "a heal as a heal")


func _test_kinds() -> void:
	var special: ActionData = load("res://data/specials/fireball.tres")
	var super_skill: ActionData = load("res://data/supers/super_fireball.tres")
	var ultimate: ActionData = load("res://data/supers/rage_grab.tres")
	_check(SkillIcons.kind(special) == SkillIcons.Kind.SPECIAL and SkillIcons.bars(special) == 0, "a Special has no bars")
	_check(SkillIcons.kind(super_skill) == SkillIcons.Kind.SUPER and SkillIcons.bars(super_skill) == 1, "a Super shows 1 bar")
	_check(SkillIcons.kind(ultimate) == SkillIcons.Kind.ULTIMATE and SkillIcons.bars(ultimate) == 3, "an Ultimate shows 3 bars")


func _test_colored_texture() -> void:
	var fireball: ActionData = load("res://data/specials/fireball.tres")
	var a := SkillIcons.colored(STYLE, fireball)
	_check(a != null, "the HUD's recolored texture exists")
	_check(SkillIcons.colored(STYLE, fireball) == a, "and is cached")


## Skills that share a glyph and a damage type differ by the stat they need
## and the status they inflict.
func _test_marks() -> void:
	var looks := {}
	for a in _all_skills():
		var k := "%s/%s/%s/%d" % [SkillIcons.glyph_key(a), SkillIcons.damage_type(a), SkillIcons.status_mark(a), SkillIcons.main_stat(a)]
		looks[k] = looks.get(k, 0) + 1
	_check(looks.size() > 280, "Skills have many distinct looks (%d)" % looks.size())
	_check(looks.values().max() <= 8, "no look is shared by more than 8 Skills (%d)" % looks.values().max())
	for mark in SkillIcons.STAT_MARKS:
		_check(ResourceLoader.exists(SkillIcons.MARK_DIR + mark + ".png"), "%s has its art" % mark)
	var burn: ActionData = null
	for a in _all_skills():
		if SkillIcons.status_mark(a) == &"burning":
			burn = a
			break
	_check(burn != null, "a Skill burns")
	if burn != null:
		var plain := load(SkillIcons.GLYPH_DIR + "%s.png" % SkillIcons.glyph_key(burn)) as Texture2D
		_check(SkillIcons.texture(burn) != plain, "a Skill with a status mark is drawn with it")
		_check(SkillIcons.texture(burn, true) != SkillIcons.texture(burn), "a small icon is marked differently")
		_check(not SkillIcons.is_small(0) and SkillIcons.is_small(SkillIcons.SIDE_HUD), "the HUD's icon is small, full size is not")
