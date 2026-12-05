extends Node2D
## The Open World (docs/design/open-world.md, goblin-lands.md): an outing into a region, the Scrapmoor first. A map the
## seed made (WorldMap), played in the combat sim by a WorldRunner (camps that come in asleep, wake, give a chest),
## drawn by WorldPainter with the view-only life of WorldAlive on top. The whole fight kit works, solo. Walk, wake a
## camp, win, Interact at its chest; Interact at the castle gate (or Esc, Leave) goes home to the courtyard. A fall wakes you at the
## outpost with the unopened chests of cleared camps lost. XP and the coins you picked up are kept whatever happens;
## chests are paid into the Armory the moment they open (closing the game loses nothing).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const DUNGEON := "res://scenes/dungeon.tscn"
const ONLINE := "res://scenes/online.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const CourtyardMenu := preload("res://scripts/game/courtyard_menu.gd")
const CourtyardScene := preload("res://scripts/game/courtyard.gd")
const Painter := preload("res://scripts/game/world_painter.gd")
const CAMERA_FOLLOW := 0.15
## A god's arena is drawn from further back and the camera looks from the player toward the god's chest,
## so the whole god stays on screen (art review 2026-11-10: at melee range its head left the screen).
const GOD_ZOOM := 0.85
## A god bigger than this size (percent) is seen from further back still, so its head stays under the boss bar's
## lower edge (Ulgrim at 504% had his cap behind the bar, 2026-11-13).
const GOD_FIT_SIZE := 340.0
## How far of the way from the player to the god's chest the camera looks, and at most how far (px).
const GOD_LOOK := 0.6
const GOD_LOOK_MAX := 280.0
## The god's chest, as a share of its height (a fighter is FIGHTER_PX tall at size 100%).
const GOD_CHEST := 0.5
const FIGHTER_PX := 100.0
const MESSAGE_TICKS := 150
## Ticks of lying down before the party stands up at the outpost.
## Shorter names than a boss unit's, for the messages.
const FALL_TICKS := WorldGame.FALL_TICKS
## Ticks after a use before the next counts, and after the scene opens.
const USE_COOLDOWN := 20
## The minimap: top right, its size on screen, and how close counts as seen (pixels).
const MAP_AT := Vector2(1078, 70)
const MAP_SIZE := 170.0
## The full map's size on screen (px).
const FULL_MAP_SIZE := 440.0
## How far the Use prompt rises per unit of the phone's HUD scale (the Skill bar's height and gap).
const PROMPT_LIFT := 100.0
const SEEN_PX := 1700
## How far the camera looks past the land's sides, top and bottom (screen pixels), so a character at the
## map's edge stands clear of the bars, the minimap and the Skill bar.
const EDGE_ROOM := Vector3(260.0, 160.0, 110.0)
static var roster_path := ""
var _map_alpha := 1.0
static var account_path := ""

var open_scene := func(path: String): get_tree().change_scene_to_file(path)

var run: WorldRun
## An online party's outing (null alone): its game holds the map, the sim and the runner; the session plays it.
var online: OnlineOuting
## Online through the game server: it pays what the outing made when this player walks out.
var server_pays := false
var _left := false
var _server_chests := 0
var _god_chest := false
## Per chest opened Online, in order: the field boss unit whose chest it was, "-" for any other (the server rolls the uniques).
var _server_units: Array[String] = []
var map: WorldMap
var sim: CombatSim
var runner: WorldRunner
var painter: Painter
var alive: WorldAlive
## The small sound of a camp at work, by purpose (the civilians WorldAlive draws do the same jobs).
const CAMP_SOUNDS := {
	&"cook": &"amb_stir", &"stew_pit": &"amb_stir",
	&"gambling": &"amb_dice", &"blood_pit": &"amb_dice",
	&"smithy": &"amb_forge", &"war_forge": &"amb_forge", &"scale_forge": &"amb_forge",
	&"bomb_shed": &"amb_fuse", &"pig_pen": &"amb_pig", &"wolf_pen": &"amb_howl",
	&"drum_hall": &"amb_drum", &"warband": &"amb_drum",
	&"vigil": &"amb_chant", &"reliquary": &"amb_chant", &"ossuary": &"amb_chant", &"sun_shrine": &"amb_chant",
	&"quarry": &"amb_dig", &"moss_farm": &"amb_dig", &"gallows": &"amb_bones", &"charnel": &"amb_bones",
}
var _emitters := AmbienceEmitters.new(9)
## The Barrowfields' warnings the sim has no event for (BarrowWatch).
var _barrow_watch := BarrowWatch.new()
var view: ArenaView
var roster: CharacterRoster
var account: AccountChest
var character: CharacterSheet
var bindings := InputBindings.new()
var touch: TouchControls
var menu: CourtyardMenu
var xp_bar: XpBar
var me := 0
var message := ""
var message_ticks := 0
## "" while out, "left" once the outing is banked.
var outcome := ""
## How long the bounty board's list stays up.
## The Quartermaster's and the bounty board's window (WorldDesk).
var desk: WorldDesk
## What the chests opened this outing hold (paid into the Armory as they open), for the summary.
var loot_total := ChestLoot.new()
var result_total := {"stored": [], "sold": [], "gold": 0}
var levels_gained := 0
var xp_banked := 0
## The same XP as the character is paid (with the Training yard), for what the end screens show.
var xp_paid := 0
## Camps, landmarks and the gates seen so far (the minimap shows them), by key.
var seen := {}
var _beacon := false
var _fall_ticks := 0
var _cooldown := USE_COOLDOWN
## An online party: the Quartermaster was asked, the next tick's input carries it.
var _restock_ask := false
## An online party: the flame was asked for, the next tick's input carries it.
var _flame_ask := false
## The full map is up (M, the pad's View, a tap on the minimap), the lattice cells seen so far (fog for the rest), and the
## fade of a ride on a flame (1 to 0, in the boss's color). View-side only.
var _map_open := false
var _cells_seen := {}
var _fade := 0.0
var _fade_color := Color.WHITE
var _last_px := Vector2i.ZERO
var _overlay := Node2D.new()
var _font: Font
var _prompt := ""


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	get_tree().root.size_changed.connect(func(): TouchControls.fit_screen(get_tree().root))
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	account = AccountStore.load_saved(account_path)
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if character == null:
		open_scene.call.call_deferred(COURTYARD)
		return
	online = OnlineOuting.current
	OnlineOuting.current = null
	if online != null:
		run = online.game.run
	else:
		run = WorldRun.current if WorldRun.current != null else WorldRun.go(character)
	WorldRun.current = null
	WorldRun.note_visit(character, run.region)
	SoundPlayer.music(run.region.music)
	if run.region.god != null:
		# The god is awake from the first tick: its own track, when it has one.
		var god_track: StringName = run.region.boss_music.get(StringName(String(run.region.god.unit).trim_prefix(run.region.unit_prefix)), &"")
		if god_track != &"" and ContentPacks.the().may_exist("res://audio/music/%s.ogg" % god_track):
			SoundPlayer.music(god_track)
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
	view.side_margin = EDGE_ROOM.x
	view.top_margin = EDGE_ROOM.y
	view.bottom_margin = EDGE_ROOM.z
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_overlay(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(_back)
	add_child(touch)
	# An online party plays on behind the menu: it never pauses.
	menu = CourtyardMenu.new(bindings, "Back to the courtyard", online == null)
	menu.over_skill_bar = true
	menu.sheet = character
	menu.closed.connect(_on_menu_closed)
	menu.leave_pressed.connect(func(): finish("left"))
	add_child(menu)
	desk = WorldDesk.new()
	desk.restock_pressed.connect(_quartermaster)
	desk.claim_pressed.connect(_claim_bounties)
	desk.closed.connect(_on_menu_closed)
	add_child(desk)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	xp_bar = XpBar.new()
	layer.add_child(xp_bar)
	get_tree().set_auto_accept_quit(false)
	build()


func build() -> void:
	if online != null:
		map = online.game.map
		sim = online.game.sim
		runner = online.game.runner
		me = online.side
		online.link.ended.connect(_on_link_ended)
		server_pays = online.link.transport is WsHubTransport and VaultSync.server_keeps()
		view.party_names.assign(online.seat_names)
	else:
		map = run.make_map(1, character)
		var config: SimConfig = CONFIG.duplicate()
		config.walls = map.wall_rects()
		config.arena_half_width = map.half_px
		config.arena_half_height = map.half_px
		sim = CombatSim.new(config, run.seed_value)
		sim.cache_stats = true
		var player := character.to_preset(CATALOG.presets, BASE)
		# A fallen character stays down until the world stands the party up at the outpost.
		player.refill_on_ko = false
		var players: Array[int] = [sim.add_fighter(player, map.spawn, 2)]
		runner = WorldRunner.new(map, sim, players, character.level)
	alive = WorldAlive.new(map, ViewSettings.reduced_effects_on())
	_setup_ambience()
	painter = Painter.new(map, view, sim, runner)
	painter.alive = alive
	view.sim = sim
	view.hud_fighter = me
	view.bounds = map.bounds()
	view.live_floor = painter.draw_floor
	view.scene_hides = func(f: FighterState) -> bool: return DragonkinPainter.hides(painter, f)
	view.props = painter.props()
	view.light_scene(alive.ambient())
	if map.region.god != null:
		view.god_unit = map.region.god.unit
		view.god_id = map.region.god.id
		view.god_phase = func() -> Vector2i:
			var gf: GodFight = runner.god_fight()
			return Vector2i(gf.phase_no if gf != null else 0, 5)
	if map.arena and map.region.god != null:
		view.zoom = god_zoom()
	view.center_on(camera_focus())
	view.clear_popups()
	touch.sim = sim
	touch.fighter = me
	touch.visible = touch.wants_visible()
	_discover()
	_say("%s. Follow the paths; a banner marks a camp." % map.region.name)
	var tip := Tips.take(&"world_camp")
	if tip != "":
		_say(tip)


# --- The tick ---

func _physics_process(_delta: float) -> void:
	if sim == null or outcome != "":
		return
	var state := bindings.poll()
	if state.map.pressed and not map.open_cells.is_empty() and not menu.is_open():
		_map_open = not _map_open
	# Walking away from the Quartermaster or the board closes its window (an Online party plays on and can be pushed off).
	if desk.is_open():
		var spot := map.quartermaster if desk.kind == WorldDesk.Kind.QUARTERMASTER else map.board
		if not runner.near(me, spot, 160):
			desk.close()
	if online != null:
		if not _online_tick(state):
			return
	else:
		if menu.is_open() or desk.is_open():
			_overlay.queue_redraw()
			return
		runner.step()
		sim.step([bindings.sim_input(state)] as Array[SimInput])
		view.local_fighters = [me] as Array[int]
		view.on_step(sim.events)
		_read_events()
	# The Barrowfields' warnings read from the mechanics' state (a grave stirring, the plume settling, the veil).
	for c in _barrow_watch.step(runner, sim, me):
		SoundPlayer.sfx(c.sound, c.volume, c.pitch)
	if _cooldown > 0:
		_cooldown -= 1
	_prompt = _find_prompt()
	if state.interact.pressed and _cooldown == 0 and _fall_ticks == 0 and not desk.is_open():
		_use()
	alive.update(Vector2(sim.fighters[me].pos / CombatSim.UNITS_PER_PX), sim.tick)
	alive.lit = view.scene_light.on()
	view.scene_light.ambient = alive.ambient()
	_emitters.play(Vector2(sim.fighters[me].pos / CombatSim.UNITS_PER_PX), sim.tick)
	# A camp's musician practising the land's tune: heard from afar, gone the moment they see you.
	SoundPlayer.tune(SoundScore.camp_tune(SoundScore.land_of(map.region.music)), alive.music_heard())
	_discover()
	_watch_jump()
	if _fall_ticks > 0:
		_fall_ticks -= 1
		if _fall_ticks == 0 and online == null:
			_stand_up()
	xp_bar.show_sheet(character, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), XP_CONFIG,
		character.xp_with_bonus(maxi(runner.xp - xp_banked, 0), CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), KingdomDues.xp_tenths(account)))
	if map.arena and map.region.god != null:
		view.zoom = lerpf(view.zoom, god_zoom(), CAMERA_FOLLOW)
	view.center_on(camera_focus(), CAMERA_FOLLOW)
	if message_ticks > 0:
		message_ticks -= 1
	_overlay.queue_redraw()


## The region's ambience bed (rain in the Scrapmoor on a rainy outing) and the small sounds of the life
## already drawn: frogs in the reeds, crows on the wagons, rats in the midden (AmbienceEmitters).
func _setup_ambience() -> void:
	var bed := SoundPlayer.bed_for(map.region.id, map.region.theme)
	if bed == &"scrapmoor" and alive.rainy:
		bed = &"scrapmoor_rain"
	SoundPlayer.ambience(bed)
	# The land's own space (an open moor, a mountain side; a god's arena is a hall), not its bed's.
	SoundPlayer.space(SoundSpace.for_region(map.region.id, map.region.god != null))
	for t in alive.things:
		match t.kind:
			&"frog":
				_emitters.add(t.home, &"amb_frog", 420, 0.9)
			&"crow":
				_emitters.add(t.home, &"amb_crow", 900, 1.0)
			&"rat":
				_emitters.add(t.home, &"amb_rat", 600, 0.9)
	# A camp at work (by its purpose, like the civilians WorldAlive draws) and the other lands' small sounds.
	for camp in map.camps:
		var sound: StringName = CAMP_SOUNDS.get(camp.purpose, &"")
		if sound != &"":
			_emitters.add(Vector2(camp.center), sound, 420, 0.9)
	match map.region.theme:
		&"ember_forge":
			_emitters.add_anywhere(&"amb_ember", 240, 0.8)
		&"graveyard":
			_emitters.add_anywhere(&"amb_bones", 600, 0.7)
		&"troll_caverns":
			_emitters.add_anywhere(&"amb_drip", 420, 0.8)
		&"dragons_roost":
			_emitters.add_anywhere(&"amb_wyrm", 1500, 0.6)


func _read_events(list: Array = runner.events) -> void:
	var listener := Vector2i(sim.fighters[me].pos / CombatSim.UNITS_PER_PX)
	for e in list:
		# The warning a boss's own mechanic gives before it lands (WorldCues).
		var warning := WorldCues.cue(e, listener)
		if not warning.is_empty():
			SoundPlayer.sfx(warning.sound, warning.volume, warning.pitch)
		if e.has("say"):
			# A mechanic that tells the party what it did (the orcs' bosses): the sim writes the line.
			_say(e.say)
		if e.has("music"):
			# A boss's own music (WorldRegion.boss_music, AurelionGod.phase_music): the first track that exists.
			for track in e.music:
				if ContentPacks.the().may_exist("res://audio/music/%s.ogg" % track):
					SoundPlayer.music(track)
					break
		match e.type:
			"camp_woke":
				var spots: Array[Vector2] = []
				for s in runner.camps[e.camp].slots:
					spots.append(Vector2(sim.fighters[s].pos / CombatSim.UNITS_PER_PX))
				alive.camp_woke(e.camp, spots)
				SoundPlayer.sfx(&"jingle_fight")
				var woke_cue := WorldCues.woke_cue(runner.camps[e.camp].field)
				if not woke_cue.is_empty():
					SoundPlayer.sfx(woke_cue.sound, woke_cue.volume, woke_cue.pitch)
				var camp_track: StringName = map.region.boss_music.get(map.camps[e.camp].get("boss", &""), &"")
				if camp_track != &"":
					SoundPlayer.music(camp_track)
				_say("%s wakes" % _camp_name(map.camps[e.camp]))
				_boss_music(map.camps[e.camp])
			"camp_cleared", "camp_reset":
				if e.type == "camp_cleared" and not map.camps[e.camp].has("boss"):
					# (A boss's camp has its own ending: the silence, the toll and the sting of `_boss_beaten`.)
					SoundPlayer.sfx(&"jingle_round_win")
				if map.camps[e.camp].has("boss") and not map.arena:
					SoundPlayer.music(run.region.music)
				if e.type == "camp_reset":
					continue
				var chest_tip := Tips.take(&"world_chest")
				_say("Camp cleared. Its chest is ready." if chest_tip == "" else chest_tip)
			"boss_beaten":
				_boss_beaten(e.boss)
			"patrol_spotted":
				SoundPlayer.sfx(&"jingle_fight")
				var patrol_tip := Tips.take(&"world_patrol")
				_say("A patrol spots you!" if patrol_tip == "" else patrol_tip)
			"patrol_cleared":
				_say("The patrol is broken.")
			"ambush":
				SoundPlayer.sfx(&"jingle_fight")
				_say("%s ambushes you!" % WorldRun.fighter_name(e.fighter))
			"ambush_cleared":
				_say("The ambusher is down.")
			"burrow_start":
				_say("The ground trembles. Keep moving!")
			"burrow_bell":
				pass
			"charge_aim":
				_say("The throne is winding up! Step aside, toward a post.")
			"jam":
				SoundPlayer.sfx(&"gate_open", 0.8)
				_say("Jammed! A wheel breaks." if e.wheels > 0 else "The last wheel breaks! The throne is stuck.")
			"restock":
				if e.fighter == me:
					SoundPlayer.sfx(&"quartermaster")
					_say("Quartermaster: \"Patched up. %d gold from the party's coins.\"" % runner.restock_cost())
			"flame_ride":
				_on_flame_ride(e)
			"fire_out":
				pass
				_say("A ritual fire goes out. %d burn." % e.left if e.left > 0 else "Every fire is out!")
			"fire_relit":
				_say("Mazka relights a fire!")
			"god_beaten":
				_say(map.region.god.down_line + (" You are now %s." % map.region.god.title if map.region.god.title != "" else ""))
			"phase_rest":
				_say("Phase %d. Catch your breath: everyone is healed." % e.phase)
			"phase_start":
				# A god whose phases have cues of their own (WorldCues.PHASE_CUES) is heard by them, not the shared jingle.
				var phase_cue := WorldCues.phase_cue(map.region.god.id, e.phase)
				if phase_cue.is_empty():
					SoundPlayer.sfx(&"jingle_fight")
				else:
					SoundPlayer.sfx(phase_cue.sound, phase_cue.volume, phase_cue.pitch)
				_say(map.region.god.phase_lines[e.phase - 1])
				if map.region.god.phase_music.size() >= e.phase:
					SoundPlayer.music(map.region.god.phase_music[e.phase - 1])
			"checkpoint":
				_say("The whole party fell. Phase %d starts again. Retries left: %d." % [e.phase, e.retries])
			"cart_eaten":
				_say("She ate a cart (%d of 5)." % e.delivered)
			"coin":
				_say("Shiny! Your hits hurt more, but her slams hunt you.")
			"fell":
				if map.arena:
					finish("failed")
					return
				_fall_ticks = FALL_TICKS
				SoundPlayer.sfx(&"jingle_defeat")
				_say("The whole party fell..." if online != null else "You fell...")
			"stood_up":
				# An online party: the game stood everyone up at the outpost; only the chests are this player's own.
				_fall_ticks = 0
				var lost_chests := runner.lose_unopened_chests()
				view.center_on(sim.fighters[me].pos)
				_say("You wake at the outpost." + (" The chest%s you left behind %s gone." % ["s" if lost_chests > 1 else "", "are" if lost_chests > 1 else "is"] if lost_chests > 0 else ""))
			"spring":
				pass


## The boss's own track while its yard is awake, when the region names one and the file exists.
func _boss_music(camp: Dictionary) -> void:
	if not camp.has("boss"):
		return
	var track: StringName = map.region.boss_music.get(camp.boss, &"")
	if track != &"" and ContentPacks.the().may_exist("res://audio/music/%s.ogg" % track):
		SoundPlayer.music(track)


func _say(text: String) -> void:
	message = text
	message_ticks = MESSAGE_TICKS


func _purpose_name(purpose: StringName) -> String:
	if map.region.purpose_names.has(purpose):
		return map.region.purpose_names[purpose]
	return {&"cook": "The cook", &"gambling": "The gambling den", &"smithy": "The scrap smithy",
		&"bomb_shed": "The bomb shed", &"pig_pen": "The pig pen", &"stew_pit": "The stew pit",
		&"toll_bridge": "The toll bridge", &"quarry": "The quarry", &"moss_farm": "The moss farm", &"bone_den": "The bone den"}.get(purpose, "A")


## What a camp is called when it wakes: its purpose, or its boss's name.
func _camp_name(camp: Dictionary) -> String:
	if camp.has("boss"):
		return _boss_name(camp.boss)
	return ("Hard " if camp.get("hard", false) else "") + _purpose_name(camp.purpose) + " camp"


## A field boss fell: remember it on the character at once (a fall later does not undo it) and light its brazier.
func _boss_beaten(id: StringName) -> void:
	# The killing blow: the music is cut, one toll, then the sting (SoundScore.sting). A god's fall is the
	# family's tune whole; a field boss's is the god's theme as far as the braziers now burning have won it.
	var land := SoundScore.land_of(map.region.music)
	SoundPlayer.fall(SoundScore.sting(land, map.arena, 0 if map.arena else runner.braziers_lit()))
	SoundPlayer.music(map.region.music)
	character.note_quest(WorldRun.boss_flag(id))
	character.earn_renown(FeastEffects.more_renown(KingdomDues.my_ranks(account), PassiveEffects.more(KingdomDues.my_ranks(account), &"wanderer_renown",
		CharacterSheet.KINGDOM.god_renown if map.arena else CharacterSheet.KINGDOM.field_boss_renown)))
	if map.arena:
		# The god: its flag (and so its title, RaceGod.title) is kept; the message comes with `god_beaten`.
		roster.save()
		return
	character.note_quest("world_bosses", runner.braziers_lit())
	roster.save()
	if runner.hoard_gate_open():
		SoundPlayer.sfx(&"gate_open")
		_say("%s falls. The fourth brazier burns: the %s stands open." % [_boss_name(id), map.region.gate_name])
		var rewind_tip := Tips.take(&"world_rewind")
		if rewind_tip != "":
			_say(rewind_tip)
	else:
		_say("%s falls. Its flame stands in its yard and its brazier burns in the clearing. %d of %d lit." % [_boss_name(id), runner.braziers_lit(), map.region.boss_camps.size()])


# --- Online ---

## The online tick: the room's link stays alive, the session plays the party's game. Returns whether the scene goes
## on with this tick (a game that went out of step ends the outing).
func _online_tick(state: Dictionary) -> bool:
	online.link.poll()
	if outcome != "":
		return false
	online.link.idle_tick()
	if not online.ready:
		# A newcomer waits for the party's game to reach them.
		if online.called_off:
			OnlineMode.notice = "That party's game could not be joined. Try again from the gate."
			finish("left", false)
			return false
		return true
	# The party goes on behind a menu: the character just stands.
	var typed := 0 if menu.is_open() or desk.is_open() else NetInput.pack(bindings.sim_input(state))
	if _restock_ask:
		typed |= 1 << NetInput.RESTOCK_BIT
		_restock_ask = false
	if _flame_ask:
		typed |= 1 << NetInput.FLAME_BIT
		_flame_ask = false
	var advanced := online.step(typed)
	if online.desynced():
		OnlineMode.notice = "The party's game went out of step. You are back at the gate."
		finish("left")
		return false
	if advanced:
		view.local_fighters = [me] as Array[int]
		view.on_step(sim.events)
		_read_events(online.game.step_events())
	var late := online.late_events()
	if not late.is_empty():
		view.play_late(late)
		_read_events(late)
		online.clear_late_events()
	return true


func _on_link_ended(reason: String) -> void:
	OnlineMode.notice = reason
	get_tree().paused = false
	_left = true
	open_scene.call(ONLINE)


## Leaves the party's game and puts the Online courtyard back, in the same room, at the Open World gate.
func _go_up_online() -> void:
	if server_pays and VaultSync.service() != null:
		VaultSync.service().refresh()
	_left = true
	online.leave()
	online.link.leave_descent()
	online.link.release_listeners()
	var back: Dictionary = online.resume.duplicate()
	back.link = online.link
	OnlineMode.resume = back
	CourtyardScene.arrive_at = &"open_world"
	get_tree().paused = false
	open_scene.call(ONLINE)


# --- Using things ---

func _find_prompt() -> String:
	if _fall_ticks > 0 or sim.fighters[me].status == FighterState.Status.KO:
		return ""
	if runner.chest_at(me) >= 0:
		return "open the chest"
	if runner.near(me, map.gate):
		return "Return to the castle"
	if not map.arena and runner.near(me, map.quartermaster, 100):
		return "restock (%d gold)" % runner.restock_cost() if runner.needs_restock(me) else "talk to the Quartermaster"
	if not map.arena and runner.near(me, map.board, 100):
		return "claim your bounties" if _ready_bounty() >= 0 else "read the board"
	if _flame_here() >= 0:
		return "Ride the flame"
	if runner.near(me, map.hoard_gate, 170):
		return ("enter the %s" if runner.hoard_gate_open() else "look at the %s") % map.region.gate_name
	for i in map.braziers.size():
		if runner.near(me, map.braziers[i], 90):
			return "look at the brazier"
	if runner.near(me, map.mast, 140):
		return "climb the Beacon Mast" if not _beacon else ""
	if runner.near(me, map.crypt_gate, 160):
		return ("go down into the %s" % map.region.dungeon_name) if _crypt_floor() > 0 else "look at the %s's mouth" % map.region.dungeon_name
	if runner.near(me, map.region_gate, 160):
		return "look down the road"
	return ""


func _use() -> void:
	_cooldown = USE_COOLDOWN
	var chest := runner.chest_at(me)
	if chest >= 0:
		_open_chest(chest)
	elif runner.near(me, map.gate):
		finish("left")
	elif not map.arena and runner.near(me, map.quartermaster, 100):
		_open_quartermaster()
	elif not map.arena and runner.near(me, map.board, 100):
		_board()
	elif not map.arena and runner.flame_spot(me) >= 0 and (runner.flame_spot(me) < 100 or runner.flame_ready(runner.flame_spot(me) - 100)):
		if _flame_here() >= 0:
			_ride_flame()
		else:
			_say("The flame will not carry you while something in that yard is awake.")
	elif runner.near(me, map.hoard_gate, 170):
		if runner.hoard_gate_open():
			_enter_god()
		else:
			_say("The %s is barred. Light all four braziers in the clearing to open it." % map.region.gate_name)
	elif _brazier_at() >= 0:
		var boss: StringName = map.region.boss_camps[_brazier_at()]
		_say("%s's brazier burns." % _boss_name(boss) if runner.beaten.has(boss) else "A cold brazier. It will burn when %s falls." % _boss_name(boss))
	elif runner.near(me, map.mast, 140) and not _beacon:
		_beacon = true
		runner.mast_lit = true
		for k in map.camps.size():
			seen["camp%d" % k] = true
		SoundPlayer.sfx(&"gate_open")
		_say("From the top of the Mast you can see every camp on the moor.")
	elif runner.near(me, map.crypt_gate, 160):
		_enter_crypt()
	elif runner.near(me, map.region_gate, 160):
		_say("The road north is shut for now. The castle's south gate lets you pick your land.")


## The spot (see WorldRunner.flame_spot) when the flame or lit brazier here can carry the party now, else -1.
func _flame_here() -> int:
	if map.arena:
		return -1
	var spot := runner.flame_spot(me)
	return spot if spot >= 0 and runner.flame_ready(spot % 100) else -1


## Interact at a flame or a lit brazier: alone the sim carries the party at once, in an online party the input does.
func _ride_flame() -> void:
	if online != null:
		_flame_ask = true
	else:
		if runner.ride_flame(me):
			_on_flame_ride(runner.events[runner.events.size() - 1])


## A ride on a flame began (this machine's party): the fade takes the boss's color, a line says where it goes.
func _on_flame_ride(e: Dictionary) -> void:
	_fade = 1.0
	_fade_color = painter._flame_color(e.boss)
	SoundPlayer.sfx(&"gate_open", 0.7)
	_last_px = Vector2i(sim.fighters[me].pos / CombatSim.UNITS_PER_PX)
	view.center_on(sim.fighters[me].pos)
	var to_hub: bool = (e.to - map.hub).length() < 1500
	_say("The flame carries you to its brazier in the clearing." if to_hub else "The flame carries you back to %s's yard." % _boss_name(e.boss))


## A jump of the fighter's place (a flame rode it, or a note of the party moved it): fade and look at once.
func _watch_jump() -> void:
	var px := Vector2i(sim.fighters[me].pos / CombatSim.UNITS_PER_PX)
	if _fall_ticks == 0 and (px - _last_px).length_squared() > 500 * 500 and _last_px != Vector2i.ZERO:
		if _fade < 0.5:
			_fade = 1.0
		view.center_on(sim.fighters[me].pos)
	_last_px = px
	_fade = maxf(_fade - 0.035, 0.0)


## The first Crypt floor the character may enter (0 when it has none open).
func _crypt_floor() -> int:
	var index := _dungeon_index()
	if map.arena or online != null or character == null or not DungeonRun.dungeon_open(character, index):
		return 0
	return DungeonRun.highest_open_floor(character, index)


## The region's dungeon in DungeonRun.THEMES (the Crypt for the Scrapmoor, the Warcamp for the orcs).
func _dungeon_index() -> int:
	for i in DungeonRun.THEMES.size():
		if DungeonRun.THEMES[i].id == map.region.theme:
			return i
	return 0


## A boss's name for the messages.
func _boss_name(id: StringName) -> String:
	return WorldRun.boss_name(map.region, id)


## The Crypt's mouth: the outing is banked as if you left, and the first open floor of the Crypt starts for this
## character at the outing's monster level (the dungeon's exit leads back out to the land, a new outing).
func _enter_crypt() -> void:
	var floor_number := _crypt_floor()
	if floor_number <= 0:
		_say("The %s's mouth. A party goes down through the Gatekeeper's door." % map.region.dungeon_name if online != null
			else "The %s's mouth. It is shut to you until you have the Gatekeeper's word." % map.region.dungeon_name)
		return
	var theme: DungeonTheme = DungeonRun.THEMES[_dungeon_index()]
	var members: Array[Dictionary] = [{"name": character.name, "level": character.level, "archetype": character.archetype}]
	var dungeon := DungeonRun.new(theme, theme.level_of_floor(floor_number), DungeonRun.random_seed(), members, map.monster_level)
	dungeon.return_zone = map.region
	finish("crypt", false)
	get_tree().paused = false
	DungeonRun.current = dungeon
	open_scene.call(DUNGEON)


## The Quartermaster's window: what a restock fills and its price, Restock and Close.
func _open_quartermaster(note := "") -> void:
	touch.release_all()
	touch.visible = false
	desk.open_quartermaster(runner.restock_cost(), runner.needs_restock(me), note)


## The Quartermaster fills Health and Mana for gold (the outing's coins first, then the account's): the
## window's Restock.
func _quartermaster() -> void:
	if not runner.needs_restock(me):
		_quartermaster_says("You look fine. Come back when you're hurt.")
		return
	var cost := runner.restock_cost()
	if online != null:
		# A party pays from its one pool of coins, in the sim, so every game restocks at the same tick.
		if sim.gold < cost:
			_quartermaster_says("%d gold, from the party's coins. Not a coin less." % cost)
			return
		_restock_ask = true
		desk.close()
		return
	if sim.gold + account.gold < cost:
		_quartermaster_says("%d gold. Not a coin less." % cost)
		return
	var from_floor := mini(sim.gold, cost)
	sim.gold -= from_floor
	account.gold -= cost - from_floor
	AccountStore.save(account, account_path)
	runner.restock(me)
	SoundPlayer.sfx(&"potion_pickup")
	_quartermaster_says("Patched up. %d gold." % cost)


## The Quartermaster's line, in his window when it is open (with the restock's state again), else as a message.
func _quartermaster_says(line: String) -> void:
	var text := "Quartermaster: \"%s\"" % line
	if desk.is_open():
		_open_quartermaster(text)
	else:
		_say(text)


func _ready_bounty() -> int:
	for i in runner.bounties.size():
		if runner.bounty_ready(i):
			return i
	return -1


## The board: its window, a picture row per job (WorldDesk); Claim pays the done ones.
func _board(note := "") -> void:
	touch.release_all()
	touch.visible = false
	SoundPlayer.sfx(&"bounty_take")
	desk.open_board(map.region.board_name, board_jobs(), note)


## The board's jobs for its window: [{text, gold, jewel, state, mark}].
func board_jobs() -> Array:
	var jobs := []
	for i in runner.bounties.size():
		var b: Dictionary = runner.bounties[i]
		var loot := WorldLoot.bounty(map.region, CHEST_CONFIG, runner.map.monster_level, int(b.gold), run.seed_value, i)
		var jewel := 0
		for k in loot.jewels.size():
			if loot.jewels[k] > 0:
				jewel = k
		var state := "paid" if runner.bounties_claimed[i] else ("done" if WorldBounties.done(runner, b) else "")
		jobs.append({"text": b.text, "gold": int(b.gold), "jewel": jewel, "state": state, "mark": bounty_mark(b)})
	return jobs


## A job's picture: a field boss's face, else its kind's mark (WorldDesk.KIND_MARKS).
func bounty_mark(b: Dictionary) -> Texture2D:
	if b.kind == &"field_boss":
		var path := "res://art/icons/bosses/%s%s.png" % [map.region.unit_prefix, b.boss]
		if ResourceLoader.exists(path):
			return load(path)
		return ItemIcons.rank_texture(&"boss")
	return ItemIcons.menu_texture(WorldDesk.KIND_MARKS.get(b.kind, &"rank_grunt"))


## The board's Claim: every done bounty pays gold and a jewel into the Armory at once.
func _claim_bounties() -> void:
	var claimed := 0
	for i in runner.bounties.size():
		if not runner.bounty_ready(i):
			continue
		runner.bounties_claimed[i] = true
		var b: Dictionary = runner.bounties[i]
		var loot := WorldLoot.bounty(map.region, CHEST_CONFIG, runner.map.monster_level, int(b.gold), run.seed_value, i)
		var result := account.receive(loot, CHEST_CONFIG)
		WorldLoot.add(loot_total, loot)
		result_total.stored.append_array(result.stored)
		result_total.sold.append_array(result.sold)
		result_total.gold += int(result.gold)
		character.bump_quest("world_bounties")
		claimed += 1
	if claimed == 0:
		return
	AccountStore.save(account, account_path)
	roster.save()
	SoundPlayer.sfx(&"bounty_paid")
	desk.open_board(map.region.board_name, board_jobs(),
		"Bounty paid: %d job%s done. Gold and a jewel for each." % [claimed, "" if claimed == 1 else "s"])


## Through the Hoard Gate: the outing is banked and the arena of the goblins' god opens.
func _enter_god() -> void:
	if map.region.arena == null:
		_say("The %s is sealed. What waits beyond is not yet awake." % map.region.gate_name)
		return
	if online != null:
		# The party walks out together and stands at the gate again: the next press goes to Skrabba's arena.
		OnlineOuting.want_arena = true
		OnlineOuting.arena_zone = map.region
		_say("Go back to the Open World gate together and use it again: the %s waits." % map.region.gate_name)
		finish("left")
		return
	finish("left", false)
	WorldRun.current = WorldRun.god_run(character, map.region)
	open_scene.call(WorldRun.SCENE)


func _brazier_at() -> int:
	for i in map.braziers.size():
		if runner.near(me, map.braziers[i], 90):
			return i
	return -1


## Rolls a camp's chest, pays it into the Armory at once and remembers it for the summary.
func _open_chest(k: int) -> void:
	if not runner.open_chest(k):
		return
	var camp: Dictionary = map.camps[k]
	if online != null and server_pays:
		# The server rolls the chest when this player walks out of the moor.
		_server_chests += 1
		_god_chest = _god_chest or camp.has("god")
		# "+" marks a hard camp's chest: the server rolls it one depth deeper (`hard_chest_depth_bonus`).
		_server_units.append(String(_boss_unit(camp)) if _boss_unit(camp) != &"" else ("+" if camp.get("hard", false) else "-"))
		SoundPlayer.sfx(&"potion_pickup")
		_say("Chest opened. Its loot is paid when you leave the moor.")
		return
	var loot: ChestLoot
	if camp.has("god"):
		loot = WorldLoot.god_chest(map.region, CHEST_CONFIG, GEAR_POOL, runner.map.monster_level, character.archetype,
			run.seed_value, character.fighter_stats(), int(account.unique_misses.get(map.region.god.unit, 0)), PassiveEffects.world_perks(KingdomDues.my_ranks(account)))
	else:
		loot = WorldLoot.camp_chest(map.region, CHEST_CONFIG, GEAR_POOL, runner.map.monster_level, character.archetype,
			run.seed_value, k, camp.fighter, character.fighter_stats(), camp.has("boss"), _boss_unit(camp),
			int(account.unique_misses.get(_boss_unit(camp), 0)), runner.is_hard(k), PassiveEffects.world_perks(KingdomDues.my_ranks(account)))
	var result := account.receive(loot, CHEST_CONFIG)
	AccountStore.save(account, account_path)
	WorldLoot.add(loot_total, loot)
	result_total.stored.append_array(result.stored)
	result_total.sold.append_array(result.sold)
	result_total.gold += int(result.gold)
	character.bump_quest("world_chests")
	roster.save()
	SoundPlayer.sfx(&"potion_pickup")
	var parts: Array[String] = []
	if not loot.gear.is_empty():
		parts.append("%d piece%s of gear" % [loot.gear.size(), "" if loot.gear.size() == 1 else "s"])
	var jewels := 0
	for n in loot.jewels:
		jewels += n
	if jewels > 0:
		parts.append("%d jewel%s" % [jewels, "" if jewels == 1 else "s"])
	parts.append("%d gold" % loot.gold)
	_say("Chest: " + ", ".join(parts))


## The unit id of a field boss's camp (what its unique is filed under), "" for any other camp.
func _boss_unit(camp: Dictionary) -> StringName:
	if not camp.has("boss") or camp.has("god"):
		return &""
	for s in camp.spawns:
		if s.rank == &"boss":
			return StringName(s.unit)
	return &""


func _stand_up() -> void:
	var lost := runner.lose_unopened_chests()
	runner.respawn_party()
	view.center_on(sim.fighters[me].pos)
	_say("You wake at the outpost." + (" The chest%s you left behind %s gone." % ["s" if lost > 1 else "", "are" if lost > 1 else "is"] if lost > 0 else ""))


func _discover() -> void:
	var p := Vector2i(sim.fighters[me].pos / CombatSim.UNITS_PER_PX)
	# The lattice cell the player stands in and the open cells beside it show on the full map.
	if not map.open_cells.is_empty():
		var here := map.cell_of(p)
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not _cells_seen.has(here + d) and map.open_cells.has(here + d):
				_cells_seen[here + d] = true
	for k in map.camps.size():
		_see("camp%d" % k, map.camps[k].center, p)
	_see("mast", map.mast, p)
	_see("spring", map.spring, p)
	_see("crypt", map.crypt_gate, p)
	_see("gate", map.region_gate, p)
	_see("hoard", map.hoard_gate, p)


func _see(key: String, at: Vector2i, p: Vector2i) -> void:
	if seen.has(key):
		return
	var d := at - p
	if d.x * d.x + d.y * d.y <= SEEN_PX * SEEN_PX:
		seen[key] = true


# --- Leaving ---

func _back() -> void:
	if menu != null and not menu.is_open() and outcome == "":
		touch.release_all()
		touch.visible = false
		menu.open()


func _on_menu_closed() -> void:
	bindings.poll()
	touch.visible = touch.wants_visible()


func _input(event: InputEvent) -> void:
	if character == null or outcome != "":
		return
	# A tap on the minimap opens the full map; a tap on the full map closes it.
	if (event is InputEventScreenTouch and event.pressed) and map != null and not map.open_cells.is_empty():
		var at: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		if _map_open or Rect2(MAP_AT, Vector2(MAP_SIZE, MAP_SIZE)).grow(8.0).has_point(at):
			_map_open = not _map_open
	if ((event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)):
		get_viewport().set_input_as_handled()
		_back()


func _exit_tree() -> void:
	get_tree().set_auto_accept_quit(true)
	# The view's objects hold each other through their props' draw lambdas: let go, or the whole outing
	# (map, sim, cached art) stays in memory for good (SceneRelease).
	SceneRelease.drop(alive)
	SceneRelease.drop(painter)
	if online != null and not _left:
		online.leave()
		online.link.leave_descent()


## Closing the window or the tab banks the outing.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if sim != null and outcome == "":
			finish("left", false)
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			get_tree().quit()


## The outing is over: its XP and the coins picked up go to the character and the account, the chests (already paid)
## are summed up for the courtyard (RunLoot), and the courtyard opens with the character at the Open World gate.
func finish(result: String, go_home := true) -> void:
	if outcome != "":
		return
	outcome = result
	touch.visible = false
	touch.release_all()
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	xp_banked = runner.xp
	xp_paid = character.xp_with_bonus(xp_banked, rules, KingdomDues.xp_tenths_pay(account))
	# A party shares the coins on the floor.
	var gold := sim.gold / maxi(online.present().size(), 1) if online != null else sim.gold
	if online != null and server_pays:
		# The server pays the XP, the coins and a chest for each one opened, and the vault comes back with it.
		online.link.ask_server("WORLD|%d|%d|%d|%d|%s" % [xp_banked, gold, _server_chests, 1 if _god_chest else 0, ",".join(_server_units)])
	else:
		levels_gained = character.gain_xp(xp_banked, rules, XP_CONFIG, KingdomDues.xp_tenths_pay(account))
		account.gold += gold
		AccountStore.save(account, account_path)
		character.bump_quest("world_outings")
		character.note_quest("world_camps_cleared", runner.cleared_count())
		view.super_tally.save_into(character)
		roster.save()
	loot_total.gold += gold
	result_total.gold += gold
	var note := "%s: %d of %d camps cleared, %d kills." % [map.region.name, runner.cleared_count(), map.camps.size(), runner.kills]
	if map.arena:
		var god: RaceGod = map.region.god
		note = "%s: %s" % [map.region.name, "%s is down." % god.display_name if runner.beaten.has(StringName(String(god.unit).trim_prefix(map.region.unit_prefix))) else "%s still stands." % god.display_name]
	if not (online != null and server_pays) and (not runner.chests_opened.is_empty() or gold > 0 or xp_banked > 0):
		var lesson := view.coach.lesson() if ViewSettings.hints_enabled() else ""
		if runner.chests_opened.is_empty():
			RunLoot.push_none("The Open World", gold, xp_paid, levels_gained, note, lesson)
		else:
			RunLoot.push("The Open World", loot_total, result_total, xp_paid, levels_gained, note, lesson)
	if online != null:
		if go_home:
			_go_up_online()
		return
	if go_home:
		get_tree().paused = false
		CourtyardScene.arrive_at = &"open_world"
		open_scene.call(COURTYARD)


# --- Drawing ---

func _draw_overlay() -> void:
	if sim == null:
		return
	_draw_minimap()
	# At touch size on a phone, moved left so the lines stay on screen.
	var name_size := UiTheme.hud_text(20)
	var line := "Monsters level %d   Camps %d/%d" % [map.monster_level, runner.cleared_count(), map.camps.size()]
	var line_size := UiTheme.hud_text(13)
	var name_x := minf(1078.0, 1272.0 - _font.get_string_size(map.region.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x)
	var line_x := minf(1078.0, 1272.0 - _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, line_size).x)
	_overlay.draw_string(_font, Vector2(name_x, 36), map.region.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, STYLE.grace)
	_overlay.draw_string(_font, Vector2(line_x, 56 + line_size - 13), line, HORIZONTAL_ALIGNMENT_LEFT, -1, line_size, Color(STYLE.bone, 0.8))
	# Under the HUD's bars and its gold coin (it sat on the Health bar): the HUD already counts the gold.
	_overlay.draw_string(_font, Vector2(MAP_AT.x, MAP_AT.y + MAP_SIZE + 20.0), "Kills %d" % runner.kills, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(13), Color(STYLE.bone, 0.8))
	if not map.open_cells.is_empty():
		_overlay.draw_string(_font, Vector2(MAP_AT.x, MAP_AT.y + MAP_SIZE + 38.0), "%s: full map" % bindings.map_names(), HORIZONTAL_ALIGNMENT_LEFT, -1,
			UiTheme.hud_text(12), Color(STYLE.bone, 0.7))
	if _map_open and not map.open_cells.is_empty():
		_draw_full_map()
	if _fade > 0.0:
		_overlay.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(_fade_color.lerp(Color.WHITE, 0.35), 0.85 * _fade))
	touch.interact_name = ""
	if _prompt != "" and not desk.is_open():
		# Over the Skill bar, which grows on a phone (UiTheme.hud_scale).
		_bubble(Vector2(640, 626.0 - (UiTheme.hud_scale() - 1.0) * PROMPT_LIFT), "%s: %s" % [bindings.use_names(), _prompt], STYLE.grace)
		touch.interact_name = "Use"
	if _fall_ticks > 0:
		_bubble(Vector2(640, 330), "You fell...", STYLE.health.lightened(0.2))
	if message_ticks > 0:
		var alpha := clampf(message_ticks / 30.0, 0.0, 1.0)
		_bubble(Vector2(640, 250), message, Color(STYLE.grace, alpha), alpha)


func _bubble(center: Vector2, text: String, color: Color, alpha := 1.0) -> void:
	var size := 18
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(center - Vector2(width / 2.0 + 14, 22), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85 * alpha))
	_overlay.draw_rect(rect, Color(STYLE.grace_dark, alpha), false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## The minimap: the open cells seen so far (the land's shape), what has been seen, the castle gate and the player.
func _draw_minimap() -> void:
	var box := Rect2(MAP_AT, Vector2(MAP_SIZE, MAP_SIZE))
	# Faded while a fighter stands under it, so it never hides a monster.
	_map_alpha = view.hud_alpha(box.grow(3))
	_overlay.draw_rect(box.grow(3), Color(STYLE.ink, 0.85 * _map_alpha))
	_draw_land(box, false)
	_overlay.draw_rect(box.grow(3), _faded(STYLE.grace_dark), false, 2.0)


## The land on `box`: the cells seen (all of them once the Beacon is lit), then the places and the player. `big` is the full map.
func _draw_land(box: Rect2, big: bool) -> void:
	var k := box.size.x / float(map.half_px * 2)
	var open_all := _beacon or map.open_cells.is_empty()
	if map.open_cells.is_empty():
		var n := map.ground.size()
		var cell := box.size.x / n
		for r in n:
			for c in n:
				_overlay.draw_rect(Rect2(box.position + Vector2(c, r) * cell, Vector2(cell + 0.5, cell + 0.5)), _faded(map.region.color(map.ground[r][c]).darkened(0.1)))
	else:
		var side := float(map.cell_px) * k
		for cell in map.open_cells:
			if not (open_all or _cells_seen.has(cell)):
				continue
			var at := box.position + Vector2(cell) * side
			var mid := Vector2i(-map.half_px + cell.x * map.cell_px + map.cell_px / 2, -map.half_px + cell.y * map.cell_px + map.cell_px / 2)
			_overlay.draw_rect(Rect2(at, Vector2(side + 0.5, side + 0.5)), _faded(map.region.color(map.ground_at(mid)).darkened(0.05 if big else 0.1).lerp(STYLE.stone_light, 0.25)))
			if big:
				_overlay.draw_rect(Rect2(at, Vector2(side, side)), _faded(STYLE.ink, 0.35), false, 1.0)
	var dot := 1.8 if big else 1.0
	_dot_in(box, map.gate, STYLE.grace, 4.5 * dot, k, true)
	if not map.open_cells.is_empty():
		_dot_in(box, map.hub, STYLE.bone, 3.0 * dot, k)
	for i in map.braziers.size():
		var lit := runner.beaten.has(map.region.boss_camps[i])
		_dot_in(box, map.braziers[i], painter._flame_color(map.region.boss_camps[i]) if lit else STYLE.bone.darkened(0.5), 3.0 * dot, k)
	if seen.has("mast"):
		_dot_in(box, map.mast, map.region.color(&"gold"), 3.0 * dot, k)
	if seen.has("spring"):
		_dot_in(box, map.spring, STYLE.mana, 3.0 * dot, k)
	if seen.has("crypt"):
		_dot_in(box, map.crypt_gate, STYLE.bone.darkened(0.3), 3.0 * dot, k)
	for i in map.camps.size():
		if not seen.has("camp%d" % i):
			continue
		var state: int = runner.camps[i].state
		var col := STYLE.health.lightened(0.2) if state != WorldRunner.Camp.CLEARED else STYLE.grace.darkened(0.2)
		if runner.camps[i].chest == WorldRunner.Chest.READY:
			col = STYLE.grace
		var boss: bool = map.camps[i].has("boss")
		_dot_in(box, map.camps[i].center, col, (6.0 if boss or (runner.is_hard(i) and state != WorldRunner.Camp.CLEARED) else 4.0) * (1.4 if big else 1.0), k, true)
		if boss and not map.arena and state == WorldRunner.Camp.CLEARED:
			var b := map.region.boss_camps.find(map.camps[i].boss)
			if b >= 0 and b < map.flames.size():
				_dot_in(box, map.flames[b], painter._flame_color(map.camps[i].boss), 3.0 * dot, k)
	var me_px := Vector2(sim.fighters[me].pos / CombatSim.UNITS_PER_PX)
	_overlay.draw_circle(box.position + (me_px + Vector2(map.half_px, map.half_px)) * k, 3.5 * dot, _faded(STYLE.grace_pale, 0.8))


func _dot_in(box: Rect2, p: Vector2i, color: Color, radius: float, k: float, square := false) -> void:
	var at := box.position + (Vector2(p) + Vector2(map.half_px, map.half_px)) * k
	if square:
		_overlay.draw_rect(Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), _faded(color, 0.7))
		_overlay.draw_rect(Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), _faded(STYLE.ink), false, 1.0)
	else:
		_overlay.draw_circle(at, radius, _faded(color, 0.7))


## The full map over the screen: the land as far as it has been seen, with a title and how to close it.
func _draw_full_map() -> void:
	_map_alpha = 1.0
	_overlay.draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(STYLE.ink, 0.78))
	var box := Rect2(Vector2(640.0 - FULL_MAP_SIZE / 2.0, 345.0 - FULL_MAP_SIZE / 2.0), Vector2(FULL_MAP_SIZE, FULL_MAP_SIZE))
	_overlay.draw_rect(box.grow(8), Color(STYLE.stone, 0.95))
	_overlay.draw_rect(box.grow(8), STYLE.grace_dark, false, 3.0)
	_overlay.draw_rect(box, Color(STYLE.ink, 0.9))
	_draw_land(box, true)
	var title := map.region.name
	_overlay.draw_string(_font, Vector2(640.0 - _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x / 2.0, box.position.y - 22.0), title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, STYLE.grace)
	var legend := "Gold square: the castle gate   Dots: the clearing's braziers   Squares: camps   Flames: boss yards"
	_overlay.draw_string(_font, Vector2(640.0 - _font.get_string_size(legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0, box.end.y + 32.0), legend,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STYLE.bone, 0.8))
	var hint := "%s closes the map" % bindings.map_names()
	_overlay.draw_string(_font, Vector2(640.0 - _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0, box.end.y + 56.0), hint,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STYLE.grace_pale, 0.9))


## `color` at the minimap's strength now; `least` keeps a dot readable on a faded map.
func _faded(color: Color, least := 0.0) -> Color:
	return Color(color, color.a * maxf(_map_alpha, least))


## Where the camera looks: the player, or in a god's arena a point between the player and the god's chest.
## The living god of this arena, or null.
func _god_fighter() -> FighterState:
	if not map.arena or map.region.god == null:
		return null
	for f in sim.fighters:
		if f.health() > 0 and f.stats.unit != null and f.stats.unit.resource_path.get_file().get_basename() == String(map.region.god.unit):
			return f
	return null


## How far back a god's arena is seen from: GOD_ZOOM, and further for a god bigger than GOD_FIT_SIZE.
func god_zoom() -> float:
	var god := _god_fighter()
	if god == null:
		return GOD_ZOOM
	return GOD_ZOOM * minf(1.0, GOD_FIT_SIZE / float(god.stats.size_percent()))


func camera_focus() -> Vector2i:
	var at: Vector2i = sim.fighters[me].pos
	if not map.arena or map.region.god == null:
		return at
	for f in sim.fighters:
		if f.health() > 0 and f.stats.unit != null and f.stats.unit.resource_path.get_file().get_basename() == String(map.region.god.unit):
			var chest := FIGHTER_PX * GOD_CHEST * f.stats.size_percent() / 100.0
			var to := Vector2(f.pos - at) / CombatSim.UNITS_PER_PX + Vector2(0.0, -chest / ArenaView.Y_SCALE)
			# Seen from further back, the same share of the screen is more of the floor.
			var far := GOD_ZOOM / god_zoom()
			return at + Vector2i((to * GOD_LOOK * far).limit_length(GOD_LOOK_MAX * far) * CombatSim.UNITS_PER_PX)
	return at
