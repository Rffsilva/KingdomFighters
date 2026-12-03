extends SceneTree
## Headless tests for the tutorial: every step of every lesson has a demo
## that completes it (so no lesson is impossible, and a balance change that
## breaks one fails here), and the goals don't count the wrong thing.
## Run with:
##   godot --headless --script res://tests/test_tutorial.gd
## Add "-- trace LESSON_FILE STEP" to print the fighters tick by tick while
## playing that step's demo (for writing demo tracks).

const COURSE: TutorialCourse = preload("res://data/tutorial/course.tres")
## Ticks a demo gets past the end of its track to complete its step.
const DEMO_GRACE := 150

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3 and args[0] == "trace":
		_trace(args[1], int(args[2]))
		quit(0)
		return
	_run.call_deferred()


func _run() -> void:
	var tests: Array[Callable] = [
		test_every_step_has_a_working_demo,
		test_idle_player_completes_nothing,
		test_light_attacks_dont_count_for_a_heavy_goal,
		test_the_combat_options_step_fires_by_itself,
		test_a_light_combo_on_a_champion_is_not_a_combo,
		test_demo_tracks_parse,
		test_a_dodge_cancels_a_whiffed_attack_too,
		test_progress_is_saved_by_lesson_name,
		test_levels_split_the_course,
		test_one_level_alone,
		test_feedback_note,
		test_cards_name_real_buttons,
		test_first_fight_course,
		test_first_fight_comes_once,
		test_first_fight_skip,
	]
	for t in tests:
		_current = t.get_method()
		await t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _name(l: LessonData) -> String:
	return l.resource_path.get_file()


## Plays step `index` of `l` from a fresh lesson with its demo. Returns the
## tick it completed on, or -1.
func _play_demo(l: LessonData, index: int) -> int:
	var runner := TutorialRunner.new(l, index)
	var track := TutorialRunner.parse_track(l.steps[index].demo)
	var last := TutorialRunner.track_length(track) + DEMO_GRACE
	for t in last:
		var input: SimInput = track.get(runner.sim.tick, SimInput.new())
		if runner.step(input):
			return t
	return -1


func test_every_step_has_a_working_demo() -> void:
	for l in COURSE.lessons:
		_check(not l.steps.is_empty(), "%s has no steps" % _name(l))
		for k in l.steps.size():
			var s := l.steps[k]
			# The final test has no demo: it's the player's fight.
			if s.demo.is_empty():
				_check(s.goal == LessonStep.Goal.KO, "%s step %d has no demo" % [_name(l), k + 1])
				continue
			_check(_play_demo(l, k) >= 0, "%s step %d: its demo doesn't complete it" % [_name(l), k + 1])


func test_idle_player_completes_nothing() -> void:
	for l in COURSE.lessons:
		var runner := TutorialRunner.new(l)
		var s := l.steps[0]
		# The dodge charges start full, so "let them refill" alone would pass.
		if s.goal == LessonStep.Goal.DODGE_FULL or s.goal == LessonStep.Goal.HURT:
			continue
		var done := false
		for t in 600:
			if runner.step(SimInput.new()):
				done = true
				break
		_check(not done, "%s completes with no input" % _name(l))


func _lesson(file: String) -> LessonData:
	for l in COURSE.lessons:
		if _name(l) == file:
			return l
	_failures.append("%s: no lesson %s" % [_current, file])
	return null


func test_light_attacks_dont_count_for_a_heavy_goal() -> void:
	var l := _lesson("02_attacks.tres")
	if l == null:
		return
	var runner := TutorialRunner.new(l, 1)
	var track := TutorialRunner.parse_track(PackedStringArray(["10 light", "60 light", "110 light"]))
	for t in 200:
		_check(not runner.step(track.get(runner.sim.tick, SimInput.new())), "a light completed the heavy step")


## The Combat options step is played with the game firing the Combo, and every
## other step by hand even when the input asks for automation.
func test_the_combat_options_step_fires_by_itself() -> void:
	var l := _lesson("03_combo_chain.tres")
	if l == null:
		return
	var last := l.steps.size() - 1
	_check(l.steps[last].auto_flags == AutoFlags.COMBO, "the last combo chain step teaches the Combo option")
	var by_hand := TutorialRunner.new(l, last - 1)
	var input := SimInput.new()
	input.auto_flags = AutoFlags.ALL
	by_hand.step(input)
	_check(input.auto_flags == 0, "an ordinary step is played by hand")
	var auto := TutorialRunner.new(l, last)
	var done := false
	for t in 300:
		var idle := SimInput.new()
		idle.auto_flags = 0
		if auto.step(idle):
			done = true
			break
	_check(done, "idle, the game fires the Combo and completes the step")


func test_a_light_combo_on_a_champion_is_not_a_combo() -> void:
	var l := _lesson("26_poise.tres")
	if l == null:
		return
	var runner := TutorialRunner.new(l)
	var track := TutorialRunner.parse_track(PackedStringArray(["10 light", "50 light", "90 light"]))
	for t in 150:
		_check(not runner.step(track.get(runner.sim.tick, SimInput.new())), "a light chain made the Champion flinch")


func test_demo_tracks_parse() -> void:
	var track := TutorialRunner.parse_track(PackedStringArray(["5 light", "10-12 NE block", "12 sp2"]))
	_check(track[5].normal, "light pressed on 5")
	_check(track[10].unique, "block is the Unique button, pressed on 10")
	_check(track[12].move_dir == 7, "NE held on 12")
	_check(track[12].special_2, "sp2 pressed on 12")
	_check(TutorialRunner.track_length(track) == 12, "track length")


## Only a hit can be canceled into a dash: a heavy that whiffs, then a
## dodge once it's over, doesn't count.
## No flinch (2026-12-02): a dodge cancels any recovery, a whiffed heavy's too.
func test_a_dodge_cancels_a_whiffed_attack_too() -> void:
	var l := _lesson("02_attacks.tres").duplicate()
	l.opponent_pos = Vector2i(400, 0)
	var goal_step := LessonStep.new()
	goal_step.goal = LessonStep.Goal.START
	goal_step.roles.append(&"dodge")
	goal_step.from_roles.append_array([&"light", &"medium", &"heavy"])
	var steps: Array[LessonStep] = [goal_step]
	l.steps = steps
	var runner := TutorialRunner.new(l, 0)
	var track := TutorialRunner.parse_track(PackedStringArray(["10 heavy", "26 dodge W", "40 dodge W", "70 dodge W"]))
	var done := false
	for t in 200:
		done = runner.step(track.get(runner.sim.tick, SimInput.new())) or done
	_check(done, "a dodge out of a whiffed heavy's recovery counts")


## Adding a lesson renumbers the files after it: saved progress must still
## match, so lessons are saved by name without their number.
func test_progress_is_saved_by_lesson_name() -> void:
	var Tutorial := load("res://scripts/game/tutorial.gd")
	_check(Tutorial._strip_number("16_specials") == "specials", "number stripped")
	_check(Tutorial._strip_number("specials") == "specials", "name kept")
	_check(Tutorial._lesson_key(_lesson("18_specials.tres")) == "specials", "lesson key")
	var keys := {}
	for l in COURSE.lessons:
		keys[Tutorial._lesson_key(l)] = true
	_check(keys.size() == COURSE.lessons.size(), "every lesson has its own key")


## The course is the First fight, then More moves, then Advanced: the levels
## don't interleave, each has lessons, and the final test closes the last.
func test_levels_split_the_course() -> void:
	var seen := 0
	var previous := 0
	for l in COURSE.lessons:
		_check(l.level >= previous, "%s is out of level order" % l.title)
		previous = l.level
	for level in TutorialCourse.LEVEL_NAMES.size():
		var found := COURSE.indices_of(level)
		_check(not found.is_empty(), "level %d has lessons" % level)
		seen += found.size()
		_check(COURSE.first_of(level) == found[0] and COURSE.last_of(level) == found[-1], "level %d bounds" % level)
		_check(found[-1] - found[0] + 1 == found.size(), "level %d is contiguous" % level)
	_check(seen == COURSE.lessons.size(), "every lesson is in a level")
	_check(TutorialCourse.LEVEL_BLURBS.size() == TutorialCourse.LEVEL_NAMES.size(), "a blurb per level")
	_check(TutorialCourse.LEVEL_NEXT.size() == TutorialCourse.LEVEL_NAMES.size(), "a next line per level")
	_check(COURSE.lessons[-1].resource_path.ends_with("30_final.tres"), "the final test is last")


## Every {button} on a card is one of the player's real actions (the combat
## rework dropped a third Special and the weapon swap), and no card talks of
## weapon sets.
func test_cards_name_real_buttons() -> void:
	var actions := {"move": true}
	for entry in InputBindings.ACTIONS:
		actions[entry[0]] = true
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	for l in COURSE.lessons:
		for st in l.steps:
			for text in [st.intro, st.instruction]:
				for m in re.search_all(text):
					_check(actions.has(m.get_string(1)), "%s names a button that doesn't exist: %s" % [_name(l), m.get_string(0)])
				_check(not text.to_lower().contains("weapon set"), "%s mentions weapon sets" % _name(l))


## A feedback note is kept with the lesson and step it was written on.
const FEEDBACK := "user://tutorial_feedback.txt"


func test_feedback_note() -> void:
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FEEDBACK))
	var t = load("res://scenes/tutorial.tscn").instantiate()
	root.add_child(t)
	_check(t.first_unfinished() >= 0, "the whole course finds its first unfinished lesson")
	t.menu._on_feedback("the dodge is too fast")
	var text := FileAccess.get_file_as_string(FEEDBACK)
	_check(text.contains("the dodge is too fast") and text.contains("First fight, lesson 1"), "note kept with its lesson")
	t.menu._on_feedback("   ")
	_check(FileAccess.get_file_as_string(FEEDBACK).count("\n") == 1, "empty notes are dropped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FEEDBACK))
	root.remove_child(t)
	t.free()


## The Helper teaches one level on its own: the tutorial starts on that
## level's first unfinished lesson and can't leave it.
func test_one_level_alone() -> void:
	await process_frame
	var Tutorial := load("res://scripts/game/tutorial.gd")
	Tutorial.only_level = 1
	var t = load("res://scenes/tutorial.tscn").instantiate()
	root.add_child(t)
	_check(Tutorial.only_level == -1, "only_level is used once")
	_check(t.level_only == 1, "the level is kept")
	_check(t.lesson().level == 1, "starts inside More moves")
	t.start_lesson(0)
	_check(t.lesson().level == 1, "can't go before the level")
	t.start_lesson(COURSE.lessons.size() - 1)
	_check(t.lesson().level == 1, "can't go past the level")
	root.remove_child(t)
	t.free()
	var p: Vector2i = Tutorial.saved_level_progress(0)
	_check(p.y == COURSE.indices_of(0).size() and p.x <= p.y, "saved progress per level")


## Level 0 is the First fight: about 6 short lessons (the last is the roles card), each card at most two sentences,
## the long ones in level 1.
func test_first_fight_course() -> void:
	var first := COURSE.indices_of(0)
	_check(TutorialCourse.LEVEL_NAMES[0] == "First fight" and TutorialCourse.LEVEL_NAMES[1] == "More moves", "level names")
	_check(first.size() == 5, "five played lessons then the roles card: %d" % first.size())
	var steps := 0
	for k in first:
		var l := COURSE.lessons[k]
		for s in l.steps:
			steps += 1
			var sentences := 0
			for text in [s.intro, s.instruction]:
				sentences += text.count(". ") + (1 if text != "" else 0)
			_check(sentences <= 2, "%s: a card of more than two sentences" % _name(l))
			_check(not (s.intro + s.instruction).to_lower().contains("perfect"), "%s names a Perfect Block" % _name(l))
	_check(steps == 6, "six steps in all: %d" % steps)
	_check(_lesson("10_dodge.tres").opponent.telegraphs(), "the dodge lesson's opponent paints its attack")
	_check(_lesson("15_shield.tres").player.has_shield(), "the Block lesson is played with a shield")
	_check(_lesson("04_dodge_charges.tres").level == 1 and _lesson("03_combo_chain.tres").level == 1, "the long lessons are level 1")
	_check(TutorialCourse.ROLE_LINES.size() == 3, "a line per role")


## The First fight plays after the first character, once per device, and never for a finished level.
func test_first_fight_comes_once() -> void:
	var Tutorial := load("res://scripts/game/tutorial.gd")
	var Screen := load("res://scripts/game/characters_screen.gd")
	Tutorial.save_path = "user://test_tutorial.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.save_path))
	_check(not Tutorial.first_fight_due(false), "an older character never gets it")
	_check(Tutorial.first_fight_due(true), "the first character gets it")
	var opened: Array[String] = []
	var screen = Screen.new()
	screen.open_scene = func(path: String): opened.append(path)
	Screen.first_character_made = true
	screen._enter_courtyard(0)
	_check(opened == ["res://scenes/tutorial.tscn"], "the first character goes to the First fight: %s" % [opened])
	_check(Tutorial.first_fight and Tutorial.only_level == 0, "level 0 alone, as the first fight")
	Tutorial.first_fight = false
	Tutorial.only_level = -1
	Tutorial.first_fight = false
	Tutorial.only_level = -1
	Tutorial.mark_first_fight_offered()
	_check(not Tutorial.first_fight_due(true), "offered once per device")
	opened.clear()
	Screen.first_character_made = true
	screen._enter_courtyard(0)
	_check(opened == ["res://scenes/courtyard.tscn"], "the second time goes to the courtyard: %s" % [opened])
	Screen.first_character_made = false
	screen.free()
	# A finished level 0 is never offered.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.save_path))
	var cfg := ConfigFile.new()
	var keys := []
	for k in COURSE.indices_of(0):
		keys.append(Tutorial._lesson_key(COURSE.lessons[k]))
	cfg.set_value("tutorial", "completed", keys)
	cfg.save(Tutorial.save_path)
	_check(not Tutorial.first_fight_due(true), "a player who finished level 0 never gets it")
	_check(Tutorial.saved_level_progress(0) == Vector2i(5, 5), "quests count level 0's lessons")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.save_path))
	Tutorial.save_path = Tutorial.SAVE_PATH


## Skip on a first fight card leaves for the courtyard, not the Helper's spot.
func test_first_fight_skip() -> void:
	await process_frame
	var Tutorial := load("res://scripts/game/tutorial.gd")
	Tutorial.save_path = "user://test_tutorial.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.save_path))
	Tutorial.first_fight = true
	Tutorial.only_level = 0
	var t = load("res://scenes/tutorial.tscn").instantiate()
	root.add_child(t)
	_check(t._is_first_fight and t.level_only == 0, "the first fight is on")
	_check(t._card_skip.visible, "Skip is visible on the first card")
	var yard := load("res://scripts/game/courtyard.gd")
	yard.arrive_at = &""
	t.skip_first_fight()
	_check(yard.arrive_at != &"helper", "skipping does not send the player to the Helper")
	_check(not Tutorial.first_fight_due(true), "the offer is spent")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.save_path))
	Tutorial.save_path = Tutorial.SAVE_PATH
	await process_frame
	await process_frame


## Prints the fighters every tick while step `index` of the lesson in `file`
## plays its demo.
func _trace(file: String, index: int) -> void:
	var l := _lesson(file)
	var runner := TutorialRunner.new(l, index)
	var track := TutorialRunner.parse_track(l.steps[index].demo)
	for t in TutorialRunner.track_length(track) + DEMO_GRACE:
		var done := runner.step(track.get(runner.sim.tick, SimInput.new()))
		var line := "%3d" % (runner.sim.tick - 1)
		for f in runner.sim.fighters:
			var a := f.action.id if f.status == FighterState.Status.ACTION else &""
			line += "  | %s %s t%d pos%s hp%d cd%d sg%d combo%d" % [
				FighterState.Status.keys()[f.status], a, f.action_tick, f.pos / CombatSim.UNITS_PER_PX,
				f.health(), f.special_cd.size(), f.super_milli / 1000, f.combo_hits]
			if f.status_effect:
				line += " [%s]" % f.status_effect.id
		for e in runner.sim.events:
			line += "  {%s}" % ", ".join(e.keys().map(func(k): return "%s=%s" % [k, e[k]]))
		print(line)
		if done:
			print("STEP DONE")
			return
	print("NOT DONE (progress %d/%d)" % [runner.progress, runner.needed()])

