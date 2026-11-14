class_name ThroneRoom
extends Node2D
## The throne room (The castle, step 1): the Kingdom's seat, behind the door on the keep's steps, open from level 10.
## A hall the character walks (the courtyard's own sim and walls, only walking works), with four stations: the throne
## (the Kingdom's name, level, Renown, treasury and ledger, the reward, who may do what), the castle table (the
## buildings), the map table (the realm map) and the roll of fighters (sworn fighters for sieges). Interact uses a station or the door; Esc, Start or
## the touch Menu button go back to the courtyard. Online members use the same stations on the server's Kingdom, and
## see each other walk: the Online courtyard hands its open WorldLink over (`online`), the link's place is the hall
## (WorldLink.PLACE_HALL) and OnlineWorld shows the players of the same place; leaving puts the courtyard back with the
## same link (OnlineMode.resume).
## Gamepad: stick walks, A uses. Keyboard: arrows or WASD, Enter. Touch: stick and the Use button.

const OPEN_LEVEL := ThroneRoomLayout.OPEN_LEVEL
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const LAYOUT: ThroneRoomLayout = preload("res://data/kingdom/throne_room.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const ONLINE := "res://scenes/online.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const ThroneRoomPainter := preload("res://scripts/game/throne_room_painter.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const ThroneMenu := preload("res://scripts/game/throne_menu.gd")
const CastleTable := preload("res://scripts/game/castle_table.gd")
const RollMenu := preload("res://scripts/game/roll_menu.gd")
const GreatTree := preload("res://scripts/game/great_tree.gd")
const RealmMap := preload("res://scripts/game/realm_map.gd")
const USE_COOLDOWN_TICKS := 15
const CAMERA_FOLLOW := 0.15
## Pixels above a fighter where another player's name stands.
const NAME_HEIGHT := 112.0
## Where the character is saved (tests use their own file).
static var roster_path := ""
static var account_path := ""
## The Online Kingdom the courtyard was in ("" = the device's own), read once on entering.
static var kingdom := ""
## Set by the Online courtyard when it goes in: {link, back} (`back` is what OnlineMode.resume needs). Read once.
static var online := {}

var sim: CombatSim
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
var character: CharacterSheet
var roster: CharacterRoster
var painter: ThroneRoomPainter
var spot := {}
var throne_menu
var table_menu
var roll_menu
var tree_menu
## The realm map screen (RealmMap), made once a `desk` is handed over.
var map_menu
## The realm map's desk (the object the screen talks to: realm(), config(), keep_level(), refresh(), collect(),
## begin_attack(), settle_attack()). Whoever builds the room hands it over before _ready or with set_desk().
static var realm_desk = null
## The code of the Online Kingdom whose Castle the server keeps, or "" for the device's own.
var remote_kingdom := ""
## The room's open link and the others in the hall, when the Online courtyard came in.
var link: WorldLink
var world: OnlineWorld
var _back := {}
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
var _overlay := Node2D.new()
var _font: Font
var _use_cooldown := USE_COOLDOWN_TICKS
var _use_armed := false


## Whether the room is shown to players.
static func available() -> bool:
	return ThroneRoomLayout.available()


## Whether `sheet` may go in.
static func is_open(sheet: CharacterSheet) -> bool:
	return sheet != null and sheet.level >= OPEN_LEVEL


## The sim's rules: the courtyard's, with the room's size and its solid pieces.
static func room_config() -> SimConfig:
	return LAYOUT.room_config(CONFIG)


static func make_sim(c: CharacterSheet) -> CombatSim:
	var sim := CombatSim.new(room_config(), randi())
	sim.add_fighter(c.to_preset(CATALOG.presets, BASE), LAYOUT.spawn, 0)
	return sim


func _ready() -> void:
	SoundPlayer.music(&"hall")
	SoundPlayer.ambience(&"")
	SoundPlayer.space(&"keep")
	SoundPlayer.sfx(&"castle_door")
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	get_tree().root.size_changed.connect(func(): TouchControls.fit_screen(get_tree().root))
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	remote_kingdom = kingdom
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	var slot := _slot()
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if character == null:
		open_scene.call_deferred(COURTYARD)
		return
	KingdomDues.refresh_oath(character, remote_kingdom, account_path)
	view = ArenaView.new()
	view.bindings = bindings
	view.plain_hud = true
	view.show_hitboxes = false
	view.show_hud = false
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.zoom = ArenaView.CLOSE_ZOOM
	view.add_overlay(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(leave)
	add_child(touch)
	var layer := CanvasLayer.new()
	add_child(layer)
	throne_menu = _make_menu(ThroneMenu.new(), layer)
	table_menu = _make_menu(CastleTable.new(), layer)
	table_menu.open_map = func():
		table_menu.close()
		use_spot(&"map")
	roll_menu = _make_menu(RollMenu.new(), layer)
	tree_menu = _make_menu(GreatTree.new(), layer)
	map_menu = _make_menu(RealmMap.new(), layer)
	map_menu.desk = realm_desk if realm_desk != null else RealmDesk.current()
	map_menu.attack_started.connect(func(_territory: int, kit: Dictionary):
		if map_menu.desk is RealmDesk:
			get_tree().paused = false
			RealmDesk.march(map_menu.desk, kit, get_tree()))
	map_menu.defence_started.connect(func(kit: Dictionary):
		if map_menu.desk is RealmDesk:
			get_tree().paused = false
			RealmDesk.hold(map_menu.desk, kit, get_tree()))
	sim = make_sim(character)
	if not online.is_empty():
		_join_room()
	view.sim = sim
	view.bounds = LAYOUT.bounds
	view.center_on(sim.fighters[0].pos)
	touch.sim = sim
	painter = ThroneRoomPainter.new(LAYOUT, STYLE, view)
	view.floor_drawer = painter.draw_ground
	view.props = painter.props()
	view.light_scene(painter.ambient(), painter.light_sources)
	_read_levels()
	touch.visible = touch.wants_visible()


## The Online courtyard's link goes on here: the other players of the hall are replicas in this sim.
func _join_room() -> void:
	link = online.link
	_back = online.back
	online = {}
	link.set_place(WorldLink.PLACE_HALL)
	link.ended.connect(_on_link_ended)
	if remote_kingdom != "":
		# Friends in an attack: the map table marches whoever stands round it, through the Kingdom's server.
		map_menu.party_start = func(territory: int): link.request_attack(territory)
		map_menu.party_defend = func(): link.request_defence()
		link.descent_refused.connect(func(text: String): map_menu.party_refused(text))
		link.descent_started.connect(_on_descent_started)
	world = OnlineWorld.new(link, sim, CATALOG.presets, BASE)
	world.roster_changed.connect(func(): view.clear_popups())


func _on_link_ended(reason: String) -> void:
	OnlineMode.notice = reason
	get_tree().paused = false
	open_scene.call(ONLINE)


func _make_menu(menu, layer: CanvasLayer):
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.account_path = account_path
	menu.closed.connect(_on_menu_closed)
	layer.add_child(menu)
	return menu


## Points the Kingdom's tree has waiting, as last read (_read_levels).
var _tree_points := 0


## Whether the Great Tree shows: the Kingdom has a point, or the account has a character who reached the tree's level (30).
func tree_open() -> bool:
	if _tree_points > 0:
		return true
	for c in roster.slots:
		if c != null and c.level >= PassiveEffects.CONFIG.open_level:
			return true
	return false


## The castle table's model shows the Kingdom's real buildings: the device's own, or the server's for an Online Kingdom.
func _read_levels() -> void:
	painter.tree_shown = tree_open()
	if remote_kingdom == "":
		var realm := AccountStore.load_saved(account_path).realm
		painter.levels = realm.buildings.duplicate()
		_tree_points = realm.tree_points()
		painter.tree_shown = tree_open()
		painter.points_waiting = _tree_points > 0
		painter.tree_ranks = realm.tree_ranks()
	else:
		var sync := VaultSync.service()
		if sync != null:
			sync.request({"op": "realm_get", "kingdom": remote_kingdom}, func(a: Dictionary):
				if a.get("ok", false) and painter != null:
					var realm := KingdomState.from_dict(a.get("realm", {}))
					painter.levels = realm.buildings.duplicate()
					_tree_points = realm.tree_points()
					painter.tree_shown = tree_open()
					painter.points_waiting = _tree_points > 0
					painter.tree_ranks = realm.tree_ranks())


func _menu_up() -> bool:
	return throne_menu.visible or table_menu.visible or roll_menu.visible or map_menu.visible or tree_menu.visible


func feet() -> Vector2i:
	return sim.fighters[0].pos / CombatSim.UNITS_PER_PX


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	var state := bindings.poll()
	spot = {} if _menu_up() else LAYOUT.spot_at(feet())
	if spot.get("id", &"") == &"tree" and not tree_open():
		spot = {}
	painter.highlight = spot.get("id", &"")
	painter.watch_at = Vector2(feet())
	painter.watching = true
	touch.interact_name = "" if spot.is_empty() else "Use"
	var use: bool = state.interact.pressed
	if not use:
		_use_armed = true
	elif not _use_armed:
		use = false
	if _use_cooldown > 0:
		_use_cooldown -= 1
	elif not spot.is_empty() and use and not _menu_up():
		use_spot(spot.id)
		if _menu_up():
			return
	var walk := SimInput.new()
	walk.move_dir = bindings.sim_input(state).move_dir
	if world != null:
		world.step(SimInput.new() if _menu_up() else walk)
	else:
		var inputs: Array[SimInput] = [walk]
		sim.step(inputs)
	view.on_step(sim.events)
	view.center_on(sim.fighters[0].pos, CAMERA_FOLLOW)
	_overlay.queue_redraw()


## Uses a station: opens its menu, or leaves by the door.
func use_spot(id: StringName) -> void:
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
		&"door":
			leave()
			return
	if menu == null:
		return
	# Online the room goes on behind the menu (the link must keep ticking): the character just stands.
	get_tree().paused = link == null
	touch.release_all()
	touch.visible = false
	menu.remote_kingdom = remote_kingdom
	menu.open(roster, _slot())


func _on_menu_closed() -> void:
	_read_levels()
	get_tree().paused = false
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS
	_use_armed = false


## The host started a siege (the party marched from the map table): the ones in it go to the battle, the siege takes the
## room's link over and brings it back here when it is left.
func _on_descent_started(setup: Dictionary, ids: Array) -> void:
	if link == null or not ids.has(link.my_id) or not WorldLink.is_attack_setup(setup):
		return
	var siege := OnlineSiege.new(link, setup, ids, _back)
	siege.from_throne = true
	OnlineSiege.current = siege
	SoundPlayer.space(&"")
	link = null
	get_tree().paused = false
	open_scene.call("res://scenes/battle.tscn")


## Back to the courtyard, onto the keep's steps by the door.
func leave() -> void:
	if _menu_up():
		return
	SoundPlayer.space(&"")
	load("res://scripts/game/courtyard.gd").arrive_at = &"throne"
	if link != null:
		link.set_place(WorldLink.PLACE_COURTYARD)
		link.release_listeners()
		var back := _back.duplicate()
		back.link = link
		OnlineMode.resume = back
		link = null
		open_scene.call(ONLINE)
		return
	open_scene.call(COURTYARD)


func _exit_tree() -> void:
	if link != null:
		link.close()


func _input(event: InputEvent) -> void:
	if ((event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)):
		if not _menu_up():
			get_viewport().set_input_as_handled()
			leave()


func _draw_overlay() -> void:
	if sim == null:
		return
	if world != null and link != null:
		for id in link.remotes:
			var f := world.fighter_of(id)
			if f != null:
				var tag: String = link.remotes[id].sheet.name
				var width := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				var at := view.window_pos(f.pos) - Vector2(width / 2.0, NAME_HEIGHT)
				_overlay.draw_string(_font, at, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.bone)
	_overlay.draw_string(_font, Vector2(24, 40), character.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, STYLE.grace)
	_overlay.draw_string(_font, Vector2(24, 64), "Level %d   Throne room" % character.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.bone)
	_overlay.draw_string(_font, Vector2(24, 676), "Walk: stick / arrows    Use: A / Enter    Leave: Esc / Start", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STYLE.bone, 0.75))
	if not spot.is_empty():
		var under := view.window_pos(sim.fighters[0].pos) + Vector2(0, 48)
		var text := "%s   (Use)" % spot_text(spot.id)
		_overlay.draw_string(_font, Vector2(clampf(under.x, 260, 1020) - 120, minf(under.y, 660)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, STYLE.grace_pale)


## The roster slot of the character in the courtyard (set by the characters screen).
static func _slot() -> int:
	return load("res://scripts/game/characters_screen.gd").courtyard_slot


static func spot_text(id: StringName) -> String:
	match id:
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
		&"door":
			return "Back to the courtyard"
	return ""
