extends Node2D
## A dungeon run (Kingdom mode): the map the Gatekeeper's DungeonRun made,
## played in the combat sim by a DungeonRunner. The whole fight kit works.
## There are no doors: every room is open. Spikes hurt,
## and the gold the mini-bosses drop is shared by the party and kept if the
## dungeon is cleared (the chest room's monsters dead). Kills give XP (shared by the party, and
## kept whatever happens); once the dungeon is cleared, Use at the giant exit gate (or
## anywhere, or Leave the dungeon) walks out through it: the run's loot (gear, jewels,
## attributes and gold) goes to the Armory, the run gives XP of its own, and the courtyard shows
## the loot summary on arrival (RunLoot, ChestReveal). Esc opens the menu (Resume, Character, Settings,
## Leave the dungeon); after a clear or a defeat, Use goes back up to the gate
## hall, or to the Level up pages when the XP earned levels. The camera follows
## the character and scrolls both ways (ArenaView.scroll_vertical).
## Online co-op (the run has an `online` OnlineDescent): the party plays one
## game on rollback netcode, this player's fighter is `me`, the camera follows
## a teammate once this one is down, and going up puts the Online courtyard
## back with the same room (OnlineMode.resume). Chests, gold and XP are each
## player's own.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const ONLINE := "res://scenes/online.tscn"
const CHARACTERS := "res://scenes/characters.tscn"
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const ChestReveal := preload("res://scripts/game/chest_reveal.gd")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const CourtyardMenu := preload("res://scripts/game/courtyard_menu.gd")
const DungeonPainter := preload("res://scripts/game/dungeon_painter.gd")
const CourtyardScene := preload("res://scripts/game/courtyard.gd")
## Ticks one frame may play to catch up.
const MAX_CATCH_UP_TICKS := 2
const DEFAULT_CATCH_UP_TICKS := 8
const CAMERA_FOLLOW := 0.15
const MESSAGE_TICKS := 150
## Ticks after the end before Use leaves (the fight's last button mustn't).
const END_DELAY_TICKS := 90
## Ticks to wait for the server to open the chest before leaving without its answer.
const CHEST_WAIT_TICKS := 600
## The room the sand clock takes under the title (the minimap moves down by it in the Deep).
const SAND_ROOM := 32
## Where the characters are saved (tests use their own file).
static var roster_path := ""
static var account_path := ""

## Changes scene; tests swap it to stay on the dungeon.
var open_scene := func(path: String): get_tree().change_scene_to_file(path)

var run: DungeonRun
## This player's fighter (their place in the party).
var me := 0
var map: DungeonMap
var sim: CombatSim
var runner: DungeonRunner
var roster: CharacterRoster
var reveal: ChestReveal
## The account's chest and gold, saved when something is put in it.
var account: AccountChest
var view: ArenaView
var painter: DungeonPainter
var _emitters := AmbienceEmitters.new(5)
var bindings := InputBindings.new()
var touch: TouchControls
var menu: CourtyardMenu
var xp_bar: XpBar
var perf: PerfReadout
var character: CharacterSheet
var message := ""
var message_ticks := 0
## "", "cleared" or "fell".
var outcome := ""
var outcome_ticks := 0
## The gold the clear put in the account.
var banked := 0
## The XP already added to the character, the levels it gave, and what the
## chest gave (for the end screen).
var xp_banked := 0
## The same XP as the character is paid (with the Training yard), summed per payment, for what the end screens show.
var xp_paid := 0
## Online through the game server: it follows the party's game and pays the
## kills' XP, the gold and the chest into the account itself (DungeonReferee),
## so this scene saves nothing and asks the server to open the chest.
var server_pays := false
var _chest_asked := false
## Ticks the server has been asked for the chest without an answer.
var _chest_wait := 0
var _last_report := ""
var _kept_over := false
## Ticks between reports of the party game's kills to the server.
const REPORT_TICKS := 300
## Ticks between the games the party keeps for continuing (15 seconds, Proposed).
const CHECKPOINT_TICKS := 900
var levels_gained := 0
var chest_loot: ChestLoot
var chest_result := {}
var _summary_queued := false
## The Deep: what this clear wrote on the character (DeepRules.record), and whether the sand running out was told.
var deep_result := {}
var _sand_said := false
## The solo chest's loot, rolled and paid into the Armory the moment the dungeon is cleared (so
## closing the game can't lose it); the exit gate then only hands over the summary.
var _paid_loot: ChestLoot
var _paid_result := {}
## Ticks since the dungeon was won; its game is kept for the members who haven't opened their chest.
var _won_ticks := 0
const WON_CHECKPOINT_TICKS := 150
var minimap: DungeonMinimap
var _overlay := Node2D.new()
## The tracked quest, shown at the top.
var _quest := QuestTracker.new()
var _font: Font
var _title_font: Font


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	# A slow frame plays at most this many ticks to catch up. The engine's 8
	# makes a slow machine spend even longer on the next frame (a spiral that
	# starves input); fewer drop the lost time instead.
	Engine.max_physics_steps_per_frame = MAX_CATCH_UP_TICKS
	TouchControls.fit_screen(get_tree().root)
	get_tree().root.size_changed.connect(func(): TouchControls.fit_screen(get_tree().root))
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	_title_font = STYLE.title_font if STYLE.title_font else _font
	run = DungeonRun.current
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if run == null or character == null:
		_go_up.call_deferred()
		return
	SoundPlayer.music(_theme_track())
	SoundPlayer.ambience(SoundPlayer.bed_for(run.theme.id))
	view = ArenaView.new()
	view.zoom = ArenaView.CLOSE_ZOOM
	view.bindings = bindings
	view.tips.enabled = true
	view.tips.start_run()
	view.coach.enabled = true
	view.super_tally.enabled = true
	view.show_hitboxes = false
	view.plain_hud = true
	view.show_opponent = false
	view.scroll_vertical = true
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_overlay(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(_back)
	add_child(touch)
	# The party plays on behind the menu: an online descent never pauses.
	menu = CourtyardMenu.new(bindings, "Leave the dungeon", run.online == null)
	menu.over_skill_bar = true
	menu.info_provider = func(): return [sim, [sim.fighters[me]]]
	menu.sheet = character
	menu.closed.connect(_on_menu_closed)
	menu.leave_pressed.connect(_go_up)
	add_child(menu)
	reveal = ChestReveal.new()
	reveal.broken.connect(_go_up)
	reveal.closed.connect(_on_menu_closed)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	layer.add_child(reveal)
	xp_bar = XpBar.new()
	layer.add_child(xp_bar)
	perf = PerfReadout.new()
	layer.add_child(perf)
	account = AccountStore.load_saved(account_path)
	build()


## The sim, the runner and the view for the run.
func build() -> void:
	if run.online:
		me = run.online.side
		map = run.online.game.map
		sim = run.online.game.sim
		runner = run.online.game.runner
		view.hud_fighter = me
		touch.fighter = me
		run.online.link.ended.connect(_on_link_ended)
		server_pays = run.online.link.transport is WsHubTransport
		if server_pays:
			run.online.link.server_said.connect(_on_server_said)
	else:
		map = run.make_map()
		var config: SimConfig = CONFIG.duplicate()
		config.walls = map.wall_rects()
		config.arena_half_width = map.half_size_px().x
		config.arena_half_height = map.half_size_px().y
		sim = CombatSim.new(config, run.seed_value)
		sim.cache_stats = true
		var player := character.to_preset(CATALOG.presets, BASE)
		# A fallen character stays down: the run is over.
		player.refill_on_ko = false
		var index := sim.add_fighter(player, map.tile_to_px(map.start_tiles[0]), 2)
		var players: Array[int] = [index]
		runner = DungeonRunner.new(map, run.theme, sim, players)
		runner.mode = run.mode
		if not run.kept.is_empty():
			# Continue: the run kept on this device (a crash, a closed tab) goes on from where it was saved.
			if not DungeonSave.restore(run.kept, run, sim, runner):
				DungeonSave.clear()
				_say("The kept dungeon could not be read. A new one begins.")
			run.kept = {}
	minimap = DungeonMinimap.new(map)
	view.sim = sim
	view.bounds = Rect2i(map.origin_px(), map.size * map.tile_size)
	painter = DungeonPainter.new(map, STYLE, view, sim, run.theme.id, run.online != null)
	painter.runner = runner
	painter.party = run.online != null
	painter.own_seat = me if run.online else -1
	view.party_names.clear()
	if run.online:
		view.party_names.assign(run.online.seat_names)
	view.live_floor = painter.draw_floor
	view.props = painter.props()
	view.light_scene(painter.ambient(), painter.light_sources, painter.light_occluders)
	_setup_ambience()
	view.center_on(sim.fighters[me].pos)
	touch.sim = sim
	view.clear_popups()
	if run.is_deep():
		var curse := ""
		for id in runner.curses:
			curse += " Cursed: %s, %s." % [DeepRules.CONFIG.curse_name(id), DeepRules.CONFIG.curse_line(id).to_lower()]
		_say("The Deep, Depth %d: %s. %s on the sand.%s" % [run.depth, run.theme.name, DeepRules.clock_text(runner.clock_limit), curse])
	else:
		_say("%s, floor %d. Reach the exit gate." % [run.theme.name, maxi(run.floor_number(), 1)])


func _exit_tree() -> void:
	Engine.max_physics_steps_per_frame = DEFAULT_CATCH_UP_TICKS
	_save_super_tally()


## What the Super did this run, for its modifiers' quests (SuperTally).
## A Special or bigger that lands, or an area that bursts, knocks the wall torches near it (view only).
func _knock_torches(events: Array[Dictionary]) -> void:
	if painter.dressing == null:
		return
	for e in events:
		match e.get("type", ""):
			"hit":
				var target: FighterState = sim.fighters[e.target]
				painter.dressing.gust(Vector2(target.pos / CombatSim.UNITS_PER_PX),
					ImpactWeight.rung_of_event(sim, e), sim.tick)
			"burst":
				painter.dressing.gust(Vector2(e.pos / CombatSim.UNITS_PER_PX), ImpactWeight.RUNG_SPECIAL, sim.tick)


func _save_super_tally() -> void:
	if character != null and is_instance_valid(view) and roster != null and view.super_tally.save_into(character):
		roster.save()


## Small sounds of what is drawn: the torches crackle, the damp themes drip (AmbienceEmitters).
func _setup_ambience() -> void:
	if painter.dressing != null:
		for item in painter.dressing.wall_items:
			if item.prop.kind == &"torch":
				_emitters.add(Vector2(item.pos), &"amb_torch", 220, 1.0)
	if run.theme.id in [&"crypt", &"graveyard", &"troll_caverns"]:
		_emitters.add_anywhere(&"amb_drip", 480, 0.8)


func _physics_process(_delta: float) -> void:
	_quest.update(character, account)
	var started := Time.get_ticks_usec()
	_tick()
	if sim != null and not get_tree().paused:
		_emitters.play(Vector2(sim.fighters[me].pos / CombatSim.UNITS_PER_PX), sim.tick)
	if perf != null:
		perf.record(Time.get_ticks_usec() - started)


func _tick() -> void:
	if sim == null:
		return
	var state := bindings.poll()
	if _chest_asked:
		_chest_wait += 1
		if _chest_wait > CHEST_WAIT_TICKS:
			# No answer: the chest is marked taken, so leaving goes on (the server opens a forgotten chest as the player goes).
			_chest_asked = false
			_say("The gate did not answer. You can leave.")
	if reveal.visible and run.online == null:
		return
	if outcome != "":
		outcome_ticks += 1
		var use: bool = state.interact.pressed
		if use and outcome_ticks > END_DELAY_TICKS and _use_after_end():
			return
	if run.online:
		if not _online_tick(state):
			return
	else:
		runner.step()
		sim.step([bindings.sim_input(state)] as Array[SimInput])
		view.local_fighters = [me] as Array[int]
		view.on_step(sim.events)
		_note_mastery(sim.events)
		_knock_torches(sim.events)
		_keep_solo_run()
	minimap.explore(_player_tile())
	xp_bar.show_sheet(character, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), XP_CONFIG,
			character.xp_with_bonus(maxi(runner.xp_of(me) - xp_banked, 0), CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), KingdomDues.xp_tenths(account)))
	_read_events(runner.events)
	view.center_on(sim.fighters[_followed()].pos, CAMERA_FOLLOW)
	if message_ticks > 0:
		message_ticks -= 1
	if run.is_deep() and not _sand_said and runner.clock_out() and outcome == "":
		_sand_said = true
		SoundPlayer.sfx(&"cue_snuff")
		_say("The sand has run out. Clear the floor late: the chest still pays.")
	if outcome == "":
		if runner.finished:
			_finish("cleared")
		elif runner.failed:
			_finish("fell")
	_overlay.queue_redraw()


## The online tick: the room's link stays alive, the session plays the party's
## game. Returns whether the game advanced (a waiting game shows the same
## picture). A game that went out of step ends the run.
func _online_tick(state: Dictionary) -> bool:
	var online := run.online
	online.link.poll()
	if outcome == "lost":
		return true
	online.link.idle_tick()
	if not online.ready:
		# A newcomer waits for the party's game to reach them (on the owner's netcode its session asks for it here).
		online.step(0)
		if online.called_off:
			OnlineMode.notice = "That party's game could not be joined. Try again from the Gatekeeper."
			_go_up_online()
		_overlay.queue_redraw()
		return false
	# The party goes on behind a menu: the character just stands.
	var typed := 0 if reveal.visible or menu.is_open() else NetInput.pack(bindings.sim_input(state))
	var advanced := online.step(typed)
	if online.desynced() and outcome == "":
		_finish("lost")
	if advanced:
		view.local_fighters = [me] as Array[int]
		view.on_step(sim.events)
		_note_mastery(sim.events)
		_knock_torches(sim.events)
		if sim.tick % REPORT_TICKS == 0:
			_report_to_server()
		if runner.finished:
			_won_ticks += 1
		if server_pays and (sim.tick % CHECKPOINT_TICKS == 0 or _won_ticks == WON_CHECKPOINT_TICKS):
			_keep_for_continuing(online)
	# What a rollback's replay made that the first play of its frame didn't.
	var late := online.late_events()
	if not late.is_empty():
		view.play_late(late)
		_read_events(late)
		online.clear_late_events()
	return true


## The fighter the camera follows: this player's, or a teammate who still
## stands once this one is down.
func _followed() -> int:
	if sim.fighters[me].status != FighterState.Status.KO:
		return me
	for p in runner.seated_players():
		if sim.fighters[p].status != FighterState.Status.KO:
			return p
	return me


func _on_link_ended(reason: String) -> void:
	OnlineMode.notice = reason
	if outcome == "cleared" and runner != null and not runner.chest_opened[me]:
		OnlineMode.notice += " Your loot is safe: it waits for you at the Gatekeeper."

	get_tree().paused = false
	open_scene.call(ONLINE)


func _read_events(events: Array[Dictionary]) -> void:
	for e in events:
		match e.type:
			&"ambush":
				_say("An ambush!")
			&"fighter_wakes":
				_say(RaceFighters.name_card(e.fighter))
			&"roamer_spotted":
				_say("The roaming Race Fighter has seen you!")
			&"boss_wakes":
				SoundPlayer.music(SoundPlayer.boss_track(runner.boss_unit_id()))


## The dungeon's own track (a theme without one plays the battle track).
func _theme_track() -> StringName:
	return run.theme.id if run.theme.id in SoundPlayer.TRACKS else &"battle"


## Keeps the solo run on the device for Continue (`DungeonSave`). A fall, a clear and leaving delete it: the
## save is gone the moment the character is down, before the result shows, so it never undoes a death.
func _keep_solo_run() -> void:
	if run.online != null or run.return_zone != null:
		return
	if outcome != "" or runner.finished or runner.failed or sim.fighters[me].status == FighterState.Status.KO:
		DungeonSave.clear()
		return
	if sim.tick % DungeonSave.AUTOSAVE_TICKS == 0 and sim.tick > 0:
		DungeonSave.store(DungeonSave.pack(CharactersScreen.courtyard_slot, character.name, run, sim, runner))


func _finish(result: String) -> void:
	if run.online == null:
		DungeonSave.clear()
	outcome = result
	outcome_ticks = 0
	if result == "lost":
		view.banner = "The party's games went out of step"
		_say("The party's games went out of step. Leave the dungeon and try again.")
	elif result == "cleared":
		# A floor cleared for the Skill quests (a clean one when the player never fell).
		view.super_tally.floor_cleared()
		banked = sim.gold
		if not server_pays and run.record_clear(character):
			roster.save()
		if run.is_deep() and not server_pays:
			deep_result = DeepRules.record(character, run.depth, runner.cleared_in_time())
			if runner.cleared_in_time() and DeepRules.record_weekly(character, run.depth, run.seed_value, DeepRules.this_week(), runner.clear_ticks):
				_say("A new best time for this week's Depth: %s." % DeepRules.clock_text(runner.clear_ticks))
			roster.save()
		if banked > 0 and not server_pays:
			account.gold += banked
			AccountStore.save(account, account_path)
		_pay_chest_early()
		if runner.boss_unit_id() != &"":
			# The boss fell: silence, one toll, the family's call on this land's own instrument.
			SoundPlayer.fall(SoundScore.sting(SoundScore.land_of(_theme_track())))
		SoundPlayer.music(_theme_track())
		SoundPlayer.sfx(&"gate_open")
		if run.is_deep():
			view.banner = "Depth %d cleared%s" % [run.depth, "" if runner.cleared_in_time() else " late"]
			_say("Cleared %s! The exit gate stands at the far end of the room." % ("in time" if runner.cleared_in_time() else "late"))
		else:
			view.banner = "Dungeon cleared"
			_say("Cleared! The exit gate stands at the far end of the room.")
	else:
		view.banner = "You fell"
	_bank_xp()


## What Use does once the dungeon is over: at the exit gate it leaves through it
## (the loot summary waits in the courtyard), else it goes up the same way (`_go_up`).
## Returns whether it left.
func _use_after_end() -> bool:
	if outcome == "cleared" and not runner.chest_opened[me] and runner.at_chest(me):
		return _try_gate()
	return _go_up()


## Leaving through the gate: first the warning if the Armory is nearly full.
## Returns whether it left.
func _try_gate() -> bool:
	touch.release_all()
	if _paid_loot == null and account.is_nearly_full(CHEST_CONFIG):
		reveal.ask(account)
		return false
	return _go_up()


## Boss kills without `boss`'s unique so far (the Armory keeps the count).
func _unique_misses(boss: StringName) -> int:
	return int(account.unique_misses.get(boss, 0))


## A solo run pays its loot's gear into the Armory as soon as the dungeon is cleared (so
## closing the game can't lose it); the gate only hands over the summary.
func _pay_chest_early() -> void:
	if server_pays or _paid_loot != null:
		return
	_paid_loot = _roll_chest(runner.boss_room_cleared(), _unique_misses(runner.boss_unit_id()))
	_paid_result = account.receive(_paid_loot, CHEST_CONFIG)
	AccountStore.save(account, account_path)


## This player's chest, rolled from the run (the Deep adds its Depth's extras and the first clear's jewel).
func _roll_chest(boss_cleared: bool, misses: int, first_clear := false) -> ChestLoot:
	return ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, run.level, run.monster_level, runner.mode, character.archetype,
		run.seed_value, me, boss_cleared, character.fighter_stats(), run.theme.fighters_guarding(run.level),
		runner.boss_unit_id(), misses, [], {}, false, run.depth, first_clear or bool(deep_result.get("first", false)),
		PassiveEffects.dungeon_perks(KingdomDues.my_ranks(account), run.depth > 0))


## Leaving a cleared dungeon: the run's loot goes to the Armory (the pieces that don't fit are
## sold), its XP to the character, and the summary is queued for the courtyard
## (RunLoot). Online the server pays and answers (`_on_server_said`); returns whether the
## loot is settled (false while the server is asked).
func _pay_gate() -> bool:
	if server_pays:
		if not _chest_asked and runner.open_chest(me, true):
			# The server trusts this game: it is told the boss room and the chest's XP.
			_chest_asked = true
			_chest_wait = 0
			run.online.link.ask_server("CHEST|%d|%d|%s|%d|%d" % [1 if runner.boss_room_cleared() else 0, runner.chest_xp[me], runner.boss_unit_id(),
				1 if runner.cleared_in_time() else 0, runner.clear_ticks])
		return false
	if not runner.open_chest(me, true):
		return true
	if _paid_loot != null:
		chest_loot = _paid_loot
		chest_result = _paid_result
	else:
		chest_loot = _roll_chest(runner.boss_room_cleared(), _unique_misses(runner.boss_unit_id()))
		chest_result = account.receive(chest_loot, CHEST_CONFIG)
		AccountStore.save(account, account_path)
	roster.save()
	var levels := _bank_xp()
	RunLoot.push(_source_name(), chest_loot, chest_result, runner.xp_of(me), levels_gained, _summary_note(), _lesson())
	return true


## The server answered a gate request: what the run held (the loot is
## rolled again here from the same seed; the server says what was sold).
func _on_server_said(text: String) -> void:
	if not text.begins_with("CHEST|"):
		return
	_chest_asked = false
	_chest_wait = 0
	var answer: Variant = JSON.parse_string(text.substr(6))
	if not answer is Dictionary or answer.is_empty():
		_say("The gate won't open. Try again.")
		return
	if not runner.open_chest(me, true):
		runner.chest_opened[me] = true
		runner.chest_xp[me] = int(answer.xp)
	chest_loot = _roll_chest(bool(answer.boss), int(answer.get("misses", 0)), bool(answer.get("deep_first", false)))
	var sold: Array[LootItem] = []
	for k in answer.sold:
		if int(k) < chest_loot.gear.size():
			sold.append(chest_loot.gear[int(k)])
	chest_result = {"stored": [], "sold": sold, "gold": int(answer.gold)}
	xp_banked = maxi(xp_banked, runner.xp_of(me))
	levels_gained += int(answer.levels)
	if int(answer.levels) > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	RunLoot.push(_source_name(), chest_loot, chest_result, runner.xp_of(me), levels_gained, _summary_note(), _lesson())
	_go_up()


## The name the loot summary shows for this run.
func _source_name() -> String:
	return "The Deep, Depth %d" % run.depth if run.is_deep() else run.theme.name


## The one lesson of the run for the summary (RunCoach), "" with Hints off.
func _lesson() -> String:
	return view.coach.lesson() if ViewSettings.hints_enabled() else ""


## The line under the summary's tiles: how the run ended.
func _summary_note() -> String:
	_save_super_tally()
	var learned := view.super_tally.learned_note() if is_instance_valid(view) else ""
	return _run_note() + ("\n" + learned if learned != "" else "")


func _run_note() -> String:
	var floor_text := "%s, floor %d" % [run.theme.name, maxi(run.floor_number(), 1)]
	if run.is_deep():
		floor_text = "The Deep, Depth %d (%s)" % [run.depth, run.theme.name]
		if outcome == "cleared":
			var note := "%s cleared %s." % [floor_text, "in time" if runner.cleared_in_time() else "late"]
			if deep_result.get("opened", false):
				note += " Depth %d is open." % (run.depth + 1)
			elif not runner.cleared_in_time():
				note += " Late: nothing new opens."
			return note + " You left through the exit gate."
	match outcome:
		"cleared":
			return "%s cleared. You left through the exit gate." % floor_text
		"fell":
			return "%s: you fell. The loot is lost, the XP is kept." % floor_text
	return "%s: you left early. The loot is lost, the XP is kept." % floor_text


## Hands the server the game to keep, so a party that is cut off can continue
## it (one player sends it: the seated one in the lowest seat).
func _keep_for_continuing(online: OnlineDescent) -> void:
	var text := online.checkpoint_text()
	if text == "" or (text == "-" and _kept_over):
		return
	_kept_over = text == "-"
	online.link.ask_server("CKPT|" + text)


## Tells the server what this game made: the XP of its kills, the gold and
## whether the dungeon is cleared (it pays the difference to what it was told before).
func _report_to_server() -> void:
	if not server_pays:
		return
	var text := "REPORT|%d|%d|%d|%d|%d" % [runner.kill_xp[me], sim.gold if runner.finished else 0,
			1 if runner.finished else 0, 1 if runner.boss_room_cleared() else 0, 1 if runner.cleared_in_time() else 0]
	if text != _last_report:
		_last_report = text
		run.online.link.ask_server(text)


## Adds the XP earned since the last time to the character (kills first, the
## chest's later) and saves. Returns the levels it gave.
func _bank_xp() -> int:
	_save_super_tally()
	if server_pays:
		# The server pays what this game reports (kills here, the chest's on its request).
		xp_banked = maxi(xp_banked, runner.xp_of(me))
		xp_paid = character.xp_with_bonus(xp_banked, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), KingdomDues.xp_tenths(account))
		_report_to_server()
		return 0
	var fresh := runner.xp_of(me) - xp_banked
	if fresh <= 0:
		return 0
	xp_banked += fresh
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	xp_paid += character.xp_with_bonus(fresh, rules, KingdomDues.xp_tenths(account))
	var levels := character.gain_xp(fresh, rules, XP_CONFIG, KingdomDues.xp_tenths(account))
	levels_gained += levels
	if levels > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	roster.save()
	return levels


## Back up to the gate hall (levels the XP earned are picked at the Trainer). A cleared
## dungeon is left through the exit gate, wherever the player stands: its loot is settled
## first (online the server answers and this runs again).
func _go_up() -> bool:
	get_tree().paused = false
	if outcome == "cleared" and runner != null and not runner.chest_opened[me]:
		if _chest_asked:
			return false
		_say("You step through the exit gate.")
		touch.release_all()
		if not _pay_gate():
			return false
	elif runner != null:
		if run.online == null:
			# Leaving gives the run up: nothing is kept to continue.
			DungeonSave.clear()
		_bank_xp()
		if not _summary_queued and outcome != "cleared":
			_summary_queued = true
			RunLoot.push_none(_source_name(), 0, xp_paid, levels_gained, _summary_note(), _lesson())
	if run != null and run.online != null:
		_go_up_online()
		return true
	if run != null and run.return_zone != null and character != null:
		# Entered from the Open World's mouth: the way up leads back out, as a new outing in the same land.
		WorldRun.current = WorldRun.new(run.return_zone, DungeonRun.random_seed(), character.level)
		open_scene.call(WorldRun.SCENE)
		return true
	CourtyardScene.arrive_at = &"hall"
	open_scene.call(COURTYARD)
	return true


## Leaves the party's game and puts the Online courtyard back, in the same
## room, at the gate hall. The new levels wait to be picked in Kingdom mode.
func _go_up_online() -> void:
	var online := run.online
	if server_pays and VaultSync.service() != null:
		VaultSync.service().refresh()
	# The last player to walk out of an unfinished dungeon gives it up: it is not
	# kept as a live dungeon the Gatekeeper keeps offering (a cut connection is
	# still kept, that never comes through here). A won one waits for its chests.
	if server_pays and runner != null and not runner.finished and online.ready and online.present().size() <= 1:
		online.link.ask_server("CKPT|-")
	online.leave()
	online.link.leave_descent()
	online.link.release_listeners()
	var back: Dictionary = online.resume.duplicate()
	back.link = online.link
	OnlineMode.resume = back
	CourtyardScene.arrive_at = &"hall"
	open_scene.call(ONLINE)


## Weapon mastery (WeaponMastery): this player's weapon hits count toward
## their main hand family's next move; a new rank says so once.
func _note_mastery(events: Array[Dictionary]) -> void:
	if WeaponMastery.note_events(character, me, events) > 0:
		_say(WeaponMastery.rank_line(character))


func _say(text: String) -> void:
	message = text
	message_ticks = MESSAGE_TICKS


func _input(event: InputEvent) -> void:
	if reveal != null and reveal.visible:
		return
	if ((event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	if menu != null and not menu.is_open():
		touch.release_all()
		touch.visible = false
		menu.open()


func _on_menu_closed() -> void:
	bindings.poll()
	touch.visible = touch.wants_visible()


## The party's other players for the minimap, read from the sim (view only).
func _mates() -> Array:
	var out := []
	if not run.online:
		return out
	for slot in runner.players.size():
		var p: int = runner.players[slot]
		if p == me or not runner.seated[slot]:
			continue
		var f: FighterState = sim.fighters[p]
		out.append({"tile": _tile_of(f.pos), "seat": slot, "down": f.status == FighterState.Status.KO})
	return out


func _tile_of(pos: Vector2i) -> Vector2i:
	var px := Vector2i(pos / CombatSim.UNITS_PER_PX) - map.origin_px()
	return Vector2i(px.x / map.tile_size, px.y / map.tile_size)


## The tile the player stands on.
func _player_tile() -> Vector2i:
	var px := Vector2i(sim.fighters[me].pos / CombatSim.UNITS_PER_PX) - map.origin_px()
	return Vector2i(px.x / map.tile_size, px.y / map.tile_size)


func _draw_overlay() -> void:
	if sim == null:
		return
	if run.online and not run.online.ready:
		_bubble(Vector2(640, 380), "Joining the party...", STYLE.bone)
		return
	_quest.draw(_overlay, _font, STYLE, Vector2(340, 36), 1000.0 - maxf(340.0, UiTheme.hud_bars_end() + 12.0))
	var map_at := Vector2(1010, 84 + (SAND_ROOM if run.is_deep() else 0))
	minimap.draw(_overlay, map_at, _player_tile(), STYLE, _mates(), me if run.online else -1,
		view.hud_alpha(Rect2(map_at, minimap.size_px())))
	var title := "%s   Floor %d" % [run.theme.name, maxi(run.floor_number(), 1)]
	if run.is_deep():
		title = "The Deep   Depth %d" % run.depth
	_right_line(title, 40, 18, STYLE.grace)
	if run.is_deep():
		_draw_sand()
	_right_line("Monsters level %d   seed %d" % [run.monster_level, run.seed_value], 62, 14, Color(STYLE.bone, 0.75))
	if run.online:
		_draw_party_names()
		_draw_own_color()
	touch.interact_name = ""
	if outcome == "lost":
		touch.interact_name = "Leave"
		_bubble(Vector2(640, 380), "Press %s to go back up to the gate hall" % bindings.use_names(), STYLE.bone)
	elif outcome != "":
		var text := "Gold kept: %d" % banked if outcome == "cleared" else "Gold lost: %d" % sim.gold
		_bubble(Vector2(640, 380), text, STYLE.grace)
		var xp := "Experience: +%d" % xp_paid
		if levels_gained > 0:
			xp += "   Level up! Visit the Trainer"
		_bubble(Vector2(640, 424), xp, STYLE.grace_pale)
		if outcome_ticks > END_DELAY_TICKS:
			var prompt := "Press %s to go back up to the gate hall" % bindings.use_names()
			if character.has_pending():
				prompt = "Press %s to go back up, then visit the Trainer" % bindings.use_names()
			if outcome == "cleared" and not runner.chest_opened[me]:
				var own := "" if not run.online else " (the %s one)" % DungeonMinimap.mate_color_name(me).to_lower()
				prompt = "Press %s at the gate to leave with your loot" % bindings.use_names() if runner.at_chest(me) \
					else "Your gate%s is at the far end of the room" % own
			if prompt.begins_with("Press"):
				touch.interact_name = "Leave"
			_bubble(Vector2(640, 470), prompt, STYLE.bone)
	if message_ticks > 0:
		var alpha := clampf(message_ticks / 30.0, 0.0, 1.0)
		_bubble(Vector2(640, 250), message, Color(STYLE.grace, alpha), alpha)


## A line of the top right note at x 1010, at touch size on a phone (and moved
## left so it stays on screen).
func _right_line(text: String, y: float, size: int, color: Color) -> void:
	size = UiTheme.hud_text(size)
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_overlay.draw_string(_font, Vector2(minf(1010.0, 1272.0 - width), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## The Deep's sand clock: an hourglass whose top empties into its bottom, the time left and a bar, under the title.
## It turns red in the last minutes, and stays at 0:00 once the sand has run out (a late clear still pays).
func _draw_sand() -> void:
	var config := DeepRules.CONFIG
	var left := runner.clock_left()
	var out := runner.clock_out()
	var share := clampf(float(left) / float(maxi(runner.clock_limit, 1)), 0.0, 1.0)
	var warn := left <= config.clock_warn_ticks
	var color := STYLE.health if (warn or out) else STYLE.grace
	var at := Vector2(1010, 70)
	_overlay.draw_polyline(PackedVector2Array([at, at + Vector2(18, 0), at + Vector2(10, 11), at + Vector2(18, 22),
		at + Vector2(0, 22), at + Vector2(8, 11), at]), Color(STYLE.bone, 0.9), 2.0)
	if share > 0.0:
		var top := 1.0 + 9.5 * (1.0 - share)
		var half := 8.0 * (1.0 - top / 11.0)
		_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(9 - half, top), at + Vector2(9 + half, top),
			at + Vector2(9, 10.5)]), color)
	if share < 1.0:
		var pile := 9.0 * (1.0 - share)
		_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(9, 21 - pile), at + Vector2(9 + pile * 0.9, 21),
			at + Vector2(9 - pile * 0.9, 21)]), color)
	_overlay.draw_string(_font, at + Vector2(28, 18), DeepRules.clock_text(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
	var bar := Rect2(at + Vector2(80, 6), Vector2(120, 10))
	_overlay.draw_rect(bar, Color(STYLE.ink, 0.85))
	_overlay.draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), color)
	_overlay.draw_rect(bar, Color(STYLE.grace_dark, 0.9), false, 1.0)


func _bubble(center: Vector2, text: String, color: Color, alpha := 1.0) -> void:
	var size := 18
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(center - Vector2(width / 2.0 + 14, 22), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85 * alpha))
	_overlay.draw_rect(rect, Color(STYLE.grace_dark, alpha), false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## This player's seat color: a ring under their feet and a line in the corner,
## so they know which chest and which minimap dot are theirs.
func _draw_own_color() -> void:
	var color := DungeonMinimap.mate_color(STYLE, me)
	var feet := view.window_pos(sim.fighters[me].pos)
	_overlay.draw_set_transform(feet + Vector2(0, 6) * view.zoom, 0.0, Vector2(1.0, ArenaView.Y_SCALE) * view.zoom)
	_overlay.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 28, Color(color, 0.85), 3.0)
	_overlay.draw_set_transform(Vector2.ZERO)
	var text := "You are %s: your chest has a %s ring" % [DungeonMinimap.mate_color_name(me), DungeonMinimap.mate_color_name(me).to_lower()]
	_overlay.draw_rect(Rect2(Vector2(1010, 690), Vector2(14, 14)), STYLE.ink)
	_overlay.draw_rect(Rect2(Vector2(1012, 692), Vector2(10, 10)), color)
	_overlay.draw_string(_font, Vector2(1032, 703), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(STYLE.bone, 0.85))


## The party's names over their heads (this player's own is the HUD's).
func _draw_party_names() -> void:
	for k in runner.players.size():
		if k == me or not runner.seated[k]:
			continue
		var f := sim.fighters[k]
		var text: String = run.online.seat_names[k]
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var color := DungeonMinimap.mate_color(STYLE, k)
		var at := view.window_pos(f.pos) - Vector2((width + 14.0) / 2.0, 112.0 * view.zoom)
		_overlay.draw_rect(Rect2(at + Vector2(0, -11), Vector2(10, 10)), STYLE.ink)
		_overlay.draw_rect(Rect2(at + Vector2(1, -10), Vector2(8, 8)), color)
		var role_icon := PartyRole.icon(PartyRole.role_of(f.stats))
		if role_icon:
			_overlay.draw_texture_rect(role_icon, Rect2(at + Vector2(-16, -12), Vector2(14, 14)), false)
		at.x += 14.0
		_overlay.draw_string(_font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(STYLE.ink, 0.9))
		_overlay.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
