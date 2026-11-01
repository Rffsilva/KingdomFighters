extends SceneTree
## Headless tests for the loot summary every mode leaves for the courtyard: the RunLoot
## queue, and the courtyard showing it on arrival. Run with:
##   godot --headless --path . --script res://tests/test_run_loot.gd

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_run_loot.json"
const TEST_ACCOUNT := "user://test_run_loot_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_queue()
	_test_gate_rise()
	_test_courtyard.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_queue() -> void:
	RunLoot.pending.clear()
	RunLoot.push_none("Arena", 40, 120, 1, "You fell.")
	var loot := ChestLoot.new()
	loot.gold = 9
	RunLoot.push("Crypt", loot, {"stored": [], "sold": [], "gold": 9}, 300, 0)
	var got := RunLoot.take()
	_check(got.size() == 2 and got[0].source == "Arena" and got[1].source == "Crypt", "take hands the entries oldest first")
	_check(got[0].loot.gear.is_empty() and got[0].result.gold == 40 and got[0].xp == 120, "a run with no loot still tells its gold and XP")
	_check(RunLoot.pending.is_empty(), "...and empties the queue")


## The exit gate's portcullis rises from shut to open, easing out, and its low-poly parts exist.
func _test_gate_rise() -> void:
	var painter := preload("res://scripts/game/dungeon_painter.gd")
	_check(painter.gate_rise(0) == 0.0 and painter.gate_rise(painter.OPEN_TICKS) == 1.0, "the gate starts shut and ends open")
	_check(painter.gate_rise(-5) == 0.0 and painter.gate_rise(painter.OPEN_TICKS * 3) == 1.0, "...and stays within 0 and 1")
	_check(painter.gate_rise(painter.OPEN_TICKS / 2) > 0.5, "...rising fast first and easing out")
	for key in ["prop_exit_pillar", "prop_exit_lintel"]:
		_check(TerrainArt.texture(key) != null and TerrainArt.PROP_ANCHORS.has(key), key + " is a prop with an anchor")


func _test_courtyard() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 4
	roster.slots[0] = c
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Courtyard.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var plain = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(plain)
	_check(not plain.loot_summary.visible, "no summary when nothing was brought home")
	plain.queue_free()
	RunLoot.push_none("Survivor mode", 25, 80, 0, "You left the field.")
	var loot := ChestLoot.new()
	loot.gold = 5
	RunLoot.push("Crypt", loot, {"stored": [], "sold": [], "gold": 5}, 200, 0, "Cleared.")
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	_check(yard.loot_summary.visible, "the courtyard shows the loot summary on arrival")
	_check(yard._menu_up(), "...with the world waiting behind it")
	_check(RunLoot.pending.is_empty(), "...taking the waiting entries")
	yard.loot_summary.close()
	_check(yard.loot_summary.visible, "a second run's summary follows the first")
	yard.loot_summary.close()
	_check(not yard.loot_summary.visible and not yard._menu_up() and not yard.get_tree().paused, "closing the last one gives the world back")
	yard.queue_free()
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	Courtyard.account_path = AccountStore.SAVE_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	if _failures.is_empty():
		print("test_run_loot: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
