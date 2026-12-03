extends SceneTree
## Headless tests for the named Fighters of the races: 4 per race, built like a
## player from an archetype, growing with the monster level (gear tier, attributes,
## upgrade level, Skills and their upgrades), appearing at the end of a
## dungeon's second floor. Run with:
##   godot --headless --path . --script res://tests/test_race_fighters.gd

const WorldPainter := preload("res://scripts/game/world_painter.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const FIGHTER: UnitData = preload("res://data/units/fighter.tres")
const RACES := [&"goblin", &"skeleton", &"orc", &"troll", &"demon", &"dragonkin"]
const THEMES := {
	&"goblin": "crypt", &"skeleton": "graveyard", &"orc": "warcamp", &"troll": "troll_caverns",
	&"demon": "ember_forge", &"dragonkin": "dragons_roost",
}
const LEVELS := [1, 4, 5, 9, 10, 14, 15, 20, 25, 30]

var _failures: Array[String] = []


func _init() -> void:
	_test_roster()
	_test_looks()
	_test_god_echoes()
	_test_gear_ladder()
	_test_skill_ladder()
	_test_every_fighter_every_level()
	_test_picked_moves()
	_test_floor_two_ends_with_a_fighter()
	_test_a_fight()
	_test_rewards()
	if _failures.is_empty():
		print("test_race_fighters: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _race(id: StringName) -> RaceData:
	return load("res://data/races/%s.tres" % id)


func _build(f: RaceFighterData, level: int) -> FighterStats:
	return RaceFighters.build(f, level, BRIGAND, _race(f.race), FIGHTER)


## 4 Fighters a race, each with a name, an epithet and a bio, ids and names apart.
func _test_roster() -> void:
	var ids := {}
	var archetypes := {}
	for race in RACES:
		var list := RaceFighters.of_race(race)
		_check(list.size() == 4, "%s has 4 Fighters (%d)" % [race, list.size()])
		var kinds := {}
		for f in list:
			_check(not ids.has(f.id), "%s: Fighter ids are unique" % f.id)
			ids[f.id] = true
			kinds[f.archetype] = true
			archetypes[f.archetype] = true
			_check(f.display_name != "" and f.epithet != "" and f.bio.length() > 80, "%s has a name, an epithet and a bio" % f.id)
			_check(ResourceLoader.exists("res://data/archetypes/%s.tres" % f.archetype), "%s: its archetype exists" % f.id)
			var sum := 0
			for w in f.stat_weights:
				sum += w
			_check(sum == 100, "%s: its stat weights add up to 100 (%d)" % [f.id, sum])
			_check(RaceFighters.find(f.id) == f, "%s is found by id" % f.id)
		_check(kinds.size() == 4, "%s: its 4 Fighters are 4 different archetypes" % race)
	_check(archetypes.size() == 10, "every archetype fights for some race (%d)" % archetypes.size())
	_check(RaceFighters.pick(&"goblin", 5) == RaceFighters.of_race(&"goblin")[1], "pick goes round the race's Fighters")
	_check(RaceFighters.pick(&"human", 0) == null, "a race with no Fighters picks none")


## Gear grows with the level: the tier at 1/5/10/15, rarity (attributes), attribute size and the +level.
func _test_gear_ladder() -> void:
	var f := RaceFighters.find(&"rukka_skullsplitter")
	var tiers := []
	for level in [1, 4, 5, 9, 10, 14, 15, 30]:
		var s := _build(f, level)
		tiers.append(s.weapon.tier)
	_check(tiers == [1, 1, 2, 2, 3, 3, 4, 4], "a Fighter's weapon tier follows its level (%s)" % [tiers])
	var low := _build(f, 1)
	var mid := _build(f, 12)
	var top := _build(f, 30)
	_check(low.weapon.rarity == 0 and low.weapon.attributes.size() == 0, "level 1: a Normal weapon with no attributes")
	_check(mid.weapon.rarity == 1 and mid.weapon.attributes.size() == 1, "level 12: an Uncommon weapon with 1 attribute")
	_check(top.weapon.rarity == 2 and top.weapon.attributes.size() == 2, "level 30: a Rare weapon with 2 attributes")
	_check(low.weapon.gear_level == 0 and mid.weapon.gear_level > 0 and top.weapon.gear_level == RaceFighters.RULES.gear_level_max,
		"the upgrade level climbs from +0 to +%d" % RaceFighters.RULES.gear_level_max)
	_check(AttributeTable.SIZES == 3 and mid.weapon.attributes[0] % 3 == 1 and top.weapon.attributes[0] % 3 == 2, "attributes grow to medium, then large")
	_check(top.chest != null and top.chest.tier == 4 and top.chest.rarity == 2 and top.chest.gear_level == top.weapon.gear_level,
		"the armor is worn at the same tier, rarity and +level")
	# Attributes only in a slot of their own face.
	for piece in [top.weapon, top.chest]:
		for code in piece.attributes:
			_check(GearAttributes.TABLE.attribute_of(code).face == GearAttributes.face_of(piece), "attributes fit their piece")
	# Stat points are a player's: 6 a level, split by the weights.
	var total := 0
	for key in RaceFighters.STAT_KEYS:
		total += int(top.get(key))
	_check(total == 180 and int(low.get(&"strength")) + int(low.get(&"carry_weight")) == 6, "stat points are a player's (180 at level 30, 6 at level 1)")
	# Heavy armor is held to what the Fighter can carry.
	for race in RACES:
		for rf in RaceFighters.of_race(race):
			for level in LEVELS:
				var s := _build(rf, level)
				var weight := CharacterSheet.armor_weight([s.helm, s.gloves, s.chest, s.pants])
				_check(weight <= RaceFighters.stat_rules().carry_capacity(s), "%s level %d: armor weight %d fits its capacity" % [rf.id, level, weight])


## Skills: the kit changes as the level climbs, and Skill levels follow the character level.
func _test_skill_ladder() -> void:
	var f := RaceFighters.find(&"mizzle_sparkfinger")
	var kits := {}
	for level in [1, 8, 14, 20, 26, 30]:
		var s := _build(f, level)
		var names: Array = s.specials.map(func(a): return a.id) + s.supers.map(func(a): return a.id)
		kits[level] = names
		_check(s.specials.size() >= 2 and s.specials.size() <= FighterStats.SPECIAL_SLOTS and s.supers.size() == 1, "level %d: up to 3 Specials and a Super" % level)
	_check(kits[1] != kits[8] and kits[8] != kits[14] and kits[14] != kits[20] and kits[20] != kits[26], "the kit is newer as the level climbs")
	_check(kits[1][0] == f.specials[0].id and kits[1][1] == f.specials[1].id, "level 1: its first two Specials")
	_check(kits[30][0] == f.specials[3].id and kits[30][1] == f.specials[4].id and kits[30][2] == f.specials[5].id, "level 30: its newest three Specials")
	# Its old Ultimates are learned 2-bar Supers, not equipped (2026-11-03).
	_check(_build(f, 1).learned_supers.any(func(a): return a.id == f.ultimates[0].id)
		and _build(f, 30).learned_supers.any(func(a): return a.id == f.ultimates[1].id), "the old Ultimates are learned as Supers")
	# Skill levels follow the character level (same rules as a player: the default path, 1 to 20).
	_check(_build(f, 1).skill_levels.values().all(func(l): return l == 1) and _build(f, 30).skill_levels.values().all(func(l): return l == 20),
		"its Skills are level 1 at level 1 and level 20 at level 30")
	var grown := func(level: int) -> int:
		var s := _build(f, level)
		var n := 0
		for skill in s.specials:
			n = maxi(n, skill.baked_nodes.size())
		return n
	_check(grown.call(1) == 0 and grown.call(30) >= grown.call(14), "its Skills grow with the level")
	var baked := _build(f, 30)
	var raw := f.specials[5]
	_check(baked.specials[2] != raw and baked.specials[2].baked_from == raw.resource_path, "the equipped Skills are baked copies")


## Every Fighter at several levels: the Skills work with its weapons, upgrade paths are real
## tree paths, and the name shows.
func _test_every_fighter_every_level() -> void:
	for race in RACES:
		for rf in RaceFighters.of_race(race):
			_check(RaceFighters.stat_points(rf, 30).size() == 6, "%s: stat points" % rf.id)
			for level in LEVELS:
				var s := _build(rf, level)
				_check(s.weapon != null, "%s level %d has a weapon" % [rf.id, level])
				_check(s.title() == rf.display_name, "%s shows its own name" % rf.id)
				_check(s.race == _race(race) and s.unit == FIGHTER and s.race_fighter == rf.id, "%s: race, unit and id" % rf.id)
				var hands := CharacterSheet.hands(s)
				for skill in s.specials + s.supers:
					var src := load(skill.data_path()) as ActionData
					_check(CharacterSheet.usable(src, hands), "%s level %d: %s is usable with its weapons" % [rf.id, level, src.id])
				for skill in s.specials + s.supers:
					_check(skill.baked_nodes.size() <= SkillUpgrades.points_at(SkillUpgrades.level_for_character(level)),
						"%s level %d: %s has no more points than its level gives" % [rf.id, level, skill.id])


## The end of floor 2 (level 3) is one of the race's Fighters, the same on every machine; floor 1 and 3 have none.
func _test_floor_two_ends_with_a_fighter() -> void:
	for race in RACES:
		var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % THEMES[race])
		var seen := {}
		for seed_value in range(1, 25):
			var map := DungeonGenerator.generate(theme, theme.floor_levels[1], seed_value, 1, 12)
			var named := 0
			for sp in map.spawns:
				if sp.rank == &"fighter":
					named += 1
					var id: StringName = sp.get("fighter", &"")
					var f := RaceFighters.find(id)
					_check(f != null and f.race == race, "%s seed %d: the Fighter is one of the race's (%s)" % [race, seed_value, id])
					seen[id] = true
					var s := DungeonRunner.monster_stats(theme, sp)
					_check(s.race_fighter == id and s.team == DungeonRunner.MONSTER_TEAM and s.level == sp.level, "%s: built at the spawn's level" % id)
					var again := DungeonGenerator.generate(theme, theme.floor_levels[1], seed_value, 1, 12)
					_check(again.spawns == map.spawns, "%s seed %d: the map is the same twice" % [race, seed_value])
			_check(named >= 1, "%s seed %d: floor 2 has a Fighter" % [race, seed_value])
		_check(seen.size() >= 3, "%s: seeds bring different Fighters (%d)" % [race, seen.size()])
		var floor_one := DungeonGenerator.generate(theme, theme.floor_levels[0], 3, 1, 12)
		for sp in floor_one.spawns:
			_check(sp.rank != &"fighter", "%s: floor 1 has no Fighter" % race)


## Each Fighter has a face of its own: head art by its place in the race's roster, colors, a dye and a
## line, and no two Fighters of a race share a face, hair or color set.
func _test_looks() -> void:
	for race in RACES:
		var seen := {}
		var list := RaceFighters.of_race(race)
		for k in list.size():
			var f := list[k]
			_check(f.face == k + 1 and f.hair == k + 1, "%s: face and hair are its place in the roster" % f.id)
			for dir in ["S", "SE", "E", "NE", "N"]:
				_check(ResourceLoader.exists("res://art/human/%s/head_%d_%s_ink.png" % [race, f.face, dir]),
					"%s: head_%d_%s outline art exists" % [f.id, f.face, dir])
			var key := [f.skin_color, f.hair_color, f.armor_dye, f.armor_dye_color]
			_check(not seen.has(key), "%s: its colors and dye differ from the race's other Fighters" % f.id)
			seen[key] = true
			_check(f.intro != "", "%s: has a line for its name card" % f.id)
			var card := RaceFighters.name_card(f.id)
			_check(card.begins_with(f.display_name) and card.contains(f.intro), "%s: its name card has its name and line" % f.id)
	_check(RaceFighters.name_card(&"nobody") == "", "an unknown Fighter has no name card")
	# A dye color of its own (the creator's Custom color, 2026-11-12) is drawn as the look's custom armor dye.
	var painter := CharacterPainter.new(preload("res://art/human/rig.tres"))
	var mizzle := RaceFighters.find(&"mizzle_sparkfinger")
	_check(mizzle.armor_dye_color.a > 0.0, "Mizzle wears a dye color of its own")
	var look: Appearance = painter._fighter_look(mizzle)
	_check(look.is_custom("armor_dye", painter.rig.skin_tones.size()), "a Fighter's own dye color is the look's custom dye")
	var tint := painter.dye_tint(look)
	var want := mizzle.armor_dye_color
	_check(tint.a > 0.0 and absf(tint.r / tint.b - want.r / want.b) < 0.1, "the custom dye is what the armor is tinted with")


## The gods' echoes beyond the soldiers (specs/god-echoes.md step 2, view only): every race has its civilians' token
## and its Race Fighters' charm art, every land has a shrine in its decor with its art, a Race Fighter wears a charm
## and a player does not.
func _test_god_echoes() -> void:
	var painter := CharacterPainter.new(preload("res://art/human/rig.tres"))
	for race in RACES:
		for kind in ["paint", "charm"]:
			_check(ResourceLoader.exists("res://art/armor/echo_%s_%s/body_S.png" % [race, kind]),
				"%s: echo_%s_%s art exists" % [race, race, kind])
		_check(CharacterPainter.ECHO_CHARMS.get(race, "") == "echo_%s_charm" % race, "%s: has a charm folder" % race)
		_check(ResourceLoader.exists("res://art/terrain/prop_shrine_%s.png" % race), "%s: shrine art exists" % race)
		for f in RaceFighters.of_race(race):
			_check(painter._echo_of(_build(f, 10)) == "echo_%s_charm" % race, "%s: a Race Fighter wears its god's charm" % f.id)
	_check(painter._echo_of(PLAYER) == "", "a player wears no echo")
	_check(painter._echo_of(BRIGAND) == "", "a plain soldier has no Fighter charm")
	for region in WorldRun.ALL:
		if region.decor.is_empty():
			continue  # a god's arena has no camps
		var shrines := 0
		for purpose in region.decor:
			for piece in region.decor[purpose]:
				if String(piece[0]).begins_with("shrine_"):
					shrines += 1
					_check(ResourceLoader.exists("res://art/terrain/prop_%s.png" % piece[0]), "%s: %s art exists" % [region.id, piece[0]])
		_check(shrines >= 1, "%s: has a shrine in its camp decor" % region.id)
		# Wayside shrines (step 3): one at the outpost and at least one by the roads, clear of camps, yards, water and roads.
		for seed_v in [1, 7, 23, 101]:
			var map := WorldGenerator.generate(region, seed_v)
			var way := WorldPainter.wayside_shrines(map)
			_check(way.size() >= 2, "%s seed %d: an outpost shrine and a wayside one (%d)" % [region.id, seed_v, way.size()])
			_check(WorldPainter.wayside_shrines(map) == way, "%s seed %d: wayside shrines are the same twice" % [region.id, seed_v])
			for k in way.size():
				var p: Vector2i = way[k].pos
				for camp in map.camps:
					_check(Vector2(camp.center - p).length() > float(camp.radius), "%s seed %d: shrine %d is not in a camp or yard" % [region.id, seed_v, k])
				_check(not (map.ground_at(p) in [&"water", &"mud"]) or k == 0, "%s seed %d: shrine %d is not in water or mud" % [region.id, seed_v, k])
				for o in map.obstacles:
					_check(not o.rect.has_point(p), "%s seed %d: shrine %d is not in an obstacle" % [region.id, seed_v, k])
				if k > 0:
					for to in WorldPainter.road_ends(map):
						_check(WorldPainter.road_distance(map, to, p) >= WorldPainter.WAYSIDE_ROAD_CLEAR, "%s seed %d: shrine %d is off the road" % [region.id, seed_v, k])
				else:
					for q in [map.waypoint, map.board, map.quartermaster] + map.braziers:
						_check(Vector2(q - p).length() > 90.0, "%s seed %d: the outpost shrine keeps off %s" % [region.id, seed_v, q])


## A named Fighter fights: it wears out a player's Health and takes damage, with no crash.
func _test_a_fight() -> void:
	var f := RaceFighters.find(&"vex_silkblade")
	var sim := CombatSim.new(CONFIG, 9)
	var hero: FighterStats = PLAYER.duplicate()
	hero.team = DungeonRunner.PLAYER_TEAM
	sim.add_fighter(hero, Vector2i(-60, 0), 2)
	var foe := DungeonRunner.named_fighter_stats(f.id, load("res://data/races/demon.tres"), 25)
	sim.add_fighter(foe, Vector2i(60, 0), 6)
	var before := sim.fighters[0].health_milli
	var lowest := before
	for tick in 900:
		var inputs: Array[SimInput] = [SimInput.new()]
		sim.step(inputs)
		lowest = mini(lowest, sim.fighters[0].health_milli)
	# The hero may be down and back up by the end (faster regen and revive), so
	# the lowest Health it reached is what shows it was hurt.
	_check(lowest < before, "a level 25 Vex hurts a level 1 hero")


## A named Fighter pays more XP than a plain one, drops coins and potions, and
## its floor's chest adds rolls (never its own kit).
func _test_rewards() -> void:
	var xp: XpConfig = load("res://data/xp_config.tres")
	var plain := XpRules.kill_pool(xp, &"fighter", 10)
	var named := XpRules.kill_pool(xp, &"fighter", 10, false, true)
	_check(named > plain and named == plain * xp.race_fighter_percent / 100, "a named Fighter pays more XP than a plain one")
	var race := _race(&"goblin")
	var f := RaceFighters.of_race(&"goblin")[0]
	var stats := DungeonRunner.named_fighter_stats(f.id, race, 12)
	var loot: LootConfig = load("res://data/loot_config.tres")
	_check(stats.drop_coins == loot.fighter_coins and stats.coin_value == loot.fighter_coin_value_per_level * 12
			and stats.drop_potions == loot.fighter_potions, "a named Fighter drops coins and potions worth its level")
	var crypt: DungeonTheme = load("res://data/dungeons/themes/crypt.tres")
	_check(crypt.fighters_guarding(3) == 1 and crypt.fighters_guarding(4) == 0 and crypt.fighters_guarding(1) == 0,
			"only the Fighter floor adds the chest's rolls (not the boss floor)")
	_check(DungeonRewards.fighters_guarding(&"crypt", 3) == 1 and DungeonRewards.fighters_guarding(&"nowhere", 3) == 0,
			"the server finds it from the theme id")
	var chest: ChestConfig = load("res://data/loot/chest_config.tres")
	var pool: GearPool = load("res://data/loot/gear_pool.tres")
	var base := ChestRoller.roll(chest, pool, 3, 13, 0, &"barbarian", 77, 0)
	var more := ChestRoller.roll(chest, pool, 3, 13, 0, &"barbarian", 77, 0, false, null, 1)
	var capped := ChestRoller.roll(chest, pool, 3, 13, 0, &"barbarian", 77, 0, false, null, 99)
	_check(more.gear.size() == base.gear.size() + chest.fighter_gear_rolls, "a Fighter adds gear rolls")
	_check(_total(more.jewels) == _total(base.jewels) + chest.fighter_jewel_rolls, "a Fighter adds jewel rolls")
	_check(capped.gear.size() == base.gear.size() + chest.fighter_gear_rolls * chest.fighter_rolls_max, "the extra rolls are capped")
	var again := ChestRoller.roll(chest, pool, 3, 13, 0, &"barbarian", 77, 0, false, null, 1)
	_check(str(again.jewels) == str(more.jewels) and again.gear.size() == more.gear.size(), "the rolls are the same on every machine")


## Each Fighter and each preset plays a picked ender and Unique of its family, the same on every build.
func _test_picked_moves() -> void:
	var differs := 0
	for race in RACES:
		for f in RaceFighters.of_race(race):
			_check(f.ender_pick + f.unique_pick > 0, "%s has a pick" % f.id)
			var a := _build(f, 20)
			var b := _build(f, 20)
			var ms := WeaponPicks.set_by_family(f.main_family)
			_check(ms != null, "%s: the weapon has a move set" % f.id)
			if ms == null:
				continue
			_check(a.weapon.heavy_attack == ms.ender(f.ender_pick) and a.weapon.unique == ms.unique(f.unique_pick),
					"%s plays ender %d and Unique %d" % [f.id, f.ender_pick, f.unique_pick])
			_check(a.weapon.heavy_attack == b.weapon.heavy_attack and a.weapon.unique == b.weapon.unique, "%s: same moves every build" % f.id)
			if a.weapon.unique != ms.unique(0) or a.weapon.heavy_attack != ms.ender(0):
				differs += 1
	_check(differs >= 20, "most Fighters play something other than the defaults (%d)" % differs)
	var dir := DirAccess.get_files_at("res://data/presets")
	var presets := 0
	for file in dir:
		if not file.ends_with(".tres"):
			continue
		var p: FighterStats = load("res://data/presets/" + file)
		presets += 1
		_check(p.ender_pick + p.unique_pick > 0, "%s has a pick" % file)
		var dressed := FighterStats.new()
		(load("res://scripts/game/fighter_loadout.gd") as GDScript).dress(dressed, p)
		var pms := WeaponPicks.set_for(p.weapon)
		_check(pms != null and dressed.weapon.heavy_attack == pms.ender(p.ender_pick) and dressed.weapon.unique == pms.unique(p.unique_pick),
				"%s: dressing keeps the picked moves" % file)
		_check(p.weapon.unique == pms.unique(0), "%s: the preset's own weapon stays the family's" % file)
	_check(presets >= 20, "the presets were checked (%d)" % presets)


func _total(a: Array) -> int:
	var n := 0
	for v in a:
		n += v
	return n
