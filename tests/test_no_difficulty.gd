extends SceneTree
## No payout changed when difficulties were deleted (2026-12-03). The expected strings were captured from the old
## roller (difficulty 0 for dungeons, the Deep and the Open World; difficulty 1, "Medium", for Survivor mode and
## Battles) before the code changed: a dungeon chest equals the old Easy chest for a seed, and a Survivor run's and a
## Battle's chest equal the old Medium one, now the modes' own bonuses (SurvivorConfig and BattleConfig).
##   godot --headless --path . --script res://tests/test_no_difficulty.gd

const CHESTS: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const XP: XpConfig = preload("res://data/xp_config.tres")
const SURVIVORS: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const BATTLES: BattleConfig = preload("res://data/battles/battle_config.tres")

## Old Easy, by seed (captured again 2026-12-03 when the retired Concussion attribute left the roll table:
## same items, rarities, jewels and gold, only the rolled attribute ids moved).
const EASY := {
	3: 'gear=["bloodbear_pelt.tres/2/[129, 42]", "clawband_maul.tres/0/[]", "gloves.tres/0/[]", "bloodbear_pelt.tres/1/[120]", "bloodbear_greaves.tres/1/[44]", "breeches.tres/0/[]"] jewels=[1, 3, 0, 0, 0] gold=900',
	17: 'gear=["bloodbear_greaves.tres/0/[]", "iron_lotus_fists.tres/1/[97]", "bloodbear_greaves.tres/0/[]", "squire_chest.tres/1/[43]", "clawband_hammer.tres/1/[75]", "horned_helm.tres/0/[]"] jewels=[3, 1, 0, 0, 0] gold=900',
}
## Old Medium, by seed.
const MEDIUM := {
	3: 'gear=["bloodbear_pelt.tres/2/[129, 42]", "clawband_maul.tres/0/[]", "gloves.tres/0/[]", "bloodbear_pelt.tres/0/[]", "bloodbear_greaves.tres/1/[30]", "archmage_wand.tres/1/[6]", "mossweave_leggings.tres/2/[42, 33]"] jewels=[3, 2, 0, 0, 0] gold=1350',
	17: 'gear=["bloodbear_greaves.tres/0/[]", "iron_lotus_fists.tres/1/[97]", "bloodbear_greaves.tres/0/[]", "squire_chest.tres/1/[43]", "clawband_hammer.tres/1/[75]", "horned_helm.tres/1/[42]", "falconer_knives.tres/2/[18, 98]"] jewels=[3, 1, 0, 1, 0] gold=1350',
}

var _failures: Array[String] = []


func _init() -> void:
	_test_dungeon_chest_is_the_old_easy()
	_test_survivor_chest_is_the_old_medium()
	_test_battle_chest_is_the_old_medium()
	_test_xp()
	if _failures.is_empty():
		print("test_no_difficulty: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _sig(l: ChestLoot) -> String:
	var ids := []
	for g in l.gear:
		ids.append(str(g.item.resource_path.get_file()) + "/" + str(g.rarity) + "/" + str(g.attributes))
	return "gear=%s jewels=%s gold=%d" % [ids, l.jewels, l.gold]


func _roll(seed_value: int, bonus := {}) -> ChestLoot:
	return ChestRoller.roll(CHESTS, POOL, 3, 12, &"barbarian", seed_value, 0, true, null, 1, &"", 0, [], {}, false, 0, false, {}, bonus)


func _test_dungeon_chest_is_the_old_easy() -> void:
	for s in EASY:
		_check(_sig(_roll(s)) == EASY[s], "seed %d: a dungeon chest is the old Easy chest" % s)


func _test_survivor_chest_is_the_old_medium() -> void:
	_check(SURVIVORS.chest_bonus() == {"gear_rolls": 1, "jewel_rolls": 1, "gold_percent": 150}, "Survivor's own bonus: +1 gear, +1 jewel, 150% gold")
	for s in MEDIUM:
		_check(_sig(_roll(s, SURVIVORS.chest_bonus())) == MEDIUM[s], "seed %d: a Survivor chest is the old Medium chest" % s)


func _test_battle_chest_is_the_old_medium() -> void:
	_check(BATTLES.chest_bonus() == {"gear_rolls": 1, "jewel_rolls": 1, "gold_percent": 150}, "a Battle's own bonus: +1 gear, +1 jewel, 150% gold")
	for s in MEDIUM:
		_check(_sig(_roll(s, BATTLES.chest_bonus())) == MEDIUM[s], "seed %d: a Battle chest is the old Medium chest" % s)


func _test_xp() -> void:
	_check(XpRules.kill_xp(XP, 1000, 10, 8, 1) == 1200 and XpRules.chest_xp(XP, 12, 3, 9) == 5850, "a dungeon's XP is the old Easy XP")
	_check(XpRules.kill_xp(XP, 1000, 10, 8, 1, SURVIVORS.kill_xp_bonus_percent) == 1800
			and XpRules.chest_xp(XP, 12, 3, 9, SURVIVORS.kill_xp_bonus_percent) == 8775, "Survivor's XP is the old Medium XP")
	_check(XpRules.kill_xp(XP, 1000, 10, 8, 1, BATTLES.kill_xp_bonus_percent) == 1800
			and XpRules.chest_xp(XP, 12, 3, 9, BATTLES.kill_xp_bonus_percent) == 8775, "a Battle's XP is the old Medium XP")
