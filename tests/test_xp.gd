extends SceneTree
## Headless tests for experience: the kill formula and its split, the level
## difference, the chest, the curve, the suggested monster level and the
## character sheet (docs/design/experience.md). Run with:
##   godot --headless --path . --script res://tests/test_xp.gd

const CONFIG: XpConfig = preload("res://data/xp_config.tres")
var RULES := StatRules.new()

var _failures: Array[String] = []


func _init() -> void:
	_test_baseline_numbers()
	_test_kill_pool_by_rank()
	_test_level_difference()
	_test_pool_is_split_between_the_party()
	_test_mode_multiplier()
	_test_chest_is_not_split()
	_test_curve()
	_test_add_xp_levels_up_and_caps()
	_test_suggested_monster_level()
	_test_character_sheet()
	_test_monster_level_sets_the_enemy_levels()
	_test_xp_bar()
	if _failures.is_empty():
		print("test_xp: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _kill(rank: StringName, enemy: int, player: int, party := 1, mode := 0, mini := false) -> int:
	return XpRules.kill_xp(CONFIG, XpRules.kill_pool(CONFIG, rank, enemy, mini), enemy, player, party, mode)


func _test_baseline_numbers() -> void:
	_check(CONFIG.rank_xp_per_level[&"grunt"] == 5 and CONFIG.rank_xp_per_level[&"boss"] == 250, "rank XP per level")
	_check(CONFIG.mini_boss_percent == 300, "a mini-boss gives 3 times")
	_check(Array(CONFIG.mode_percent) == [100, 150, 200], "modes give 100, 150, 200 percent")
	_check(CONFIG.xp_to_next_per_level == 900, "900 XP per level to the next")
	_check(Array(CONFIG.early_need_percent) == [50, 75], "the first two levels cost 50 and 75 percent")


func _test_kill_pool_by_rank() -> void:
	_check(XpRules.kill_pool(CONFIG, &"grunt", 10) == 50, "a level 10 grunt is worth 50")
	_check(XpRules.kill_pool(CONFIG, &"champion", 10) == 150, "a level 10 champion is worth 150")
	_check(XpRules.kill_pool(CONFIG, &"elite", 10) == 400, "a level 10 elite is worth 400")
	_check(XpRules.kill_pool(CONFIG, &"fighter", 10) == 600, "a level 10 fighter is worth 600")
	_check(XpRules.kill_pool(CONFIG, &"boss", 10) == 2500, "a level 10 boss is worth 2500")
	_check(XpRules.kill_pool(CONFIG, &"champion", 10, true) == 450, "a champion mini-boss gives 3 times")
	_check(XpRules.kill_pool(CONFIG, &"elite", 10, true) == 1200, "an elite mini-boss gives 3 times")
	_check(XpRules.kill_pool(CONFIG, &"unknown", 10) == 0, "an unknown rank gives nothing")
	_check(XpRules.kill_pool(CONFIG, &"grunt", 20) == 2 * XpRules.kill_pool(CONFIG, &"grunt", 10), "XP follows the enemy's level")


func _test_level_difference() -> void:
	_check(XpRules.difference_percent(CONFIG, 10, 10) == 100, "same level: 100%")
	_check(XpRules.difference_percent(CONFIG, 13, 10) == 130, "3 levels above: 130%")
	_check(XpRules.difference_percent(CONFIG, 10, 15) == 50, "5 levels below: 50%")
	_check(XpRules.difference_percent(CONFIG, 30, 1) == 150, "never above the max")
	_check(XpRules.difference_percent(CONFIG, 1, 30) == 25, "never below the min")
	_check(_kill(&"grunt", 10, 15) == 25, "level 15 killing level 10 grunts: 50% of 50")
	_check(_kill(&"grunt", 13, 10) == 84, "level 10 killing level 13 grunts: 130% of 65")


func _test_pool_is_split_between_the_party() -> void:
	# Ricardo's example: 100 base XP, 4 players, 25 each, then each one's own level difference.
	var pool := 100
	for party in [1, 2, 4]:
		_check(XpRules.kill_xp(CONFIG, pool, 10, 10, party) == 100 / party, "party of %d takes an even share" % party)
	_check(XpRules.kill_xp(CONFIG, pool, 10, 10, 4) == 25, "4 players: 25 each")
	_check(XpRules.kill_xp(CONFIG, pool, 10, 15, 4) == 12, "the higher-level player gets 25 x 50% (12)")
	_check(XpRules.kill_xp(CONFIG, pool, 10, 5, 4) == 37, "the lower-level player gets 25 x 150% (37)")
	_check(XpRules.kill_xp(CONFIG, pool, 10, 10, 0) == 100, "an empty party counts as one")


func _test_mode_multiplier() -> void:
	_check(_kill(&"elite", 10, 10, 1, 0) == 400, "Easy x1")
	_check(_kill(&"elite", 10, 10, 1, 1) == 600, "Medium x1.5")
	_check(_kill(&"elite", 10, 10, 1, 2) == 800, "Hardcore x2")
	_check(_kill(&"elite", 10, 10, 1, 9) == 800, "a mode past the last is the last")


func _test_chest_is_not_split() -> void:
	# 125 per monster level and dungeon level: level 10, dungeon 2 = 2500 on Easy.
	_check(XpRules.chest_xp(CONFIG, 10, 2, 10) == 2500, "a chest gives 125 x monster level x dungeon level")
	_check(XpRules.chest_xp(CONFIG, 10, 4, 10) == 2 * XpRules.chest_xp(CONFIG, 10, 2, 10), "a deeper dungeon gives more")
	_check(XpRules.chest_xp(CONFIG, 10, 2, 15) == 1250, "the chest also uses the player's level difference")
	_check(XpRules.chest_xp(CONFIG, 10, 2, 10, 2) == 5000, "Hardcore doubles the chest")
	_check(XpRules.chest_xp(CONFIG, 10, 1, 10) > 0, "every dungeon level has a chest worth something")


func _test_curve() -> void:
	_check(XpRules.xp_to_next(CONFIG, 1, 30) == 450, "level 1 to 2 takes 450, half of 900")
	_check(XpRules.xp_to_next(CONFIG, 2, 30) == 1350, "level 2 to 3 takes 1350, three quarters of 1800")
	_check(XpRules.xp_to_next(CONFIG, 3, 30) == 2700, "level 3 to 4 takes all of 2700")
	_check(XpRules.xp_to_next(CONFIG, 29, 30) == 26100, "level 29 to 30 takes 26100")
	_check(XpRules.xp_to_next(CONFIG, 30, 30) == 0, "nothing past the highest level")
	var total := 0
	for l in range(1, 30):
		total += XpRules.xp_to_next(CONFIG, l, 30)
	_check(total == 390600, "390,600 XP from level 1 to 30")


func _test_add_xp_levels_up_and_caps() -> void:
	_check(XpRules.add_xp(CONFIG, 1, 0, 449, 30) == [1, 449], "short of a level")
	_check(XpRules.add_xp(CONFIG, 1, 449, 1, 30) == [2, 0], "the level comes at exactly the cost")
	_check(XpRules.add_xp(CONFIG, 1, 0, 450 + 1350 + 50, 30) == [3, 50], "several levels at once keep the rest")
	_check(XpRules.add_xp(CONFIG, 30, 0, 99999, 30) == [30, 0], "XP is dropped at the highest level")
	_check(XpRules.add_xp(CONFIG, 29, 0, 26100 + 5000, 30) == [30, 0], "the surplus past level 30 is dropped")
	_check(XpRules.add_xp(CONFIG, 5, 10, -50, 30) == [5, 10], "XP never goes down")


func _test_suggested_monster_level() -> void:
	_check(XpRules.suggested_monster_level([10], 30) == 10, "alone: your level")
	_check(XpRules.suggested_monster_level([10, 20], 30) == 15, "the average")
	_check(XpRules.suggested_monster_level([10, 11], 30) == 11, "halves round up")
	_check(XpRules.suggested_monster_level([1, 1, 2, 2], 30) == 2, "1.5 rounds up")
	_check(XpRules.suggested_monster_level([1, 2, 2], 30) == 2, "5/3 rounds to 2")
	_check(XpRules.suggested_monster_level([30, 30], 30) == 30, "never above the highest level")
	_check(XpRules.suggested_monster_level([], 30) == 1, "nobody: level 1")


func _test_character_sheet() -> void:
	var c := CharacterSheet.new()
	_check(c.xp == 0 and c.level == 1, "a new character is level 1 with no XP")
	_check(c.gain_xp(250, RULES, CONFIG) == 0 and c.level == 1 and c.xp == 250, "XP builds up")
	_check(c.gain_xp(250, RULES, CONFIG) == 1 and c.level == 2 and c.xp == 50, "a level is gained")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.level == 2 and back.xp == 50, "XP is saved with the character")
	_check(CharacterSheet.from_dict({}).xp == 0, "older saves start with no XP")
	var sent := CharacterSheet.from_code(c.to_code(), RULES)
	_check(sent != null and sent.xp == 0, "the code sent online carries no XP")
	c.level = RULES.max_level
	c.xp = 0
	_check(c.gain_xp(5000, RULES, CONFIG) == 0 and c.xp == 0, "a level 30 character gains nothing")


func _test_monster_level_sets_the_enemy_levels() -> void:
	var theme: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
	for monster_level in [1, 10, 25]:
		var m := DungeonGenerator.generate(theme, 3, 7, 2, monster_level)
		_check(m.monster_level == monster_level, "the map keeps its monster level")
		for s in m.spawns:
			var offset := int(theme.rank_level_offset.get(s.rank, 0))
			_check(s.level == clampi(monster_level + offset, 1, theme.max_enemy_level),
				"enemy level = monster level + rank offset (level %d, %s)" % [monster_level, s.rank])
	var low := DungeonGenerator.generate(theme, 3, 7, 2, 1)
	var high := DungeonGenerator.generate(theme, 3, 7, 2, 20)
	_check(low.rooms.size() == high.rooms.size() and low.spawns.size() == high.spawns.size(),
		"the monster level doesn't change the layout or who appears")


func _test_xp_bar() -> void:
	var bar := XpBar.new()
	var sheet := CharacterSheet.new()
	sheet.xp = 100
	bar.show_sheet(sheet, RULES, CONFIG)
	_check(bar._level == 1 and bar._xp == 100 and bar._need == 450, "bar shows level, XP and need")
	bar.show_sheet(sheet, RULES, CONFIG, 400)
	_check(bar._level == 2 and bar._xp == 50 and bar._waiting == 1, "earned XP shows the next level waiting")
	_check(bar._gain == 400, "a gain pops up")
	bar.free()
