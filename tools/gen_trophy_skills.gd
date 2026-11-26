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

const Ladder := preload("res://tools/hitstop_ladder.gd")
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
## A trophy Special's cooldown: 16 s (what a Mana cost of 35 became, tools/gen_cooldowns.py).
const SPECIAL_COOLDOWN_TICKS := 960
const SPECIAL_STAMINA := 12
const BOMB_RANGE := 180 ## px from the thrower where a bomb bursts
const SCALING := 135 ## every stat, like the Neutral body Skills
## Kills of a race for its Special, its Super and its 3-bar Super (section 4).
const RACE_COUNTS := [100, 500, 1000]
## A race's 3-bar Super: a big Super (cancels anything, invulnerable through
## its startup and active frames) at this share of the boss's damage.
const BIG_DAMAGE_PERCENT := 60

## Values of a trophy that stay as they were first written, though the boss move it copies
## was retuned later (tools/gen_late_bosses.py gave the boss a longer, sweeping breath and a
## raised sacrifice): the player's copy keeps its own, so a rerun changes no gameplay
## number (2026-11-13, generator drift). Trophy id -> property -> value.
const PINNED := {
	&"fire_breath_skill": {"active": 20, "reach": 240, "sweep_turns": 0},
	&"ghost_wail_skill": {"sacrifice_raised_percent": 0},
}

## Hand-made names and descriptions of the player's copies, by source move:
## [name, what it does in the player's words, and what the eye sees]. A line that
## the boss shouts at you ("where the ring shows") never reaches the player.
const NAMES := {
	"gorrek/heavy": ["Twin Chop", "You bring both blades down in two heavy chops, one after the other, shoving whoever they hit."],
	"warlord/skull_crusher": ["Crown Breaker", "You raise your blade and slam it into the floor: a ring bursts around you. A heavy hit with a short wind-up."],
	"warlord/warlords_charge": ["Conqueror's Charge", "You lower a shoulder and run a long lane through whatever is in the way, then stand staggered."],
	"bomb_king/chain_blast": ["Powder Keg", "You set off the keg on your back: a huge burning ring around you."],
	"bomb_king/bomb_line": ["Fuse Line", "You plant three bombs in a row in front of you, and they go off one after another."],
	"snaggle/mud_spit": ["Pit Spit", "You spit a glob of mud down the line: it slows whoever it hits."],
	"fenwick/net_shot": ["Tinker's Net", "You fire a weighted net down the line: it roots whoever it hits."],
	"gutrot/gravy_splash": ["Scalding Gravy", "You upend a tureen: a ring of scalding gravy bursts around you."],
	"mazka/flame_ring": ["Ritual Ring", "You call a ring of ritual flame around you: it burns whoever it touches."],
	"skrabba/mud_glob": ["Hoard Glob", "You spit a glob of midden: it bursts where it lands, and whoever it touches is slowed."],
	"bomb_king/bomb_lob": ["Fuse Toss", "You lob a lit bomb a short way: it bursts after its fuse."],
	"hexmaster/curse_circle": ["Hexing Ring", "A ring of curse bursts around you, shoving everyone back and slowing them."],
	"hexmaster/hex_bolt": ["Hex Bolt", "You gather a heavy bolt of curse and send it down the line; it poisons."],
	"bone_king/bone_toss": ["Femur Throw", "You hurl a spinning thigh bone down the line: heavy to catch."],
	"bone_king/grave_slam": ["Tomb Crash", "You drive a halberd of bone into the ground: a ring of bone bursts around you."],
	"lich/grave_circle": ["Grasping Dead", "Bony hands claw out of the floor in a ring around you and hold whoever stands in it."],
	"lich/soul_orb": ["Drifting Soul", "You let a pale orb drift forward: it bursts when its time is up."],
	"grave_knight/dread_rend": ["Dread Lance", "With both hands on the blade, a long thrust that tears through everything in front of you."],
	"grave_knight/shield_bash": ["Bulwark Bash", "You slam your shield into whoever is in front of you: it staggers."],
	"grave_knight/shield_wall": ["Bulwark March", "You raise a tower shield and walk forward: hits from the front bounce off."],
	"grave_knight/grave_charge": ["Knight's Run", "You lower the sword and charge in a straight line: whatever stands in the lane is run over."],
	"warchief/savage_leap": ["Warchief's Leap", "You crouch, then leap a long way at whoever stands far from you and land with the axe."],
	"warchief/whirling_axes": ["Axe Storm", "You spin with the greataxe held out: a ring around you, and you stagger whoever it hits."],
	"siegebreaker/breaching_slam": ["Gate Crusher", "You bring the hammer down like a battering ram: the floor cracks in a wide ring."],
	"siegebreaker/ram_charge": ["Battering Ram", "You lower your shoulder and charge the length of the room, knocking down whatever is in the way."],
	"bonecaller/ghost_wail": ["Banshee Wail", "You shriek with the dead in your throat: a ring around you that staggers whoever it hits."],
	"bonecaller/bone_volley": ["Spear of Bone", "You hurl a bone spear down the line: heavy to catch."],
	"mogrash/boulder_throw": ["Mountain Toss", "You heave a boulder: it rolls to a stop, and bursts into stone."],
	"mogrash/ground_pound": ["Mountain Quake", "You bring both fists down: the floor heaves in a wide ring and staggers everything in it."],
	"murkgut/mire_pound": ["Bog Quake", "You slam both fists into the muck: a wide ring of poisonous mud."],
	"murkgut/bog_spit": ["Mire Spit", "You spit a ball of bog muck: it bursts, and whoever it touches is poisoned."],
	"mossback/spore_puff": ["Spore Cloud", "You breathe out a cloud of moss spores: it bursts a short way ahead and chokes whoever it touches."],
	"boulderchin/rock_hurl": ["Rock Hurl", "You sling a rock down the line: heavy to catch."],
	"greasetooth/grease_slop": ["Grease Slop", "You fling a ladle of rancid grease: it bursts where it lands and slows whoever it touches."],
	"stalagmaw/rubble_spit": ["Rubble Spit", "You spit a mouthful of cave rubble down the line: heavy to catch."],
	"ulgrim/mountain_slam": ["Mountain Slam", "You bring both fists down: the floor heaves in a wide ring."],
	"frostgrim/frost_pound": ["Glacier Slam", "You pound the floor: frost races out in a wide ring and chills everything in it."],
	"frostgrim/ice_boulder": ["Glacier Chunk", "You heave a block of ice: it shatters, and whoever it touches is slowed."],
	"forgelord/fire_wave": ["Forge Wave", "You sweep the hammer along the floor: a wall of fire runs down the line."],
	"forgelord/molten_slam": ["Magma Crash", "You drive the hammer into the floor: a ring of fire around you, and whoever it touches burns."],
	"vexara/cinder_ring": ["Ashen Whirl", "You spin the scythe: a ring of cinders around you, and whoever it touches burns."],
	"vexara/ash_bolt": ["Violet Ember", "You flick a bolt of violet fire down the line: whoever it hits burns."],
	"malphas/hellfire_slam": ["Pit Fire", "You drive the axe into the floor: a ring of hellfire around you that burns everything it touches."],
	"malphas/chain_lash": ["Warden's Chain", "You crack a burning chain down a long line: heavy to catch."],
	"wyrm/wing_gust": ["Cold Gust", "You beat your wings: a cold gust rolls down the line and slows whoever it hits."],
	"wyrm/tail_sweep": ["Wyrm's Sweep", "You spin and sweep your tail round in a wide ring: jump back or be knocked flat."],
	"wyrm/fire_breath": ["Dragon's Breath", "You draw a deep breath, then burn a long cone in front of you: whoever it hits burns."],
	"nyssara/frost_breath": ["Winter's Breath", "You draw a deep breath, then freeze a long cone in front of you: it chills."],
	"nyssara/ice_shards": ["Shard Spray", "You beat your wings and throw a spray of ice down the line: it chills whoever it hits."],
	"skarn/ember_breath": ["Ember Breath", "You draw a deep breath, then burn a long cone in front of you: it burns."],
	"skaldrake/gale_cry": ["Gale Cry", "You shriek: a ring of wind bursts round you."],
	"emberquill/ember_spit": ["Cinder Spit", "You spit a slow bolt of embers down the line: it burns whoever it hits."],
	"ossuun/scale_hex": ["Scale Hex", "You send a green hex down the line: it slows whoever it strikes."],
	"vael/rime_shard": ["Rime Shard", "You throw a shard of ice down the line: it slows whoever it hits."],
	"aurelion/dawn_breath": ["Dawn Breath", "You loose a bolt of golden fire down the line: it burns whoever it hits."],
	"skarn/wing_buffet": ["Wing Buffet", "You spread your wings and beat them down: a wide ring knocks everyone back."],
}

## Each race: its name, the two moves it teaches (Special, Super) and its
## bosses: unit id, name, the move that is its trophy and whether it is a Super.
const RACES := [
	{"race": "goblin", "name": "Goblins", "special": "warlord/skull_crusher", "super": "bomb_king/chain_blast", "big": "bomb_king/bomb_line", "bosses": [
		["goblin_warlord", "Gruk Crown-of-Nails", "warlord/warlords_charge", false],
		["goblin_hexmaster", "Zhog the Hexmaster", "hexmaster/curse_circle", true],
		["goblin_bomb_king", "Boom the Bomb King", "bomb_king/bomb_lob", false],
		["goblin_snaggle", "Snaggle the Pit Queen", "snaggle/mud_spit", false],
		["goblin_fenwick", "Old Fenwick", "fenwick/net_shot", false],
		["goblin_gutrot", "Gutrot the Cart Baron", "gutrot/gravy_splash", false],
		["goblin_mazka", "Mazka Flamecaller", "mazka/flame_ring", false],
		["goblin_skrabba", "Skrabba, the Hoard Mother", "skrabba/mud_glob", false]]},
	{"race": "skeleton", "name": "Skeletons", "special": "bone_king/bone_toss", "super": "lich/grave_circle", "big": "grave_knight/dread_rend", "bosses": [
		["skeleton_bone_king", "the Bone King", "bone_king/grave_slam", true],
		["skeleton_lich", "the Lich", "lich/soul_orb", false],
		["skeleton_grave_knight", "the Grave Knight", "grave_knight/shield_bash", false],
		["skeleton_choir", "the Hollow Choir", "choir/high_note", false],
		["skeleton_knell", "Knell, the Gravedigger", "knell/toll", false],
		["skeleton_marrow", "Sir Marrow-and-Wren", "marrow/lunge", false],
		["skeleton_cartographer", "the Bone Cartographer", "cartographer/ink_blot", false],
		["skeleton_morwen", "Morwen, the Hollow Queen", "morwen/grave_wail", false]]},
	{"race": "orc", "name": "Orcs", "special": "warchief/savage_leap", "super": "siegebreaker/breaching_slam", "big": "bonecaller/ghost_wail", "bosses": [
		["orc_warchief", "Throk the Warchief", "warchief/whirling_axes", true],
		["orc_siegebreaker", "Grasha the Siegebreaker", "siegebreaker/ram_charge", false],
		["orc_bonecaller", "Dukar the Bonecaller", "bonecaller/bone_volley", false],
		["orc_brakka", "Brakka the Standard-Bearer", "brakka/standard_stomp", false],
		["orc_urzha", "Urzha the Drummer", "urzha/skull_bolt", false],
		["orc_gorrek", "Gorrek", "gorrek/bladestorm", false],
		["orc_twin", "Gorrek's Twin", "gorrek/heavy", false],
		["orc_hakka", "Hakka", "hakka/axe_toss", false],
		["orc_gorthak", "Gor'Thak, the Red Maw", "gorthak/bloodfire", false]]},
	{"race": "troll", "name": "Trolls", "special": "mogrash/boulder_throw", "super": "frostgrim/frost_pound", "big": "murkgut/mire_pound", "bosses": [
		["troll_mountain", "Mogrash", "mogrash/ground_pound", true],
		["troll_bog", "Murkgut", "murkgut/bog_spit", false],
		["troll_frost", "Frostgrim", "frostgrim/ice_boulder", false],
		["troll_mossback", "Mossback", "mossback/spore_puff", false],
		["troll_boulderchin", "Boulderchin", "boulderchin/rock_hurl", false],
		["troll_greasetooth", "Greasetooth", "greasetooth/grease_slop", false],
		["troll_stalagmaw", "Stalagmaw", "stalagmaw/rubble_spit", false],
		["troll_ulgrim", "Ulgrim, the Mountain", "ulgrim/mountain_slam", false]]},
	{"race": "demon", "name": "Demons", "special": "forgelord/fire_wave", "super": "vexara/cinder_ring", "big": "malphas/hellfire_slam", "bosses": [
		["demon_forgelord", "Azrakul the Forgelord", "forgelord/molten_slam", true],
		["demon_ashwitch", "Vexara the Ashwitch", "vexara/ash_bolt", false],
		["demon_pitwarden", "Malphas the Pit Warden", "malphas/chain_lash", false],
		["demon_cinderwick", "Cinderwick", "cinderwick/brand", false],
		["demon_brimstone", "Lady Brimstone", "brimstone/magma_lob", false],
		["demon_magistrate", "the Ashen Magistrate", "magistrate/sentence", false],
		["demon_axel", "Forgeborn Axel", "axel/slag_lob", false],
		["demon_zulvahar", "Zul'Vahar, the Ember Crown", "zulvahar/crown_fire", false]]},
	{"race": "dragonkin", "name": "Dragonkin", "special": "wyrm/wing_gust", "super": "wyrm/tail_sweep", "big": "nyssara/frost_breath", "bosses": [
		["dragonkin_wyrm", "Vyrathax", "wyrm/fire_breath", true],
		["dragonkin_ember", "Skarn", "skarn/ember_breath", false],
		["dragonkin_frost", "Nyssara", "nyssara/ice_shards", false],
		["dragonkin_skaldrake", "Skaldrake the Storm Drake", "skaldrake/gale_cry", false],
		["dragonkin_emberquill", "Emberquill the Cinder Mother", "emberquill/ember_spit", false],
		["dragonkin_ossuun", "Wyrm-Priest Ossuun", "ossuun/scale_hex", false],
		["dragonkin_vael", "Glacial Vael", "vael/rime_shard", false],
		["dragonkin_aurelion", "Aurelion, the Sky-Father", "aurelion/dawn_breath", false]]},
]
## Deeds (section 4): Skills learned by doing something, not by a weapon or a
## foe. id, name, counter, quest line, and steps [boss move, Super?, count].
const DEEDS := [
	{"id": "deed_parry", "name": "Perfect guard", "counter": "perfect_parries", "text": "Land %d Perfect parries",
		"hint": "A guard held at just the right moment says more than a wall.",
		"steps": [["grave_knight/shield_wall", false, 25], ["grave_knight/grave_charge", true, 150]]},
	{"id": "deed_survivor", "name": "Survivor", "counter": "survivor_minutes", "text": "Survive %d minutes in Survivor runs",
		"hint": "Only those who outlast the hordes learn it.",
		"steps": [["skarn/wing_buffet", false, 60]]},
	{"id": "deed_duel", "name": "Duelist", "counter": "duel_wins", "text": "Win %d duels in the Duel Pit",
		"hint": "A rival, face to face, in the pit.",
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
		list.deeds.append({"id": deed.id, "name": deed.name, "counter": deed.counter, "text": deed.text, "hint": deed.hint, "steps": steps})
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
	if NAMES.has(source):
		a.display_name = NAMES[source][0]
		a.description = NAMES[source][1]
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
	for key in ["strength", "intelligence", "dexterity", "spirit"]:
		a.set("requires_" + key, 0)
	var scaling := StatScaling.new()
	for key in ["strength", "intelligence", "dexterity", "spirit"]:
		scaling.set(key, SCALING)
	a.own_scaling = scaling
	if is_super:
		a.damage = maxi(1, b.damage * SUPER_DAMAGE_PERCENT / 100)
		a.is_special = false
		a.cooldown_ticks = 0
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
		a.cooldown_ticks = SPECIAL_COOLDOWN_TICKS
		a.stamina_cost = SPECIAL_STAMINA
		a.super_cost = 0
		a.is_gauge_move = false
		a.poise = mini(a.poise, ActionData.Poise.HEAVY)
	for key in PINNED.get(a.id, {}):
		a.set(key, PINNED[a.id][key])
	# The hit freeze ladder (tools/hitstop_ladder.json): the rung of its cost.
	a.hitstop = Ladder.freeze(a, Ladder.rung_of(a))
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
