extends SceneTree
## Headless tests for the guidance group (2026-11-02, docs/design/guidance.md): the quest
## guide arrow's stops, the one line tips and the Hints switch, the plain sentence on
## every Skill and piece of gear, the Glossary parts the "?" buttons open, and the
## lesson a run's summary ends on. Run with:
##   godot --headless --path . --script res://tests/test_guidance.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Glossary := preload("res://scripts/game/glossary.gd")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TIPS_FILE := "user://test_guidance_tips.cfg"
const VIEW_FILE := "user://test_guidance_view.cfg"
const TEST_SAVE := "user://test_guidance.json"
const TEST_ACCOUNT := "user://test_guidance_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_quest_guide()
	_test_tips()
	_test_tracker()
	_test_plain_text()
	_test_help_topics()
	_test_tip_wrap()
	_test_coach()
	_test_run_loot()
	_test_courtyard.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _spot_ids() -> Array:
	var ids: Array = [QuestGuide.PEN]
	for s in LAYOUT.spots():
		ids.append(s.id)
	return ids


func _test_quest_guide() -> void:
	var ids := _spot_ids()
	for q in QuestBook.all():
		var spot := QuestGuide.spot_of(q)
		_check(spot != &"", "quest %s has a stop to point at" % q.id)
		_check(spot in ids, "quest %s points at a stop that exists (%s)" % [q.id, spot])
		_check(QuestGuide.NAMES.has(spot), "...and the Next line can name %s" % spot)
	var sheet := CharacterSheet.new()
	_check(QuestGuide.spot_for(sheet) == &"helper", "a new character is sent to the Helper")
	_check(QuestGuide.spot_for(null) == &"", "no character, no stop")
	_check(QuestGuide.next_text(&"armory") == "Next: the Armory", "the Next line names the stop")
	_check(QuestGuide.next_text(&"") == "", "...and is empty for none")
	for q in QuestBook.all():
		sheet.quests_done.append(q.id)
	_check(QuestGuide.spot_for(sheet) == &"", "with every quest done nothing is pointed at")


func _test_tips() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TIPS_FILE))
	Tips.save_path = TIPS_FILE
	Tips.allow_in_headless = true
	ViewSettings.set_hints(true, VIEW_FILE)
	Tips.load_again()
	_check(Tips.take(&"nonsense") == "", "an unknown tip says nothing")
	var first := Tips.take(&"low_stamina")
	_check(first != "", "a tip is told the first time")
	_check(Tips.take(&"low_stamina") == "", "...and never again")
	_check(Tips.is_shown(&"low_stamina"), "...it is remembered")
	Tips.load_again()
	_check(Tips.is_shown(&"low_stamina") and Tips.take(&"low_stamina") == "", "...also after a restart")
	ViewSettings.set_hints(false, VIEW_FILE)
	_check(Tips.take(&"skill_ready") == "" and not Tips.is_shown(&"skill_ready"), "Hints off tells nothing and spends nothing")
	_check(not Tips.take_legend_run(), "...and no legend")
	ViewSettings.set_hints(true, VIEW_FILE)
	_check(Tips.take(&"skill_ready") != "", "Hints on again tells it")
	Tips.reset()
	_check(Tips.shown_ids().is_empty() and Tips.take(&"low_stamina") != "", "reset tells every tip again")
	var runs := 0
	while Tips.take_legend_run() and runs < 10:
		runs += 1
	_check(runs == Tips.LEGEND_RUNS, "the button legend shows in the first %d runs" % Tips.LEGEND_RUNS)
	for id in Tips.TEXTS:
		_check(Tips.TEXTS[id] != "", "tip %s has words" % id)
	Tips.allow_in_headless = false
	_check(Tips.take(&"super_ready") == "", "a headless run never writes tips")
	Tips.allow_in_headless = true


func _fresh_sim() -> CombatSim:
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(PLAYER.duplicate(), Vector2i.ZERO, 0)
	return sim


func _test_tracker() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TIPS_FILE))
	Tips.load_again()
	ViewSettings.set_hints(true, VIEW_FILE)
	var sim := _fresh_sim()
	var tracker := TipTracker.new()
	var none: Array[Dictionary] = []
	tracker.observe(sim, 0, none)
	_check(tracker.text == "", "a tracker that is off says nothing")
	tracker.enabled = true
	sim.fighters[0].stamina_milli = 0
	for k in TipTracker.SETTLE_TICKS - 1:
		tracker.observe(sim, 0, none)
	_check(tracker.text == "", "low Stamina has to hold for a moment first")
	tracker.observe(sim, 0, none)
	_check(tracker.text == Tips.TEXTS[&"low_stamina"], "low Stamina is told")
	_check(tracker.ticks > 0, "...and stays on screen for a while")
	for k in 3 * (TipTracker.SHOW_TICKS + 1):
		tracker.observe(sim, 0, none)
	_check(tracker.text == "", "...then goes, and the next tip waited its turn")
	_check(Tips.is_shown(&"skill_ready"), "...a Skill that is ready was told after it")
	var parry: Array[Dictionary] = [{"type": "parry", "perfect": true, "target": 0, "attacker": 0}]
	tracker.observe(sim, 0, parry)
	_check(tracker.text == Tips.TEXTS[&"perfect_parry"], "a first Perfect parry is told")
	var other: Array[Dictionary] = [{"type": "parry", "perfect": true, "target": 5, "attacker": 0}]
	Tips.reset()
	tracker.text = ""
	tracker.observe(sim, 0, other)
	_check(tracker.text == "", "someone else's parry is not mine")
	tracker.show("x")
	_check(tracker.text == "x" and tracker.ticks == TipTracker.SHOW_TICKS, "show puts a line up")


func _skills_in(dir: String) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			var r := load(dir + f)
			if r is ActionData and (r.is_special or r.super_cost > 0 or r.is_gauge_move):
				out.append(r)
	return out


func _test_plain_text() -> void:
	var count := 0
	for dir in ["res://data/specials/", "res://data/supers/"]:
		for a in _skills_in(dir):
			count += 1
			var s := PlainText.skill(a)
			_check(s.length() > 8 and s.ends_with("."), "Skill %s has a plain sentence (%s)" % [a.id, s])
	_check(count > 100, "the check covered the Skills (%d)" % count)
	var heal := ActionData.new()
	heal.heal = 30
	heal.heal_radius = 200
	heal.cooldown_ticks = 1200
	_check(PlainText.skill(heal) == "Heals you and the allies near you. Comes back after 20 seconds.", "a party heal reads right: " + PlainText.skill(heal))
	var strike := ActionData.new()
	strike.damage = 10
	strike.area_radius = 100
	strike.cooldown_ticks = 720
	strike.hit_status = load("res://data/statuses/burning.tres") if ResourceLoader.exists("res://data/statuses/burning.tres") else null
	var words := PlainText.skill(strike)
	_check(words.begins_with("Hits everything around you") and words.ends_with("Comes back after 12 seconds."), "an area hit reads right: " + words)
	var ult := ActionData.new()
	ult.damage = 10
	ult.super_cost = 2
	_check(PlainText.skill(ult).ends_with("Costs 2 bars of the Super gauge."), "a gauge cost reads right")
	_check(PlainText.skill(null) == "", "no Skill, no sentence")
	var weapons := 0
	var armor := 0
	for w in DirAccess.get_directories_at("res://data/weapons/"):
		for f in DirAccess.get_files_at("res://data/weapons/%s/" % w):
			if f.ends_with(".tres"):
				var r := load("res://data/weapons/%s/%s" % [w, f])
				if r is WeaponData:
					weapons += 1
					_check(PlainText.gear(r).length() > 12, "weapon %s has a plain sentence" % r.id)
	for d in DirAccess.get_directories_at("res://data/armor/"):
		for f in DirAccess.get_files_at("res://data/armor/%s/" % d):
			if f.ends_with(".tres"):
				var r := load("res://data/armor/%s/%s" % [d, f])
				if r is ArmorData:
					armor += 1
					_check(PlainText.gear(r).length() > 12, "armor %s has a plain sentence" % r.id)
	_check(weapons > 20 and armor > 20, "the check covered the gear (%d weapons, %d pieces)" % [weapons, armor])
	_check(PlainText.under_name("Name\nbody", "Sentence.") == "Name\nSentence.\nbody", "the sentence goes under the name")
	_check(PlainText.under_name("Name", "") == "Name", "...unless it is empty")


func _test_help_topics() -> void:
	for id in Glossary.TOPICS:
		_check(Glossary.topic(id, CONFIG, Color.WHITE).length() > 40, "Glossary part %s has text" % id)
	_check(Glossary.topic(&"nonsense", CONFIG, Color.WHITE) == "", "an unknown part is empty")
	var battles := Glossary.topic(&"battles", CONFIG, Color.WHITE)
	var cfg := load("res://data/battles/battle_config.tres") as BattleConfig
	_check(Glossary.TOPICS.has(&"battles") and battles.contains("Marshal") and battles.contains("Fall back"), "the Battles part exists and names the Marshal and the orders")
	_check(battles.contains("Elite %d" % cfg.price_elite) and battles.contains(str(cfg.army_cap())) and battles.contains(str(cfg.spoils_of(1))), "its prices, army cap and spoils are read from BattleConfig")
	_check(Tips.TEXTS.has(&"siege_orders") and Tips.TEXTS[&"siege_orders"].contains("Order"), "a tip tells how to give orders")
	var tour := load("res://data/tutorial/kingdom_tour.tres") as KingdomTour
	_check(tour.stops.any(func(st): return st.id == &"marshal" and st.spot == &"marshal"), "the Kingdom tour has a card at the Marshal")
	var castle := Glossary.topic(&"castle", CONFIG, Color.WHITE)
	var castle_cfg := load("res://data/kingdom/castle_config.tres") as CastleConfig
	_check(castle.contains("throne") and castle.contains("Sworn fighters") and castle.contains("%d of each at level 1" % castle_cfg.storage_at(1)), "the Castle part names the stations and reads its numbers from CastleConfig")
	_check(castle.contains("Elite %d food" % castle_cfg.food_of(&"elite")), "...and the hiring food")
	_check(Tips.TEXTS.has(&"throne_door") and Tips.TEXTS[&"throne_door"].contains("great hall"), "a tip tells the keep's great hall is open")
	_check(tour.stops.any(func(st): return st.id == &"throne" and st.spot == &"throne"), "the Kingdom tour has a card at the throne")
	for page in [&"castle_table", &"roll_menu", &"throne_menu"]:
		var menu = load("res://scripts/game/%s.gd" % page).new()
		_check(menu.help_topic_name() == &"castle" and Glossary.TOPICS.has(&"castle"), "%s's ? opens the Castle part" % page)
		menu.free()
	for id in [&"attributes", &"skills", &"gear_levels", &"kingdom", &"dungeons", &"battles", &"castle"]:
		_check(Glossary.TOPICS.has(id), "the %s part exists for the menus' ? buttons" % id)
	for page in Screen.HELP_TOPICS:
		_check(Glossary.TOPICS.has(Screen.HELP_TOPICS[page]), "the Characters screen's page %s opens a real part" % page)
	# The "?" wears its part's picture, and its hover tip is a picture row (to-do sweep, 2026-11-12).
	var header := MenuHeader.new()
	root.add_child(header)
	for id in Glossary.TOPICS:
		header.help_topic = id
		_check(header._help_button.icon != null, "the ? for %s shows the part's picture" % id)
	var tip: Control = header._help_button._make_custom_tooltip("What this means: Buffs")
	_check(tip != null and tip.find_children("*", "TextureRect", true, false).size() == 1, "the ?'s tip is its picture and its words")
	tip.free()
	header.queue_free()


## A long tip wraps onto at most 3 rows that each fit the plate, and nothing is lost.
func _test_tip_wrap() -> void:
	var font := ThemeDB.fallback_font
	for id in Tips.TEXTS:
		var rows := TipTracker.wrap_rows(font, Tips.TEXTS[id], 17, 900.0)
		_check(rows.size() >= 1 and rows.size() <= 3, "tip %s fits 3 rows" % id)
		_check(" ".join(rows) == Tips.TEXTS[id], "tip %s loses no word when wrapped" % id)
		for r in rows:
			_check(font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x <= 900.0, "a row of tip %s fits the plate" % id)


func _test_coach() -> void:
	var c := RunCoach.new()
	c.enabled = true
	c.ticks = RunCoach.MIN_TICKS
	c.hits_taken = 4
	c.hits_while_acting = 0
	_check(c.lesson() == "", "nothing stands out, nothing is said")
	c.hits_taken = 1
	_check(c.lesson().begins_with("A clean run"), "few hits is praised")
	c.hits_taken = 12
	c.hits_while_acting = 9
	c.blocks = 3
	c.dashes = 2
	_check(c.lesson().contains("mid attack"), "hits taken mid swing are named")
	c.hits_while_acting = 2
	c.blocks = 0
	_check(c.lesson().contains("never blocked"), "no block is named")
	c.parries = 1
	c.dashes = 0
	_check(c.lesson().contains("never dashed"), "no dash is named")
	c.dashes = 1
	c.empty_stamina_ticks = c.ticks
	_check(c.lesson().contains("Stamina"), "an empty Stamina is named")
	c.empty_stamina_ticks = 0
	c.has_special = true
	_check(c.lesson().contains("Special"), "no Special used is named")
	c.has_super = true
	c.super_ready_ticks = RunCoach.READY_TICKS
	_check(c.lesson().contains("never used your Super"), "a Super never used comes first")
	c.ticks = RunCoach.MIN_TICKS - 1
	_check(c.lesson() == "", "a short run teaches nothing")
	c.ticks = RunCoach.MIN_TICKS
	c.enabled = false
	_check(c.lesson() == "", "a coach that is off teaches nothing")
	c.reset()
	_check(c.hits_taken == 0 and c.ticks == 0 and c.supers_used == 0, "reset forgets the run")
	# Fed by a sim: a hit on the followed fighter, then a dash.
	var sim := _fresh_sim()
	var run := RunCoach.new()
	run.enabled = true
	var hit: Array[Dictionary] = [{"type": "hit", "target": 0, "attacker": 0, "damage": 5}]
	run.observe(sim, 0, hit)
	var none: Array[Dictionary] = []
	run.observe(sim, 0, none)
	_check(run.hits_taken == 1 and run.ticks == 2, "the coach counts hits taken and ticks")
	var block: Array[Dictionary] = [{"type": "block", "target": 0, "attacker": 0}]
	run.observe(sim, 0, block)
	_check(run.blocks == 1, "...and blocks")


func _test_run_loot() -> void:
	RunLoot.pending.clear()
	RunLoot.push_none("Arena", 40, 120, 1, "You fell.", "Block more.")
	RunLoot.push_none("Arena", 0, 0, 0, "Left.")
	var got := RunLoot.take()
	_check(got[0].lesson == "Block more." and got[1].lesson == "", "a run's lesson rides with its summary")


## Versus ends its match on the lesson for a person playing the first side.
func _test_versus_lesson() -> void:
	ViewSettings.set_hints(true, VIEW_FILE)
	var versus = load("res://scenes/versus.tscn").instantiate()
	root.add_child(versus)
	await process_frame
	versus._start_fight()
	_check(versus.view.coach.enabled, "a Versus match keeps a lesson")
	versus.view.coach.ticks = RunCoach.MIN_TICKS
	versus.view.coach.hits_taken = 1
	versus.wins = [2, 0] as Array[int]
	versus.setup.controllers = [0] as Array[int]
	versus.setup.side_of = {0: 0}
	versus._open_menu()
	var human: bool = versus.setup.controller_on(0) != VersusSetup.NOBODY
	_check(versus._menu_lesson.visible == human, "the lesson shows when a person plays side 1")
	if human:
		_check(versus._menu_lesson.text.begins_with("Lesson for P1: A clean run"), "and is the coach's line")
	get_root().get_tree().paused = false
	versus.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VIEW_FILE))


func _test_courtyard() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 1
	roster.slots[0] = c
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Courtyard.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	ViewSettings.set_hints(true, VIEW_FILE)
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	_check(yard.guide_spot() == QuestGuide.spot_for(yard.character) and yard.guide_spot() != &"",
		"the courtyard points at the tracked quest's stop")
	_check(yard.spot_area(&"blacksmith") == LAYOUT.blacksmith.grow(LAYOUT.reach / 2), "a stop's ground is found by its id")
	_check(yard.spot_area(QuestGuide.PEN) == LAYOUT.pen and yard.spot_area(&"nowhere") == Rect2i(), "...the pen too, and nothing for a stranger")
	yard.character.level = 5
	yard.character.picked_level = 1
	_check(yard.guide_spot() == &"trainer", "levels waiting send the player to the Trainer")
	yard.character.level = 1
	yard.character.picked_level = -1
	ViewSettings.set_hints(false, VIEW_FILE)
	_check(yard.guide_spot() == &"", "Hints off hides the arrow")
	ViewSettings.set_hints(true, VIEW_FILE)
	yard.tour_active = true
	_check(yard.guide_spot() == &"", "the tour has its own arrow")
	yard.tour_active = false
	yard.queue_free()
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	Courtyard.account_path = AccountStore.SAVE_PATH
	for f in [TEST_SAVE, TEST_ACCOUNT, TIPS_FILE, VIEW_FILE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	await _test_versus_lesson()
	if _failures.is_empty():
		print("test_guidance: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
