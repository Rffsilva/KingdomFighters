extends SceneTree
## Writes the race and boss Skills (skill rework 2 steps 5b and 5c,
## docs/design/skill-rework.md section 4; numbers Proposed): every boss's
## signature move becomes a player Skill (its trophy, learned by beating it),
## and each race teaches two more of its bosses' moves to whoever defeats its
## soldiers (a Special, then a 1-bar Super). A boss move is slow and telegraphed;
## the player's copy is a Neutral Skill on the body Skills' scaling (135 in
## every stat, so any build can use it), with no stat requirement and frames
## cut to a player's pace. Writes data/specials/trophies/ and
## data/supers/trophies/, adds them to the training catalog and writes
## data/trophy_skills.json (what teaches each one, read by
## tools/gen_skill_quests.gd). Their looks and arm motions copy their source's
## (see the end). Run with:
##   godot --headless --path . --script res://tools/gen_trophy_skills.gd

const CATALOG := "res://data/training_catalog.tres"
const OUT_SPECIALS := "res://data/specials/trophies/"
const OUT_SUPERS := "res://data/supers/trophies/"
const LIST := "res://data/trophy_skills.json"

## Proposed conversion.
const STARTUP_PERCENT := 30 ## of the boss's startup...
const STARTUP_MIN := 8
const STARTUP_MAX := 18
const RECOVERY_PERCENT := 40 ## ...and recovery
const RECOVERY_MIN := 14
const RECOVERY_MAX := 26
const SPECIAL_DAMAGE_PERCENT := 25 ## of the boss's damage (Specials then deal x2.5)
const SUPER_DAMAGE_PERCENT := 35
const SPECIAL_MANA := 35
const SPECIAL_STAMINA := 12
const BOMB_RANGE := 180 ## px from the thrower where a bomb bursts
const SCALING := 135 ## every stat, like the Neutral body Skills
## Kills of a race for its Special, its Super and its 3-bar Super (section 4).
const RACE_COUNTS := [100, 500, 1000]
## A race's 3-bar Super: a big Super (cancels anything, invulnerable through
## its startup and active frames) at this share of the boss's damage.
const BIG_DAMAGE_PERCENT := 60

## Each race: its name, the two moves it teaches (Special, Super) and its
## bosses: unit id, name, the move that is its trophy and whether it is a Super.
const RACES := [
	{"race": "goblin", "name": "Goblins", "special": "warlord/skull_crusher", "super": "bomb_king/chain_blast", "big": "bomb_king/bomb_line", "bosses": [
		["goblin_warlord", "Gruk Crown-of-Nails", "warlord/warlords_charge", false],
		["goblin_hexmaster", "Zhog the Hexmaster", "hexmaster/curse_circle", true],
		["goblin_bomb_king", "Boom the Bomb King", "bomb_king/bomb_lob", false]]},
	{"race": "skeleton", "name": "Skeletons", "special": "bone_king/bone_toss", "super": "lich/grave_circle", "big": "grave_knight/dread_rend", "bosses": [
		["skeleton_bone_king", "the Bone King", "bone_king/grave_slam", true],
		["skeleton_lich", "the Lich", "lich/soul_orb", false],
		["skeleton_grave_knight", "the Grave Knight", "grave_knight/shield_bash", false]]},
	{"race": "orc", "name": "Orcs", "special": "warchief/savage_leap", "super": "siegebreaker/breaching_slam", "big": "bonecaller/ghost_wail", "bosses": [
		["orc_warchief", "Throk the Warchief", "warchief/whirling_axes", true],
		["orc_siegebreaker", "Grasha the Siegebreaker", "siegebreaker/ram_charge", false],
		["orc_bonecaller", "Dukar the Bonecaller", "bonecaller/bone_volley", false]]},
	{"race": "troll", "name": "Trolls", "special": "mogrash/boulder_throw", "super": "frostgrim/frost_pound", "big": "murkgut/mire_pound", "bosses": [
		["troll_mountain", "Mogrash", "mogrash/ground_pound", true],
		["troll_bog", "Murkgut", "murkgut/bog_spit", false],
		["troll_frost", "Frostgrim", "frostgrim/ice_boulder", false]]},
	{"race": "demon", "name": "Demons", "special": "forgelord/fire_wave", "super": "vexara/cinder_ring", "big": "malphas/hellfire_slam", "bosses": [
		["demon_forgelord", "Azrakul the Forgelord", "forgelord/molten_slam", true],
		["demon_ashwitch", "Vexara the Ashwitch", "vexara/ash_bolt", false],
		["demon_pitwarden", "Malphas the Pit Warden", "malphas/chain_lash", false]]},
	{"race": "dragonkin", "name": "Dragonkin", "special": "wyrm/wing_gust", "super": "wyrm/tail_sweep", "big": "nyssara/frost_breath", "bosses": [
		["dragonkin_wyrm", "Vyrathax", "wyrm/fire_breath", true],
		["dragonkin_ember", "Skarn", "skarn/ember_breath", false],
		["dragonkin_frost", "Nyssara", "nyssara/ice_shards", false]]},
]
## Deeds (section 4): Skills learned by doing something, not by a weapon or a
## foe. id, name, counter, quest line, and steps [boss move, Super?, count].
const DEEDS := [
	{"id": "deed_parry", "name": "Perfect guard", "counter": "perfect_parries", "text": "Land %d Perfect parries",
		"steps": [["grave_knight/shield_wall", false, 25], ["grave_knight/grave_charge", true, 150]]},
	{"id": "deed_survivor", "name": "Survivor", "counter": "survivor_minutes", "text": "Survive %d minutes in Survivor runs",
		"steps": [["skarn/wing_buffet", false, 60]]},
	{"id": "deed_duel", "name": "Duelist", "counter": "duel_wins", "text": "Win %d duels in the Duel Pit",
		"steps": [["hexmaster/hex_bolt", false, 5]]},
]


func _init() -> void:
	for dir in [OUT_SPECIALS, OUT_SUPERS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var list := {"races": [], "bosses": [], "deeds": []}
	var written: Dictionary = {"specials": [] as Array[String], "supers": [] as Array[String]}
	for race in RACES:
		var steps := []
		for k in 3:
			var path := _convert(race[["special", "super", "big"][k]], k >= 1, written, 3 if k == 2 else 1)
			steps.append({"skill": path, "count": RACE_COUNTS[k]})
		list.races.append({"race": race.race, "name": race.name, "steps": steps})
		for boss in race.bosses:
			var path := _convert(boss[2], boss[3], written)
			list.bosses.append({"unit": boss[0], "name": boss[1], "race": race.race, "skill": path})
	for deed in DEEDS:
		var steps := []
		for step in deed.steps:
			steps.append({"skill": _convert(step[0], step[1], written), "count": step[2]})
		list.deeds.append({"id": deed.id, "name": deed.name, "counter": deed.counter, "text": deed.text, "steps": steps})
	var f := FileAccess.open(LIST, FileAccess.WRITE)
	f.store_string(JSON.stringify(list, "\t", false) + "\n")
	f.close()
	_add_to_catalog(written.specials, "specials")
	_add_to_catalog(written.supers, "supers")
	print("Wrote %d race and boss Skills" % (written.specials.size() + written.supers.size()))
	quit()


## Makes the player's copy of boss move `source` (a path under data/bosses/
## without .tres) and returns its file.
func _convert(source: String, is_super: bool, written: Dictionary, bars := 1) -> String:
	var b: ActionData = load("res://data/bosses/%s.tres" % source)
	var a: ActionData = b.duplicate()
	a.id = StringName(String(b.id) + "_skill")
	a.telegraphed = false
	a.trophy = true
	# A player's move shows no ring on the floor.
	a.description = b.description.replace(" where the ring shows", "").replace(": it lands and bursts", ": it bursts")
	a.min_boss_phase = 0
	a.max_boss_phase = -1
	a.required_class = ActionData.WeaponClass.NONE
	a.next_action = null
	var startup := clampi(b.startup * STARTUP_PERCENT / 100, STARTUP_MIN, STARTUP_MAX)
	a.move_start = b.move_start * startup / maxi(1, b.startup)
	a.invulnerable_from = 0
	a.invulnerable_frames = 0
	a.startup = startup
	a.recovery = clampi(b.recovery * RECOVERY_PERCENT / 100, RECOVERY_MIN, RECOVERY_MAX)
	a.self_buff = null
	# A bomb bursts where its fuse ends: a player's lands at BOMB_RANGE.
	if a.projectile != null and a.projectile.burst_radius > 0 and a.projectile.speed > 0:
		var bomb: ProjectileData = a.projectile.duplicate()
		bomb.lifetime = maxi(1, (BOMB_RANGE - bomb.spawn_distance) * 60 / bomb.speed)
		a.projectile = bomb
	a.summon_unit = &""
	for key in ["strength", "intelligence", "dexterity", "spirit", "speed"]:
		a.set("requires_" + key, 0)
	var scaling := StatScaling.new()
	for key in ["strength", "intelligence", "dexterity", "spirit", "speed"]:
		scaling.set(key, SCALING)
	a.own_scaling = scaling
	if is_super:
		a.damage = maxi(1, b.damage * SUPER_DAMAGE_PERCENT / 100)
		a.is_special = false
		a.mana_cost = 0
		a.stamina_cost = 0
		a.super_cost = 1
		a.is_gauge_move = true
		a.poise = ActionData.Poise.SUPER
		a.invulnerable_frames = a.startup
		if bars >= 3:
			a.damage = maxi(1, b.damage * BIG_DAMAGE_PERCENT / 100)
			a.super_cost = 3
			a.cancels_anything = true
			a.poise = ActionData.Poise.ULTIMATE
			a.invulnerable_frames = a.startup + maxi(1, a.active)
	else:
		a.damage = maxi(1, b.damage * SPECIAL_DAMAGE_PERCENT / 100)
		a.is_special = true
		a.mana_cost = SPECIAL_MANA
		a.stamina_cost = SPECIAL_STAMINA
		a.super_cost = 0
		a.is_gauge_move = false
		a.poise = mini(a.poise, ActionData.Poise.HEAVY)
	var path := (OUT_SUPERS if is_super else OUT_SPECIALS) + String(a.id) + ".tres"
	a.resource_path = ""
	if ResourceSaver.save(a, path) != OK:
		push_error("can't save " + path)
	written["supers" if is_super else "specials"].append(path)
	return path


## Adds `paths` to the catalog's `field` (specials or supers), once each.
func _add_to_catalog(paths: Array, field: String) -> void:
	var text := FileAccess.get_file_as_string(CATALOG)
	var lines := text.split("\n")
	var refs := PackedStringArray()
	var exts := PackedStringArray()
	for path in paths:
		var ext_id := "trophy_" + String(path).get_file().get_basename()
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
		if lines[i].begins_with(field + " = Array["):
			lines[i] = lines[i].trim_suffix("])") + ", " + ", ".join(refs) + "])"
	var out := PackedStringArray()
	for i in lines.size():
		out.append(lines[i])
		if i == last_ext:
			out.append_array(exts)
	var f := FileAccess.open(CATALOG, FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
