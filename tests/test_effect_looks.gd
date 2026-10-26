extends SceneTree
## Headless tests for the look of every action's effects (art/style/effects.tres)
## and arm motions (art/human/rig.tres). Run with:
##   godot --headless --path . --script res://tests/test_effect_looks.gd

const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")

var _failures: Array[String] = []


func _init() -> void:
	var skills := _actions_in("res://data/specials") + _actions_in("res://data/supers")
	var moves := _actions_in("res://data/weapons")
	_check(skills.size() > 100, "found the Skills (%d)" % skills.size())
	for a in skills:
		# Every Skill stage names its damage type (its colors) and has an arm motion.
		_check(LOOKS.damage_types.has(a.id), "%s has a damage type" % a.id)
		var motion: String = RIG.attack_motions.get(a.id, "")
		_check(RIG.motions.has(motion), "%s has an arm motion (%s)" % [a.id, motion])
	for a in skills + moves:
		_check_look(a)
	# Every listed look is one the arena can draw, in colors the ArtStyle has.
	for id in LOOKS.damage_types:
		_check(STYLE.damage_type_colors.has(LOOKS.damage_types[id]), "%s: known damage type" % id)
	for id in LOOKS.projectile_shapes:
		var shape: StringName = LOOKS.projectile_shapes[id]
		_check(shape in EffectLooks.FLYING_SHAPES + EffectLooks.GROUND_SHAPES + EffectLooks.STRIKE_SHAPES,
			"%s: known projectile shape %s" % [id, shape])
	for id in LOOKS.area_shapes:
		_check(LOOKS.area_shapes[id] in EffectLooks.AREA_SHAPES, "%s: known area shape" % id)
	for id in LOOKS.defense_shapes:
		_check(LOOKS.defense_shapes[id] in EffectLooks.DEFENSE_SHAPES, "%s: known defense shape" % id)
	_check(moves.any(func(a): return a.id in LOOKS.defense_shapes), "defense shapes name real actions")
	for id in LOOKS.defense_shapes:
		_check(moves.any(func(a): return a.id == id and a.kind != ActionData.Kind.ATTACK),
			"%s: a parry or block" % id)
	# The improved parry flashes yellow, the magic parry is a purple bubble,
	# the holy block a golden ward.
	_check(LOOKS.defense_shape(&"kestrel_knives_parry") == &"flash", "the improved parry flashes")
	_check(LOOKS.defense_shape(&"catalyst_guard") == &"bubble", "the magic parry is a bubble")
	_check(LOOKS.defense_shape(&"sunward_seal_guard") == &"holy", "the holy block is a ward")
	_check(LOOKS.defense_shape(&"fists_parry") == &"plain", "other parries are plain")
	# Shapes that fit: arrows for bows, a quake for Earthquake, a clock for Time Warp.
	_check(LOOKS.projectile_shape(&"hunting_bow_light", 600) == &"arrow", "bow shoots arrows")
	_check(LOOKS.projectile_shape(&"boulder_toss", 300) == &"boulder", "Boulder Toss throws a boulder")
	_check(LOOKS.projectile_shape(&"arrow_rain", 0) == &"arrow_rain", "Arrow Rain rains arrows")
	_check(LOOKS.area_shape(&"earthquake") == &"quake", "Earthquake quakes")
	_check(LOOKS.area_shape(&"time_warp") == &"clock", "Time Warp draws a clock")
	# A buff named after its Skill takes that Skill's colors.
	_check(LOOKS.buff_type(&"lightning_dash") == &"lightning", "Lightning Dash buff is lightning")

	if _failures.is_empty():
		print("test_effect_looks: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAILED: ", f)
		quit(1)


## A projectile or area has a shape of its own that fits it, and its buffs and
## statuses have colors.
func _check_look(a: ActionData) -> void:
	if a.projectile:
		_check(LOOKS.projectile_shapes.has(a.id), "%s has a projectile shape" % a.id)
		var shape := LOOKS.projectile_shape(a.id, a.projectile.speed)
		if a.projectile.speed == 0:
			_check(shape in EffectLooks.STRIKE_SHAPES, "%s strikes a spot (%s)" % [a.id, shape])
		else:
			_check(shape in EffectLooks.FLYING_SHAPES + EffectLooks.GROUND_SHAPES,
				"%s flies (%s)" % [a.id, shape])
	if a.area_radius > 0:
		_check(LOOKS.area_shapes.has(a.id), "%s has an area shape" % a.id)
	for b in [a.self_buff, a.contact_buff, a.hit_status]:
		if b:
			var key := LOOKS.status_type(b.id) if b == a.hit_status else LOOKS.buff_type(b.id)
			var known := STYLE.damage_type_colors.has(key) or STYLE.buff_colors.has(key)
			_check(known, "%s: %s has colors (%s)" % [a.id, b.id, key])
			if b != a.hit_status:
				_check(LOOKS.buff_types.has(b.id) or LOOKS.damage_types.has(b.id), "%s: %s has a look" % [a.id, b.id])
			else:
				_check(LOOKS.status_types.has(b.id), "%s: status %s has a look" % [a.id, b.id])


## Every ActionData under `dir`, and the stages they lead into.
func _actions_in(dir: String) -> Array[ActionData]:
	var found: Array[ActionData] = []
	for path in _files(dir):
		var res := load(path)
		var a := res as ActionData
		while a and not found.has(a):
			found.append(a)
			a = a.next_action
	return found


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
