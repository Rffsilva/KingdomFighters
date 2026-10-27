extends Node2D
## Kingdom mode: the character walks around their castle's courtyard. Out
## here only walking works (the fight kit is put away); standing at a door
## or the Armory and pressing Use picks it: the Arena (waves of soldiers), the
## Dungeon door (stairs down to the gate hall, east of the castle: the staging
## area, where the Gatekeeper's lectern opens the descent, dungeon_gate.gd),
## the Armory (its menu, gear_chest.gd), the Gemsmith's counter
## (gem_smith.gd) and the Celestial Jeweler's (celestial_jeweler.gd). Inside
## the training pen's fence the whole fight kit works, against a training
## dummy. The castle is wider than the screen: the camera follows the
## character, and the dueling ground lies to the left (Online mode: two
## players stand on its marks and fight, see online_courtyard.gd). The
## courtyard runs on the combat sim (its walls and fences are
## SimConfig.walls), so walking and the pen feel exactly like a fight.
## Esc (or the gamepad's Start, or the touch Menu button) opens the menu
## (courtyard_menu.gd): Resume, Character, Settings and Back to Kingdom.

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
const GemSmith := preload("res://scripts/game/gem_smith.gd")
const Jeweler := preload("res://scripts/game/celestial_jeweler.gd")
const KingdomBank := preload("res://scripts/game/kingdom_bank.gd")
const DungeonGate := preload("res://scripts/game/dungeon_gate.gd")
const DUNGEON := "res://scenes/dungeon.tscn"
const ARENA := "res://scenes/arena.tscn"
const DUEL_PIT := "res://scenes/duel_pit.tscn"
const CHARACTERS := "res://scenes/characters.tscn"
const HALL_PLACE := "Gate hall"
const CourtyardMenu := preload("res://scripts/game/courtyard_menu.gd")
## How much of the way the camera goes to the character each tick.
const CAMERA_FOLLOW := 0.15
## Ticks a message (e.g. "Use the door") stays on screen.
const MESSAGE_TICKS := 150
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

var sim: CombatSim
var xp_bar: XpBar
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
var character: CharacterSheet
var painter: CourtyardPainter
## The spot the character stands at (see CourtyardLayout.spots), or {}.
var spot := {}
var in_pen := false
var message := ""
var message_ticks := 0
## What the top left calls the place.
var place := "Castle courtyard"
var roster: CharacterRoster
var chest: GearChest
var smith: GemSmith
var jeweler: Jeweler
var helper: Helper
var kingdom_bank: KingdomBank
## The Kingdom Bank was opened from the gear chest's button: closing it
## brings the Armory back.
var _chest_to_kingdom := false
var gate: DungeonGate
var menu: CourtyardMenu
## What the top left calls the courtyard (the gate hall has its own name).
var home_place := ""
## What the menu's leave button says.
var leave_text := "Back to Kingdom"
## Whether the game pauses while the menu is open (Online mode's room can't).
var pause_in_menu := true
var _use_cooldown := 0
var _overlay := Node2D.new()
var _font: Font
var _title_font: Font


func _ready() -> void:
	SoundPlayer.music(&"courtyard")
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
	view.show_hitboxes = false
	view.plain_hud = true
	# The castle is taller than the screen now: the camera follows up and down too.
	view.scroll_vertical = true
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_child(_overlay)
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
	smith = GemSmith.new()
	smith.process_mode = Node.PROCESS_MODE_ALWAYS
	smith.account_path = account_path
	smith.closed.connect(_on_smith_closed)
	layer.add_child(smith)
	jeweler = Jeweler.new()
	jeweler.process_mode = Node.PROCESS_MODE_ALWAYS
	jeweler.account_path = account_path
	jeweler.closed.connect(_on_jeweler_closed)
	layer.add_child(jeweler)
	kingdom_bank = KingdomBank.new()
	kingdom_bank.process_mode = Node.PROCESS_MODE_ALWAYS
	kingdom_bank.account_path = account_path
	kingdom_bank.closed.connect(_on_kingdom_bank_closed)
	layer.add_child(kingdom_bank)
	helper = Helper.new()
	helper.closed.connect(_on_helper_closed)
	layer.add_child(helper)
	gate = DungeonGate.new()
	gate.process_mode = Node.PROCESS_MODE_ALWAYS
	gate.closed.connect(_on_gate_closed)
	gate.descend.connect(_on_descend)
	layer.add_child(gate)
	menu = CourtyardMenu.new(bindings, leave_text, pause_in_menu)
	menu.info_provider = func(): return CharacterInfo.text(sim, sim.fighters[0])
	menu.closed.connect(_on_menu_closed)
	menu.leave_pressed.connect(_leave)
	add_child(menu)
	var at := arrive_at
	arrive_at = &""
	start(at)


## Builds the courtyard's sim: the character at the spawn point (or by the
## chest, `at` = &"armory") and the training dummy in the pen.
func start(at := &"") -> void:
	sim = make_sim(character, at)
	view.sim = sim
	view.bounds = LAYOUT.bounds
	view.center_on(sim.fighters[0].pos)
	touch.sim = sim
	painter = CourtyardPainter.new(LAYOUT, STYLE, view)
	view.floor_drawer = painter.draw_ground
	view.props = painter.props()
	view.clear_popups()
	if at != &"":
		moved_to(at)


## The arena's rules with the courtyard's walls (duels are fought in it too).
static func arena_config() -> SimConfig:
	var config: SimConfig = CONFIG.duplicate()
	config.walls = LAYOUT.walls()
	config.arena_half_width = LAYOUT.half_width()
	config.arena_half_height = LAYOUT.half_height()
	return config


## Where a character appears (pixels) when it comes back from `at` (a spot's
## name: the chest, the shops, the Trainer, the hall, the door), or at the
## spawn point. The game server knows the same names (ServerCourtyard).
static func start_point(at := &"") -> Vector2i:
	match at:
		&"armory":
			return LAYOUT.spawn_armory
		&"gemsmith":
			return LAYOUT.spawn_gemsmith
		&"jeweler":
			return LAYOUT.spawn_jeweler
		&"kingdom_bank":
			return LAYOUT.spawn_kingdom_bank
		&"trainer":
			return LAYOUT.spawn_trainer
		&"helper":
			return LAYOUT.spawn_helper
		&"hall":
			return LAYOUT.hall_arrival
		&"door":
			return LAYOUT.spawn_door
	return LAYOUT.spawn


## The courtyard's sim for `c`: the arena's rules with the courtyard's walls.
static func make_sim(c: CharacterSheet, at := &"") -> CombatSim:
	var sim := CombatSim.new(arena_config(), randi())
	var player := c.to_preset(CATALOG.presets, BASE)
	var start := start_point(at)
	sim.add_fighter(player, start, 2)
	var dummy: FighterStats = DUMMY.duplicate()
	# Standing still: the pen is for trying the character's own moves.
	dummy.ai_attack_interval = 0
	sim.add_fighter(dummy, LAYOUT.dummy_spot, 3)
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


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	var state := bindings.poll()
	xp_bar.show_sheet(character, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), XP_CONFIG)
	var was_in_pen := in_pen
	in_pen = LAYOUT.in_pen(feet())
	if in_pen and not was_in_pen:
		_say("Your fight kit is ready inside the pen.")
	view.show_hud = in_pen
	place = HALL_PLACE if LAYOUT.in_hall(feet()) else home_place
	spot = {} if in_pen else spot_at(feet())
	painter.highlight = spot.get("id", &"")
	var use: bool = state.normal.pressed or Input.is_action_just_pressed("ui_accept")
	if _use_cooldown > 0:
		_use_cooldown -= 1
	elif not spot.is_empty() and use and not _menu_up():
		use_spot(spot.id)
		if chest.visible or smith.visible or jeweler.visible or kingdom_bank.visible or gate.visible:
			return
	step_world(filter_input(bindings.sim_input(state), in_pen))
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
	return chest.visible or smith.visible or jeweler.visible or kingdom_bank.visible or gate.visible or menu.is_open()


## The adventurers standing in the staging area, this one first: {name,
## level}. Online mode adds the other players in the hall.
func staging_party() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"name": character.name, "level": character.level, "archetype": character.archetype}]
	return out


## Why the Arena can't be entered now, or "". Open since 2026-10-27, when it
## became the wave Arena (arena.gd).
func arena_blocked() -> String:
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


## Uses a spot: the Arena door opens the Arena, the Dungeon door and the hall's
## stairs lead between the courtyard and the gate hall, the Gatekeeper and
## the chest open their menus (the courtyard waits while one is open).
func use_spot(id: StringName) -> void:
	match id:
		&"arena":
			var why := arena_blocked()
			if why != "":
				_say(why)
			else:
				get_tree().paused = false
				get_tree().change_scene_to_file(ARENA)
		&"duel_pit":
			var why := arena_blocked()
			if why != "":
				_say(why)
			else:
				get_tree().paused = false
				get_tree().change_scene_to_file(DUEL_PIT)
		&"dungeon":
			teleport(LAYOUT.hall_arrival, &"hall")
		&"hall_stairs":
			teleport(LAYOUT.spawn_door, &"door")
		&"gatekeeper":
			_open_gate()
		&"duel0", &"duel1":
			_say("Duels are fought online: pick Online in the main menu.")
		&"stands":
			_say("The stands are for watching duels: pick Online in the main menu.")
		&"armory":
			# The courtyard (and the touch controls) wait while the chest is open.
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			chest.open(roster, CharactersScreen.courtyard_slot)
		&"gemsmith":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			smith.open(roster, CharactersScreen.courtyard_slot)
		&"jeweler":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			jeweler.open(roster, CharactersScreen.courtyard_slot)
		&"trainer":
			# The Trainer's pages are on the Characters screen; leaving them comes back here.
			get_tree().paused = false
			CharactersScreen.trainer_slot = CharactersScreen.courtyard_slot
			get_tree().change_scene_to_file(CHARACTERS)
		&"kingdom_bank":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			_open_bank()
		&"helper":
			get_tree().paused = true
			touch.release_all()
			touch.visible = false
			helper.open()


func _open_gate() -> void:
	get_tree().paused = pause_in_menu
	touch.release_all()
	touch.visible = false
	var reason := descent_blocked()
	gate.sheet = character
	gate.open(staging_party(), reason == "", reason, joinable_runs())


## Parties down a dungeon with a seat free, for the Gatekeeper's menu: {run,
## text}. Only the Online courtyard has any.
func joinable_runs() -> Array:
	return []


## Back from the Gatekeeper's menu.
func _on_gate_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## The party goes down: the dungeon scene plays the run.
func _on_descend(run: DungeonRun) -> void:
	get_tree().paused = false
	DungeonRun.current = run
	get_tree().change_scene_to_file(DUNGEON)


## Back from the Gemsmith: the character wears what is left of its gear.
func _on_smith_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	character = smith.sheet
	start(&"gemsmith")
	_use_cooldown = USE_COOLDOWN_TICKS


## Back from the Celestial Jeweler: the character wears what is left of its
## gear (a piece can be destroyed there).
## Back from the Helper's menu: the character stands where it was.
func _on_helper_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


func _on_jeweler_closed() -> void:
	get_tree().paused = false
	bindings.poll()
	touch.visible = touch.wants_visible()
	character = jeweler.sheet
	start(&"jeweler")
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
	_use_cooldown = USE_COOLDOWN_TICKS


func _open_bank() -> void:
	kingdom_bank.remote_kingdom = _bank_kingdom()
	kingdom_bank.open(roster, CharactersScreen.courtyard_slot)


## The Kingdom whose bank the server keeps, or "" for the castle's own.
func _bank_kingdom() -> String:
	return ""


## The Armory's Kingdom Bank button: its menu steps aside for the kingdom
## chest's (pieces move between it and the Armory, a full chest refuses).
func _on_chest_kingdom_requested() -> void:
	_chest_to_kingdom = true
	chest.visible = false
	_open_bank()


## Back from the chest: the character wears what was picked, by the chest.
func _on_chest_closed() -> void:
	get_tree().paused = false
	# Buttons still held from the menu don't count as new presses.
	bindings.poll()
	touch.visible = touch.wants_visible()
	character = chest.sheet
	start(&"armory")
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


## Back from the menu: the character takes the controls again.
func _on_menu_closed() -> void:
	# Buttons still held from the menu don't count as new presses.
	bindings.poll()
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


func _leave() -> void:
	get_tree().change_scene_to_file(KINGDOM)


func _use_names() -> String:
	return "%s / Enter / %s" % [bindings.describe(InputBindings.Device.KEYBOARD, "normal"),
		Gamepads.button_name(JOY_BUTTON_A)]


## The character's name and level, what the spot they stand at does, the
## last message and, out of the pen, the controls.
func _draw_overlay() -> void:
	if sim == null:
		return
	if not in_pen:
		ArenaView.zoom_overlay(_overlay, Vector2.ZERO)
		_overlay.draw_string(_title_font, Vector2(24, 40), character.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
			STYLE.grace)
		_overlay.draw_string(_font, Vector2(24, 64), "Level %d   %s" % [character.level, place],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.bone)
		if place == HALL_PLACE:
			_overlay.draw_string(_font, Vector2(24, 88), staging_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				STYLE.grace_pale)
		ArenaView.zoom_overlay(_overlay, Vector2(0, 720))
		# Above the XP bar's line.
		_overlay.draw_string(_font, Vector2(24, 676),
			"Walk: %s / stick    Use: %s    Menu: Esc / %s" % [
				_move_names(), _use_names(), Gamepads.button_name(JOY_BUTTON_START)],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STYLE.bone, 0.75))
		ArenaView.zoom_overlay_end(_overlay)
	if not spot.is_empty():
		var text := "%s   (%s)" % [_spot_text(spot.id), _use_names()]
		# Under the character's feet, so it never leaves the screen at the doors.
		var under := view.to_screen(sim.fighters[0].pos) + Vector2(0, 48)
		_bubble(Vector2(clampf(under.x, 260, 1020), minf(under.y, 660)), text, STYLE.bone)
	if message_ticks > 0:
		var alpha := clampf(message_ticks / 30.0, 0.0, 1.0)
		_bubble(Vector2(640, 250), message, Color(STYLE.grace, alpha), alpha)


## "In the staging area: 2 of 4": who goes down with the Gatekeeper.
func staging_text() -> String:
	return "In the staging area: %d of %d" % [staging_party().size(), DungeonRun.MAX_PARTY]


func _spot_text(id: StringName) -> String:
	match id:
		&"arena":
			return "Enter the Arena"
		&"duel_pit":
			return "Enter the Duel Pit"
		&"dungeon":
			return "Go down to the gate hall"
		&"hall_stairs":
			return "Climb back up to the courtyard"
		&"gatekeeper":
			return "Speak to the Gatekeeper"
		&"armory":
			return "Open the Armory"
		&"gemsmith":
			return "Visit the Gemsmith"
		&"jeweler":
			return "Visit the Celestial Jeweler"
		&"kingdom_bank":
			return "Open the Kingdom Bank"
		&"trainer":
			return "Speak to the Trainer"
		&"helper":
			return "Speak to the Helper"
		&"duel0", &"duel1":
			return "Duel mark P%d" % (CourtyardLayout.duel_mark_of(id) + 1)
		&"stands":
			return "Spectator stands"
	return ""


func _move_names() -> String:
	var keys := PackedStringArray()
	for action in ["move_up", "move_left", "move_down", "move_right"]:
		keys.append(bindings.describe(InputBindings.Device.KEYBOARD, action))
	return "".join(keys)


## A line of text on a dark plate, centered on `center`.
func _bubble(center: Vector2, text: String, color: Color, alpha := 1.0) -> void:
	var size := 18
	ArenaView.zoom_overlay(_overlay, center)
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(center - Vector2(width / 2.0 + 14, 22), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85 * alpha))
	_overlay.draw_rect(rect, Color(STYLE.grace_dark, alpha), false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		color)
	ArenaView.zoom_overlay_end(_overlay)
