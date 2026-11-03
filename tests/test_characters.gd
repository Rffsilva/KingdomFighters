extends SceneTree
## Headless tests for the Characters (Kingdom) screen: entering the courtyard, Skill offers, level unlocks,
## saving the slots, gear (weapon requirements, armor tiers, each set's
## Skills), Skill descriptions and charts, and a whole level 1 to 30 run. Run with:
##   godot --headless --path . --script res://tests/test_characters.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const TEST_SAVE := "user://test_characters.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_weight()
	_test_ranges()
	_test_roll()
	_test_unlocks()
	_test_roster()
	_test_free_skills()
	_test_to_preset()
	_test_weapons_and_code()
	_test_gear()
	_test_skill_info()
	_test_armor_tiers()
	_test_archetypes()
	_test_appearance()
	_test_facings()
	_test_screen.call_deferred()


func _skill(str_req: int, int_req: int, spirit_req := 0) -> ActionData:
	var a := ActionData.new()
	a.requires_strength = str_req
	a.requires_intelligence = int_req
	a.requires_spirit = spirit_req
	return a


func _stats(strength: int, intelligence: int, spirit := 0, speed := 0) -> FighterStats:
	var s := FighterStats.new()
	s.strength = strength
	s.intelligence = intelligence
	s.spirit = spirit
	s.speed = speed
	return s


func _test_weight() -> void:
	var s := _stats(20, 5)
	# Met: the character's points in the stats the Skill requires, added up.
	_check(SkillOffers.weight(_skill(10, 5), s) == 25, "Str / Int Skill weighs Str + Int")
	_check(SkillOffers.weight(_skill(10, 0), s) == 20, "Str Skill weighs Str")
	_check(SkillOffers.weight(_skill(0, 0, 10), s) == 0, "Spirit Skill: 10 short, out")
	# The raffle (2026-10-18): minus 2 tickets per missing point, up to 9 short.
	_check(SkillOffers.weight(_skill(0, 30), _stats(0, 21)) == 3, "Int 21 for an Int 30 Skill: 21 - 18 = 3")
	_check(SkillOffers.weight(_skill(0, 31), _stats(0, 21)) == 0, "Int 21 for an Int 31 Skill: 10 short, out")
	_check(SkillOffers.weight(_skill(0, 24), _stats(0, 15)) == 0, "Int 15 for an Int 24 Skill: 15 - 18, no tickets")
	# Two stats: the missing points add up (2 + 5 = 7 short).
	var two := _skill(20, 20)
	_check(SkillOffers.missing_points(two, _stats(18, 15)) == 7, "Str 18 / Int 15: 7 short of Str 20 / Int 20")
	_check(SkillOffers.weight(two, _stats(18, 15)) == 33 - 14, "Str 18 / Int 15: 33 - 14 tickets")
	_check(SkillOffers.weight(two, _stats(15, 15)) == 0, "Str 15 / Int 15: 10 short, out")
	# The window and the penalty are data.
	var rules := StatRules.new()
	rules.offer_lookahead_points = 12
	rules.offer_missing_point_penalty = 1
	_check(SkillOffers.weight(_skill(0, 31), _stats(0, 21), rules) == 11, "lookahead 12, penalty 1: 21 - 10")


func _test_ranges() -> void:
	# Weights 20 then 10: the first Skill holds 1 to 20, the second 21 to 30.
	var s := _stats(20, 10)
	var list: Array[ActionData] = [_skill(5, 0), _skill(0, 5)]
	_check(SkillOffers.index_of_roll(list, s, 1) == 0, "roll 1 is the first Skill")
	_check(SkillOffers.index_of_roll(list, s, 20) == 0, "roll 20 is the first Skill")
	_check(SkillOffers.index_of_roll(list, s, 21) == 1, "roll 21 is the second Skill")
	_check(SkillOffers.index_of_roll(list, s, 30) == 1, "roll 30 is the second Skill")
	# Over many rolls each Skill comes up about as often as its share.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var firsts := 0
	for i in 3000:
		if SkillOffers.pick(list, s, rng) == 0:
			firsts += 1
	_check(firsts > 1850 and firsts < 2150, "a weight of 20 out of 30 comes up about 2 times in 3 (%d / 3000)" % firsts)


func _test_roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var known: Array[ActionData] = []
	var strong := _stats(40, 0)
	for n in 50:
		var offer := SkillOffers.roll(CATALOG.specials, strong, known, 3, rng)
		_check(offer.size() == 3, "a Strength character gets 3 Specials")
		var distinct := {}
		for skill in offer:
			distinct[skill] = true
			_check(SkillOffers.weight(skill, strong) > 0, "%s shares a stat" % skill.display_name)
			_check(SkillOffers.missing_points(skill, strong) <= 9, "%s is at most 9 points away" % skill.display_name)
		_check(distinct.size() == offer.size(), "no Skill twice in one offer")
	# A Str 14 Skill is 4 short of Str 10 (10 - 8 = 2 tickets), a Str 15 one 5
	# short (no tickets), so with Str 10 only Strength Skills up to 14 can be
	# drawn, next to the body Skills.
	var s := _stats(10, 0)
	var with_needs: Array[ActionData] = []
	for skill in CATALOG.specials:
		if skill.has_requirements():
			with_needs.append(skill)
	var offer := SkillOffers.roll(with_needs, s, known, 3, rng)
	var names := offer.map(func(a): return a.display_name)
	_check(offer.size() == 3, "3 Strength Specials offered at Str 10 (%s)" % [names])
	for skill in offer:
		_check(skill.requires_strength <= 14 and skill.requires_intelligence + skill.requires_dexterity
			+ skill.requires_spirit == 0, "%s needs Str 14 at most, nothing else" % skill.display_name)
	for skill in SkillOffers.candidates(with_needs, s, known):
		_check(skill.requires_strength <= 14 and skill.requires_intelligence + skill.requires_dexterity
			+ skill.requires_spirit + skill.requires_speed == 0,
			"%s can be drawn at Str 10 (needs %s)" % [skill.display_name, skill.requirements_text()])
	# Known Skills aren't offered again.
	var ground_slam: ActionData = offer[names.find("Ground Slam")]
	known.append(ground_slam)
	for n in 20:
		_check(ground_slam not in SkillOffers.roll(CATALOG.specials, s, known, 3, rng), "known Skill left out")
	# No points in a stat any Skill requires: the body Skills are still offered,
	# so a level-up offer is never empty.
	var dexterous := _stats(0, 0, 0, 10)
	var body := SkillOffers.roll(CATALOG.specials, dexterous, [], 3, rng)
	_check(body.size() == 3, "Speed only: 3 body Specials offered (%d)" % body.size())
	for skill in body:
		_check(not skill.has_requirements(), "%s requires nothing" % skill.display_name)
	_check(SkillOffers.roll(CATALOG.supers, dexterous, [], 3, rng).size() == 3, "Speed only: 3 Supers")
	# A Skill that requires nothing always weighs free_skill_weight (1).
	var rules := StatRules.new()
	for skill in body:
		_check(SkillOffers.weight(skill, dexterous, rules) == rules.free_skill_weight
			and SkillOffers.weight(skill, strong, rules) == 1, "%s weighs 1" % skill.display_name)
	rules.free_skill_weight = 5
	_check(SkillOffers.weight(body[0], strong, rules) == 5, "free_skill_weight is data")


func _test_unlocks() -> void:
	var r := StatRules.new()
	_check(CharacterSheet.unlocks_at(1, r).is_empty(), "nothing at level 1")
	_check(CharacterSheet.unlocks_at(3, r) == [CharacterSheet.Kind.SPECIAL], "a Special at level 3")
	_check(CharacterSheet.unlocks_at(10, r) == [CharacterSheet.Kind.SUPER],
		"a Super at level 10 (no Ultimate since 2026-11-03)")
	var totals := [0, 0]
	for lvl in range(2, r.max_level + 1):
		for kind in CharacterSheet.unlocks_at(lvl, r):
			totals[kind] += 1
	_check(totals == [10, 6], "10 Specials and 6 Supers by level 30 (%s)" % [totals])
	_check(CharacterSheet.points_at(1, r) == 6 and CharacterSheet.points_at(30, r) == 180, "6 points at level 1, 180 at 30")


func _test_roster() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ada"
	c.level = 7
	c.stats = [10, 20, 0, 0, 0, 0, 0]
	c.specials = [CATALOG.specials[0], CATALOG.specials[1]]
	roster.slots[1] = c
	roster.save()
	var loaded := CharacterRoster.new(TEST_SAVE)
	loaded.load_saved()
	var back: CharacterSheet = loaded.slots[1]
	_check(loaded.slots[0] == null and loaded.slots[2] == null, "empty slots stay empty")
	_check(back != null and back.name == "Ada" and back.level == 7, "name and level saved")
	_check(back != null and back.stats == c.stats, "stats saved")
	# A save from before 2026-10-27 has 7 stats: Endurance's points go to Strength.
	var old := CharacterSheet.from_dict({"name": "Old", "level": 5, "stats": [10, 1, 2, 3, 4, 20, 6]})
	_check(old.stats == [30, 1, 2, 3, 4, 6, 0], "an old save folds Endurance into Strength (%s)" % [old.stats])
	_check(back != null and back.specials.slice(0, 2) == c.specials, "Specials saved, in order")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


## A new character does NOT know the Neutral body Skills (2026-10-28): they
## only come from the level-up offers. Saved characters keep what they have.
func _test_free_skills() -> void:
	var new_c := CharacterSheet.new()
	new_c.start_as(load("res://data/archetypes/barbarian.tres"))
	_check(new_c.specials.is_empty() and new_c.supers.is_empty(),
		"a new character knows no Skills before its first kit is picked")
	_check(CharacterSheet.from_dict(new_c.to_dict()).specials.is_empty(), "loading grants none either")
	_check(new_c.grant_free_skills() == 27, "the helper still adds the 27 body Skills when asked")
	# A saved character from before keeps what it has, with the free Skills after.
	var pick: ActionData = null
	for a in CATALOG.specials:
		if a.has_requirements():
			pick = a
			break
	var old := CharacterSheet.new()
	old.level = 5
	old.specials = [pick, CATALOG.specials.filter(func(a): return not a.has_requirements())[0]]
	var back := CharacterSheet.from_dict(old.to_dict())
	_check(back.specials[0] == pick, "a Skill it had stays first")
	_check(back.specials.size() == 2 and back.supers.is_empty(),
		"a saved character keeps exactly what it had (%d Specials)" % back.specials.size())
	_check(CharacterSheet.from_dict(back.to_dict()).to_dict() == back.to_dict(), "loading is stable")
	# A pending offer drops a Skill it now knows.
	old.offer_level = 5
	var other: ActionData = CATALOG.specials.filter(func(a): return a.has_requirements() and a != pick)[0]
	var pair: Array[ActionData] = [other, back.specials[1]]
	old.offers = {CharacterSheet.Kind.SPECIAL: pair}
	var offered := CharacterSheet.from_dict(old.to_dict()).offer_for(5, CharacterSheet.Kind.SPECIAL)
	_check(offered.size() == 1 and offered[0] == other, "an offered Skill the character was granted is dropped")
	# The automatic loadout puts Skills with requirements before the free ones.
	var wielded: WeaponData = null
	for w in CATALOG.weapons:
		if w.has_type(pick.required_class):
			wielded = w
			break
	var equipped := CharacterSheet._equip(back.specials, 3, [wielded], [], null)
	_check(equipped[0] == pick, "a Skill with requirements is equipped before the free ones")


func _test_to_preset() -> void:
	var by_name := {}
	for p in CATALOG.presets:
		by_name[p.display_name] = p
	# A Strength / Intelligence character dresses like the Druid.
	var c := CharacterSheet.new()
	c.name = "Dru"
	c.level = 12
	c.stats = [25, 20, 0, 0, 5, 0, 0]
	var thorn: ActionData = load("res://data/specials/thorn_lash.tres")
	var pillar: ActionData = load("res://data/specials/holy_pillar.tres")
	var arcane_orb: ActionData = load("res://data/specials/arcane_orb.tres")
	c.specials = [thorn, pillar, arcane_orb]
	var p := c.to_preset(CATALOG.presets, PLAYER)
	var druid: FighterStats = by_name["Druid Spear"]
	_check(c.closest_preset(CATALOG.presets) == druid, "Str / Int is closest to the Druid")
	_check(p.weapon == druid.weapon and p.chest == druid.chest, "the Druid's weapons and armor")
	_check(p.display_name == "Dru" and p.level == 12 and p.strength == 25 and p.intelligence == 20,
		"the character's name, level and stats")
	_check(p.max_health == PLAYER.max_health, "the base fighter's numbers")
	_check(p.learned_specials == c.specials, "learned Skills carried")
	# Only Skills the set's weapons can use are equipped, in learned order.
	for a in p.specials:
		if a:
			_check(a.required_class == ActionData.WeaponClass.NONE or p.weapon.has_type(a.required_class)
				or (p.off_hand and p.off_hand.has_type(a.required_class)), "%s usable in set 1" % a.display_name)
	_check(p.specials.size() == 2 and p.supers.size() == 1, "2 Special and 1 Super slots")
	_check(p.specials[0].data_path() == thorn.resource_path, "first learned usable Special in slot 1")
	# A Dexterity character dresses like the Ranger.
	var f := CharacterSheet.new()
	f.stats = [0, 0, 30, 0, 0, 0, 0]
	_check(f.closest_preset(CATALOG.presets) in [by_name["Ranger Bow"], by_name["Ranger Knives"]], "Dexterity is closest to a Ranger")
	# Saved characters show up for the Training Room and Versus.
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[2] = c
	roster.save()
	var playable := CharacterRoster.playable(CATALOG.presets, PLAYER, TEST_SAVE)
	_check(playable.size() == 1 and playable[0].display_name == "Dru", "saved characters are playable")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _test_weapons_and_code() -> void:
	var r := StatRules.new()
	var c := CharacterSheet.new()
	c.name = "Wren"
	c.level = 30
	c.stats = [0, 60, 50, 0, 20, 0, 0]
	c.specials = [load("res://data/specials/magic_missile.tres"), load("res://data/specials/lunge.tres")]
	c.supers = [load("res://data/supers/arcane_barrage.tres")]
	var weapons_by_name := {}
	for w in CATALOG.weapons:
		weapons_by_name[w.display_name] = w
	var two_handed: WeaponData = null
	var one_handed: WeaponData = null
	var off_item: WeaponData = null
	for w in CATALOG.weapons:
		if w.two_handed and two_handed == null:
			two_handed = w
		if not w.two_handed and not w.is_off_hand() and one_handed == null:
			one_handed = w
		if w.is_off_hand() and off_item == null:
			off_item = w
	# Picked weapons replace the borrowed ones; an off hand next to a
	# two-handed weapon is dropped.
	c.weapons = [one_handed, off_item]
	c.weapons_chosen = true
	c.grant_free_skills()
	var p := c.to_preset(CATALOG.presets, PLAYER)
	_check(p.weapon == one_handed and p.off_hand == off_item, "picked weapons")
	_check(p.chest == c.closest_preset(CATALOG.presets).chest, "armor still from the closest archetype")
	# The code carries everything the fight needs, and builds the same fighter.
	var code := c.to_code()
	var back := CharacterSheet.from_code(code, r)
	_check(back != null and back.name == "Wren" and back.level == 30 and back.stats == c.stats, "code: name, level, stats")
	_check(back != null and back.specials == c.specials and back.supers == c.supers, "code: Skills")
	_check(back != null and back.weapons == c.weapons and back.weapons_chosen, "code: weapons")
	var q := back.to_preset(CATALOG.presets, PLAYER)
	for key in [&"weapon", &"off_hand", &"chest", &"specials", &"supers",
			&"strength", &"intelligence", &"dexterity", &"level"]:
		_check(_same(p.get(key), q.get(key)), "both players build the same %s" % key)
	# Bad or out-of-bounds codes are refused or clamped.
	_check(CharacterSheet.from_code("not json", r) == null, "garbage refused")
	var cheat := CharacterSheet.from_code(JSON.stringify({"name": "X", "level": 99, "stats": [500, 500, 0, 0, 0, 0, 0],
		"specials": ["res://scripts/game/main_menu.gd", "user://evil.tres"]}), r)
	_check(cheat.level == 30 and cheat.spent_points() <= 180, "level and stats clamped")
	_check(cheat.specials.is_empty(), "only game data is loaded (nothing else is granted)")
	_test_online(c)


## Picked armor and each set's Skills: worn, equipped where the set's
## weapons can use them, and carried by the code.
func _test_gear() -> void:
	var r := StatRules.new()
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 30
	c.stats = [48, 48, 24, 6, 0, 54, 0]
	var club: WeaponData = load("res://data/weapons/club/club.tres")
	var wand: WeaponData = load("res://data/weapons/wand/wand.tres")
	var hammer: WeaponData = load("res://data/weapons/war_hammer/war_hammer.tres")
	var fireball: ActionData = load("res://data/specials/fireball.tres")
	var slam: ActionData = load("res://data/specials/ground_slam.tres")
	var pillar: ActionData = load("res://data/specials/holy_pillar.tres")
	c.specials = [fireball, slam, pillar]
	c.weapons = [wand, null, hammer, null]
	c.weapons_chosen = true
	var helm: ArmorData = load("res://data/armor/tiers/barkhide/heavy_helm.tres")
	var chest: ArmorData = load("res://data/armor/tiers/plate/fortified_chest.tres")
	c.armor = [helm, null, chest, null]
	c.armor_chosen = true
	# Fireball in both sets (repeats between sets are fine), Holy Pillar
	# needs a Holy weapon: left out.
	c.set_skills[0] = fireball
	c.set_skills[1] = pillar
	c.skills_chosen = true
	var p := c.to_preset(CATALOG.presets, PLAYER)
	_check(p.helm == helm and p.chest == chest and p.gloves == null and p.pants == null, "picked armor worn")
	_check(p.specials == [fireball, null], "Fireball, Holy Pillar left out (%s)" % [p.specials])
	_check(p.supers == [null], "empty slots stay empty")
	# A character saved with 3 Specials, 2 Supers and an Ultimate keeps its first 2 and the first Super.
	var barrage: ActionData = load("res://data/supers/arcane_barrage.tres")
	var grab: ActionData = load("res://data/supers/rage_grab.tres")
	var old_save := c.to_dict()
	old_save["set_skills"] = [fireball.resource_path, slam.resource_path, pillar.resource_path,
		barrage.resource_path, "", grab.resource_path]
	var migrated := CharacterSheet.from_dict(old_save)
	_check(migrated.set_skills.size() == 3 and migrated.set_skills[0] == fireball and migrated.set_skills[1] == slam
		and migrated.set_skills[2] == barrage, "an old 6 slot save moves to 3 slots")
	# The retired Ultimate slot (2026-11-03): its Skill is learned as a Super and fills an empty Super slot.
	var four := c.to_dict()
	four["set_skills"] = [fireball.resource_path, slam.resource_path, "", grab.resource_path]
	four["ultimates"] = [grab.resource_path]
	var moved := CharacterSheet.from_dict(four)
	_check(moved.set_skills == [fireball, slam, grab] and grab in moved.supers, "an old Ultimate takes the empty Super slot")
	four["set_skills"] = [fireball.resource_path, slam.resource_path, barrage.resource_path, grab.resource_path]
	_check(CharacterSheet.from_dict(four).set_skills[2] == barrage, "but never replaces an equipped Super")
	# Weapons have no stat requirements.
	var weak := CharacterSheet.from_dict(c.to_dict())
	weak.stats = [0, 40, 20, 0, 0, 0, 0]
	# A Skill learned before its requirements are met stays locked until they are.
	var early := CharacterSheet.from_dict(c.to_dict())
	early.stats[3] = fireball.requires_spirit - 1
	_check(not CharacterSheet.usable(fireball, [wand], early.fighter_stats()), "Fireball locked one point short")
	_check(fireball not in early.to_preset(CATALOG.presets, PLAYER).specials, "a locked Skill isn't equipped")
	early.skills_chosen = false
	_check(fireball not in early.to_preset(CATALOG.presets, PLAYER).specials, "nor equipped automatically")
	early.stats[3] = fireball.requires_spirit
	_check(fireball in early.to_preset(CATALOG.presets, PLAYER).specials, "unlocked once its requirements are met")
	# The code carries the armor and each set's Skills.
	var back := CharacterSheet.from_code(c.to_code(), r)
	_check(back.armor == c.armor and back.armor_chosen, "code: armor")
	_check(back.set_skills == c.set_skills and back.skills_chosen, "code: each set's Skills")
	var q := back.to_preset(CATALOG.presets, PLAYER)
	for key in [&"helm", &"chest", &"specials"]:
		_check(_same(p.get(key), q.get(key)), "both players build the same %s" % key)
	# Weapon requirements: every weapon but Fists and the dummy has one.
	for w in CATALOG.weapons:
		if w.id not in [&"fists", &"training_dummy"]:
			_check(w.requirement > 0 and w.requirement_text() != "", "%s has a requirement" % w.display_name)


## Every Skill in the catalog says what it does and has a star chart.
func _test_skill_info() -> void:
	const StarChart := preload("res://scripts/game/star_chart.gd")
	for pool in [CATALOG.specials, CATALOG.supers]:
		for a in pool:
			_check(a.description.length() > 20, "%s has a description" % a.display_name)
			var scores := StarChart.scores_for(a)
			_check(scores.size() >= 8, "%s has a star chart" % a.display_name)
			_check(scores.has("poise") == a.is_special, "%s: Poise on Specials only" % a.display_name)


## The armor tiers: each heavier tier gives more of its type's defenses,
## weighs more and needs more.
## The 10 archetypes a new character picks from (2026-10-25): level 1's
## points, starting gear that fits, and a gear chest holding only that.
func _test_archetypes() -> void:
	var r: StatRules = Screen.CONFIG.stat_rules if Screen.CONFIG.stat_rules else StatRules.new()
	var list: Array[ArchetypeData] = Screen.ARCHETYPES.archetypes
	_check(list.size() == 10, "10 archetypes (%d)" % list.size())
	var names := {}
	for a in list:
		names[a.display_name] = true
		var stats := a.starting_stats.filter(func(v): return v > 0)
		var total := 0
		for v in a.starting_stats:
			total += v
		_check(total == CharacterSheet.points_at(1, r), "%s spends level 1's %d points" % [a.display_name, total])
		_check(stats == [6] or stats == [3, 3], "%s: 6 in one stat or 3 in two" % a.display_name)
		var c := CharacterSheet.new()
		c.start_as(a)
		var s := c.fighter_stats()
		_check(a.weapons[0] != null and a.armor.all(func(piece): return piece != null),
			"%s starts with a weapon and 4 armor pieces" % a.display_name)
		_check(CharacterSheet.armor_weight(c.armor) <= r.carry_capacity(s), "%s can carry its armor" % a.display_name)
		for piece in c.armor:
			_check(s.meets_requirement(piece), "%s meets %s's requirement" % [a.display_name, piece.display_name])
		var p := c.to_preset(CATALOG.presets, PLAYER)
		_check(p.weapon == a.weapons[0] and p.chest == a.armor[ArmorData.Slot.CHEST], "%s fights in it" % a.display_name)
		# The chest holds only the starting gear.
		var GearChest := load("res://scripts/game/gear_chest.gd")
		for hand in GearChest.HANDS:
			var options: Array = GearChest.choices(hand, c)
			_check(options.size() == 1 + a.weapons.filter(func(w): return w != null and w.is_off_hand() == (hand == 1)).size(),
				"%s: only its own weapons in the chest" % a.display_name)
		for slot in 4:
			_check(GearChest.choices(GearChest.HANDS + slot, c) == [null, a.armor[slot]],
				"%s: only its own %s in the chest" % [a.display_name, CharacterSheet.ARMOR_KEYS[slot]])
		# Saved and loaded with its archetype and gear; not sent in a code.
		var back := CharacterSheet.from_dict(c.to_dict())
		_check(back.archetype == a.id and back.owned == c.owned and back.owns_gear(), "%s saved" % a.display_name)
		var sent := CharacterSheet.from_code(c.to_code(), r)
		_check(sent.owned.all(func(i): return i in sent.weapons) and sent.stats == c.stats, "%s's code carries no chest" % a.display_name)
	_check(names.size() == 10, "10 different archetypes")
	# A character made before archetypes still gets every piece.
	var old := CharacterSheet.from_dict({"name": "Old", "level": 1})
	_check(not old.owns_gear() and Screen.CATALOG.weapons.filter(func(w): return not w.is_off_hand()).size() + 1 == load("res://scripts/game/gear_chest.gd").choices(0, old).size(),
		"a character made before archetypes keeps the whole chest")


func _test_armor_tiers() -> void:
	var s := FighterStats.new()
	for key in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		s.set(key, 99)
	var by_type := {}
	var count := 0
	for piece in CATALOG.armor:
		if not String(piece.id).begins_with("tier_"):
			continue
		count += 1
		var key := "%d" % piece.armor_type
		if not by_type.has(key):
			by_type[key] = [[], [], [], []]
		var tier := ["light", "medium", "heavy", "fortified"].find(String(piece.id).split("_")[-2])
		_check(tier >= 0, "%s has a tier" % piece.display_name)
		by_type[key][tier].append(piece)
	_check(count == 160, "4 pieces x 4 tiers x 10 types (%d)" % count)
	for key in by_type:
		var last := [-1, -1, -1]
		for tier in 4:
			var f := FighterStats.new()
			for key2 in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
				f.set(key2, 99)
			for piece: ArmorData in by_type[key][tier]:
				f.set([&"helm", &"gloves", &"chest", &"pants"][piece.slot], piece)
			var defenses: int = f.total_defense() * 100 + f.max_barrier() + f.glancing_percent() * 10 + f.armor_health_percent()
			var weight := f.equip_weight()
			var need: int = by_type[key][tier][0].requirement
			_check(defenses > last[0] and weight > last[1] and need > last[2],
				"armor type %s: tier %d gives more, weighs more and needs more" % [key, tier])
			last = [defenses, weight, need]


## Online Versus: the other player's character arrives as a code, then its
## pick (-1), and that side plays it.
func _test_online(c: CharacterSheet) -> void:
	var online = load("res://scenes/online_versus.tscn").instantiate()
	root.add_child(online)
	online.is_host = true
	online._on_message("ctl", "C|" + c.to_code())
	online._on_message("ctl", "P|-1|1|1")
	var theirs: FighterStats = online.fighter_for(1)
	_check(theirs.display_name == "Wren", "the opponent plays the character sent")
	_check(online.ready_flags[1], "its pick and ready")
	_check(online._wire_pick(1) == -1, "a character is sent as -1")
	# Back to a preset.
	online._on_message("ctl", "P|2|0|0")
	_check(online.fighter_for(1) == CATALOG.presets[2], "a preset again")
	online.queue_free()


## Rerolls: a limited number per kind for the character's life, each
## rolling Skills other than the ones shown; the offer and the spent rerolls
## survive leaving the level halfway.
func _test_rerolls(screen) -> void:
	var r: StatRules = screen.rules
	var c := CharacterSheet.new()
	c.name = "Rex"
	c.level = 3
	c.stats = [20, 15, 0, 0, 0, 0, 0]
	screen.roster.slots[1] = c
	screen.roster.save()
	_check(c.skill_picks_owed(CharacterSheet.Kind.SPECIAL, r) == 1, "level 3 owes one Special pick")
	screen._start_pick(1, CharacterSheet.Kind.SPECIAL)
	_check(screen._page == Screen.Page.OFFER, "level 3 offers a Special")
	var first: Array[ActionData] = screen._offer.duplicate()
	screen._reroll(CharacterSheet.Kind.SPECIAL)
	var second: Array[ActionData] = screen._offer.duplicate()
	_check(screen._draft.rerolls_left(CharacterSheet.Kind.SPECIAL, r) == r.special_rerolls - 1, "a reroll is spent")
	var overlap := 0
	for a in second:
		if a in first:
			overlap += 1
	_check(overlap == 0, "a reroll offers other Skills")
	# Leave and come back: same offer, the reroll still spent.
	screen._show_slots(1)
	screen._start_pick(1, CharacterSheet.Kind.SPECIAL)
	_check(screen._offer == second, "the same offer after leaving the level")
	_check(screen._draft.rerolls_left(CharacterSheet.Kind.SPECIAL, r) == r.special_rerolls - 1,
		"leaving doesn't give the reroll back")
	for i in r.special_rerolls + 2:
		screen._reroll(CharacterSheet.Kind.SPECIAL)
	_check(screen._draft.rerolls_used[CharacterSheet.Kind.SPECIAL] == r.special_rerolls, "no more than the limit")
	screen._picked(screen._offer[0])
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	var back: CharacterSheet = saved.slots[1]
	_check(back.level == 3 and back.specials.size() == 1, "level 3 saved with its Special")
	_check(back.rerolls_left(CharacterSheet.Kind.SPECIAL, r) == 0 and back.offers.is_empty(),
		"rerolls spent and no offer left after the level")
	screen.roster.slots[1] = null
	screen.roster.save()


## The character creator (reworked 2026-10-25): the steps, what each shows,
## the always-visible Turn control and the zoom on the face.
func _test_creator() -> void:
	var rules := StatRules.new()
	var creator := CharacterCreator.new()
	root.add_child(creator)
	var made: Array = []
	var cancelled := [false]
	creator.finished.connect(func(a: ArchetypeData, look: Appearance, given: String): made.append([a, look, given]))
	creator.cancelled.connect(func(): cancelled[0] = true)
	creator.begin(null, "Fighter 1", rules)
	_check(creator.steps == CharacterCreator.NEW_STEPS and creator.step == CharacterCreator.Step.ARCHETYPE,
		"a new character: archetype first, then weapons, face, hair, outfit and name")
	_check(creator.archetype == Screen.ARCHETYPES.archetypes[0], "an archetype is picked from the start")
	_check(creator.view_target == 0.0, "the archetype step shows the whole body")
	# Every step has the Turn control under the model, and turns it.
	for s in CharacterCreator.NEW_STEPS:
		creator.go_to(s)
		var turn_buttons := creator._stage.find_children("*", "Button", true, false)
		_check(turn_buttons.size() == 2 and creator._preview.get_index() < creator._stage.get_child_count() - 1,
			"step %d: Turn under the model" % s)
		_check(creator._stage.get_child(creator._stage.get_child_count() - 1).find_children("*", "Button", true, false).size() == 2,
			"step %d: the Turn control is the last thing of the stage" % s)
	var before := creator.facing
	creator.turn(1)
	_check(creator.facing == posmod(before - 1, 8), "Turn changes the facing")
	creator.turn(-1)
	_check(creator.facing == before, "and turns back")
	# The faces steps zoom on the face, the rest show the whole body.
	creator.go_to(CharacterCreator.Step.FACE)
	_check(creator.view_target == 1.0, "the face step is zoomed on the face")
	creator.go_to(CharacterCreator.Step.HAIR)
	_check(creator.view_target == 1.0, "so is the hair step")
	creator.go_to(CharacterCreator.Step.OUTFIT)
	_check(creator.view_target == 0.0, "the outfit step shows the whole body")
	_check(creator._face_view(Vector2(400, 460), CharacterCreator.FACE_SHOWN, CharacterCreator.FACE_CENTER)[0]
		> creator._body_view(Vector2(400, 460))[0], "the face view is closer than the body view")
	# The archetype decides the gear shown.
	var wizard: ArchetypeData = Screen.ARCHETYPES.find(&"wizard")
	creator.choose_archetype(Screen.ARCHETYPES.archetypes[0])
	var barbarian_chest: ArmorData = creator._gear.chest
	creator.choose_archetype(wizard)
	_check(creator._gear.chest == wizard.armor[ArmorData.Slot.CHEST] and creator._gear.chest != barbarian_chest,
		"the preview wears the picked archetype's armor")
	_check(creator._gear.weapon == wizard.weapons[0], "and holds its weapon")
	# Face: markings take a color only for war paint and tattoos; women have no facial hair.
	creator.go_to(CharacterCreator.Step.FACE)
	creator.pick("markings", 1)
	_check(not creator._rows.any(func(r): return r.part == "marking_color"), "a scar has no color row")
	creator.pick("markings", 3)
	_check(creator._rows.any(func(r): return r.part == "marking_color"), "war paint has one")
	var marking_row: Dictionary = creator._rows.filter(func(r): return r.part == "markings")[0]
	_check(creator.get_viewport().gui_get_focus_owner() == marking_row.buttons[3],
		"a pick that rebuilds the step keeps the focus on the tile just picked")
	creator.go_to(CharacterCreator.Step.HAIR)
	_check(creator._rows.any(func(r): return r.part == "facial_hair"), "men pick facial hair")
	creator.go_to(CharacterCreator.Step.ARCHETYPE)
	creator.pick("sex", 1)
	creator.go_to(CharacterCreator.Step.HAIR)
	_check(not creator._rows.any(func(r): return r.part == "facial_hair") and creator.look.facial_hair == 0,
		"women don't")
	_check(creator.look.sex == 1 and creator.look.hair == 0, "a new sex starts on its first hair style")
	# Every row has one tile per choice, all reachable with a gamepad or a keyboard.
	for s in [CharacterCreator.Step.FACE, CharacterCreator.Step.HAIR, CharacterCreator.Step.OUTFIT]:
		creator.go_to(s)
		for row in creator._rows:
			var names: Array = row.names
			_check(row.buttons.size() == names.size(), "step %d, %s: a tile per choice" % [s, row.part])
			for b in row.buttons:
				_check((b as Control).focus_mode == Control.FOCUS_ALL, "step %d, %s: tiles take focus" % [s, row.part])
	# Picking a tile sets the look and marks it.
	creator.go_to(CharacterCreator.Step.FACE)
	creator.pick("eye_color", 4)
	_check(creator.look.eye_color == 4 and creator._rows.filter(func(r): return r.part == "eye_color")[0].buttons[4].chosen,
		"the picked eye color is marked")
	creator.go_to(CharacterCreator.Step.OUTFIT)
	creator.pick("clothes_color", 5)
	_check(not creator._armored, "picking a clothes color shows the clothes")
	creator.pick("armor_dye", 2)
	_check(creator._armored, "picking a dye shows the armor")
	# Esc and Back step back; the first step cancels.
	creator.go_to(CharacterCreator.Step.FACE)
	creator.back()
	_check(creator.step == CharacterCreator.Step.WEAPONS and not cancelled[0], "Back goes a step back")
	creator.back()
	_check(creator.step == CharacterCreator.Step.ARCHETYPE and not cancelled[0], "to the first step")
	creator.back()
	_check(cancelled[0], "Back from the first step cancels")
	_test_creator_weapons(creator)
	creator.choose_archetype(wizard)
	# Next walks through to Name, where it creates.
	creator.go_to(CharacterCreator.Step.ARCHETYPE)
	for k in 5:
		creator.next()
	_check(creator.step == CharacterCreator.Step.NAME and made.is_empty(), "Next reaches the name")
	_check(creator._next_button.text == "Create", "which creates")
	creator._name_edit.text = "  Mira "
	creator.next()
	_check(made.size() == 1 and made[0][0] == wizard and made[0][2] == "Mira" and made[0][1].eye_color == 4,
		"Create hands over the archetype, look and trimmed name")
	root.remove_child(creator)
	creator.free()
	# A character already made: face, hair and outfit only, in their own gear.
	var hero := CharacterSheet.new()
	hero.name = "Rex"
	hero.start_as(Screen.ARCHETYPES.find(&"ranger"))
	var editing := CharacterCreator.new()
	root.add_child(editing)
	var saved: Array = []
	editing.finished.connect(func(a: ArchetypeData, look: Appearance, given: String): saved.append([a, look, given]))
	editing.begin(hero, "", rules)
	_check(editing.steps == CharacterCreator.EDIT_STEPS and editing.step == CharacterCreator.Step.FACE,
		"changing a look skips the archetype and the name")
	_check(editing._rows.any(func(r): return r.part == "sex"), "and picks the sex with the face")
	_check(editing._gear.weapon == hero.weapons[0], "in the character's own gear")
	editing.next()
	editing.next()
	_check(editing._next_button.text == "Save", "ending in Save")
	editing.next()
	_check(saved.size() == 1 and saved[0][0] == null and saved[0][2] == "Rex", "which hands over only the look")
	root.remove_child(editing)
	editing.free()


## The Weapons step (2026-10-28): a new character picks its hands from the
## tier 1 weapons its starting stats can wield, and a hybrid can pick the
## shield of a pure parent (an off hand needs half a main hand's requirement).
func _test_creator_weapons(creator: CharacterCreator) -> void:
	for a in Screen.ARCHETYPES.archetypes:
		creator.choose_archetype(a)
		var mains := creator.weapon_choices(0)
		var offs := creator.weapon_choices(1)
		_check(not mains.is_empty(), "%s can pick a main hand" % a.id)
		for k in 2:
			var own: WeaponData = a.weapons[k] if k < a.weapons.size() else null
			if own:
				_check(own in (mains if k == 0 else offs), "%s: its own %s is among the choices" % [a.id, own.id])
		for w in mains:
			_check(w.tier == 1 and a.can_start_with(w), "%s can start with %s" % [a.id, w.id])
		for w in offs:
			_check(w.tier == 1 and a.can_start_with(w, w.can_off_hand()), "%s can start with %s in the off hand" % [a.id, w.id])
	var crusader: ArchetypeData = Screen.ARCHETYPES.find(&"crusader")
	creator.choose_archetype(crusader)
	var offs := creator.weapon_choices(1).map(func(w: WeaponData): return w.id)
	_check(&"hide_shield" in offs and &"wooden_ankh" in offs, "a Crusader can pick the Barbarian's and the Cleric's off hands")
	_check(&"poacher_buckler" not in offs and &"cracked_crystal" not in offs, "but not the Ranger's or the Wizard's")
	_check(&"stonehead_hammer" not in creator.weapon_choices(0).map(func(w: WeaponData): return w.id),
		"nor the Barbarian's hammer, which needs 6 Strength")
	creator.go_to(CharacterCreator.Step.WEAPONS)
	_check(not creator._weapon_tiles.is_empty(), "the Weapons step shows tiles")
	creator.choose_weapon(creator.weapon_choices(0).filter(func(w: WeaponData): return not w.two_handed)[0], 0)
	var shield: WeaponData = creator.weapon_choices(1).filter(func(w: WeaponData): return w.id == &"hide_shield")[0]
	creator.choose_weapon(shield, 1)
	_check(creator._gear.off_hand == shield, "the preview holds the picked off hand")
	var barbarian: ArchetypeData = Screen.ARCHETYPES.find(&"barbarian")
	creator.choose_archetype(barbarian)
	var maul: WeaponData = creator.weapon_choices(0).filter(func(w: WeaponData): return w.two_handed)[0]
	creator.choose_weapon(maul, 0)
	_check(creator.weapons[1] == null, "a two-handed main hand empties the off hand")
	creator.choose_weapon(creator.weapon_choices(1)[0], 1)
	_check(creator.weapons[1] == null, "and keeps it empty while held")
	var sheet := CharacterSheet.new()
	sheet.start_as(barbarian, creator.weapons)
	_check(sheet.weapons[0] == maul and maul in sheet.owned, "the new character wields and owns the picked weapon")
	creator.choose_archetype(barbarian)
	_check(creator.weapons[0] == barbarian.weapons[0], "picking an archetype again resets to its own weapons")


## The Online lobby makes characters with the Kingdom screen's own creator:
## it opens on the creator, goes on to the first Skills and ends with a full kit.
func _test_create_only() -> void:
	var path := "user://test_create_only.json"
	var screen: Control = Screen.new()
	screen.roster = CharacterRoster.new(path)
	screen.create_only_slot = 2
	var done := [0]
	screen.create_finished.connect(func(): done[0] += 1)
	root.add_child(screen)
	_check(screen._page == Screen.Page.CREATOR and screen._creator != null, "the Online lobby opens on the creator")
	var creator: CharacterCreator = screen._creator
	var wizard: ArchetypeData = Screen.ARCHETYPES.find(&"wizard")
	creator.choose_archetype(wizard)
	creator.go_to(CharacterCreator.Step.NAME)
	creator._name_edit.text = "Online"
	creator.next()
	_check(screen._page == Screen.Page.KIT, "Online creation goes on to the first Skills too")
	for skill in [wizard.starter_specials[0], wizard.starter_specials[1], wizard.starter_supers[0]]:
		screen._kit_pick(skill)
	var made: CharacterSheet = screen.roster.slots[2]
	_check(made != null and made.starter.size() == 3 and made.set_skills.size() == 3, "an Online character has its 3 kit Skills")
	_check(done[0] == 1, "the lobby is told when it is done")
	root.remove_child(screen)
	screen.queue_free()
	DirAccess.remove_absolute(path)


## Create a character in slot 1 and level it to 30, picking the first Skill
## of every offer.
func _test_screen() -> void:
	_test_creator()
	_test_create_only()
	var screen: Control = Screen.new()
	screen.roster = CharacterRoster.new(TEST_SAVE)
	screen.rng.seed = 3
	root.add_child(screen)
	screen._show_creator(0)
	var creator: CharacterCreator = screen._creator
	_check(screen._page == Screen.Page.CREATOR and creator.step == CharacterCreator.Step.ARCHETYPE,
		"a new character starts with the archetype")
	creator.pick("sex", 1)
	var crusader: ArchetypeData = Screen.ARCHETYPES.find(&"crusader")
	creator.choose_archetype(crusader)
	creator.go_to(CharacterCreator.Step.FACE)
	creator.pick("skin", Appearance.DEFAULT_SKIN - 1)
	creator.go_to(CharacterCreator.Step.HAIR)
	creator.pick("hair", 1)
	creator.pick("hair_color", 9)
	_check(screen.roster.slots[0] == null, "nothing is saved before Create")
	creator.go_to(CharacterCreator.Step.NAME)
	creator._name_edit.text = "Bea"
	creator.next()
	_check(screen._page == Screen.Page.KIT and screen.roster.slots[0] == null, "Create goes on to the first Skills")
	_check(screen._kit_archetype == crusader, "from the Crusader's shelf")
	screen._back_from_kit()
	_check(screen._page == Screen.Page.CREATOR and screen._creator.visible, "Back goes back to the creator")
	creator.next()
	var shelf := [crusader.starter_specials[0], crusader.starter_specials[1], crusader.starter_supers[0]]
	for skill in shelf:
		screen._kit_pick(skill)
	_check(screen._creator == null and screen.roster.slots[0] != null, "the third pick makes the character")
	var made: CharacterSheet = screen.roster.slots[0]
	_check(made.set_skills == shelf and made.skills_chosen and made.starter.size() == 3, "with the kit it picked equipped from level 1")
	_check(made.archetype == &"crusader" and made.stat(&"strength") == 3 and made.stat(&"spirit") == 3
		and made.spent_points() == CharacterSheet.points_at(1, screen.rules), "the Crusader spends level 1's 6 points")
	_check(made.weapons == crusader.weapons and made.armor == crusader.armor and made.owned == crusader.starting_gear(),
		"wearing its starting gear, and owning nothing else")
	_check(made.name == "Bea" and made.appearance.sex == 1 and made.appearance.hair == 1
		and made.appearance.skin == Appearance.DEFAULT_SKIN - 1 and made.appearance.hair_color == 9,
		"the picked look is kept")
	_check(made.level == 1 and screen._page == Screen.Page.SLOTS, "a new character stays at level 1, back on the slots")
	var texts: Array = screen._body.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check(not "Level up" in texts and not "Edit gear" in texts, "no levelling up on the Kingdom screen")
	_check("Rename" in texts and "Appearance" in texts, "the name and the look can change")
	screen._show_name(0)
	_check(screen._name_edit.text == "Bea", "renaming starts from the name")
	screen._name_edit.text = "Beatrix"
	screen._rename()
	_check(screen.roster.slots[0].name == "Beatrix" and screen._page == Screen.Page.SLOTS, "renamed and saved")
	screen._show_name(0)
	screen._name_edit.text = "  "
	screen._rename()
	_check(screen.roster.slots[0].name == "Beatrix", "an empty name keeps the old one")
	screen.roster.slots[0].name = "Bea"
	screen.roster.save()
	# The level-up pages pick the levels the dungeon's XP earns (here, all 29 at once).
	screen.roster.slots[0].picked_level = 1
	screen.roster.slots[0].level = screen.rules.max_level
	screen._start_stats(0)
	_check(screen._page == Screen.Page.STATS, "Level stats opens the stat page")
	var turn := 0
	while screen._points_left() > 0:
		# Strength and Spirit, alternately.
		screen._change(0 if turn % 2 == 0 else 3, 1, true)
		turn += 1
	screen._finish_stats()
	for kind in CharacterSheet.Kind.values():
		screen._start_pick(0, kind)
		var guard := 0
		while screen._page == Screen.Page.OFFER and guard < 50:
			guard += 1
			for a in screen._offer:
				_check(SkillOffers.weight(a, screen._draft.fighter_stats(), screen.rules) > 0,
					"offered %s has raffle tickets" % a.display_name)
			screen._picked(screen._offer[0] if not screen._offer.is_empty() else null)
	_check(screen._page == Screen.Page.WEAPONS, "level 30 ends on the weapons page")
	var s: FighterStats = screen._draft.fighter_stats()
	for w in CATALOG.weapons:
		_check(w in Screen.hand_choices(0) or w in Screen.hand_choices(1), "%s can be picked" % w.display_name)
	screen._cycle_weapon(0, 1)
	var picked: WeaponData = screen._draft.weapons[0]
	screen._show_armor()
	_check(screen._page == Screen.Page.ARMOR, "then the armor page")
	for piece in CATALOG.armor:
		_check(piece in Screen.armor_choices(piece.slot), "%s can be picked" % piece.display_name)
	screen._cycle_armor(ArmorData.Slot.CHEST, 1)
	var chest: ArmorData = screen._draft.armor[ArmorData.Slot.CHEST]
	screen._show_skills()
	_check(screen._page == Screen.Page.SKILLS, "then the Skills page")
	var slot_1: ActionData = screen._draft.set_skills[0]
	var options: Array = screen.skill_choices(0, screen._draft.to_preset(CATALOG.presets, PLAYER))
	screen._cycle_skill(0, 1)
	_check(options.size() < 2 or screen._draft.set_skills[0] != slot_1, "a Special slot changes")
	for a in options:
		_check(a == null or a in screen._draft.specials, "only learned Specials to pick")
	var set_1: Array = screen._draft.set_skills.slice(0, CharacterSheet.SET_SIZE).filter(func(a): return a != null)
	var distinct := {}
	for a in set_1:
		distinct[a] = true
	_check(distinct.size() == set_1.size(), "no Skill twice in one set")
	var picks: Array[ActionData] = screen._draft.set_skills.duplicate()
	screen._confirm_gear()
	_check(screen._page == Screen.Page.DONE, "then the done page")
	var done: CharacterSheet = screen.roster.slots[0]
	_check(done.weapons_chosen and done.weapons[0] == picked, "weapons saved")
	_check(done.armor_chosen and done.armor[ArmorData.Slot.CHEST] == chest, "armor saved")
	_check(done.skills_chosen and done.set_skills == picks, "each set's Skills saved")
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	var c: CharacterSheet = saved.slots[0]
	_check(c != null and c.name == "Bea" and c.level == 30, "level 30 character saved")
	if c:
		_check(c.spent_points() == 180, "every stat point spent")
		# Early offers can be empty: no Skill's requirements met yet.
		_check(c.specials.size() >= 5 and c.supers.size() >= 3,
			"Specials and Supers learned (%d, %d)" % [c.specials.size(), c.supers.size()])
	_test_kingdom(screen)
	# Delete empties the slot.
	screen._show_delete(0)
	for child in screen._body.get_children():
		if child is HoldButton and child.text == "Hold to delete Bea":
			child.step(HoldButton.HOLD_SECONDS * 0.5)
			saved.load_saved()
			_check(saved.slots[0] != null, "half a hold keeps the character")
			child._release()
			child.step(HoldButton.HOLD_SECONDS)
	saved.load_saved()
	_check(saved.slots[0] == null, "deleted slot is empty")
	_test_rerolls(screen)
	screen.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	_finish()


## The character creator's looks: saved and sent as text, out of range
## values fall back, and every face and hair style has art.
## Every face and hair style has art for all 5 facings, for both sexes (the
## back of a face is bare, a shaved head has no hair art, beards are the men's
## and a moustache or goatee hides behind the head from the back).
func _test_facings() -> void:
	var missing := PackedStringArray()
	for sex in ["male", "female"]:
		var dir := "res://art/human/%s/" % sex
		for facing in ["S", "SE", "E", "NE", "N"]:
			for i in 5:
				if facing != "N" and not ResourceLoader.exists(dir + "head_%d_%s.png" % [i, facing]):
					missing.append("%s head_%d_%s" % [sex, i, facing])
			for i in 10:
				if (sex == "male" and i == 4):
					continue
				if not (ResourceLoader.exists(dir + "hair_%d_%s_hair.png" % [i, facing]) or ResourceLoader.exists(dir + "hair_%d_%s.png" % [i, facing])):
					missing.append("%s hair_%d_%s" % [sex, i, facing])
	_check(missing.is_empty(), "facings without art: %s" % ", ".join(missing))


func _test_appearance() -> void:
	const RIG: SpriteRig = preload("res://art/human/rig.tres")
	_check(RIG.skin_tones.size() == 10, "10 skin colors")
	_check(RIG.hair_tones.size() == 10 and Appearance.HAIR_COLOR_NAMES.size() == 10, "10 named hair colors")
	_check(RIG.eye_tones.size() == 10 and Appearance.EYE_COLOR_NAMES.size() == 10, "10 named eye colors")
	_check(RIG.clothes_tones.size() == 10 and Appearance.CLOTHES_COLOR_NAMES.size() == 10, "10 named clothes colors")
	_check(RIG.marking_tones.size() == 10 and Appearance.MARKING_COLOR_NAMES.size() == 10,
		"10 named marking colors")
	_check(RIG.dye_tones.size() == 10 and Appearance.ARMOR_DYE_NAMES.size() == 11, "Original and 10 armor dyes")
	for piece in CATALOG.armor:
		var file: String = ["head_S", "arm", "body_S", "legs_S_0"][piece.slot]
		if piece.art_folder() in ["arcane_robe", "warlord_cape", "templar_tabard", "leather_jerkin", "pilgrim_wraps"]:
			_check(ResourceLoader.exists("res://art/armor/%s/%s_dye.png" % [piece.art_folder(), file]),
				"%s can be dyed" % piece.display_name)
	# Facing away (NE, N), facial hair and markings are hidden: no art there.
	for d in ["S", "SE", "E"]:
		for i in range(1, Appearance.FACIAL_HAIR_NAMES.size()):
			_check(ResourceLoader.exists("%s/beard_%d_%s_hair.png" % [RIG.sex_folders[0], i, d]),
				"%s has art" % Appearance.FACIAL_HAIR_NAMES[i])
		for sex in 2:
			for i in range(1, Appearance.MARKING_NAMES.size()):
				var found := false
				for suffix in ["", "_skin", "_mark"]:
					found = found or ResourceLoader.exists("%s/mark_%d_%s%s.png" % [RIG.sex_folders[sex], i, d, suffix])
				_check(found, "%s has art" % Appearance.MARKING_NAMES[i])
		_check(ResourceLoader.exists("%s/body_%s_cloth.png" % [RIG.sex_folders[0], d]), "the shirt takes a color")
		_check(ResourceLoader.exists("%s/head_0_%s_eyes.png" % [RIG.sex_folders[1], d]), "the eyes take a color")
	# Looks saved before facial hair and markings were choices keep them.
	var old := Appearance.from_dict({"sex": 0, "face": 1, "hair": 0, "skin": 2}, RIG.skin_tones.size())
	_check(old.face == 0 and old.facial_hair == 2, "the old Bearded face becomes a full beard")
	old = Appearance.from_dict({"sex": 1, "face": 4, "hair": 0, "skin": 2}, RIG.skin_tones.size())
	_check(old.face == 0 and old.markings == 3, "the old War paint face becomes a marking")
	_check(Appearance.from_dict({"sex": 1, "facial_hair": 2, "markings": 0}, 10).facial_hair == 0,
		"women have no facial hair")
	_check(RIG.sex_folders.size() == Appearance.SEX_NAMES.size(), "an art folder per sex")
	# Jewelry (women) takes the jewelry color; custom colors are saved and drawn.
	_check(Appearance.FACIAL_HAIR_NAMES.size() == 10 and Appearance.JEWELRY_NAMES.size() == 11, "10 beards, 10 jewelry")
	_check(RIG.metal_tones.size() == Appearance.JEWELRY_COLOR_NAMES.size(), "a named jewelry color per metal")
	for d in ["S", "SE", "E"]:
		for i in range(1, Appearance.JEWELRY_NAMES.size()):
			var found := false
			for suffix in ["", "_metal"]:
				found = found or ResourceLoader.exists("%s/jewel_%d_%s%s.png" % [RIG.sex_folders[1], i, d, suffix])
			_check(found, "%s has art" % Appearance.JEWELRY_NAMES[i])
	_check(Appearance.from_dict({"sex": 0, "jewelry": 3}, 10).jewelry == 0, "men have no jewelry")
	_check(Appearance.from_dict({"sex": 1, "jewelry": 3}, 10).jewelry == 3, "women keep their jewelry")
	var painted := Appearance.new()
	painted.set_custom("hair_color", Color("#40a0c0"), 10)
	painted.set_custom("skin", Color("#805030"), 10)
	painted.set_custom("armor_dye", Color("#102030"), 10)
	var saved_look := Appearance.from_dict(painted.to_dict(), 10)
	_check(saved_look.hair_color == 10 and saved_look.skin == 10 and saved_look.armor_dye == 11, "custom colors sit past the named ones")
	_check(saved_look.is_custom("hair_color", 10) and saved_look.custom_color("hair_color").to_html(false) == "40a0c0",
		"a custom color survives a save")
	_check(Appearance.from_dict({"hair_color": 10}, 10).hair_color == 10 and
			not Appearance.from_dict({"hair_color": 10}, 10).is_custom("hair_color", 10),
		"a custom choice without a color draws as a named one")
	_check(Appearance.from_dict({"custom": {"hair_color": "nonsense"}}, 10).custom.is_empty(), "bad colors are dropped")
	var tints: Dictionary = CharacterPainter.new(RIG).look_tints(saved_look)
	_check(is_equal_approx(tints["_hair"].b, Color("#40a0c0").b / RIG.skin_key), "the painter tints hair with the custom color")
	for sex in Appearance.SEX_NAMES.size():
		_check(Appearance.FACE_NAMES[sex].size() == 10 and Appearance.HAIR_NAMES[sex].size() == 10,
			"10 faces and 10 hair styles for %s" % Appearance.SEX_NAMES[sex])
		for d in ["S", "SE", "E", "NE", "N"]:
			_check(ResourceLoader.exists("%s/body_%s.png" % [RIG.sex_folders[sex], d]), "body art")
			for i in 10:
				_check(ResourceLoader.exists("%s/head_%d_%s_skin.png" % [RIG.sex_folders[sex], i, d]),
					"%s has art" % Appearance.FACE_NAMES[sex][i])
			for i in Appearance.HAIR_NAMES[sex].size():
				var shaved: bool = Appearance.HAIR_NAMES[sex][i] == "Shaved"
				_check(ResourceLoader.exists("%s/hair_%d_%s_hair.png" % [RIG.sex_folders[sex], i, d]) != shaved,
					"%s has art (none if shaved)" % Appearance.HAIR_NAMES[sex][i])
	_check(Appearance.from_dict({"sex": 1, "hair": 9}, RIG.skin_tones.size()).hair == 9, "the new hair styles load")
	var c := CharacterSheet.new()
	c.name = "Ada"
	c.appearance.sex = 1
	c.appearance.face = 3
	c.appearance.hair = 4
	c.appearance.skin = 9
	c.appearance.hair_color = 6
	c.appearance.eye_color = 4
	c.appearance.markings = 4
	c.appearance.marking_color = 7
	c.appearance.clothes_color = 3
	c.appearance.armor_dye = 10
	var back := CharacterSheet.from_code(c.to_code(), StatRules.new())
	_check(back.appearance.to_dict() == c.appearance.to_dict(), "the look travels as text")
	_check(c.fighter_stats().appearance == c.appearance, "the fighter wears the look")
	var bad := Appearance.from_dict({"sex": 7, "face": -1, "hair": "x", "skin": 99, "hair_color": 11, "armor_dye": 12}, RIG.skin_tones.size())
	_check(bad.sex == 0 and bad.face == 0 and bad.hair == 0 and bad.skin == Appearance.DEFAULT_SKIN
		and bad.hair_color == 0 and bad.armor_dye == 0,
		"out of range looks fall back")
	_check(CharacterSheet.from_dict({"name": "Old"}).appearance.to_dict() == Appearance.new().to_dict(),
		"characters saved before looks get the default")


## The slot's banner opens Kingdom mode: Arena and Dungeon, coming soon.
func _test_kingdom(screen) -> void:
	screen._show_slots(0)
	var banner: Button = null
	for b in screen._body.find_children("*", "Button", true, false):
		if b.text.begins_with("Bea   Lv 30"):
			banner = b
	_check(banner != null, "a filled slot has a banner button")
	if banner == null:
		return
	var opened := []
	screen.open_scene = func(path): opened.append(path)
	banner.pressed.emit()
	_check(opened == [Screen.COURTYARD] and Screen.courtyard_slot == 0,
		"the banner enters the courtyard with that character")
	Screen.courtyard_slot = -1
	# From the Wardrobe the banner and Back both return to the courtyard.
	screen._from_wardrobe = true
	opened.clear()
	banner.pressed.emit()
	_check(opened == [Screen.COURTYARD] and Screen.courtyard_slot == 0, "from the Wardrobe the banner returns to the courtyard with that character")
	screen._from_wardrobe = true
	Screen.courtyard_slot = 1
	opened.clear()
	screen._leave_slots()
	_check(opened == [Screen.COURTYARD] and Screen.courtyard_slot == 1 and not screen._from_wardrobe, "Back from the Wardrobe returns with the same character")
	Screen.courtyard_slot = -1


## Whether two built values are the same: Skills compare by their data file
## (a Skill with upgrades or Resonance is a baked copy).
func _same(a, b) -> bool:
	if a is ActionData and b is ActionData:
		return a.data_path() == b.data_path() and a.baked_fx == b.baked_fx
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _same(a[i], b[i]):
				return false
		return true
	return a == b


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("test_characters: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAILED: ", f)
		quit(1)
