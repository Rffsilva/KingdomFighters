extends SceneTree
## Headless tests for the dev playtest helpers (docs/dev-tools.md): level,
## XP, gold, jewels, gear by tier, open dungeons, refill and kill all. Run with:
##   godot --headless --path . --script res://tests/test_dev_tools.gd

var RULES := StatRules.new()
const XP: XpConfig = preload("res://data/xp_config.tres")
const SIM_CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_off_by_default()
	_test_levels_and_xp()
	_test_account()
	_test_dungeons()
	_test_fight()
	if _failures.is_empty():
		print("test_dev_tools: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_off_by_default() -> void:
	_check(not DevTools.enabled(), "the dev panel is off without --dev or ?dev=1")


func _test_levels_and_xp() -> void:
	var c := CharacterSheet.new()
	DevTools.set_level(c, 30, RULES)
	_check(c.level == 30 and c.xp == 0, "level 30 set")
	_check(c.levels_to_pick() == 29, "the new levels wait at the Trainer")
	DevTools.set_level(c, 99, RULES)
	_check(c.level == RULES.max_level, "level is capped")
	DevTools.set_level(c, 5, RULES)
	_check(c.levels_to_pick() == 4, "a lower level drops pending picks, kept by level")
	DevTools.set_level(c, 1, RULES)
	_check(c.level == 1 and c.levels_to_pick() == 0, "level 1")
	var gained := DevTools.add_xp(c, 10000, RULES, XP)
	_check(gained > 0 and c.level > 1, "XP raises the level")


func _test_account() -> void:
	var a := AccountChest.new()
	DevTools.grant_gold(a, 500)
	DevTools.grant_jewels(a, 3)
	_check(a.gold == 500 and a.jewels == [3, 3, 3, 3, 3], "gold and jewels")
	var n := DevTools.grant_gear(a, &"barbarian", 3)
	_check(n > 0 and a.pieces.size() == n, "tier 3 gear granted")
	var ok := true
	for p in a.pieces:
		ok = ok and p.tier() == 3 and p.rarity == 2
	_check(ok, "granted pieces are tier 3 Rare")
	_check(DevTools.grant_gear(a, &"nobody", 1) == 0, "unknown archetype grants nothing")


func _test_dungeons() -> void:
	var c := CharacterSheet.new()
	DevTools.open_dungeon(c, 2)
	_check(DungeonRun.dungeon_open(c, 2), "dungeon 3 is open")
	_check(DungeonRun.floor_open(c, 2, 3), "its last floor is open")
	_check(not DungeonRun.dungeon_open(c, 3), "the next dungeon stays shut")
	var d := CharacterSheet.new()
	_check(not DeepRules.unlocked(d), "a new character has no Deep")
	var rules := StatRules.new()
	_check(DevTools.open_deep(d, 4, rules) == 4 and DeepRules.unlocked(d) and DeepRules.open_depth(d) == 4, "the dev panel opens the Deep at a Depth")
	_check(DevTools.open_deep(d, 99, rules) == DeepRules.CONFIG.last_depth, "...up to the last built Depth")


func _test_fight() -> void:
	var sim := CombatSim.new(SIM_CONFIG)
	var me := BASE.duplicate()
	me.team = 1
	var foe := BASE.duplicate()
	foe.team = 2
	foe.refill_on_ko = false
	sim.add_fighter(me, Vector2i(0, 0), 0)
	sim.add_fighter(foe, Vector2i(80, 0), 4)
	sim.fighters[0].health_milli = 1000
	DevTools.refill(sim, 0)
	_check(sim.fighters[0].health_milli == sim.fighters[0].max_health() * 1000, "refill heals")
	_check(DevTools.kill_all(sim, 0) == 1, "kill all downs the enemy")
	_check(sim.fighters[1].status == FighterState.Status.KO and sim.fighters[0].health_milli > 0, "only the enemy is down")
