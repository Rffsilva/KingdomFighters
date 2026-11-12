extends SceneTree
## Headless tests for the transformations (skill rework 2 step 5, 3-bar Supers:
## BuffData.form_moves, tools/gen_transformations.gd). Run with:
##   godot --headless --path . --script res://tests/test_transformations.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const FORM: ActionData = preload("res://data/supers/forms/jotun_wrath.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const BAR := 100 * 1000

var _failures: Array[String] = []


func _init() -> void:
	_test_data()
	_test_form()
	_test_codec()
	_test_quest()
	_test_crowns()
	if _failures.is_empty():
		print("test_transformations: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Every archetype has one, a 3-bar Super in the catalog whose buff is a form.
func _test_data() -> void:
	var forms := 0
	for a in CATALOG.supers:
		if a.self_buff and a.self_buff.is_form():
			forms += 1
			_check(a.super_cost == 3 and a.cancels_anything, "%s is a 3-bar big Super" % a.id)
			var m := a.self_buff.form_moves
			_check(m.light_attack and m.medium_attack and m.heavy_attack and m.unique, "%s swaps the whole Combo and the Unique" % a.id)
			_check(m.unique.mana_cost == 0 and m.unique.stamina_cost > 0, "%s's Unique costs Stamina, no Mana" % a.id)
			_check(SuperMods.max_picks(a) == 1, "%s carries only its free modifier" % a.id)
			# The class's pinnacle Super: level 30 with 4 points a level in its stats.
			var total := a.requires_strength + a.requires_intelligence + a.requires_dexterity + a.requires_spirit + a.requires_speed
			_check(total >= 120 and total <= 122, "%s needs a level 30 archetype's stats (%d)" % [a.id, total])
			# A pure class's pinnacle asks the most of its stat of any Super.
			if total == a.requires_strength or total == a.requires_intelligence or total == a.requires_dexterity or total == a.requires_spirit:
				for other in CATALOG.supers:
					if other != a and not (other.self_buff and other.self_buff.is_form()):
						for key in ["strength", "intelligence", "dexterity", "spirit"]:
							if int(a.get("requires_" + key)) > 0:
								_check(int(other.get("requires_" + key)) <= total, "%s asks more %s than %s, the pinnacle" % [other.id, key, a.id])
	_check(forms == ARCHETYPES.archetypes.size(), "one transformation per archetype (%d)" % forms)
	_test_pool_reach()


## Nothing in an archetype's pool asks more of a stat than its pinnacle does
## (Ricardo, 2026-11-03: the hybrid capstones came down to 61 and 61), so 4
## points a level in the archetype's stats reach every Skill by level 30.
func _test_pool_reach() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_pools.json"))
	for arch in ARCHETYPES.archetypes:
		var t := SkillQuests.theme(arch.id, "form")
		if t.is_empty():
			continue
		var form := load(str(t.steps[0].skill)) as ActionData
		for cat in pools.get(String(arch.id), {}):
			for path in pools[String(arch.id)][cat]:
				var a := load(path) as ActionData
				for key in ["strength", "intelligence", "dexterity", "spirit"]:
					var need := int(form.get("requires_" + key))
					if need > 0:
						_check(int(a.get("requires_" + key)) <= need, "%s asks %d %s, more than %s's %d" % [a.id, int(a.get("requires_" + key)), key, form.id, need])


func _sim() -> CombatSim:
	var player: FighterStats = BASE.duplicate()
	player.weapon = HAMMER
	player.off_hand = null
	player.supers = [FORM]
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 20, 0), 4)
	sim.fighters[0].super_milli = 3 * BAR
	return sim


func _test_form() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	var before := sim.weapon_of(f)
	_check(before.light_attack == HAMMER.light_attack, "before: the hammer's Combo")
	var defense := before.defense
	for i in 60:
		var input := SimInput.new()
		input.super_move = i == 0
		sim.step([input, SimInput.new()])
	_check(f.buff == FORM.self_buff and f.super_milli == 0, "the Super costs the whole gauge and starts the form")
	var form := FORM.self_buff.form_moves
	var w := sim.weapon_of(f)
	_check(w.light_attack == form.light_attack and w.unique == form.unique, "in the form, the Combo and the Unique are the form's")
	_check(w.defense == defense, "the defense stays the fighter's own")
	var d := sim.hit_damage_milli(f, form.light_attack, true)
	_check(d > 0, "the form's Combo hits with the main hand's damage (%d)" % d)
	var plain: BuffData = FORM.self_buff.duplicate()
	plain.form_damage_percent = 100
	f.buff = plain
	var d100 := sim.hit_damage_milli(f, form.light_attack, true)
	f.buff = FORM.self_buff
	_check(absi(d - d100 * FORM.self_buff.form_damage_percent / 100) <= 2, "and the form's percent on top (%d vs %d)" % [d, d100])
	# The Combo button starts the form's chain.
	var started: ActionData = null
	for i in 40:
		var input := SimInput.new()
		input.normal = i == 0
		sim.step([input, SimInput.new()])
		if f.action and started == null:
			started = f.action
	_check(started == form.light_attack, "Combo plays the form's first hit (%s)" % (started.id if started else &"-"))
	# The form ends with its buff.
	for i in FORM.self_buff.duration:
		sim.step([SimInput.new(), SimInput.new()])
	_check(f.buff == null and sim.weapon_of(f).light_attack == HAMMER.light_attack, "when it ends, the hammer's moves are back")


func _test_codec() -> void:
	var packed := StateCodec.pack({"buff": FORM.self_buff, "action": FORM})
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(packed), StatRules.new(), null)
	var b: BuffData = back["buff"]
	_check(b != null and b.form_moves == FORM.self_buff.form_moves, "a form travels Online and is rebuilt the same")


func _test_quest() -> void:
	var t := SkillQuests.theme(&"barbarian", "form")
	_check(not t.is_empty() and t.steps.size() == 1 and str(t.steps[0].skill) == FORM.resource_path,
		"the Barbarian's Ascension theme teaches Jotun Wrath")
	var sim := _sim()
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 30:
		var input := SimInput.new()
		input.super_move = i == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	# A Super cast counts for the Skill quests v3 (supers_used), never for the Ascension: it has no counter.
	_check(not t.steps[0].has("counter") and str(t.counter) == "" and t.steps[0].get("needs_stats", false),
		"the Ascension counts no Super use (%s)" % str(tally.quest_counts))
	# Learned with the stats alone: nothing below 122 Strength, the form at 122.
	var c := CharacterSheet.new()
	c.archetype = &"barbarian"
	c.stats.assign([121, 0, 0, 0, 0, 0, 0])
	_check(FORM not in SkillQuests.learn_earned(c), "121 Strength does not teach the form")
	c.stats[0] = 122
	_check(FORM in SkillQuests.learn_earned(c) and c.knows(FORM), "122 Strength teaches the form, no Super count")


## Each form has a crown of its own (2026-11-12): art in every drawn facing, drawn in place of the helm while
## the form's buff is on and gone with it, hiding the hair.
func _test_crowns() -> void:
	var rig: SpriteRig = load("res://art/human/rig.tres")
	var painter := CharacterPainter.new(rig)
	for path in DirAccess.get_files_at("res://data/supers/forms/"):
		if not path.ends_with("_buff.tres"):
			continue
		var buff: BuffData = load("res://data/supers/forms/" + path)
		var crown := CharacterPainter.form_crown(buff)
		_check(crown != null, "%s has a crown" % buff.id)
		if crown == null:
			continue
		for dir in ["S", "SE", "E", "NE", "N"]:
			_check(ResourceLoader.exists("res://art/armor/%s/head_%s.png" % [crown.art_folder(), dir]), "%s crown art %s" % [buff.id, dir])
		_check(crown.art_folder() in rig.hair_hidden_by, "%s's crown hides the hair" % buff.id)
		var f := FighterState.new(FighterStats.new())
		f.buff = buff
		_check(painter.helm_of(f) == crown, "%s: the crown is drawn while the form lasts" % buff.id)
		f.buff = null
		_check(painter.helm_of(f) == null, "%s: the fighter's own helm comes back after the form" % buff.id)
