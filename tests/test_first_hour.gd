extends SceneTree
## Headless tests for the first-hour streamlining (group A): the courtyard's
## closed stops (StopReveal), the quick-start creator, the Gatekeeper's quick
## play (Go, Advanced, the last dungeon), the Combat options card asked once,
## the starter loadout check and the Level up chip.
##   godot --headless --path . --script res://tests/test_first_hour.gd

const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const DungeonGate := preload("res://scripts/game/dungeon_gate.gd")
const TEST_SAVE := "user://test_first_hour.json"
const TEST_ACCOUNT := "user://test_first_hour_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _sheet(level: int) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = level
	c.start_as(ARCHETYPES.archetypes[0])
	return c


func _run() -> void:
	_test_stop_reveal()
	_test_loadout()
	_test_ask_settings()
	await _test_creator()
	_test_gate()
	await _test_courtyard()
	if _failures.is_empty():
		print("test_first_hour: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _test_stop_reveal() -> void:
	var fresh := _sheet(1)
	var closed := StopReveal.closed_ids(fresh)
	for id in [&"blacksmith", &"kingdom_bank", &"online", &"duel_pit"]:
		_check(id in closed, "%s is closed to a new character" % id)
	for id in [&"helper", &"armory", &"trainer", &"wardrobe", &"gatekeeper", &"arena", &"stands"]:
		_check(StopReveal.is_open(id, fresh), "%s is open from the start" % id)
	_check(StopReveal.hint(&"blacksmith", fresh) != "", "a closed stop says how to open it")
	var quest := _sheet(1)
	quest.quests_done.append("crypt_1")
	_check(not StopReveal.is_open(&"blacksmith", quest), "the Crypt's first floor does not open the Celestial Blacksmith")
	quest.quests_done.append("first_attribute")
	_check(StopReveal.is_open(&"blacksmith", quest), "the first attribute opens the Celestial Blacksmith")
	_check(StopReveal.is_open(&"kingdom_bank", _sheet(3)), "level 3 opens the Kingdom Bank")
	_check(not StopReveal.is_open(&"blacksmith", _sheet(3)), "level 3 keeps the Celestial Blacksmith closed")
	_check(StopReveal.closed_ids(_sheet(StopReveal.OPEN_ALL_LEVEL)) == [&"marshal"], "an older save (level 5 or more) sees everything but the Marshal, who opens at level 10")
	_check(StopReveal.closed_ids(_sheet(1)).count(&"throne") == 0, "the great hall is open from level 1")
	_check(StopReveal.closed_ids(_sheet(Marshal.OPEN_LEVEL)).is_empty(), "and from the Marshal's level nothing is closed")
	_check(StopReveal.closed_ids(null).is_empty(), "no character, nothing closed")


func _test_loadout() -> void:
	var c := _sheet(1)
	_check(not LoadoutCheck.has_problem(c), "a fresh character has no problem (skills not picked yet)")
	var empty := _sheet(1)
	empty.weapons = [null, null]
	_check(LoadoutCheck.has_problem(empty), "no weapon in hand is a problem")
	_check(not LoadoutCheck.fixable(empty), "and not one the game fixes")
	var line := LoadoutCheck.report(empty)[0]
	_check(line.label == "Weapon" and not line.ok, "the Weapon line says so")
	# An empty Skill slot with a learned Skill waiting.
	var kit := _sheet(1)
	var shelf := ARCHETYPES.archetypes[0].starter_specials
	if shelf.size() >= 2:
		kit.specials.assign([shelf[0], shelf[1]])
		kit.skills_chosen = true
		kit.set_skills = [shelf[0], null, null, null]
		_check(LoadoutCheck.fixable(kit), "an empty slot with a learned Skill is fixable")
		_check(LoadoutCheck.fix(kit) >= 1 and kit.set_skills[1] == shelf[1], "Fix it for me fills the slot")
		_check(not LoadoutCheck.fixable(kit), "nothing left to fix")
	var pending := _sheet(3)
	pending.picked_level = 1
	_check(LoadoutCheck.has_problem(pending), "levels waiting at the Trainer are reported")
	_check(LoadoutCheck.summary(pending).contains("Level:"), "the summary names each line")


func _test_ask_settings() -> void:
	var saved := SavePaths.folder
	SavePaths.folder = "user://test_first_hour_saves"
	DirAccess.make_dir_recursive_absolute(SavePaths.folder)
	DirAccess.remove_absolute(SavePaths.folder + "/combat.cfg")
	AutoSettings._loaded_from = "?"
	_check(not AutoSettings.asked(), "the Combat options are not asked yet")
	AutoSettings.set_flags(AutoFlags.SURVIVOR)
	AutoSettings.mark_asked()
	_check(AutoSettings.asked() and AutoSettings.flags() == AutoFlags.SURVIVOR, "marking asked keeps the setting")
	AutoSettings.set_flags(AutoFlags.FULLY)
	_check(AutoSettings.asked(), "changing the setting keeps the asked mark")
	var card := CombatAskCard.new()
	root.add_child(card)
	DirAccess.remove_absolute(SavePaths.folder + "/combat.cfg")
	AutoSettings._loaded_from = "?"
	card.open()
	_check(card.is_open() and card.buttons.size() == 3, "the card shows the three presets")
	card.pick(AutoFlags.SURVIVOR)
	_check(not card.is_open() and AutoSettings.flags() == AutoFlags.SURVIVOR and AutoSettings.asked(), "a pick sets the preset and is asked once")
	DirAccess.remove_absolute(SavePaths.folder + "/combat.cfg")
	AutoSettings._loaded_from = "?"
	card.open()
	card.pick(-1)
	_check(AutoSettings.flags() == AutoFlags.MANUAL and AutoSettings.asked(), "closing the card keeps Manual and marks it asked")
	card.queue_free()
	DirAccess.remove_absolute(SavePaths.folder + "/combat.cfg")
	AutoSettings._loaded_from = "?"
	SavePaths.folder = saved


func _test_creator() -> void:
	var rules := StatRules.new()
	var quick := CharacterCreator.new()
	root.add_child(quick)
	quick.begin(null, "Fighter 1", rules, true)
	_check(quick.is_quick() and quick.steps == CharacterCreator.QUICK_STEPS, "the quick start has two steps")
	_check(quick.step == CharacterCreator.Step.ARCHETYPE, "it opens on the archetype")
	_check(quick.weapons[0] == quick.archetype.weapons[0], "the weapons are the archetype's own")
	quick.pick("sex", 1)
	_check(quick.look.sex == 1 and quick.look.face >= 0, "changing sex keeps a valid random look")
	var got := []
	quick.finished.connect(func(a, look, given): got.append([a, look, given]))
	quick.next()
	_check(quick.step == CharacterCreator.Step.NAME, "Next goes to the name")
	quick.finish()
	_check(got.size() == 1 and got[0][0] == quick.archetype, "Create finishes with the archetype")
	var quick2 := CharacterCreator.new()
	root.add_child(quick2)
	quick2.begin(null, "Fighter 1", rules, true)
	quick2.customize()
	_check(not quick2.is_quick() and quick2.steps == CharacterCreator.NEW_STEPS, "Customize opens the full steps")
	_check(quick2.step == CharacterCreator.Step.ARCHETYPE and quick2._tabs.size() == CharacterCreator.NEW_STEPS.size(), "on the same step, with all the tabs")
	var full := CharacterCreator.new()
	root.add_child(full)
	full.begin(null, "Fighter 2", rules)
	_check(full.steps == CharacterCreator.NEW_STEPS and not full.is_quick(), "later characters keep the six steps")
	for n in [quick, quick2, full]:
		n.queue_free()
	await process_frame


func _test_gate() -> void:
	var saved := SavePaths.folder
	SavePaths.folder = "user://test_first_hour_saves"
	DirAccess.make_dir_recursive_absolute(SavePaths.folder)
	DirAccess.remove_absolute(SavePaths.folder + "/gate.cfg")
	DungeonGate.last_theme = -1
	var gate: DungeonGate = DungeonGate.new()
	root.add_child(gate)
	gate.open([{"name": "Ivo", "level": 3}] as Array[Dictionary])
	_check(gate._start.text == "Go", "the start button says Go")
	_check(not gate.advanced and not gate._advanced_nodes[0].visible and not gate._advanced_nodes[2].visible,
		"Today's seed and Monster level are folded under Advanced")
	gate.set_advanced(true)
	_check(gate._advanced_nodes[0].visible and gate._advanced_nodes[2].visible, "Advanced shows them")
	gate.set_advanced(false)
	gate.pick_theme(1)
	gate._on_start()
	_check(DungeonGate.last_theme == 1, "the dungeon went down is remembered")
	var next: DungeonGate = DungeonGate.new()
	root.add_child(next)
	next.open([{"name": "Ivo", "level": 3}] as Array[Dictionary])
	_check(next.theme_index == 1, "the Gatekeeper opens on the last dungeon")
	DungeonGate.last_theme = -1
	var again: DungeonGate = DungeonGate.new()
	root.add_child(again)
	again.open([{"name": "Ivo", "level": 3}] as Array[Dictionary])
	_check(again.theme_index == 1, "it is remembered on the device, not only in the session")
	# The loadout line and its fix.
	var c := _sheet(1)
	var shelf := ARCHETYPES.archetypes[0].starter_specials
	var fixed := []
	var g2: DungeonGate = DungeonGate.new()
	root.add_child(g2)
	g2.sheet = c
	g2.loadout_fixed.connect(func(): fixed.append(1))
	if shelf.size() >= 2:
		c.specials.assign([shelf[0], shelf[1]])
		c.skills_chosen = true
		c.set_skills = [shelf[0], null, null, null]
	g2.open([{"name": "Ivo", "level": 1}] as Array[Dictionary])
	_check(g2._loadout.visible and g2._loadout.text.contains("Weapon: ok"), "the Gatekeeper shows the loadout")
	if shelf.size() >= 2:
		_check(g2._fix_button.visible, "an empty slot shows Fix it for me")
		g2.fix_loadout()
		_check(fixed.size() == 1 and not g2._fix_button.visible, "fixing saves and hides the button")
	for n in [gate, next, again, g2]:
		n.queue_free()
	DirAccess.remove_absolute(SavePaths.folder + "/gate.cfg")
	DungeonGate.last_theme = -1
	SavePaths.folder = saved


func _test_courtyard() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := _sheet(1)
	roster.slots[0] = c
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Courtyard.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	yard._physics_process(1.0 / 60.0)
	_check(yard.closed_reason(&"blacksmith") != "", "the Celestial Blacksmith shows a closed sign to a new character")
	_check(yard.closed_reason(&"armory") == "", "the Armory is open")
	yard.use_spot(&"blacksmith")
	_check(not yard.blacksmith.visible and yard.message.begins_with("Closed"), "Use on a closed stop only says why")
	yard.character.level = 4
	_check(yard.closed_reason(&"blacksmith") == "", "level 4 opens it")
	yard.character.level = 1
	# The tour passes the closed stops.
	yard.tour_index = 0
	for k in yard.TOUR.stops.size():
		yard.tour_index = k
		yard._skip_closed_stops()
		if yard.tour_index >= yard.TOUR.stops.size():
			continue
		var stop: TourStop = yard.TOUR.stops[yard.tour_index]
		_check(yard.closed_reason(stop.spot) == "", "the tour never lands on a closed stop (%s)" % stop.id)
	_check(yard.tour_closed_note().contains("CLOSED"), "the tour's last card tells a new character about the closed stops")
	yard.character.level = 30
	_check(StopReveal.closed_ids(yard.character).is_empty() == (yard.tour_closed_note() == ""), "and says nothing once all are open")
	yard.character.level = 1
	# The Level up chip.
	_check(not yard.level_up_waiting(), "no chip with nothing waiting")
	yard.character.level = 3
	yard.character.picked_level = 1
	yard.sim.fighters[0].pos = LAYOUT_SPAWN() * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(yard.level_up_waiting() and yard.trainer_button.visible, "levels waiting show the chip and the button")
	yard.go_to_trainer()
	yard._physics_process(1.0 / 60.0)
	_check(yard.spot.get("id", &"") == &"trainer", "the button puts the character at the Trainer")
	_check(not yard.level_up_waiting(), "the chip steps aside at the Trainer")
	# The Survive door: the loadout card opens when the game can fix something
	# (here a helm waiting in the Armory for a bare head), and never without.
	yard.character.picked_level = yard.character.level
	var helm: ArmorData = yard.character.armor[ArmorData.Slot.HELM]
	if helm != null:
		yard.character.armor[ArmorData.Slot.HELM] = null
		yard.character.owned.erase(helm)
		var account := AccountStore.load_saved(TEST_ACCOUNT)
		account.pieces.append(LootItem.from_instance(helm, yard.character.archetype))
		AccountStore.save(account, TEST_ACCOUNT)
		_check(yard._better_gear() == 1, "a helm in the Armory for a bare head is counted (%d)" % yard._better_gear())
		yard.use_spot(&"arena")
		_check(yard._card_kind == &"loadout" and yard.tour_card.is_open(), "the Survive door opens the loadout card")
		_check(yard._wear_better() == 1 and yard.character.armor[ArmorData.Slot.HELM] != null, "its fix wears the helm")
		_check(yard._better_gear() == 0 and not LoadoutCheck.fixable(yard.character, 0), "then nothing is left to fix")
		yard.tour_card.close()
		yard._card_kind = &"stop"
		yard._resume_after_card()
	# The Combat options card, asked once.
	Courtyard.ask_in_headless = true
	var saved := SavePaths.folder
	SavePaths.folder = "user://test_first_hour_saves"
	DirAccess.remove_absolute(SavePaths.folder + "/combat.cfg")
	AutoSettings._loaded_from = "?"
	yard.character.level = 1
	_check(not yard.combat_ask_due(), "not asked before the first fight")
	_check(yard.combat_ask_due(true), "asked after the first run")
	yard.character.quests_done.append("crypt_1")
	_check(yard.combat_ask_due(), "asked once the Crypt's first floor is done")
	yard._ask_combat_options()
	_check(yard.ask_card.is_open(), "the card opens")
	yard.ask_card.pick(AutoFlags.FULLY)
	_check(not yard.combat_ask_due(true), "and is never asked again")
	DirAccess.remove_absolute(SavePaths.folder + "/combat.cfg")
	AutoSettings._loaded_from = "?"
	SavePaths.folder = saved
	Courtyard.ask_in_headless = false
	yard.queue_free()
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	Courtyard.account_path = ""
	DirAccess.remove_absolute(TEST_SAVE)


func LAYOUT_SPAWN() -> Vector2i:
	return Courtyard.LAYOUT.spawn
