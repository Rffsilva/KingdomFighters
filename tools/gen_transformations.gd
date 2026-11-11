extends SceneTree
## Writes the transformations (skill rework 2 step 5, docs/design/skill-rework.md
## section 2; numbers Proposed): one 3-bar Super per archetype whose buff swaps
## the fighter's moves for a while (BuffData.form_moves). The form's Combo chain
## is the chain of the archetype's other weapon family (it hits with the main
## hand's damage, +FORM_DAMAGE percent), its Unique is the archetype's capstone
## Special for Stamina instead of Mana. Writes data/supers/forms/ and adds the
## Supers to the training catalog. Each form's aura colors are its buff id in
## art/style/effects.tres's buff_types (by hand, art stays out of here). Run with:
##   godot --headless --path . --script res://tools/gen_transformations.gd

const Ladder := preload("res://tools/hitstop_ladder.gd")
const OUT := "res://data/supers/forms/"
const CATALOG := "res://data/training_catalog.tres"
const POOLS := "res://data/skill_pools.json"

## Proposed numbers.
const DURATION := 720 ## 12 seconds
const FORM_DAMAGE := 120 ## the form's moves hit 20% harder
const UNIQUE_STAMINA := 30 ## the form's Unique costs Stamina, no Mana
const POISE_BONUS := 1
## The pinnacle Super of its class (Ricardo, 2026-11-03: thematically, not
## the strongest): needs what a character
## has at the top level when it puts POINTS_PER_LEVEL a level into its
## archetype's damage stats (level 1's START_POINTS included), split between
## a hybrid's two.
const START_POINTS := 6
const POINTS_PER_LEVEL := 4
const TOP_LEVEL := 30
const REQUIREMENT := START_POINTS + POINTS_PER_LEVEL * (TOP_LEVEL - 1)

## id, archetype, name, the preset whose weapon gives the Combo chain, the
## Special that becomes the Unique, the sentence.
const FORMS := [
	["jotun_wrath", "barbarian", "Jotun Wrath", "barbarian_greatmaul", "worldbreaker_swing",
		"You grow into a frost giant's fury: your Combo swings a greatmaul's chain and your Unique is Worldbreaker Swing, for Stamina."],
	["archon", "wizard", "Archon", "wizard_staff", "prism_lance",
		"You rise as an archon of pure arcana: your Combo casts a staff's chain and your Unique fires Prism Lance, for Stamina."],
	["wild_hunt", "ranger", "Wild Hunt", "ranger_kestrel_knives", "chakram_storm",
		"The hunt takes you: your Combo is a flurry of knives and your Unique throws Chakram Storm, for Stamina."],
	["avatar_of_light", "cleric", "Avatar of Light", "cleric_last_rite_sceptre", "column_of_judgment",
		"You become an avatar of light: your Combo strikes with a sceptre's chain and your Unique calls a Column of Judgment, for Stamina."],
	["umbral_ascension", "assassin", "Umbral Ascension", "assassin_rimeblood_kris", "death_lotus",
		"You melt into shadow: your Combo cuts with a kris's chain and your Unique blooms a Death Lotus, for Stamina."],
	["sun_champion", "crusader", "Sun Champion", "crusader_censer_flail", "hammer_of_faith",
		"The sun crowns you: your Combo swings a censer flail's chain and your Unique brings down the Hammer of Faith, for Stamina."],
	["primal_ascension", "druid", "Primal Ascension", "druid_thornroot_cudgel", "heartwood_slam",
		"The wild wakes in you: your Combo is a cudgel's chain and your Unique is Heartwood Slam, for Stamina."],
	["champion_of_the_sands", "gladiator", "Champion of the Sands", "gladiator_bloodsand_axe", "bloodsand_maelstrom",
		"The crowd roars your name: your Combo swings an axe's chain and your Unique spins a Bloodsand Maelstrom, for Stamina."],
	["thousand_palms", "monk", "Thousand Palms", "monk_dawnfist_wraps", "sunrise_wheel",
		"Your body becomes the prayer: your Combo is a flurry of fists and your Unique turns the Sunrise Wheel, for Stamina."],
	["living_grimoire", "scholar", "Living Grimoire", "scholar_litany_scroll", "cathedral_beam",
		"You become the book: your Combo reads a scroll's chain and your Unique opens a Cathedral Beam, for Stamina."],
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	var written: Array[String] = []
	for row in FORMS:
		var id: String = row[0]
		var preset: FighterStats = load("res://data/presets/%s.tres" % row[3])
		var source: WeaponData = preset.weapon
		var special := _pool_special(pools, row[1], row[4])
		if source == null or special == null:
			push_error("%s: no source weapon or Special" % id)
			continue
		var unique: ActionData = special.duplicate()
		unique.id = StringName(id + "_unique")
		unique.mana_cost = 0
		# The form's Unique sits on the Unique rung of the hit freeze ladder.
		unique.hitstop = Ladder.freeze(unique, Ladder.ENDER_UNIQUE)
		unique.stamina_cost = UNIQUE_STAMINA
		for key in ["strength", "intelligence", "dexterity", "spirit", "speed"]:
			unique.set("requires_" + key, 0)
		_save(unique, OUT + id + "_unique.tres")
		var moves := WeaponData.new()
		moves.id = StringName(id + "_moves")
		moves.display_name = row[2]
		moves.light_attack = source.light_attack
		moves.medium_attack = source.medium_attack
		moves.heavy_attack = source.heavy_attack
		moves.unique = load(OUT + id + "_unique.tres")
		_save(moves, OUT + id + "_moves.tres")
		var buff := BuffData.new()
		buff.id = StringName(id)
		buff.display_name = row[2]
		buff.duration = DURATION
		buff.poise_bonus = POISE_BONUS
		buff.form_moves = load(OUT + id + "_moves.tres")
		buff.form_damage_percent = FORM_DAMAGE
		_save(buff, OUT + id + "_buff.tres")
		var cast := ActionData.new()
		cast.id = StringName(id)
		cast.display_name = row[2]
		cast.description = row[5]
		cast.startup = 14
		cast.active = 6
		cast.recovery = 20
		cast.damage = 12
		cast.hitstun = 40
		cast.blockstun = 16
		cast.poise = 4
		cast.hitstop = Ladder.rung_frames(Ladder.BIG_SUPER)
		cast.area_radius = 130
		cast.push_distance = 30
		cast.push_frames = 8
		cast.super_cost = 3
		cast.is_gauge_move = true
		cast.cancels_anything = true
		cast.invulnerable_from = 0
		cast.invulnerable_frames = 20
		cast.self_buff = load(OUT + id + "_buff.tres")
		var stats := source.required_stats()
		for key in stats:
			cast.set("requires_" + String(key), REQUIREMENT / stats.size())
		_save(cast, OUT + id + ".tres")
		written.append(OUT + id + ".tres")
	_add_to_catalog(written)
	print("Wrote %d transformations to %s" % [written.size(), OUT])
	quit()


func _pool_special(pools: Dictionary, archetype: String, name: String) -> ActionData:
	for path in pools.get(archetype, {}).get("special", []):
		if str(path).get_file().get_basename() == name:
			return load(path)
	return null


func _save(r: Resource, path: String) -> void:
	r.resource_path = ""
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("can't save %s (%d)" % [path, err])
	r.take_over_path(path)


## Adds every path in `paths` to the catalog's Supers, once.
func _add_to_catalog(paths: Array[String]) -> void:
	var text := FileAccess.get_file_as_string(CATALOG)
	var lines := text.split("\n")
	var refs := PackedStringArray()
	var exts := PackedStringArray()
	for path in paths:
		var ext_id := "form_" + path.get_file().get_basename()
		if text.contains('path="%s"' % path):
			continue
		exts.append('[ext_resource type="Resource" path="%s" id="%s"]' % [path, ext_id])
		refs.append('ExtResource("%s")' % ext_id)
	if refs.is_empty():
		return
	var last_ext := -1
	for i in lines.size():
		if lines[i].begins_with("[ext_resource"):
			last_ext = i
	for i in lines.size():
		if lines[i].begins_with("supers = Array["):
			lines[i] = lines[i].trim_suffix("])") + ", " + ", ".join(refs) + "])"
	var out := PackedStringArray()
	for i in lines.size():
		out.append(lines[i])
		if i == last_ext:
			out.append_array(exts)
	var f := FileAccess.open(CATALOG, FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
