extends SceneTree
## Headless tests for the Character page of the Start menus (CharacterInfo),
## which holds what the fight HUD no longer shows. Run with:
##   godot --headless --path . --script res://tests/test_character_info.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator_colosseum_halberd.tres")

var _failures: Array[String] = []


func _init() -> void:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(GLADIATOR.duplicate(), Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	var text := CharacterInfo.text(sim, f)
	_check(text.contains("Weapons: Myrmidon Halberd"), "the weapons are listed: %s" % text)
	_check(text.contains("Armor %d" % f.stats.total_defense(sim.rules)), "Armor is listed")
	_check(text.contains("Health %d" % f.max_health()), "the maximums are listed")
	_check(text.contains("Combo hit 1 ") and text.contains("Stamina regen a second ") and text.contains("Carry capacity "),
		"damage per hit, regeneration and the rest are listed")
	# The page: Overview cards, then the Skills tab.
	var page := CharacterPage.new()
	root.add_child(page)
	var list: Array[FighterState] = [f]
	page.show_fighters(sim, list)
	_check(_texts(page).has("Vitals") and _texts(page).has("Main hand"), "the Overview has its cards and gear")
	page.show_tab(1)
	_check(_texts(page).has("Specials") or _texts(page).has("Ultimate"), "the Skills tab lists the Skills")
	_check(_texts(page).has(f.stats.ultimate_of().display_name), "the Ultimate is named")
	page.show_tab(2)
	_check(_texts(page).has("Vitals"), "tabs wrap around")
	if _failures.is_empty():
		print("test_character_info: all passed")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _texts(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for c in n.get_children():
		if c is Label and not c.is_queued_for_deletion():
			out.append(c.text)
		elif c is Button and not c.is_queued_for_deletion():
			out.append(c.text)
		if not c.is_queued_for_deletion():
			out.append_array(_texts(c))
	return out
