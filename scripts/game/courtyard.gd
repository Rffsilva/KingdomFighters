extends Node2D
## Kingdom mode: the character walks around their castle's courtyard. Out
## here only walking works (the fight kit is put away); standing at a door
## or the Armory and pressing Use picks it: the Arena (waves of soldiers), the
## Dungeon door (stairs down to the gate hall, in the Gates quarter: the staging
## area, where the Gatekeeper's lectern opens the descent, dungeon_gate.gd),
## the Armory (its menu, gear_chest.gd) and the Celestial Blacksmith's (celestial_blacksmith.gd). Inside
## the training pen's fence the whole fight kit works, against a training
## dummy. The castle is wider than the screen: the camera follows the
## character, and the dueling ground lies in the Friends' yard (Online mode: two
## players stand on its marks and fight, see online_courtyard.gd). The
## courtyard runs on the combat sim (its walls and fences are
## SimConfig.walls), so walking and the pen feel exactly like a fight.
## Esc (or the gamepad's Start, or the touch Menu button) opens the menu
## (courtyard_menu.gd): Resume, Character, Settings and Back to Kingdom.

const ChestReveal := preload("res://scripts/game/chest_reveal.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const KINGDOM := "res://scenes/characters.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CourtyardPainter := preload("res://scripts/game/courtyard_painter.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const SkillStand := preload("res://scripts/game/skill_stand.gd")
const Blacksmith := preload("res://scripts/game/celestial_blacksmith.gd")
const KingdomBank := preload("res://scripts/game/kingdom_bank.gd")
const DungeonGate := preload("res://scripts/game/dungeon_gate.gd")
const DUNGEON := "res://scenes/dungeon.tscn"
## The Survive door (the Arena door until 2026-11-01): a Survivor mode run
## (docs/design/survivors.md).
const SURVIVORS := "res://scenes/survivors.tscn"
const BATTLE_SCENE := "res://scenes/battle.tscn"
const DUEL_PIT := "res://scenes/duel_pit.tscn"
const ONLINE_SCENE := "res://scenes/online.tscn"
## The courtyard's walking speed Increase (2026-10-29: +25% on a fight speed of 260 px/s = 325; was +50% on 173). A courtyard
## number: fights, duels and the pen keep the sim's speed.
const WALK_SPEED_INCREASE_PERCENT := 25
const CHARACTERS := "res://scenes/characters.tscn"
const YARD_PLACES := {&"online": "Online yard", &"arena": "Survive yard", &"duel_pit": "Tiltyard",
	&"dungeon": "Gate hall"}
const CourtyardMenu := preload("res://scripts/game/courtyard_menu.gd")
const ThroneMenu := preload("res://scripts/game/throne_menu.gd")
const CastleTable := preload("res://scripts/game/castle_table.gd")
const RollMenu := preload("res://scripts/game/roll_menu.gd")
const GreatTree := preload("res://scripts/game/great_tree.gd")
const RealmMap := preload("res://scripts/game/realm_map.gd")
const TOUR: KingdomTour = preload("res://data/tutorial/kingdom_tour.tres")
## How much of the way the camera goes to the character each tick.
## Where the minimap's corner sits on the overlay.
const MINIMAP_AT := Vector2(1010, 84)
## The minimap fades to this while a fighter (the player, the pen's dummy, a
## friend) stands under it, so it never hides them (review 2026-11-06).
const MINIMAP_FADED := 0.3
## A dark band behind the quest note and the "Next:" line, so they read as HUD
## over the courtyard's own signs (review 2026-11-06).
const QUEST_BAND := Rect2(330, 14, 650, 0)
const QUEST_BAND_ALPHA := 0.55
const QUEST_LINE_STEP := 22.0
const CAMERA_FOLLOW := 0.15
## What the shut Open World gate says (2026-11-04: the mode is coming).
const OPEN_WORLD_SHUT := "The road beyond the Open World gate opens soon."
## Ticks a message (e.g. "Use the door") stays on screen.
const MESSAGE_TICKS := 150
## Ticks between looks at the quests (10 seconds).
const QUEST_CHECK_TICKS := 600
## How long the guide arrow's stop is kept before the quest chain is read again (ticks).
const GUIDE_CHECK_TICKS := 30
## Ticks after the chest closes before Use works again (the button that
## closed it mustn't open it again).
const USE_COOLDOWN_TICKS := 15
## Where the characters are saved (tests use their own file).
## "" is the saves in use (SavePaths); tests point these at files of their own.
static var roster_path := ""
static var account_path := ""
## Where the character appears when the courtyard opens (&"" = the spawn
## point, &"hall" = the gate hall, back from a dungeon). Used once.
static var arrive_at := &""
## The Online Kingdom the courtyard is in ("" = the device's own), read on entering (the castle's stations and the
## Kingdom perks read it through KingdomDues).
static var castle_kingdom := ""
## The realm map's desk (the object the screen talks to: realm(), config(), keep_level(), refresh(), collect(),
## begin_attack(), settle_attack()). Tests hand one over before _ready; otherwise RealmDesk.current() is used.
static var realm_desk = null
## Where the character (pixels) stood when it left the courtyard for an NPC's
## own screen (the Wardrobe, the Trainer, the Helper's lessons): it comes back
## to that very spot, not to the NPC's spawn point or the gate. Used once.
static var return_from := Vector2i.ZERO
## The names in `arrive_at` that the saved spot overrides (the NPC screens);
## a door or a gate keeps its own arrival.
## The Helper's hum (SoundScore.LULLABY): how far it carries (pixels) and how loud it is beside the Helper.
const LULLABY_PX := 460.0
const LULLABY_GAIN := 0.8
const RETURN_SPOT_AT: Array[StringName] = [&"", &"trainer", &"wardrobe", &"helper"]

var sim: CombatSim
var xp_bar: XpBar
## The Online Kingdom's level as the server last answered (0 until it has).
var _remote_level := 0
var _kingdom_tick := 0
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
var character: CharacterSheet
var painter: CourtyardPainter
## The spot the character stands at (see CourtyardLayout.spots), or {}.
var spot := {}
var in_pen := false
## The Training pen page's settings (null where the courtyard has no such page).
var pen_options: PenOptions = PenOptions.new()
var message := ""
var message_ticks := 0
## What the top left calls the place.
var place := "Castle courtyard"
var roster: CharacterRoster
var chest: GearChest
## The Skill book stand's screen (skill_stand.gd): every Skill, its quests and its trees.
var book_stand: SkillStand
## The loot summary a run leaves on arrival (RunLoot), and what is still to show.
var loot_summary: Control
var _loot_queue: Array[Dictionary] = []
var blacksmith: Blacksmith
var helper: Helper
var weapon_master: WeaponMaster
## Small sounds of what is drawn: the forge.
var _emitters := AmbienceEmitters.new(11)
## The Skill book's new-entry count last heard, so a Skill learned plays its sound once.
var _book_new_heard := 0
var timeline: TimelineManager
var gambler: Gambler
var marshal: Marshal
## The great hall's stations' menus (the throne room's, folded into the courtyard) and the realm map's.
var throne_menu
var table_menu
var roll_menu
var tree_menu
var map_menu
## Points the Kingdom's tree has waiting, as last read (_read_hall).
var _tree_points := 0
var world_gate: WorldGate
var tour_card: TourCard
## "Take me to the Trainer", shown while levels wait (mouse and touch).
var trainer_button: Button
## Trades step 1: the work yards' desk, the hands-on work and the "leave a hand" button (bundle B; WorkMode).
var trade_desk
var work: WorkMode
var shift_button: Button
var _work_swing := false
## Trades step 2: the button that picks the next pot's dish (Special 1 or a tap), and the clock of the hall's table refresh.
var dish_button: Button
var _cook_tick := 0
var _cook_net := 0
var _work_anchor := Vector2i.ZERO
## A loot summary showed a piece better than the worn one: the tip is told
## once the summary closes.
var _better_tip_due := false
## The Combat options card, asked once after the first run (CombatAskCard).
var ask_card: CombatAskCard
## Tests turn this on to see the card on a headless run.
static var ask_in_headless := false
var quest_log: QuestLog
## The current quest as the top bar shows it, and the ticks to the next check.
var minimap: CourtyardMinimap
var _quest_title := ""
var _quest_lines := ""
## The closest Skill quest (SkillQuests.tracker_line), under the tracked quest.
var _skill_line := ""
var _quest_ticks := 0
var _quest_stop_of: CharacterSheet
var _quest_stop_now := &""
var _quest_stop_ticks := 0
## The Kingdom tour under way (the Helper's fourth level): the stop being walked to.
var tour_active := false
var tour_index := 0
## The tour as a side panel that pauses nothing (`TourHint`): where the room can't
## pause (the Online courtyard) the tour is walked with it instead of cards.
var tour_hint_mode := false
var tour_hint_on := false
var tour_hint: TourHint
var _tour_done := false
## The first steps: the short walk of four stops (`TourStop.first_step`) a new
## player gets on first arrival, with the guide arrow and the panel.
var first_steps_on := false
var first_steps_list: Array[TourStop] = []
var first_steps_index := 0
## What the tour card open now is: a &"stop", the &"welcome" or the &"finish" card.
var _card_kind := &"stop"
var _loadout_checked := false
var kingdom_bank: KingdomBank
## The Kingdom Bank was opened from the gear chest's button: closing it
## brings the Armory back.
var _chest_to_kingdom := false
var gate: DungeonGate
## The Arena Master's menu (Online mode only).
var desk: Control
## The Herald's menu: Online or Offline, in both modes.
var herald_menu: HeraldMenu
var menu: CourtyardMenu
## The menu's go-offline button (Online mode sets it; empty hides it).
var offline_text := ""
## What the top left calls the courtyard (the gate hall has its own name).
var home_place := ""
## What the menu's leave button says.
var leave_text := "Back to Kingdom"
## Whether the game pauses while the menu is open (Online mode's room can't).
var pause_in_menu := true
var _use_cooldown := 0
## False until Interact has been seen released since the scene began: a press that was still held when this
## scene opened (the Open World's "leave", landing on the gate) must not use what the character stands on.
var _use_armed := false
var _overlay := Node2D.new()
var _font: Font
var _title_font: Font


func _ready() -> void:
	ContentPacks.the().prefetch_idle()
	SoundPlayer.music(&"courtyard")
	SoundPlayer.ambience(&"courtyard")
	_emitters.add(Vector2(LAYOUT.forge.get_center()), &"amb_forge", 240, 1.0)
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	get_tree().root.size_changed.connect(func(): TouchControls.fit_screen(get_tree().root))
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	_title_font = STYLE.title_font if STYLE.title_font else _font
	home_place = place
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if character == null:
		get_tree().change_scene_to_file.call_deferred(KINGDOM)
		return
	view = ArenaView.new()
	view.bindings = bindings
	view.tips.enabled = true
	view.show_hitboxes = false
	view.plain_hud = true
	# The castle is taller than the screen now: the camera follows up and down too.
	view.scroll_vertical = true
	view.floor_margin = 240.0
	view.top_margin = 120.0
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.zoom = ArenaView.CLOSE_ZOOM
	view.add_overlay(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(_back)
	add_child(touch)
	var layer := CanvasLayer.new()
	add_child(layer)
	xp_bar = XpBar.new()
	layer.add_child(xp_bar)
	chest = GearChest.new()
	chest.process_mode = Node.PROCESS_MODE_ALWAYS
	chest.account_path = account_path
	chest.closed.connect(_on_chest_closed)
	chest.kingdom_requested.connect(_on_chest_kingdom_requested)
	layer.add_child(chest)
	book_stand = SkillStand.new()
	book_stand.process_mode = Node.PROCESS_MODE_ALWAYS
	book_stand.account_path = account_path
	book_stand.closed.connect(_on_book_closed)
	layer.add_child(book_stand)
	blacksmith = Blacksmith.new()
	blacksmith.process_mode = Node.PROCESS_MODE_ALWAYS
	blacksmith.account_path = account_path
	blacksmith.closed.connect(_on_blacksmith_closed)
	layer.add_child(blacksmith)
	kingdom_bank = KingdomBank.new()
	kingdom_bank.process_mode = Node.PROCESS_MODE_ALWAYS
	kingdom_bank.account_path = account_path
	kingdom_bank.closed.connect(_on_kingdom_bank_closed)
	layer.add_child(kingdom_bank)
	weapon_master = WeaponMaster.new()
	weapon_master.closed.connect(_on_weapon_master_closed)
	weapon_master.changed.connect(func():
		roster.save()
		SoundPlayer.sfx(&"weapon_equip"))
	layer.add_child(weapon_master)
	timeline = TimelineManager.new()
	timeline.closed.connect(_on_timeline_closed)
	timeline.changed.connect(func(): roster.save())
	layer.add_child(timeline)
	gambler = Gambler.new()
	gambler.account_path = account_path
	gambler.closed.connect(_on_gambler_closed)
	layer.add_child(gambler)
	marshal = Marshal.new()
	marshal.account_path = account_path
	marshal.closed.connect(_on_marshal_closed)
	marshal.defend.connect(_on_marshal_defend)
	marshal.changed.connect(_on_marshal_changed)
	layer.add_child(marshal)
	castle_kingdom = _bank_kingdom()
	throne_menu = _make_hall_menu(ThroneMenu.new(), layer)
	table_menu = _make_hall_menu(CastleTable.new(), layer)
	table_menu.open_map = func():
		table_menu.close()
		use_spot(&"map")
	roll_menu = _make_hall_menu(RollMenu.new(), layer)
	tree_menu = _make_hall_menu(GreatTree.new(), layer)
	map_menu = _make_hall_menu(RealmMap.new(), layer)
	map_menu.desk = realm_desk if realm_desk != null else RealmDesk.current()
	map_menu.attack_started.connect(func(_territory: int, kit: Dictionary):
		if map_menu.desk is RealmDesk:
			get_tree().paused = false
			RealmDesk.march(map_menu.desk, kit, get_tree()))
	map_menu.defence_started.connect(func(kit: Dictionary):
		if map_menu.desk is RealmDesk:
			get_tree().paused = false
			RealmDesk.hold(map_menu.desk, kit, get_tree()))
	world_gate = WorldGate.new()
	world_gate.closed.connect(_on_world_gate_closed)
	world_gate.picked.connect(_on_land_picked)
	layer.add_child(world_gate)
	helper = Helper.new()
	helper.closed.connect(_on_helper_closed)
	helper.tour = tour_offered()
	helper.tour_requested.connect(start_tour)
	helper.quests_changed.connect(_on_helper_quests_changed)
	layer.add_child(helper)
	quest_log = QuestLog.new()
	quest_log.closed.connect(_on_quest_log_closed)
	layer.add_child(quest_log)
	tour_card = TourCard.new()
	tour_card.continued.connect(_on_tour_card)
	tour_card.skipped.connect(_on_tour_skipped)
	layer.add_child(tour_card)
	tour_hint = TourHint.new()
	tour_hint.skipped.connect(_on_hint_skipped)
	add_child(tour_hint)
	trainer_button = Button.new()
	trainer_button.text = "Level up!  Take me to the Trainer"
	trainer_button.focus_mode = Control.FOCUS_NONE
	trainer_button.position = Vector2(24, 100)
	trainer_button.custom_minimum_size = Vector2(300, 40)
	trainer_button.visible = false
	trainer_button.pressed.connect(go_to_trainer)
	layer.add_child(trainer_button)
	_make_work(layer)
	ask_card = CombatAskCard.new()
	ask_card.answered.connect(_on_combat_asked)
	layer.add_child(ask_card)
	gate = DungeonGate.new()
	gate.process_mode = Node.PROCESS_MODE_ALWAYS
	gate.closed.connect(_on_gate_closed)
	gate.descend.connect(_on_descend)
	gate.loadout_fixed.connect(roster.save)
	layer.add_child(gate)
	loot_summary = ChestReveal.new()
	loot_summary.closed.connect(_on_loot_summary_closed)
	var summary_layer := CanvasLayer.new()
	summary_layer.layer = 20
	add_child(summary_layer)
	summary_layer.add_child(loot_summary)
	herald_menu = HeraldMenu.new()
	herald_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	herald_menu.closed.connect(_on_gate_closed)
	herald_menu.online_picked.connect(_on_herald_online)
	herald_menu.offline_picked.connect(_on_herald_offline)
	layer.add_child(herald_menu)
	menu = CourtyardMenu.new(bindings, leave_text, pause_in_menu)
	menu.sheet = character
	menu.offline_text = offline_text
	menu.offline_pressed.connect(_go_offline)
	menu.info_provider = func(): return [sim, [sim.fighters[0]]]
	menu.closed.connect(_on_menu_closed)
	menu.leave_pressed.connect(_leave)
	menu.pen = pen_options
	menu.quests_enabled = true
	menu.quests_pressed.connect(_open_quests)
	menu.pen_changed.connect(_on_pen_changed)
	add_child(menu)
	var at := arrive_at
	arrive_at = &""
	_loot_queue = RunLoot.take()
	_pay_kingdom_dues()
	_pay_goods_cart()
	_wear_bare_slots()
	start(at)
	check_quests()
	# One frame later: a menu made visible while the scene builds has not been laid out yet.
	_show_next_loot.call_deferred()
	if _loot_queue.is_empty():
		_ask_combat_options.call_deferred()
	if tour_offered() != null and KingdomTour.should_offer():
		_offer_tour.call_deferred()


## Builds the courtyard's sim: the character at the spawn point (or by the
## chest, `at` = &"armory") and the training dummy in the pen.
func start(at := &"") -> void:
	var back := return_from
	return_from = Vector2i.ZERO
	if not at in RETURN_SPOT_AT or not LAYOUT.bounds.has_point(back):
		back = Vector2i.ZERO
	sim = make_sim(character, at, pen_options, back)
	if back != Vector2i.ZERO:
		at = &""
	view.sim = sim
	view.bounds = LAYOUT.bounds
	view.center_on(sim.fighters[0].pos)
	touch.sim = sim
	painter = CourtyardPainter.new(LAYOUT, STYLE, view)
	_read_growth()
	view.floor_drawer = painter.draw_ground
	view.props = painter.props()
	view.light_scene(CourtyardPainter.AMBIENT)
	view.clear_popups()
	if at != &"":
		moved_to(at)


## The arena's rules with the courtyard's walls (duels are fought in it too).
static func arena_config() -> SimConfig:
	var config: SimConfig = CONFIG.duplicate()
	config.walls = LAYOUT.walls()
	# Walking is faster here than in a fight; the pen and the duels keep fight speed.
	config.walk_speed_increase_percent = WALK_SPEED_INCREASE_PERCENT
	config.walk_speed_exempt = [LAYOUT.pen] as Array[Rect2i]
	config.arena_half_width = LAYOUT.half_width()
	config.arena_half_height = LAYOUT.half_height()
	return config


## The rules of a duel on the dueling ground: the courtyard's walls at fight speed.
static func duel_config() -> SimConfig:
	var config := arena_config()
	config.walk_speed_increase_percent = 0
	config.walk_speed_exempt = [] as Array[Rect2i]
	return config


## Where a character appears (pixels) when it comes back from `at` (a spot's
## name: the chest, the shops, the Trainer, the hall, the door), or at the
## spawn point. The game server knows the same names (ServerCourtyard).
static func start_point(at := &"") -> Vector2i:
	match at:
		&"armory":
			return LAYOUT.spawn_armory
		&"blacksmith":
			return LAYOUT.spawn_blacksmith
		&"kingdom_bank":
			return LAYOUT.spawn_kingdom_bank
		&"trainer":
			return LAYOUT.spawn_trainer
		&"helper":
			return LAYOUT.spawn_helper
		&"wardrobe":
			return LAYOUT.spawn_wardrobe
		&"weapon_master":
			return LAYOUT.spawn_weapon_master
		&"timeline":
			return LAYOUT.spawn_timeline
		&"gambler":
			return LAYOUT.spawn_gambler
		&"marshal":
			return LAYOUT.spawn_marshal
		&"map":
			return LAYOUT.spawn_map
		&"book":
			return LAYOUT.spawn_book
		&"open_world":
			return LAYOUT.spawn_open_world
		&"hall":
			return LAYOUT.hall_arrival
		&"door":
			return LAYOUT.spawn_door
		&"arena":
			return LAYOUT.spawn_arena
		&"duel_pit":
			return LAYOUT.spawn_duel_pit
	return LAYOUT.spawn


## The courtyard's sim for `c`: the arena's rules with the courtyard's walls.
## `pen` sets the dummy and the limit-test options (the menu's Training pen),
## `from` (pixels) puts the character there instead.
static func make_sim(c: CharacterSheet, at := &"", pen: PenOptions = null, from := Vector2i.ZERO) -> CombatSim:
	var config := pen.config_for(arena_config()) if pen else arena_config()
	if CourtyardLayout.hall_available() and StopReveal.hint(&"throne", c) != "":
		# The hall's doors are shut below its level: the steps are a wall until the character may go in.
		config.walls = config.walls.duplicate()
		config.walls.append(LAYOUT.hall_door())
	var sim := CombatSim.new(config, randi())
	var player := c.to_preset(CATALOG.presets, BASE)
	sim.add_fighter(player, from if from != Vector2i.ZERO else start_point(at), 2)
	var dummy: FighterStats
	if pen:
		dummy = pen.make_dummy()
	else:
		dummy = DUMMY.duplicate()
		# Standing still: the pen is for trying the character's own moves.
		dummy.ai_attack_interval = 0
	sim.add_fighter(dummy, LAYOUT.dummy_spot, 3)
	if pen:
		pen.apply(sim)
	return sim


## Out of the pen only walking reaches the sim; inside it, everything.
static func filter_input(input: SimInput, inside_pen: bool) -> SimInput:
	if inside_pen:
		return input
	var walk := SimInput.new()
	walk.move_dir = input.move_dir
	return walk


## The character's feet, in pixels.
func feet() -> Vector2i:
	return sim.fighters[0].pos / CombatSim.UNITS_PER_PX


## The spot whose area holds `p`, or {}.
static func spot_at(p: Vector2i) -> Dictionary:
	for s in LAYOUT.spots():
		if (s.area as Rect2i).has_point(p):
			return s
	return {}


## Whether the Deep's one line tip may still be told on this visit.
var _deep_tip_due := true


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	var state := bindings.poll()
	xp_bar.show_sheet(character, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), XP_CONFIG)
	if _kingdom_tick <= 0:
		_kingdom_tick = 120
		xp_bar.show_kingdom(kingdom_level())
	xp_bar.show_deep(character.deep_best)
	_cook_tick -= 1
	if _cook_tick <= 0:
		_cook_tick = 60
		_refresh_cook()
		_cook_net += 1
		if _cook_net >= 5 and trade_desk != null and trade_desk.is_online() and LAYOUT.quarter_at(feet()) in [&"work", &"keep"]:
			_cook_net = 0
			trade_desk.refresh()
	if _deep_tip_due and DeepRules.unlocked(character):
		_deep_tip_due = false
		var deep_tip := Tips.take(&"deep_open")
		if deep_tip != "":
			_say(deep_tip)
			message_ticks = MESSAGE_TICKS * 2
	# Retired Shields, Seals, Catalysts and Bucklers turned into gold (RetiredGear): said once, in one line.
	var retired_line := RetiredGear.take_notice()
	if retired_line != "":
		_say(retired_line)
		message_ticks = MESSAGE_TICKS * 2
	_kingdom_tick -= 1
	var was_in_pen := in_pen
	in_pen = LAYOUT.in_pen(feet())
	if in_pen and not was_in_pen:
		_say("Your fight kit is ready inside the pen.")
		character.note_quest("visit_pen")
		check_quests()
	_quest_ticks += 1
	_quest_stop_ticks += 1
	if _quest_ticks >= QUEST_CHECK_TICKS:
		check_quests()
	_emitters.play(Vector2(feet()), sim.tick)
	# The Helper hums the family's tune, whole (the one place a voice sings it): heard only close by.
	SoundPlayer.tune(SoundScore.LULLABY, LULLABY_GAIN * SoundScore.heard(Vector2(feet()).distance_to(Vector2(LAYOUT.helper.get_center())), LULLABY_PX))
	view.show_hud = in_pen
	trainer_button.visible = level_up_waiting() and not _menu_up() and not tour_active
	var yard := LAYOUT.yard_at(feet())
	place = YARD_PLACES[yard] if yard != &"" else home_place
	spot = {} if in_pen else spot_at(feet())
	if spot.get("id", &"") == &"tree" and not tree_open():
		spot = {}
	painter.highlight = spot.get("id", &"")
	painter.watch_at = Vector2(feet())
	painter.watching = true
	touch.interact_name = "" if spot.is_empty() or _menu_up() else "Use"
	var use: bool = state.interact.pressed
	if not use:
		_use_armed = true
	elif not _use_armed:
		use = false
	use = _work_tick(state, use)
	if _use_cooldown > 0:
		_use_cooldown -= 1
	elif not spot.is_empty() and use and not _menu_up():
		use_spot(spot.id)
		if chest.visible or book_stand.visible or blacksmith.visible or kingdom_bank.visible or gate.visible or herald_menu.visible or (desk != null and desk.visible):
			return
	if tour_active and not _menu_up():
		_tour_check()
	if tour_hint_mode:
		_tour_hint_tick()
	if first_steps_on:
		_first_steps_tick()
	# The pen can be stepped a frame at a time (the Training pen page); nothing else stops.
	var held: bool = in_pen and pen_options != null and pen_options.frame_by_frame and not state.step_frame.pressed
	if not held:
		var mine := filter_input(bindings.sim_input(state), in_pen)
		if _work_swing:
			mine.normal = true
			_work_swing = false
		step_world(mine)
		if work != null and work.active:
			# The swing lunges forward a little; the worker stays on the spot it began at (the courtyard's own walk).
			sim.fighters[0].pos = _work_anchor
		if pen_options != null and pen_options.is_boss():
			PenOptions.TrainingRoom.reinforce(sim)
		view.on_step(sim.events)
	view.center_on(sim.fighters[0].pos, CAMERA_FOLLOW)
	if message_ticks > 0:
		message_ticks -= 1
	_overlay.queue_redraw()


## Steps the sim one tick with the character's input (Online mode steps the
## other players along).
func step_world(mine: SimInput) -> void:
	var inputs: Array[SimInput] = [mine]
	sim.step(inputs)


## Whether a menu or shop is open over the courtyard.
func _menu_up() -> bool:
	return (loot_summary != null and loot_summary.visible) or tour_card.is_open() or ask_card.is_open() or chest.visible or book_stand.visible or blacksmith.visible or kingdom_bank.visible or gate.visible or herald_menu.visible or quest_log.is_open() or (desk != null and desk.visible) or menu.is_open() or (weapon_master != null and weapon_master.is_open()) or (timeline != null and timeline.is_open()) or (gambler != null and gambler.is_open()) or (marshal != null and marshal.is_open()) or (world_gate != null and world_gate.is_open()) or _hall_menu_up()


## The adventurers standing in the staging area, this one first: {name,
## level}. Online mode adds the other players in the hall.
func staging_party() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"name": character.name, "level": character.level, "archetype": character.archetype,
		"deep": DeepRules.open_depth(character)}]
	return out


## Why the Survive door can't be entered now, or "". Open always in Kingdom
## mode: it starts a Survivor mode run (survivors.gd; the wave Arena until
## 2026-11-01).
func arena_blocked() -> String:
	return ""


## Why the Duel Pit can't be entered now, or "". Open always in Kingdom mode.
func duel_pit_blocked() -> String:
	return ""


## Why the descent can't start now, or "". Alone, never.
func descent_blocked() -> String:
	return ""


## Walks the character to `p` (pixels) at once: the Dungeon door's stairs.
func teleport(p: Vector2i, at := &"") -> void:
	sim.fighters[0].pos = p * CombatSim.UNITS_PER_PX
	view.center_on(sim.fighters[0].pos)
	_use_cooldown = USE_COOLDOWN_TICKS
	moved_to(at)


## The character was put at the spot `at` names (a teleport, or the courtyard
## starting again after a menu): Online mode tells the game server.
func moved_to(_at: StringName) -> void:
	pass


## Trades step 1. The desk is made here (one place, so the real one drops in), the work and the shift button.
func _make_work(layer: CanvasLayer) -> void:
	trade_desk = TradeDesk.current()
	# The shift a hand worked while the member was away is paid on arrival, and Online the desk learns the Kingdom.
	trade_desk.refresh()
	work = WorkMode.new(trade_desk)
	shift_button = Button.new()
	shift_button.focus_mode = Control.FOCUS_NONE
	shift_button.position = Vector2(24, 150)
	shift_button.custom_minimum_size = Vector2(300, 40)
	shift_button.visible = false
	shift_button.pressed.connect(toggle_shift)
	layer.add_child(shift_button)
	dish_button = Button.new()
	dish_button.focus_mode = Control.FOCUS_NONE
	dish_button.position = Vector2(24, 196)
	dish_button.custom_minimum_size = Vector2(300, 40)
	dish_button.visible = false
	dish_button.pressed.connect(cycle_dish)
	layer.add_child(dish_button)
	throne_menu.trade_desk = trade_desk


## Where the character stands, when it is a work yard, else &"".
func work_yard_here() -> StringName:
	var id: StringName = spot.get("id", &"")
	return id if work != null and work.is_yard(id) else &""


## One tick of work. Returns whether Interact is still free for the spot's own use (it is not while working or when it
## just started the work). The shift button's pad and keyboard key is Unique (Y) at a yard.
func _work_tick(state: Dictionary, use: bool) -> bool:
	if work == null:
		return use
	var here := work_yard_here()
	var walking := bindings.sim_input(state).move_dir != Facing.NONE
	var events := work.step(use, walking, state.dodge.pressed, here != work.yard or _menu_up())
	for e in events:
		if e.kind == &"stroke":
			_work_swing = true
			SoundPlayer.sfx(WorkMode.SOUNDS.get(e.yard, &"castle_goods"), WorkMode.CLEAN_VOLUME if e.clean else WorkMode.PLAIN_VOLUME,
				WorkMode.CLEAN_PITCH if e.clean else 1.0)
	var shown := here != &"" and not _menu_up()
	shift_button.visible = shown
	if shown:
		shift_button.text = WorkMode.shift_text(trade_desk.shift(), int(Time.get_unix_time_from_system()), here)
		if state.unique.pressed:
			toggle_shift()
	var cooking := here == TradeConfig.HEARTH and not _menu_up()
	dish_button.visible = cooking
	if cooking:
		var info: Dictionary = trade_desk.preview(TradeConfig.HEARTH)
		dish_button.text = "Dish: %s  (%s to change)" % [info.dish_name, bindings.describe(InputBindings.Device.KEYBOARD, "special_1")]
		if state.special_1.pressed:
			cycle_dish()
	if work.active:
		return false
	if use and here != &"" and not _menu_up() and _use_cooldown <= 0:
		work_start(here)
		return false
	return use


## Interact at a yard: starts working (the first time, with the one line tip).
func work_start(yard: StringName) -> void:
	if work.start(yard):
		_work_anchor = sim.fighters[0].pos
		character.note_quest("visit_%s" % yard)
		var tip := Tips.take(&"first_work")
		var own_tip := Tips.take(&"first_pond" if yard == TradeConfig.POND else (&"first_stall" if yard == TradeConfig.STALL else (&"first_bench" if yard == TradeConfig.BENCH else (&"first_forge" if yard == TradeConfig.FORGE else &""))))
		if own_tip != "":
			tip = own_tip if tip == "" else tip + " " + own_tip
		if tip != "":
			_say(tip)
			message_ticks = MESSAGE_TICKS * 2


## The next dish the cook may pick (one pick a pot: a pot already stirred keeps its own).
func cycle_dish() -> void:
	var open: Array[StringName] = []
	for d in trade_desk.dishes():
		if d.open:
			open.append(d.id)
	if open.is_empty():
		return
	if int(trade_desk.preview(TradeConfig.HEARTH).pot_percent) > 0:
		_say("The pot on the fire keeps its dish.")
		return
	var at := open.find(trade_desk.picked())
	trade_desk.pick_dish(open[(at + 1) % open.size()])
	SoundPlayer.sfx(&"castle_goods", 0.6)


## Interact at the long table: eats one serving (the member is fed, the next run pays a little more).
func eat_at_table() -> void:
	if trade_desk == null:
		return
	if trade_desk.feasts().is_empty():
		_say("The long table is bare. A friend cooks at the hearth beside it.")
		return
	var tip := Tips.take(&"first_feast")
	trade_desk.eat(func(ok: bool):
		if not ok:
			_say("Nothing to eat.")
			return
		_refresh_cook()
		var d: StringName = trade_desk.fed()
		_say(("You ate %s: your next run pays %d%% more %s." % [TradeDesk.TRADE.dish_name(d), TradeDesk.TRADE.dish_percent(d), _dish_pay(d)])
			+ ("" if tip == "" else " " + tip))
		SoundPlayer.sfx(&"castle_goods")
		message_ticks = MESSAGE_TICKS * 2)


func _dish_pay(dish: StringName) -> String:
	match TradeDesk.TRADE.dish_kind(dish):
		"gold": return "gold"
		"cart": return "goods in carts"
		"xp": return "XP"
		"renown": return "Renown"
	return ""


## The hall's table and the fed mark from the desk (the courtyard's tick calls it now and then).
func _refresh_cook() -> void:
	if trade_desk == null or painter == null:
		return
	painter.feasts = trade_desk.feasts()
	var info: Dictionary = trade_desk.preview(TradeConfig.HEARTH)
	painter.pot = {"dish": info.dish, "percent": info.pot_percent}
	xp_bar.show_fed(trade_desk.fed())


## "Leave a hand": a timer shift at the yard where the character stands, or calling the running one back.
func toggle_shift() -> void:
	var here := work_yard_here()
	if here == &"" or trade_desk == null:
		return
	work.stop()
	var running := StringName(str(trade_desk.shift().get("yard", "")))
	if running != &"":
		trade_desk.shift_stop()
		_say("Your hand is called back.")
	else:
		trade_desk.shift_start(here)
		_say("A hand stays at the yard for up to 8 hours.")
	SoundPlayer.sfx(&"castle_goods")


func _exit_tree() -> void:
	if work != null:
		work.stop()


## Uses a spot: the Survive door's Warden starts a Survivor mode run, the Dungeon door and the hall's
## stairs lead between the courtyard and the gate hall, the Gatekeeper and
## the chest open their menus (the courtyard waits while one is open).
func use_spot(id: StringName) -> void:
	var closed := closed_reason(id)
	if closed != "":
		_say(closed)
		return
	character.note_quest("visit_%s" % id)
	match id:
		&"arena":
			var why := arena_blocked()
			if why != "":
				_say(why)
			elif not _loadout_checked and LoadoutCheck.fixable(character, _better_gear()):
				# Only when the game can put something right by itself: the card
				# was built with the first hour but nothing opened it until 2026-11-11.
				_show_loadout_card()
			else:
				_enter_survive()
		&"duel_pit":
			var why := arena_blocked()
			if why != "":
				_say(why)
			else:
				get_tree().paused = false
				arrive_at = &"duel_pit"
				get_tree().change_scene_to_file(DUEL_PIT)
		&"online":
			open_herald()
		&"gatekeeper":
			_open_gate()
		&"duel0", &"duel1":
			_say("The marks are for duels online: go through the Herald's tower.")
		&"stands":
			_say("The stands are for watching duels: go through the Herald's tower.")
		&"open_world":
			_use_open_world()
		&"armory":
			# The courtyard (and the touch controls) wait while the chest is open.
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			chest.open(roster, CharactersScreen.courtyard_slot)
		&"book":
			# The Skill book's lectern opens the Skill book stand.
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			SoundPlayer.sfx(&"book_open")
			book_stand.open(roster, CharactersScreen.courtyard_slot)
		&"blacksmith":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			blacksmith.open(roster, CharactersScreen.courtyard_slot)
		&"wardrobe":
			# The Characters screen picks, edits or creates; leaving it comes back here.
			get_tree().paused = false
			return_from = feet()
			CharactersScreen.wardrobe_open = true
			get_tree().change_scene_to_file(CHARACTERS)
		&"trainer":
			# The Trainer's pages are on the Characters screen; leaving them comes back here.
			get_tree().paused = false
			return_from = feet()
			CharactersScreen.trainer_slot = CharactersScreen.courtyard_slot
			get_tree().change_scene_to_file(CHARACTERS)
		&"kingdom_bank":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			_open_bank()
		&"weapon_master":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			weapon_master.open(character)
		&"timeline":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			timeline.open(character)
		&"gambler":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			gambler.open(character)
		&"marshal":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			_open_marshal()
		&"throne", &"table", &"roll", &"tree", &"map":
			_use_hall_station(id)
		&"feast":
			eat_at_table()
		&"helper":
			tour_active = false
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			character.note_quest("met_helper")
			helper.sheet = character
			helper.ctx = QuestBook.Context.live(AccountStore.load_saved(account_path))
			helper.lesson_picked = _on_lesson
			helper.open()


## The Open World gate: one press goes out ("Go": the region that suits the
## character, a new map) and Interact at the land's castle gate comes back here.
## Once a second land is open to the character the gate asks which (WorldGate),
## with the suited land focused, so a second press still goes there.
func _use_open_world() -> void:
	if not LAYOUT.open_world_open:
		_say(OPEN_WORLD_SHUT)
		return
	if WorldRun.open_zones(character).size() > 1:
		get_tree().paused = true
		touch.release_all()
		touch.visible = false
		world_gate.open(character)
		return
	_go_out(null)


## Walks out to `zone` (null: the land that suits the character).
func _go_out(zone: WorldRegion) -> void:
	get_tree().paused = false
	var run := WorldRun.go(character, zone)
	# The land's bodies and the character's gear are known needs: they come behind the loading bar (once).
	await PackLoadingBar.wait_for(get_tree(), ContentPacks.the().packs_for_region(run.region)
			+ ContentPacks.the().packs_for_stats(character.fighter_stats()))
	WorldRun.current = run
	get_tree().change_scene_to_file(WorldRun.SCENE)


func _on_land_picked(zone: WorldRegion) -> void:
	_go_out(zone)


## Back from the land picker without going out.
func _on_world_gate_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## The Survive door's run starts (after the loadout card, if it showed).
func _enter_survive() -> void:
	_loadout_checked = false
	get_tree().paused = false
	arrive_at = &"arena"
	get_tree().change_scene_to_file(SURVIVORS)


## The starter loadout check, as a card before a Survive run: what is wrong,
## and a button that fixes what the game can.
func _show_loadout_card() -> void:
	_card_kind = &"loadout"
	_pause_for_card()
	var lines: Array[String] = []
	var better := _better_gear()
	for line in LoadoutCheck.report(character, better):
		lines.append("%s: %s" % [line.label, line.text])
	var can_fix := LoadoutCheck.fixable(character, better)
	tour_card.open("Before you go", "Check your loadout", "\n".join(lines),
		"Fix it and go" if can_fix else "Go anyway", "Go anyway" if can_fix else "Stay and fix it")


## How many slots a better piece from the Armory would fill (GearBest's rule).
func _better_gear() -> int:
	if character == null:
		return 0
	return chest.better_waiting(roster, CharactersScreen.courtyard_slot)


## Wears the better gear from the Armory (the loadout check's fix). Returns
## how many slots changed.
func _wear_better() -> int:
	if character == null:
		return 0
	return chest.equip_best_for(roster, CharactersScreen.courtyard_slot)


## Why the stop `id` shows a closed sign now ("" when it is open): the stops
## a new character has not earned yet (StopReveal).
func closed_reason(id: StringName) -> String:
	var hint := StopReveal.hint(id, character)
	if hint == "":
		return ""
	return "Closed for now. %s" % hint


## The Kingdom tour, or null where it isn't offered.
func tour_offered() -> KingdomTour:
	return TOUR


## Starts the tour at the first stop not finished, and closes the Helper. A
## tour with nothing finished yet opens on the welcome card.
func start_tour() -> void:
	if tour_hint_mode:
		helper.close()
		start_hint_tour()
		return
	tour_index = TOUR.first_unfinished(KingdomTour.read_done())
	_skip_closed_stops()
	if tour_index >= TOUR.stops.size():
		# Everything left is closed: start again from the first open stop.
		tour_index = 0
		_skip_closed_stops()
	_tour_done = false
	helper.close()
	if KingdomTour.read_done().is_empty():
		tour_active = false
		_show_welcome()
		return
	tour_active = true
	_say("Kingdom tour: %s" % TOUR.stops[tour_index].instruction)


## The first-run offer: the welcome card, once.
func _offer_tour() -> void:
	if tour_card.is_open() or _menu_up():
		return
	KingdomTour.mark_offered()
	start_first_steps()


## The first steps: the arrow walks the player to the Helper, Armory, Trainer
## and Gatekeeper, one short line each, no card and no pause. Stops reached
## are saved as finished for the full tour (the Helper's).
func start_first_steps() -> void:
	first_steps_list = []
	for s in TOUR.first_steps():
		if closed_reason(s.spot) == "":
			first_steps_list.append(s)
	first_steps_index = 0
	if first_steps_list.is_empty():
		return
	first_steps_on = true
	_show_first_step()


func skip_first_steps() -> void:
	if not first_steps_on:
		return
	first_steps_on = false
	tour_hint.hide_panel()
	_say("Skipped. The Helper's Kingdom tour shows you round whenever you like.")
	message_ticks = MESSAGE_TICKS * 2


func _show_first_step() -> void:
	var stop: TourStop = first_steps_list[first_steps_index]
	var emblem := QuestIcons.spot_texture(stop.spot)
	if emblem == null:
		emblem = ItemIcons.menu_texture(&"kingdom")
	tour_hint.show_stop(first_steps_index + 1, first_steps_list.size(), emblem, stop.title, _use_line(stop.hint), KingdomTour.FIRST_STEPS)


func _use_line(line: String) -> String:
	return line.replace("{use}", _use_names())


func _first_steps_tick() -> void:
	tour_hint.tick()
	if not first_steps_on:
		return
	if in_pen or _menu_up():
		return
	var stop: TourStop = first_steps_list[first_steps_index]
	if tour_reached(stop):
		KingdomTour.mark_done(stop.id)
		first_steps_index += 1
		if first_steps_index >= first_steps_list.size():
			first_steps_on = false
			tour_hint.hide_panel()
			if stop.spot == &"gatekeeper":
				_say(KingdomTour.FIRST_STEPS_LAST)
			return
		_show_first_step()
	tour_hint.point(Vector2(feet()), Vector2(tour_target().get_center()))


## The tour passes the stops still closed to this character.
func _skip_closed_stops() -> void:
	while tour_index < TOUR.stops.size() and closed_reason(TOUR.stops[tour_index].spot) != "":
		tour_index += 1


## The panel tour (`tour_hint_mode`): starts at the first stop not finished and
## walks on as the player reaches each stop; nothing pauses and no card opens.
func start_hint_tour() -> void:
	tour_index = TOUR.first_unfinished(KingdomTour.read_done())
	_skip_closed_stops()
	if tour_index >= TOUR.stops.size():
		tour_index = 0
		_skip_closed_stops()
	if tour_index >= TOUR.stops.size():
		return
	tour_active = false
	tour_hint_on = true
	_show_hint_stop()


## Skip: the panel goes. What was reached stays finished.
func _on_hint_skipped() -> void:
	if first_steps_on:
		skip_first_steps()
	else:
		skip_hint_tour()


func skip_hint_tour() -> void:
	if not tour_hint_on:
		return
	tour_hint_on = false
	tour_hint.hide_panel()
	_say("Tour skipped. The Helper takes you round again whenever you like.")
	message_ticks = MESSAGE_TICKS * 2


func _show_hint_stop() -> void:
	var stop: TourStop = TOUR.stops[tour_index]
	var emblem := QuestIcons.spot_texture(stop.spot)
	if emblem == null:
		emblem = ItemIcons.menu_texture(&"kingdom")
	tour_hint.show_stop(tour_index + 1, TOUR.stops.size(), emblem, stop.title, stop.hint if stop.hint != "" else stop.instruction)


## One tick of the panel tour: reaching the stop finishes it and asks for the next.
func _tour_hint_tick() -> void:
	tour_hint.tick()
	if not tour_hint_on:
		return
	if (in_pen and TOUR.stops[tour_index].spot != &"pen") or _menu_up():
		tour_hint.visible = false
		return
	tour_hint.visible = true
	var stop: TourStop = TOUR.stops[tour_index]
	if tour_reached(stop):
		KingdomTour.mark_done(stop.id)
		tour_index += 1
		_skip_closed_stops()
		if tour_index >= TOUR.stops.size():
			tour_hint_on = false
			tour_hint.show_done(KingdomTour.FINISH_TITLE, "Open your Quests (Esc) for what to do next.")
			return
		_show_hint_stop()
	tour_hint.point(Vector2(feet()), Vector2(tour_target().get_center()))


func _show_welcome() -> void:
	_card_kind = &"welcome"
	_pause_for_card()
	tour_card.open("Kingdom tour", KingdomTour.WELCOME_TITLE, KingdomTour.WELCOME, KingdomTour.WELCOME_GO,
		KingdomTour.WELCOME_SKIP)


func _pause_for_card() -> void:
	get_tree().paused = pause_in_menu
	touch.release_all()
	touch.visible = false


## Whether the character stands where the stop says.
func tour_reached(stop: TourStop) -> bool:
	if stop.spot == &"pen":
		return in_pen
	return spot.get("id", &"") == stop.spot


func _tour_check() -> void:
	var stop: TourStop = TOUR.stops[tour_index]
	if not tour_reached(stop):
		return
	_show_card(tour_card_text(stop), stop.title)


func _show_card(text: String, title: String) -> void:
	_card_kind = &"stop"
	_pause_for_card()
	tour_card.open("Kingdom tour  ·  %d of %d" % [tour_index + 1, TOUR.stops.size()], title, text,
		"Finish" if tour_index == TOUR.stops.size() - 1 else "Continue")


func tour_card_text(stop: TourStop) -> String:
	return stop.intro.replace("{use}", _use_names())


## Continue on a tour card: the welcome card starts the walk, a stop is
## finished and the next one is asked for, the last card ends the tour.
func _on_tour_card() -> void:
	if _card_kind == &"loadout":
		if LoadoutCheck.fix(character) + _wear_better() > 0:
			roster.save()
		_loadout_checked = true
		_resume_after_card()
		_enter_survive()
		return
	if _card_kind == &"welcome":
		_resume_after_card()
		tour_active = true
		_say("Kingdom tour: %s" % TOUR.stops[tour_index].instruction)
		return
	if _card_kind == &"finish":
		_resume_after_card()
		return
	KingdomTour.mark_done(TOUR.stops[tour_index].id)
	tour_index += 1
	_skip_closed_stops()
	if tour_index >= TOUR.stops.size():
		tour_active = false
		_card_kind = &"finish"
		_pause_for_card()
		tour_card.open("Kingdom tour  ·  done", KingdomTour.FINISH_TITLE, KingdomTour.FINISH + tour_closed_note(), KingdomTour.FINISH_GO)
		return
	_resume_after_card()
	_say(TOUR.stops[tour_index].instruction)


## The welcome offer turned down.
func _on_tour_skipped() -> void:
	if _card_kind == &"loadout":
		_resume_after_card()
		# "Go anyway" starts the run; "Stay and fix it" (nothing to fix by itself) stays.
		if LoadoutCheck.fixable(character, _better_gear()):
			_loadout_checked = true
			_enter_survive()
		return
	_resume_after_card()
	tour_active = false
	_say(KingdomTour.SKIPPED)
	message_ticks = MESSAGE_TICKS * 2


func _resume_after_card() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## A line for the tour's last card about the stops it walked past: the ones
## that still show a CLOSED board to this character ("" when all are open).
func tour_closed_note() -> String:
	if StopReveal.closed_ids(character).is_empty():
		return ""
	return "\n\nSome places still show a CLOSED board. They open by themselves as you play: walk up to one and it tells you what it waits for."


## The spot (or the pen) the tour sends the player to now.
func tour_target() -> Rect2i:
	if first_steps_on:
		return spot_area(first_steps_list[first_steps_index].spot)
	return spot_area(TOUR.stops[tour_index].spot)


## The ground of the spot `id` (a `CourtyardLayout.spots` id, or the pen), in
## castle pixels; an empty rect for an id that is none of them.
func spot_area(id: StringName) -> Rect2i:
	if id == QuestGuide.PEN:
		return LAYOUT.pen
	for s in LAYOUT.spots():
		if s.id == id:
			return s.area
	return Rect2i()


## The stop the guide arrow points at (2026-11-02): the Trainer while levels wait,
## else the tracked quest's stop (`QuestGuide`); "" with Hints off, in the pen,
## during the tour (it has its own arrow), and once the player stands there.
## The stop the character's quest sends it to. Reading the quest chain is slow, and the
## overlay asks every frame: the answer is kept until the quests are looked at again
## (check_quests) or GUIDE_CHECK_TICKS have passed.
func _quest_stop() -> StringName:
	if _quest_stop_of != character or _quest_stop_ticks >= GUIDE_CHECK_TICKS:
		_quest_stop_of = character
		_quest_stop_ticks = 0
		_quest_stop_now = QuestGuide.spot_for(character)
	return _quest_stop_now


func guide_spot() -> StringName:
	if tour_active or tour_hint_on or first_steps_on or in_pen or character == null or not ViewSettings.hints_enabled():
		return &""
	var target := &"trainer" if character.has_pending() else _quest_stop()
	if target == &"" or spot.get("id", &"") == target:
		return &""
	return target


func _open_gate() -> void:
	get_tree().paused = pause_in_menu
	touch.release_all()
	touch.visible = false
	var reason := descent_blocked()
	gate.sheet = character
	gate.better_gear = _better_gear()
	gate.wear_better = _wear_better
	gate.open(staging_party(), reason == "", reason, joinable_runs())


## Parties down a dungeon with a seat free, for the Gatekeeper's menu: {run,
## text}. Only the Online courtyard has any.
func joinable_runs() -> Array:
	# A solo run kept on this device (a crash, a closed tab): the Gatekeeper offers Continue.
	if character != null and DungeonSave.fits(CharactersScreen.courtyard_slot, character.name):
		return [{"solo": true, "text": DungeonSave.line(DungeonSave.read())}]
	return []


## Back from the Gatekeeper's menu.
func _on_gate_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## The party goes down: the dungeon scene plays the run.
func _on_descend(run: DungeonRun) -> void:
	# The dungeon's bodies and the party's gear are known needs: they come behind the loading bar (once).
	var ids: Array = ContentPacks.the().packs_for_dungeon(run.theme)
	if character != null:
		ids += ContentPacks.the().packs_for_stats(character.fighter_stats())
	await PackLoadingBar.wait_for(get_tree(), ids)
	get_tree().paused = false
	DungeonRun.current = run
	get_tree().change_scene_to_file(DUNGEON)


## Back from the Celestial Blacksmith: the character wears what is left of its
## gear (a piece can be destroyed there).
## Back from the Helper's menu: the character stands where it was.
func _on_helper_quests_changed() -> void:
	roster.save()
	check_quests()


func _on_weapon_master_closed() -> void:
	roster.save()
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	# The picked Combo ender and Unique are baked into the fighter when it is built: build it again, as the
	# chest and the Skill book do, so the pen's dummy takes the new moves at once.
	start(&"weapon_master")
	_use_cooldown = USE_COOLDOWN_TICKS


## Back from the Timeline Manager: the rewinds are saved.
func _on_timeline_closed() -> void:
	roster.save()
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## The Marshal's page (Battles step 1): the army, hiring and the sieges. In an Online Kingdom the army and the treasury
## are the server's.
func _open_marshal() -> void:
	marshal.remote_kingdom = _bank_kingdom()
	marshal.open(character)


## The great hall's menus are made like the other stops': always processing, closing back into the courtyard.
func _make_hall_menu(menu, layer: CanvasLayer):
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.account_path = account_path
	menu.closed.connect(_on_hall_menu_closed)
	layer.add_child(menu)
	return menu


func _hall_menu_up() -> bool:
	return throne_menu != null and (throne_menu.visible or table_menu.visible or roll_menu.visible or map_menu.visible or tree_menu.visible)


## Whether the Great Tree shows: the Kingdom has a point, or the account has a character who reached the tree's level (30).
func tree_open() -> bool:
	if _tree_points > 0:
		return true
	for c in roster.slots:
		if c != null and c.level >= PassiveEffects.CONFIG.open_level:
			return true
	return false


## Uses a station of the keep's great hall: opens its menu over the courtyard, like the other stops' (the room goes on
## behind it Online, where the link must keep ticking: the character just stands).
func _use_hall_station(id: StringName) -> void:
	var menu = null
	match id:
		&"throne":
			menu = throne_menu
		&"table":
			menu = table_menu
		&"roll":
			menu = roll_menu
		&"tree":
			if not tree_open():
				return
			menu = tree_menu
		&"map":
			if map_menu.desk == null:
				return
			map_menu.kingdom_name = throne_menu.kingdom_name()
			menu = map_menu
	if menu == null:
		return
	get_tree().paused = not is_online()
	touch.release_all()
	touch.visible = false
	menu.remote_kingdom = _bank_kingdom()
	if menu == throne_menu:
		menu.trade_desk = trade_desk
	menu.open(roster, CharactersScreen.courtyard_slot)


func _on_hall_menu_closed() -> void:
	_read_hall()
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS
	_use_armed = false
	check_quests()


## The castle table's model and the Great Tree's tapestry show the Kingdom's real state: the device's own, or the
## server's for an Online Kingdom.
func _read_hall() -> void:
	if painter == null:
		return
	painter.tree_shown = tree_open()
	painter.hall_closed = StopReveal.hint(&"throne", character) != "" if character != null else true
	var remote := _bank_kingdom()
	if remote == "":
		var realm := AccountStore.load_saved(account_path).realm
		_tree_points = realm.tree_points()
		painter.tree_shown = tree_open()
		painter.points_waiting = _tree_points > 0
		painter.tree_ranks = realm.tree_ranks()
	else:
		var sync := VaultSync.service()
		if sync != null:
			sync.request({"op": "realm_get", "kingdom": remote}, func(a: Dictionary):
				if a.get("ok", false) and painter != null:
					var realm := KingdomState.from_dict(a.get("realm", {}))
					painter.castle_levels = realm.buildings.duplicate()
					_tree_points = realm.tree_points()
					painter.tree_shown = tree_open()
					painter.points_waiting = _tree_points > 0
					painter.tree_ranks = realm.tree_ranks())


## Back from the Marshal without a siege.
func _on_marshal_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## The army or the treasury changed: the account was saved by the page.
func _on_marshal_changed() -> void:
	pass


## Defend: the siege starts at the threat the page picked, with the character you play.
func _on_marshal_defend(threat: int) -> void:
	get_tree().paused = false
	BattleSetup.reset()
	BattleSetup.threat = threat
	BattleSetup.kingdom = marshal.remote_kingdom
	BattleSetup.army = marshal.realm().army.duplicate() if marshal.remote_kingdom != "" else {}
	BattleSetup.castle_state = marshal.realm() if marshal.remote_kingdom != "" else null
	arrive_at = &"marshal"
	await PackLoadingBar.wait_for(get_tree(), ContentPacks.the().packs_for_battle(&""))
	get_tree().change_scene_to_file(BATTLE_SCENE)


## Back from the Gambler: the gold and the Armory are saved by her page; the quest counter by the roster.
func _on_gambler_closed() -> void:
	roster.save()
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	check_quests()
	_use_cooldown = USE_COOLDOWN_TICKS


func _on_helper_closed() -> void:
	check_quests()
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


func _on_blacksmith_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	character = blacksmith.sheet
	start(&"blacksmith")
	check_quests()
	_use_cooldown = USE_COOLDOWN_TICKS


## Back from the Kingdom Bank: the character wears what is left of its gear
## (a worn piece can be put away there).
func _on_kingdom_bank_closed() -> void:
	if _chest_to_kingdom:
		_chest_to_kingdom = false
		chest.open(roster, CharactersScreen.courtyard_slot)
		return
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	character = kingdom_bank.sheet
	start(&"kingdom_bank")
	check_quests()
	_use_cooldown = USE_COOLDOWN_TICKS


func _open_bank() -> void:
	kingdom_bank.remote_kingdom = _bank_kingdom()
	kingdom_bank.open(roster, CharactersScreen.courtyard_slot)


## The castle's levels the painter grows the Barracks and Walls by: the device's Kingdom, or what the game
## server last said Online.
func _read_growth() -> void:
	if painter == null:
		return
	var account := AccountStore.load_saved(account_path)
	painter.castle_levels = RealmDesk.online_buildings.duplicate() if _bank_kingdom() != "" else account.realm.buildings.duplicate()
	_read_hall()


## On arrival: the Renown the character earned out in the world goes to its Kingdom (docs/design/kingdom.md), on the
## device or, in an Online Kingdom, to the server. One line says so.
func _pay_kingdom_dues() -> void:
	if character == null:
		return
	var code := _bank_kingdom()
	KingdomDues.refresh_oath(character, code, account_path)
	if code != "" and character.renown_owed <= 0:
		var look := VaultSync.service()
		if look:
			look.request({"op": "realm_get", "kingdom": code}, func(a: Dictionary):
				if a.get("ok", false):
					var state := KingdomState.from_dict(a.get("realm", {}))
					KingdomDues.note_online(state)
					_read_growth()
					_remote_level = state.level(KingdomDues.CONFIG)
					_kingdom_tick = 0)
		return
	if code == "":
		var fed_account := AccountStore.load_saved(account_path)
		if KingdomDues.settle_fed(fed_account):
			AccountStore.save(fed_account, account_path)
	if code == "" and character.renown_owed <= 0:
		return
	if code == "":
		var account := AccountStore.load_saved(account_path)
		var paid := KingdomDues.pay_local(character, account)
		AccountStore.save(account, account_path)
		roster.save()
		var line := KingdomDues.line(paid)
		if line != "":
			_say(line)
			message_ticks = MESSAGE_TICKS * 2
		return
	var sync := VaultSync.service()
	if sync == null:
		return
	KingdomDues.pay_remote(character, code, sync.request, func(paid: Dictionary):
		_remote_level = int(paid.get("level", 0))
		_kingdom_tick = 0
		_read_growth()
		roster.save()
		var line := KingdomDues.line(paid)
		if line != "":
			_say(line)
			message_ticks = MESSAGE_TICKS * 2)


## On arrival: the goods the runs' chests carried (RunLoot's entries) go to the Kingdom's stores, on the device or, in
## an Online Kingdom, to the server (`realm_cart`). What does not fit the Storehouse is lost, never held back.
func _pay_goods_cart() -> void:
	var cart := KingdomDues.cart_of(_loot_queue, KingdomDues.my_ranks(AccountStore.load_saved(account_path)))
	if cart.is_empty():
		return
	SoundPlayer.sfx(&"castle_goods")
	var code := _bank_kingdom()
	if code == "":
		var account := AccountStore.load_saved(account_path)
		KingdomDues.pay_cart_local(account, cart, int(Time.get_unix_time_from_system()), KingdomDues.depth_of(_loot_queue))
		AccountStore.save(account, account_path)
		return
	var sync := VaultSync.service()
	if sync != null:
		KingdomDues.pay_cart_remote(cart, code, sync.request, func(_stored): pass, KingdomDues.depth_of(_loot_queue))


## The Kingdom's level for the chip beside the XP bar: the device's, or the one the server last told us.
func kingdom_level() -> int:
	return _remote_level if _bank_kingdom() != "" and _remote_level > 0 else AccountStore.load_saved(account_path).realm.level(KingdomDues.CONFIG)


## The Kingdom whose bank the server keeps, or "" for the castle's own.
func _bank_kingdom() -> String:
	return ""


## The Armory's Kingdom Bank button: its menu steps aside for the kingdom
## chest's (pieces move between it and the Armory, a full chest refuses).
func _on_chest_kingdom_requested() -> void:
	_chest_to_kingdom = true
	chest.visible = false
	_open_bank()


## Auto equip (2026-11-02): a bare slot the run's gear has a piece for gets the
## best wearable one; the summary says so.
func _wear_bare_slots() -> void:
	if character == null:
		return
	for entry in _loot_queue:
		if entry.result.sold.size() >= entry.loot.gear.size():
			continue
		var worn: Array[String] = chest.equip_bare_from(roster, CharactersScreen.courtyard_slot, entry.loot)
		if not worn.is_empty():
			entry["note"] = (str(entry.note) + "\n" if str(entry.note) != "" else "") + "Wearing now: " + ", ".join(worn)


## Shows the next run's loot summary, if any is waiting (the world waits behind it).
func _show_next_loot() -> void:
	if _loot_queue.is_empty():
		return
	var entry: Dictionary = _loot_queue.pop_front()
	touch.visible = false
	touch.release_all()
	get_tree().paused = pause_in_menu
	if not entry.loot.gear.is_empty() or entry.loot.gold > 0:
		SoundPlayer.sfx(&"chest_open")
		# The sting for the best piece comes in just after the chest cracks.
		var sting: StringName = ChestReveal.sting_for(entry.loot)
		get_tree().create_timer(0.35, true).timeout.connect(func(): SoundPlayer.sfx(sting))
	loot_summary.show_loot(entry.loot, entry.result, entry.xp, entry.levels, entry.note, entry.get("lesson", ""), character)
	if _better_gear() > 0:
		_better_tip_due = true


func _on_loot_summary_closed() -> void:
	if not _loot_queue.is_empty():
		_show_next_loot()
		return
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS
	if _better_tip_due:
		_better_tip_due = false
		var tip := Tips.take(&"better_piece")
		if tip != "":
			_say(tip)
			message_ticks = MESSAGE_TICKS * 2
	_ask_combat_options(true)


## Whether the Combat options card is due: once per account, after the first
## fight (a finished first Crypt floor, or the first summary of a run).
func combat_ask_due(after_run := false) -> bool:
	if AutoSettings.asked():
		return false
	return after_run or "crypt_1" in character.quests_done or character.level >= 2


func _ask_combat_options(after_run := false) -> void:
	if DisplayServer.get_name() == "headless" and not ask_in_headless:
		return
	if ask_card.is_open() or _menu_up() or not combat_ask_due(after_run):
		return
	_pause_for_card()
	ask_card.open()


func _on_combat_asked(_mask: int) -> void:
	_resume_after_card()


## Back from the chest: the character wears what was picked, by the chest.
func _on_chest_closed() -> void:
	get_tree().paused = false
	# Buttons still held from the menu don't count as new presses.
	bindings.poll()
	touch.visible = touch.wants_visible()
	character = chest.sheet
	start(&"armory")
	check_quests()
	_use_cooldown = USE_COOLDOWN_TICKS


## Back from the Skill book stand: the character carries the Skills picked there.
func _on_book_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	character = book_stand.sheet
	start(&"book")
	check_quests()
	_use_cooldown = USE_COOLDOWN_TICKS


## Looks at the character's quests: finished ones pay their reward into the
## account chest and are saved, and the top bar names the one to do now.
func check_quests() -> void:
	_quest_ticks = 0
	_quest_stop_of = null
	var account := AccountStore.load_saved(account_path)
	var ctx := QuestBook.Context.live(account)
	var done := QuestBook.refresh(character, ctx)
	if not done.is_empty():
		AccountStore.save(account, account_path)
		roster.save()
		SoundPlayer.sfx(&"quest_done")
		_say(QuestBook.summary(done))
	var lines := QuestBook.tracker_lines(character, ctx)
	_quest_title = lines[0]
	_quest_lines = lines[1]
	_skill_line = SkillQuests.tracker_line(character)
	var book_new := int(character.quest_flags.get(SkillQuests.BOOK_NEW, 0))
	if book_new > _book_new_heard:
		SoundPlayer.sfx(&"skill_learned")
	_book_new_heard = book_new
	if book_new > 0:
		var book_tip := Tips.take(&"skill_book")
		if book_tip != "":
			_say(book_tip)
			message_ticks = MESSAGE_TICKS * 2
	if CourtyardLayout.hall_available() and StopReveal.is_open(&"throne", character):
		var door_tip := Tips.take(&"throne_door")
		if door_tip != "":
			_say(door_tip)
			message_ticks = MESSAGE_TICKS * 2
	if character.has_pending():
		var tip := Tips.take(&"level_waiting")
		if tip != "":
			_say(tip)
			message_ticks = MESSAGE_TICKS * 2


## The menu's Quests button: the quest log.
func _open_quests() -> void:
	get_tree().paused = pause_in_menu
	touch.release_all()
	touch.visible = false
	var account := AccountStore.load_saved(account_path)
	quest_log.open(character, QuestBook.Context.live(account))


func _on_quest_log_closed() -> void:
	roster.save()
	check_quests()
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


func _say(text: String) -> void:
	message = text
	message_ticks = MESSAGE_TICKS


func _input(event: InputEvent) -> void:
	if ((event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)):
		get_viewport().set_input_as_handled()
		_back()


## Esc, Start or the touch Menu button: opens the menu (the Armory closes
## itself, and the menu its own).
func _back() -> void:
	if not _menu_up():
		touch.release_all()
		touch.visible = false
		menu.open()


## A Helper lesson leaves for the Tutorial scene: the character comes back to
## the spot it stood on.
func _on_lesson(level: int) -> void:
	return_from = feet()
	helper.teach_now(level)


## Back from the menu: the character takes the controls again.
func _on_menu_closed() -> void:
	# Buttons still held from the menu don't count as new presses.
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## A Training pen setting changed: the pen starts again with it (the character
## stays where it stands, with full Health).
func _on_pen_changed() -> void:
	view.show_hitboxes = pen_options.show_hitboxes
	view.frame_by_frame = pen_options.frame_by_frame
	sim = make_sim(character, &"", pen_options, feet())
	view.sim = sim
	touch.sim = sim
	view.clear_popups()


func _leave() -> void:
	get_tree().change_scene_to_file(KINGDOM)


## The Herald's menu (Online or Offline), over the courtyard.
func open_herald() -> void:
	get_tree().paused = pause_in_menu
	touch.release_all()
	touch.visible = false
	herald_menu.sheet = character
	herald_menu.open(is_online())


## Whether this courtyard is a server's (Online mode).
func is_online() -> bool:
	return false


func _on_herald_online() -> void:
	if is_online():
		_on_gate_closed()
		_say("You are already online.")
		return
	get_tree().paused = false
	get_tree().change_scene_to_file(ONLINE_SCENE)


func _on_herald_offline() -> void:
	if is_online():
		get_tree().paused = false
		_go_offline()
		return
	_on_gate_closed()
	_say("You are already in your own castle.")


## Online mode only: leaves the room and plays the same character in the offline castle.
func _go_offline() -> void:
	pass


## How strongly the minimap draws: MINIMAP_FADED while a fighter's body or the
## training pen is under it on screen, so it never hides them.
func _minimap_alpha() -> float:
	var box := Rect2(MINIMAP_AT, minimap.size_px()).grow(40.0)
	for f in sim.fighters:
		var at := view.window_pos(f.pos)
		if box.intersects(Rect2(at - Vector2(30, 110), Vector2(60, 120))):
			return MINIMAP_FADED
	# The training pen too: its fence and dummy are what you walk toward.
	var pen := LAYOUT.pen
	var top_left := view.window_pos(pen.position * CombatSim.UNITS_PER_PX)
	var bottom_right := view.window_pos(pen.end * CombatSim.UNITS_PER_PX)
	if box.intersects(Rect2(top_left, bottom_right - top_left)):
		return MINIMAP_FADED
	return 1.0


## The "Next:" line under the quest note.
func _guide_text(guide: StringName) -> String:
	var line := QuestGuide.next_text(guide)
	if guide == &"trainer" and character.has_pending():
		line += ": you have levels to spend"
	return line


func _use_names() -> String:
	return bindings.use_names()


## The character's name and level, what the spot they stand at does, the
## last message and, out of the pen, the controls.
func _draw_overlay() -> void:
	if sim == null:
		return
	if not in_pen:
		draw_color_square(Vector2(24, 22), own_color())
		_overlay.draw_string(_title_font, Vector2(46, 40), character.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
			STYLE.grace)
		var family := FamilyColor.parse(character.family_color)
		if family.a > 0.0:
			_overlay.draw_rect(Rect2(Vector2(24, 46), Vector2(maxf(_title_font.get_string_size(character.name,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 22.0, 60.0), 3)), family)
		_overlay.draw_string(_font, Vector2(24, 64), "Level %d   %s" % [character.level, place],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.bone)
		if place == YARD_PLACES[&"dungeon"]:
			_overlay.draw_string(_font, Vector2(24, 88), staging_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				STYLE.grace_pale)
		# Above the XP bar's line.
		_overlay.draw_string(_font, Vector2(24, 676),
			"Walk: %s / stick    Use: %s    Menu: Esc / %s" % [
				_move_names(), _use_names(), Gamepads.button_name(JOY_BUTTON_START)],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STYLE.bone, 0.75))
	if not tour_active and not in_pen and _quest_title != "":
		var rows := 1 + int(_quest_lines != "") + int(guide_spot() != &"") + int(_skill_line != "")
		var band := Rect2(QUEST_BAND.position, Vector2(QUEST_BAND.size.x, 12.0 + rows * QUEST_LINE_STEP))
		_overlay.draw_rect(band, Color(STYLE.ink, QUEST_BAND_ALPHA))
		_overlay.draw_string(_font, Vector2(340, 36), _quest_title, HORIZONTAL_ALIGNMENT_LEFT, 640, 17, STYLE.grace_pale)
		if _quest_lines != "":
			_overlay.draw_string(_font, Vector2(340, 58), _quest_lines, HORIZONTAL_ALIGNMENT_LEFT, 640, 14,
				Color(STYLE.bone, 0.8))
	if (tour_hint_on or first_steps_on) and not in_pen:
		_draw_pointer(tour_target())
	if tour_active and not in_pen:
		_draw_tour()
	else:
		var guide := guide_spot()
		if guide != &"":
			_overlay.draw_string(_font, Vector2(340, 80), _guide_text(guide), HORIZONTAL_ALIGNMENT_LEFT, 640, 15,
				STYLE.grace)
			_draw_pointer(spot_area(guide))
		if not in_pen and _skill_line != "":
			_overlay.draw_string(_font, Vector2(340, 102 if guide != &"" else 80), _skill_line,
				HORIZONTAL_ALIGNMENT_LEFT, 640, 14, Color(STYLE.bone, 0.7))
	if level_up_waiting() and not tour_active:
		_draw_level_up_chip()
	if not in_pen:
		_draw_closed_signs()
		if minimap == null:
			minimap = CourtyardMinimap.new(LAYOUT)
		minimap.draw(_overlay, MINIMAP_AT, Vector2(feet()), own_color(), STYLE, other_dots(), _minimap_alpha())
	if work != null and work.active:
		var feet_at := view.window_pos(sim.fighters[0].pos)
		work.draw(_overlay, feet_at + Vector2(0, -120), feet_at + Vector2(0, 44), _font, STYLE)
	elif work != null:
		work.draw(_overlay, view.window_pos(sim.fighters[0].pos) + Vector2(0, -120), Vector2.ZERO, _font, STYLE)
	if not spot.is_empty() and not (work != null and work.active):
		var text := "%s   (%s)" % [_spot_text(spot.id), _use_names()]
		# Under the character's feet, so it never leaves the screen at the doors.
		var under := view.window_pos(sim.fighters[0].pos) + Vector2(0, 48)
		_bubble(Vector2(clampf(under.x, 260, 1020), minf(under.y, 660)), text, STYLE.bone)
	if message_ticks > 0:
		var alpha := clampf(message_ticks / 30.0, 0.0, 1.0)
		_bubble(Vector2(640, 250), message, Color(STYLE.grace, alpha), alpha)


## The pulsing Level up chip under the place's name (the guide arrow points at the Trainer).
func _draw_level_up_chip() -> void:
	var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 250.0)
	_bubble(Vector2(150, 88), "LEVEL UP!", Color(STYLE.grace, pulse))


## A "Closed" board over each stop the character has not earned yet, when it is on screen.
func _draw_closed_signs() -> void:
	for id in StopReveal.closed_ids(character):
		for s in LAYOUT.spots():
			if s.id != id:
				continue
			var area: Rect2i = s.area
			if id == &"throne":
				# The hall's board hangs on its shut doors, not on the throne inside.
				area = LAYOUT.hall_door()
			var top := view.window_pos((area.position + Vector2i(area.size.x / 2, 0)) * CombatSim.UNITS_PER_PX)
			if top.x < -80 or top.x > 1360 or top.y < -40 or top.y > 760:
				continue
			_bubble(top + Vector2(0, -26), "CLOSED", Color(STYLE.bone, 0.85))


## The color of this player's square and dot (a player's id picks it online).
func own_color() -> Color:
	return DungeonMinimap.player_color(STYLE, 0)


## The other players for the minimap: {"pos": Vector2 (castle pixels), "color"}.
func other_dots() -> Array:
	return []


## A small square in a player's color, its top-left corner at `at`.
func draw_color_square(at: Vector2, color: Color, size := 16.0) -> void:
	_overlay.draw_rect(Rect2(at - Vector2(1, 1), Vector2(size + 2, size + 2)), STYLE.ink)
	_overlay.draw_rect(Rect2(at, Vector2(size, size)), color)


## Whether stat points wait at the Trainer, and the character
## is out in the courtyard (not in the pen or at the Trainer's rack already).
func level_up_waiting() -> bool:
	return not in_pen and character.has_pending() and spot.get("id", &"") != &"trainer" \
		and LAYOUT.yard_at(feet()) == &""


## Puts the character at the Trainer's rack.
func go_to_trainer() -> void:
	teleport(LAYOUT.spawn_trainer, &"trainer")


## The tour's line at the top and a marker over the place to go to, or an
## arrow at the screen's edge pointing toward it.
func _draw_tour() -> void:
	var stop: TourStop = TOUR.stops[tour_index]
	_bubble(Vector2(640, 28), "Kingdom tour %d of %d: %s" % [tour_index + 1, TOUR.stops.size(), stop.instruction],
		STYLE.grace_pale)
	_overlay.draw_string(_font, Vector2(24, 650), "Talk to the Helper to end the tour.", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 14, Color(STYLE.bone, 0.7))
	_draw_pointer(tour_target())


## A marker over `area` when it is on screen, else an arrow at the screen's
## edge pointing toward it. Shared by the tour and the quest guide.
func _draw_pointer(area: Rect2i) -> void:
	var p := view.window_pos(area.get_center() * CombatSim.UNITS_PER_PX)
	var bob := sin(Time.get_ticks_msec() / 200.0) * 6.0
	var color := STYLE.grace
	if Rect2(40, 90, 1200, 590).has_point(p):
		var tip := p + Vector2(0, -34 + bob)
		_overlay.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-12, -18), tip + Vector2(12, -18)]), color)
	else:
		var mid := Vector2(640, 360)
		var at := Vector2(clampf(p.x, 50, 1230), clampf(p.y, 100, 670))
		var dir := (p - mid).normalized()
		var side := Vector2(-dir.y, dir.x)
		_overlay.draw_colored_polygon(PackedVector2Array([at + dir * 16, at - dir * 10 + side * 12, at - dir * 10 - side * 12]), color)


## "In the staging area: 2 of 4": who goes down with the Gatekeeper.
func staging_text() -> String:
	return "In the staging area: %d of %d" % [staging_party().size(), DungeonRun.MAX_PARTY]


func _spot_text(id: StringName) -> String:
	var closed := closed_reason(id)
	if closed != "":
		return closed
	match id:
		&"arena":
			return "Speak to the Warden: start a Survivor mode run"
		&"duel_pit":
			return "Speak to the Pit Marshal"
		&"online":
			return "Speak to the Herald"
		&"gatekeeper":
			return "Speak to the Gatekeeper"
		&"armory":
			return "Open the Armory"
		&"blacksmith":
			return "Visit the Celestial Blacksmith"
		&"kingdom_bank":
			return "Open the Kingdom Bank"
		&"wardrobe":
			return "Open the Wardrobe"
		&"book":
			return "Read the Skill book"
		&"trainer":
			return "Speak to the Trainer"
		&"helper":
			return "Speak to the Helper"
		&"weapon_master":
			return "Speak to the Weapon Master"
		&"timeline":
			return "Speak to the Timeline Manager"
		&"gambler":
			return "Try your luck with the Gambler"
		&"marshal":
			return "Speak to the Marshal"
		&"throne":
			return "Sit at the throne: the Kingdom's name, level and treasury"
		&"table":
			return "The castle table: build and upgrade"
		&"map":
			return "The map table: the realm, your land and its gold"
		&"roll":
			return "The roll of fighters: swear a fighter in"
		&"tree":
			return "The Great Tree: spend the points your Renown earned"
		&"open_world":
			return "The Open World gate: coming soon" if not LAYOUT.open_world_open else "Take the road out"
		&"duel0", &"duel1":
			return "Duel mark P%d" % (CourtyardLayout.duel_mark_of(id) + 1)
		&"stands":
			return "Spectator stands"
		&"hearth":
			return "The hearth: stir a pot of Food into a feast"
		&"feast":
			return "The long table: eat a serving of the feast"
		&"work_farm":
			return "Threshing floor: work for Food"
		&"work_lumber":
			return "Woodyard: work for Timber"
		&"work_quarry":
			return "Stoneyard: work for Stone"
		&"work_build":
			return "Scaffold: hammer time off the order"
		&"work_pond":
			return "Fish pond: fish for Food"
		&"work_stall":
			return "Merchant's stall: haggle for gold for the treasury"
		&"work_bench":
			return "Armourer's bench: make siege kits for the next siege"
		&"work_forge":
			return "The forge: temper steel for a free Recut at the Blacksmith"
	return ""


func _move_names() -> String:
	var keys := PackedStringArray()
	for action in ["move_up", "move_left", "move_down", "move_right"]:
		keys.append(bindings.describe(InputBindings.Device.KEYBOARD, action))
	return "".join(keys)


## A line of text on a dark plate, centered on `center`.
func _bubble(center: Vector2, text: String, color: Color, alpha := 1.0) -> void:
	var size := 18
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(center - Vector2(width / 2.0 + 14, 22), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85 * alpha))
	_overlay.draw_rect(rect, Color(STYLE.grace_dark, alpha), false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		color)
