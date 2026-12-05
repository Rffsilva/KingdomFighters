extends Node2D
## A siege (Battles, step 1: defend the castle, docs/design/battles.md; built 2026-11-11, numbers Proposed): the field
## in front of the castle's gate, the character at the head of the Kingdom's battalion in the middle lane, the other
## lanes held by the garrison, a race coming down the lanes in waves that end on a warlord. The rules are
## BattleRunner's; this scene builds the sim, reads the input (the fight kit, and the orders: the wheel, the keys 1 2 3
## or the touch buttons), draws the HUD (the gate's strength, the wave and clock, the order in force, a pointer to
## the gate when it is off screen, short event lines) and, at the end, settles the Kingdom (KingdomState.apply_battle,
## or the server's realm_battle), pays the character's XP and chest and leaves the loot summary for the courtyard.
## Solo from the player's own castle, or Online lanes (`online`: the party's OnlineSiege, one rollback game where each
## player leads a lane; the Kingdom is settled once on the server, each player is paid their own XP and chest).
## The field's art is BattlePainter (the dusk field, the gate's damage, the Kingdom soldiers' pennants).

const BattlePainterRef := preload("res://scripts/game/battle_painter.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BATTLE: BattleConfig = preload("res://data/battles/battle_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const SWORN_AI: AiProfile = preload("res://data/ai/versus.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const SCENE := "res://scenes/battle.tscn"
const ONLINE := "res://scenes/online.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const CourtyardScene := preload("res://scripts/game/courtyard.gd")
## The siege's music (the family's call as a march, with a fight stem) and its sound bed, whatever race comes.
const SIEGE_TRACK := &"siege"
const SIEGE_BED := &"siege"
## The siege's sounds (tools/audio/sfx_siege.py): the order cues by OrderWheel order (1 Push, 2 Hold, 3 Fall back).
const ORDER_SOUNDS := [&"", &"siege_order_push", &"siege_order_hold", &"siege_order_fall"]
## The lanes' names by BattleConfig lane index (left to right on the screen), for the HUD's marker.
const LANE_NAMES := ["Left lane", "Middle lane", "Right lane"]
## An online siege counts as over once it has stayed over this many ticks (a rollback can take an end back).
const END_STABLE_TICKS := 45
## Blows on the gate sound at most this often (ticks), and a fallen soldier this often: both come in crowds.
const GATE_HIT_GAP := 18
const ALLY_DOWN_GAP := 24
const ALLY_DOWN_VOLUME := 0.7
## An attack's ram sounds at most this often (ticks): the gate's strength drops with every blow of the crowd.
const ATTACK_RAM_GAP := 40
## The gate groans once when its strength falls under each of these (percent), louder the lower.
const GATE_WARN_PERCENT: Array[int] = [25, 10]
## How long the music steps back under the end's sting (seconds).
const END_DUCK := 2.5
const CAMERA_FOLLOW := 0.2
## Frames a banner stays up, how long the event lines stay, and how many show.
const BANNER_TICKS := 180
const FEED_TICKS := 300
const FEED_LINES := 4
## Ticks after the end before Interact leaves, and how long the settled siege waits for the server.
const LEAVE_DELAY := 60
const SERVER_WAIT_TICKS := 600
## The edge pointer: how far in from the screen's edge it sits (sides, top under the gate bar, bottom over the Skill
## bar), when the gate counts as on screen, its badge's radius, its arrow's length and half width.
const POINTER_MARGIN := Vector2(70.0, 70.0)
const POINTER_TOP := 140.0
const POINTER_BOTTOM := 110.0
const GATE_SEEN_MARGIN := 30.0
const POINTER_BADGE := 25.0
const POINTER_ARROW := 34.0
const POINTER_ARROW_HALF := 16.0
## The gate's strength bar at the top of the screen: width, height, the notches (every tenth), the glyph's size,
## and the share under which it turns red.
const GATE_BAR_WIDTH := 400.0
const GATE_BAR_HEIGHT := 18.0
const GATE_BAR_TOP := 24.0
const GATE_BAR_NOTCHES := 10
const GATE_GLYPH := 44.0
const GATE_LOW := 0.35
## The order icons (art/icons/menu/), by OrderWheel order.
const ORDER_ICONS := [&"", &"order_push", &"order_hold", &"order_fall_back"]
## Where the order wheel's wedges sit from the character, in window pixels.
const WHEEL_REACH := 62.0
const WHEEL_UP := 96.0

## Plays an attack on a defender's castle (docs/design/battles.md, Attack sieges) with the Kingdom's army and the played
## character, then calls `on_done(won: bool, lost: Dictionary, spoils: int)`: whether the gate fell, the soldiers lost by
## kind and the gold the spoils are worth (0 on a loss). `kit`: {race, threat, level, soldiers: {kind: n} (empty: the
## standard garrison of the threat), leaders: [up to 3 sworn codes], walls, watchtower}, and `army` to fight with
## (otherwise the device's own). The scene changes the Kingdom's army and treasury not at all: the caller settles it.
static func start_attack(kit: Dictionary, on_done: Callable, tree: SceneTree = null, return_to := "") -> void:
	BattleSetup.reset()
	BattleSetup.mode = BattleRunner.MODE_ATTACK
	BattleSetup.defender = kit
	BattleSetup.threat = int(kit.get("threat", 1))
	if kit.get("army", null) is Dictionary:
		BattleSetup.army = kit.army
	BattleSetup.on_done = on_done
	BattleSetup.return_scene = return_to
	var t: SceneTree = tree if tree != null else Engine.get_main_loop() as SceneTree
	await PackLoadingBar.wait_for(t, ContentPacks.the().packs_for_battle(StringName(str(kit.get("race", "")))))
	t.change_scene_to_file(SCENE)


## Plays the defence of one of the realm's territories (docs/design/battles.md, Defending a territory): the raid
## comes down the lanes in the waves of its threat, against the territory's Fort, its garrison, its governor and the
## Kingdom's army. `kit`: {territory, threat, race, level, soldiers, fort, garrison, governor ("" for none)}, and `army` to
## fight with (otherwise the device's own). Then `on_done(won: bool, lost: Dictionary, spoils: int)`: whether the raid
## was beaten, the army's soldiers lost by kind (the garrison's are never counted) and the gold the spoils are worth
## (0 on a loss). The scene changes the Kingdom's army and treasury not at all: the caller settles it.
static func start_defence_of(kit: Dictionary, on_done: Callable, tree: SceneTree = null, return_to := "") -> void:
	BattleSetup.reset()
	BattleSetup.outpost = kit
	BattleSetup.threat = int(kit.get("threat", 1))
	BattleSetup.race = StringName(str(kit.get("race", "")))
	if kit.get("army", null) is Dictionary:
		BattleSetup.army = kit.army
	BattleSetup.on_done = on_done
	BattleSetup.return_scene = return_to
	var t: SceneTree = tree if tree != null else Engine.get_main_loop() as SceneTree
	await PackLoadingBar.wait_for(t, ContentPacks.the().packs_for_battle(StringName(str(kit.get("race", "")))))
	t.change_scene_to_file(SCENE)


## The names of the kinds of land a territory is, for "Hold the ...".
const LAND_NAMES := {"farmland": "farmland", "forest": "forest", "hills": "hills", "shrine": "shrine",
	"market_town": "market town", "capital": "capital"}
const REALM: RealmConfig = preload("res://data/kingdom/realm_config.tres")


## What the painter draws a territory's outpost by: the wall and towers by Fort level (the castle's own stages), the
## territory's land and kind.
func outpost_levels(o: Dictionary) -> Dictionary:
	var fort := clampi(int(o.get("fort", 0)), 0, battle.max_fort)
	var territory := int(o.get("territory", -1))
	return {"walls": battle.fort_walls_level_of(fort), "watchtower": battle.fort_watch_level_of(fort), "fort": fort,
		"land": REALM.land_of(territory), "land_race": REALM.race_of(territory), "kind": REALM.kind_of(territory)}


static var roster_path := ""
static var account_path := ""
## The siege's setup is BattleSetup's (the Marshal fills it, tests may too).

## An online party's siege (null alone): its game holds the field, the sim and the runner; the session plays it.
var online: OnlineSiege
var server_pays := false
var roster: CharacterRoster
var account: AccountChest
var character: CharacterSheet
var sim: CombatSim
var run: BattleRunner
var battle: BattleConfig
var view: ArenaView
var painter: BattlePainterRef
var wheel := OrderWheel.new()
var bindings := InputBindings.new()
var touch: TouchControls
## "", "won", "fell" (lost) or "left" (retreated) once the siege is over.
var outcome := ""
var threat := 1
## An attack on a defender's castle (the runner's mode), and what to call when it is over.
var attack := false
## The defence of a territory (the runner's outpost kit).
var outpost := false
var _levels := {}
var _on_done := Callable()
var kingdom_code := ""
## What the Kingdom's settling answered ({spoils, renown, repair, levels, lost}), once it did.
var paid := {}
var levels_gained := 0
var xp_banked := 0
## The same XP as the character is paid (with the Training yard), for what the end screens show.
var xp_paid := 0
var loot: ChestLoot
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
var _seed := 1
var _fighting := false
var _end_ticks := 0
var _banner_ticks := 0
var _touch_order := 0
## The watcher view (online): while this player lies as a tombstone the camera follows a friend who still stands.
## `_watch` is that friend's fighter slot (-1: not watching); left and right on the stick, keys or touch stick switch.
var _watch := -1
var _watch_stick := 0
const WATCH_STICK := 0.5
var _wave := -1
var _warlord_name := ""
var _kill_xp := 0
var _feed: Array[Dictionary] = []
var _gate_hit_tick := -1000
## The battering ram (attack sieges, view only): it comes up once `ram_crew` of our soldiers stand within `ram_reach_px`
## of the gate, swings on a beat of `ram_beat_ticks`, and each time the swing lands while the gate has lost strength
## since the last landing `ram_struck` is emitted and `ram_strikes` counts it (the sound job's hook for `attack_ram`).
@export var ram_beat_ticks := 54
@export var ram_crew := 2
@export var ram_reach_px := 200
signal ram_struck
var ram_strikes := 0
var _ram_gate := -1
var _ally_down_tick := -1000
var _gate_warned := 0
var _ticks := 0
var _layer: CanvasLayer
var _pause_root: Control
var _resume: Button
var _overlay := Node2D.new()
var _font: Font
var _settled := false
var _settle_wait := 0
var _summary_pushed := false
var _saved_result := {}
## The fighter slot of this player's character and its index among the runner's players (0 and 0 alone).
var _me := 0
var _pk := 0
var _left := false
var _over_ticks := 0
var _siege_in := false
var _pay_in := false


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	online = OnlineSiege.current
	OnlineSiege.current = null
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	account = AccountStore.load_saved(account_path)
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if character == null:
		open_scene.call(COURTYARD)
		return
	battle = BattleSetup.config if BattleSetup.config != null else BATTLE
	view = ArenaView.new()
	view.zoom = 1.0
	view.bindings = bindings
	view.tips.enabled = true
	view.tips.start_run()
	view.coach.enabled = true
	view.super_tally.enabled = true
	view.show_hitboxes = false
	view.plain_hud = true
	view.show_opponent = false
	view.scroll_vertical = true
	view.team_rings = true
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_overlay(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.battle_orders = true
	touch.menu_pressed.connect(_toggle_pause)
	touch.order_picked.connect(func(o: int): _touch_order = o)
	add_child(touch)
	_layer = CanvasLayer.new()
	add_child(_layer)
	_build_pause()
	start_siege()


# --- The siege ---

func start_siege() -> void:
	threat = clampi(BattleSetup.threat, 1, battle.max_threat)
	kingdom_code = BattleSetup.kingdom
	outcome = ""
	paid = {}
	levels_gained = 0
	xp_banked = 0
	xp_paid = 0
	loot = null
	_end_ticks = 0
	_kill_xp = 0
	_wave = -1
	_warlord_name = ""
	_feed.clear()
	_settled = false
	_summary_pushed = false
	_settle_wait = 0
	_over_ticks = 0
	_siege_in = false
	_pay_in = false
	var levels := {}
	attack = online.mode == BattleRunner.MODE_ATTACK if online != null else BattleSetup.mode == BattleRunner.MODE_ATTACK
	outpost = not online.outpost.is_empty() if online != null else not BattleSetup.outpost.is_empty()
	_on_done = BattleSetup.on_done
	if online != null:
		# The party's game: the field, the sim and the runner are the session's; the kit came with the start.
		threat = online.threat
		kingdom_code = ""
		battle = online.game.battle
		_seed = online.seed_value
		sim = online.game.sim
		run = online.game.runner
		_me = online.game.slot_of[online.side]
		_pk = online.game.player_index(online.side)
		server_pays = online.link.transport is WsHubTransport and VaultSync.server_keeps()
		online.link.ended.connect(_on_link_ended)
		online.link.server_said.connect(_on_server_said)
		var names: Array[String] = []
		names.resize(online.game.player_count())
		for seat in BattleGame.SEATS:
			if online.game.slot_of[seat] >= 0:
				names[online.game.slot_of[seat]] = online.seat_names[seat]
		view.party_names = names
		levels = {"walls": int(online.kit.get("walls", 0)), "watchtower": int(online.kit.get("tower", 0))}
		if attack:
			var d: Dictionary = BattleGame.defender_of(online.kit)
			levels = {"walls": int(d.walls), "watchtower": int(d.watchtower)}
		elif outpost:
			levels = outpost_levels(online.outpost)
	else:
		_me = 0
		_pk = 0
		_seed = BattleSetup.seed_value if BattleSetup.seed_value >= 0 else randi() & 0x3FFFFFFF
		var config := BattleRunner.sim_config(CONFIG, battle)
		sim = CombatSim.new(config, _seed)
		sim.cache_stats = true
		var player := character.to_preset(CATALOG.presets, BASE)
		player.refill_on_ko = false
		var index := sim.add_fighter(player, Vector2i.ZERO, 2)
		var army: Dictionary = BattleSetup.army if not BattleSetup.army.is_empty() else _army()
		var state: KingdomState = BattleSetup.castle_state if BattleSetup.castle_state != null else account.realm
		if attack:
			var d: Dictionary = BattleGame.defender_of({"defender": BattleSetup.defender})
			run = BattleRunner.new(battle, sim, _seed, threat, army, [index] as Array[int], &"", _castle_effects(),
				BattleRunner.MODE_ATTACK, d)
			threat = run.threat
			levels = {"walls": int(d.walls), "watchtower": int(d.watchtower)}
		elif outpost:
			var o := BattleGame.outpost_of({"outpost": BattleSetup.outpost}, [character.name] as Array[String])
			run = BattleRunner.new(battle, sim, _seed, threat, army, [index] as Array[int], &"", _castle_effects(str(o.get("governor_name", ""))),
				BattleRunner.MODE_DEFEND, {}, o)
			threat = run.threat
			levels = outpost_levels(o)
		else:
			run = BattleRunner.new(battle, sim, _seed, threat, army, [index] as Array[int], BattleSetup.race, _castle_effects())
			levels = {"walls": state.building_level(&"walls"), "watchtower": state.building_level(&"watchtower")}
	_levels = levels
	painter = BattlePainterRef.new(STYLE, view, run, levels)
	view.sim = sim
	view.hud_fighter = _me
	view.local_fighters = [_me] as Array[int]
	view.bounds = Rect2i(Vector2i(-battle.field_half_x_px, -battle.field_half_y_px),
		Vector2i(battle.field_half_x_px, battle.field_half_y_px) * 2)
	view.banner = ""
	view.clear_popups()
	view.live_floor = painter.draw_floor
	view.props = painter.props()
	view.scene_hides = func(f: FighterState) -> bool: return run != null and f == sim.fighters[run.gate]
	view.fighter_marks = painter.draw_fighter_mark
	view.top_margin = BattlePainterRef.CAMERA_HEADROOM
	view.light_scene(painter.ambient())
	view.center_on(sim.fighters[_me].pos)
	touch.sim = sim
	touch.fighter = _me
	touch.visible = touch.wants_visible()
	_pause_root.visible = false
	bindings.poll()
	_fighting = true
	SoundPlayer.music(SIEGE_TRACK)
	SoundPlayer.ambience(SIEGE_BED)
	SoundPlayer.space(SoundSpace.open())
	SoundPlayer.sfx(&"attack_march" if attack else &"siege_horn")
	if attack:
		_banner("Take the gate: %s, level %d" % [str(run.race_id).capitalize(), run.enemy_level], STYLE.grace)
	elif outpost:
		_banner("Hold the %s: %s, level %d" % [LAND_NAMES.get(str(levels.get("kind", "")), "land"), str(run.race_id).capitalize(), run.enemy_level], STYLE.grace)
	else:
		_banner("Defend the gate: %s, level %d" % [str(run.race_id).capitalize(), run.enemy_level], STYLE.grace)
	# The first siege of a device tells how to give orders, once.
	var order_tip := Tips.take(&"siege_orders")
	if order_tip != "":
		view.tips.show(order_tip)
	# The Armourer's kits the siege took (Trades step 3).
	if run.kits > 0:
		_say("%d siege kit%s ready: %s" % [run.kits, "" if run.kits == 1 else "s", "the gate holds %d%% more, the archers hit %d%% harder." % [run.kit_gate_percent, run.kit_archer_percent] if not attack else "the archers hit %d%% harder." % run.kit_archer_percent], STYLE.grace)
	if online != null:
		_say("You lead the %s." % LANE_NAMES[run.player_lane[_pk]].to_lower(), STYLE.grace)
	elif attack or outpost:
		pass
	elif kingdom_code != "":
		_ask({"op": "realm_siege", "threat": threat}, func(a: Dictionary):
			if not a.get("ok", false):
				_say("The Kingdom's server did not take the siege: its result may not count.", STYLE.health.lightened(0.2)))


## What the Kingdom's buildings do for this siege (CastleEffects) and the sworn fighters of the Kingdom, other than the
## one played, built as AI leaders for the side lanes.
func _castle_effects(skip_name := "") -> Dictionary:
	var state: KingdomState = BattleSetup.castle_state if BattleSetup.castle_state != null else account.realm
	var list: Array = []
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var members: Array = state.sworn.keys()
	members.sort()
	for member in members:
		for code in state.sworn_of(str(member)):
			var sheet := CharacterSheet.from_code(str(code), rules)
			if sheet == null or sheet.name == character.name or (skip_name != "" and sheet.name == skip_name):
				continue
			var stats := sheet.to_preset(CATALOG.presets, BASE)
			stats.ai = SWORN_AI
			stats.refill_on_ko = false
			list.append(stats)
	return {"gate_percent": CastleEffects.gate_percent(state, CASTLE), "level_bonus": CastleEffects.soldier_level_bonus(state, CASTLE),
		"wall_archers": CastleEffects.wall_archers(state, CASTLE), "sworn": list, "kits": _siege_kits(state)}


## The Armourer's kits this siege uses (Trades step 3): an attack's and a raid defence's came with the kit the desk took them
## into (the realm's begin call spent them); a castle defence takes the device's own now (an Online Kingdom's are spent by the
## server's "realm_siege", the mirror still shows them).
func _siege_kits(state: KingdomState) -> int:
	if BattleSetup.mode == BattleRunner.MODE_ATTACK:
		return int(BattleSetup.defender.get("kits", 0))
	if not BattleSetup.outpost.is_empty():
		return int(BattleSetup.outpost.get("kits", 0))
	if BattleSetup.castle_state != null:
		return state.siege_kits
	var n := account.realm.use_kits()
	if n > 0:
		AccountStore.save(account, account_path)
	return n


## The Kingdom's soldiers: the device's own (`BattleSetup.army` for tests and Online); an Online Kingdom's are fetched by the Marshal
## and handed over in `BattleSetup.army` too, so this reads the device's when none came.
func _army() -> Dictionary:
	return account.realm.army.duplicate()


func _ask(op: Dictionary, done: Callable) -> void:
	op["kingdom"] = kingdom_code
	if BattleSetup.request.is_valid():
		BattleSetup.request.call(op, done)
		return
	var sync := VaultSync.service()
	if sync == null:
		done.call({"ok": false, "error": "unreachable"})
	else:
		sync.request(op, done)


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	if not _fighting:
		if online != null and not _left:
			# The room goes on: the server's answers about the settling come through the link.
			online.link.poll()
			online.link.idle_tick()
		if outcome != "":
			_end_ticks += 1
			_settle_tick()
			var use: bool = bindings.poll().interact.pressed
			if use and _end_ticks > LEAVE_DELAY and _summary_pushed:
				leave()
		_overlay.queue_redraw()
		return
	if _pause_root.visible and online == null:
		return
	tick_once(bindings.poll())
	_overlay.queue_redraw()


## One tick of the siege from a poll() of the controls: the orders, the runner, the sim, the view, the events.
func tick_once(state: Dictionary) -> void:
	if online != null:
		_tick_online(state)
		return
	var move := bindings.move_vector(state)
	var given := wheel.update(state, move, run.orders[0])
	if _touch_order != 0:
		given = _touch_order
		_touch_order = 0
	var input := bindings.sim_input(state)
	if wheel.open:
		# The wheel is open: the character stands and gives no blows.
		var calm := SimInput.new()
		calm.auto_flags = input.auto_flags
		input = calm
	input.order = given
	var inputs: Array[SimInput] = [input]
	run.step(inputs)
	sim.step(inputs)
	view.on_step(sim.events)
	_ticks += 1
	_read_events()
	_gate_warning()
	_after_tick()
	if run.is_over():
		finish(false)


## The part of a tick the view keeps: the touch buttons, the camera, the banner and the lines' clocks.
func _after_tick() -> void:
	_ram_tick()
	touch.order_active = run.orders[_pk]
	touch.interact_name = ""
	view.center_on(sim.fighters[_watched()].pos, CAMERA_FOLLOW)
	if _banner_ticks > 0:
		_banner_ticks -= 1
		if _banner_ticks == 0:
			view.banner = ""
	for line in _feed:
		line.ticks -= 1
	_feed = _feed.filter(func(l: Dictionary) -> bool: return l.ticks > 0)


## The friends this player can watch: the fighter slots of the other players who still stand.
func _watchable() -> Array[int]:
	var out: Array[int] = []
	if online == null:
		return out
	for seat in BattleGame.SEATS:
		var slot: int = online.game.slot_of[seat]
		if slot < 0 or slot == _me:
			continue
		var f: FighterState = sim.fighters[slot]
		if f.health_milli > 0 and not f.is_tombstone():
			out.append(slot)
	return out


## The fighter the camera follows: this player's own, or the watched friend while this player is down.
func _watched() -> int:
	var me: FighterState = sim.fighters[_me]
	if online == null or not (me.is_tombstone() or me.health_milli <= 0):
		_watch = -1
		return _me
	var friends := _watchable()
	if friends.is_empty():
		_watch = -1
		return _me
	if not friends.has(_watch):
		_watch = friends[0]
	return _watch


## Left or right while watching moves to the next friend (one step per push of the stick).
func _watch_switch(move: Vector2) -> void:
	var dir := 0 if absf(move.x) < WATCH_STICK else (1 if move.x > 0.0 else -1)
	if dir != 0 and _watch_stick == 0 and _watch >= 0:
		var friends := _watchable()
		var at := friends.find(_watch)
		if at >= 0 and friends.size() > 1:
			_watch = friends[posmod(at + dir, friends.size())]
	_watch_stick = dir


## The name over a watched friend's view.
func _watch_text() -> String:
	if _watch < 0 or online == null:
		return ""
	for seat in BattleGame.SEATS:
		if online.game.slot_of[seat] == _watch:
			return "Watching %s" % online.seat_names[seat]
	return ""


## One tick of an online siege: this player's input (and order) goes to the session, which plays the party's game. The
## pause menu does not stop it: the character just stands.
func _tick_online(state: Dictionary) -> void:
	online.link.poll()
	online.link.idle_tick()
	var menu_open := _pause_root.visible
	var move := bindings.move_vector(state)
	var given := wheel.update(state, move, run.orders[_pk])
	if _touch_order != 0:
		given = _touch_order
		_touch_order = 0
	if not wheel.open and not menu_open:
		_watch_switch(move)
	var input := bindings.sim_input(state)
	if wheel.open or menu_open:
		var calm := SimInput.new()
		calm.auto_flags = input.auto_flags
		input = calm
	input.order = 0 if menu_open else given
	var advanced := online.step(NetInput.pack(input))
	if online.desynced():
		OnlineMode.notice = "The party's game went out of step. You are back in the courtyard."
		_fighting = false
		_leave_online()
		return
	if advanced:
		view.on_step(sim.events)
		_ticks += 1
		_read_events()
		_gate_warning()
	var late := online.late_events()
	if not late.is_empty():
		view.play_late(late)
		online.clear_late_events()
	_after_tick()
	# An end counts once it has held for a while: a rollback can take it back.
	_over_ticks = _over_ticks + 1 if run.is_over() else 0
	if _over_ticks >= END_STABLE_TICKS:
		finish(false)


func _on_link_ended(reason: String) -> void:
	OnlineMode.notice = reason
	get_tree().paused = false
	_left = true
	open_scene.call(ONLINE)


## The server's answers: the Kingdom's settling ("SIEGE|{paid, won}", everyone in the siege hears it) and this player's
## own pay ("SIEGEPAY|{levels, xp, chests}").
func _on_server_said(text: String) -> void:
	if text.begins_with("SIEGE|"):
		var d: Variant = JSON.parse_string(text.substr(6))
		if d is Dictionary:
			paid = d.get("paid", {})
		_siege_in = true
	elif text.begins_with("SIEGEPAY|"):
		var d: Variant = JSON.parse_string(text.substr(9))
		if d is Dictionary:
			levels_gained += int(d.get("levels", 0))
			xp_banked += int(d.get("xp", 0))
		_pay_in = true
	_settled = _siege_in and (_pay_in or not server_pays)


func _banner(text: String, color: Color) -> void:
	view.banner = text
	view.banner_color = color
	_banner_ticks = BANNER_TICKS


## A short line of the siege's news, at the left of the screen.
func _say(text: String, color := Color(0, 0, 0, 0)) -> void:
	_feed.append({"text": text, "color": color if color.a > 0.0 else STYLE.bone, "ticks": FEED_TICKS})
	while _feed.size() > FEED_LINES:
		_feed.pop_front()


## The XP a kill gives this character: the rank's pool (a warlord is a race Fighter's), alone in the party.
func kill_xp_of(rank: StringName, level: int) -> int:
	var pool_rank: StringName = &"grunt" if rank == &"archer" else (&"fighter" if rank == &"warlord" else rank)
	var pool := XpRules.kill_pool(XP_CONFIG, pool_rank, level, false, rank == &"warlord")
	return XpRules.kill_xp(XP_CONFIG, pool, level, character.level, maxi(online.ids.size(), 1) if online != null else 1,
			BATTLE.kill_xp_bonus_percent)


func _read_events() -> void:
	for e in run.events:
		match e.type:
			"order":
				var word: String = ["", "Push", "Hold", "Fall back to me"][e.order]
				_say(word if int(e.player) == _pk else "%s: %s" % [_name_of_player(int(e.player)), word], STYLE.grace)
				if int(e.player) == _pk and int(e.order) > 0 and int(e.order) < ORDER_SOUNDS.size():
					SoundPlayer.sfx(ORDER_SOUNDS[int(e.order)])
			"gate_hit":
				# In an attack the ram's own swing sounds the blow once it is up (_ram_tick); before that, blades on the gate.
				var ram_up: bool = attack and painter != null and painter.ram_origin >= 0
				if not ram_up and _ticks - _gate_hit_tick >= (ATTACK_RAM_GAP if attack else GATE_HIT_GAP):
					_gate_hit_tick = _ticks
					SoundPlayer.sfx(&"siege_gate_hit")
			"wave":
				_wave = int(e.wave)
				_banner("Wave %d of %d" % [_wave + 1, battle.waves_of(threat)], STYLE.health.lightened(0.25))
				SoundPlayer.sfx(&"siege_wave")
			"warlord":
				_warlord_name = str(e.name)
				_banner("%s, the warlord, comes" % _warlord_name, STYLE.health.lightened(0.25))
				SoundPlayer.sfx(&"siege_horn_enemy")
			"ally_down":
				_say("A %s of the Kingdom fell" % str(e.kind), STYLE.health.lightened(0.3))
				if _ticks - _ally_down_tick >= ALLY_DOWN_GAP:
					_ally_down_tick = _ticks
					SoundPlayer.sfx(&"siege_ally_down", ALLY_DOWN_VOLUME)
			"kill":
				_kill_xp += kill_xp_of(e.rank, int(run.recipes[e.fighter].level))
			"rescue":
				_say("Your soldiers run to raise you", STYLE.grace)
			"final_push":
				_banner("Out of time: they push the gate down", STYLE.health.lightened(0.25))
				SoundPlayer.sfx(&"siege_final_push")


## The name of the runner's player `k` (online).
func _name_of_player(k: int) -> String:
	if online != null:
		for seat in BattleGame.SEATS:
			if online.game.player_index(seat) == k:
				return online.seat_names[seat]
	return ""


## The music steps back under the end's sting.
func _duck_for_sting() -> void:
	var p := SoundPlayer.instance()
	if p:
		p.duck_music(END_DUCK)


## The ram's beat (view only: reads the runner and the sim, writes nothing back). Painter.ram_origin is the tick it
## came up at; the swing lands `BattlePainter.RAM_LAND` of the way through each beat.
func _ram_tick() -> void:
	if not attack or run == null or painter == null or run.gate_max <= 0 or run.gate_milli <= 0 or outcome != "":
		return
	var now: int = sim.tick
	if painter.ram_origin < 0:
		var near := 0
		for i in run.allies:
			var f: FighterState = sim.fighters[i]
			if f.status != FighterState.Status.KO and not f.is_tombstone() and f.pos.y / CombatSim.UNITS_PER_PX <= run.config.gate_y_px + run.config.gate_front_px + ram_reach_px:
				near += 1
		if near >= ram_crew:
			painter.ram_origin = now
			painter.ram_beat = maxi(ram_beat_ticks, 2)
			_ram_gate = run.gate_milli
		return
	if (now - painter.ram_origin) % painter.ram_beat == int(painter.ram_beat * BattlePainterRef.RAM_LAND):
		if run.gate_milli < _ram_gate:
			ram_strikes += 1
			ram_struck.emit()
			SoundPlayer.sfx(&"attack_ram")
		_ram_gate = run.gate_milli


## The gate groans once as its strength falls under each of GATE_WARN_PERCENT (view only: read from the runner).
func _gate_warning() -> void:
	if _gate_warned >= GATE_WARN_PERCENT.size() or run.gate_max <= 0:
		return
	var percent := run.gate_milli / (run.gate_max * 10)
	if run.gate_milli > 0 and percent < GATE_WARN_PERCENT[_gate_warned]:
		_gate_warned += 1
		SoundPlayer.sfx(&"siege_gate_weak", 0.8 + 0.2 * _gate_warned / float(GATE_WARN_PERCENT.size()))


# --- The end ---

## The siege is over (won, lost, or `retreat`: the player gave it up, which counts as lost): the character's XP and
## chest, the Kingdom's settling (dead soldiers, spoils or repairs, Renown, the next threat), and the loot summary the
## courtyard shows. Runs once.
func finish(retreat: bool) -> void:
	if outcome != "":
		return
	var result := run.result()
	if retreat:
		result["won"] = false
		result["reason"] = "retreat"
	outcome = "won" if result.won else ("left" if retreat else "fell")
	_fighting = false
	_end_ticks = 0
	touch.visible = false
	touch.release_all()
	touch.battle_orders = false
	_saved_result = result
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	xp_banked = _kill_xp
	if result.won and not (online != null and server_pays):
		loot = ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, battle.chest_depth_of(threat), run.enemy_level, character.archetype,
			_seed + _me * 7919, 0, true, character.fighter_stats(), 1, &"", 0, [], account.unique_misses, false, 0, false, {}, BATTLE.chest_bonus())
		_chest_result = account.receive(loot, CHEST_CONFIG)
		xp_banked += XpRules.chest_xp(XP_CONFIG, run.enemy_level, battle.chest_depth_of(threat), character.level, BATTLE.kill_xp_bonus_percent)
	xp_paid = character.xp_with_bonus(xp_banked, rules, KingdomDues.xp_tenths_pay(account))
	if not (online != null and server_pays):
		levels_gained = character.gain_xp(xp_banked, rules, XP_CONFIG, KingdomDues.xp_tenths_pay(account))
	view.super_tally.save_into(character)
	roster.save()
	AccountStore.save(account, account_path)
	match outcome:
		"won":
			_banner("The gate fell: the land is taken" if attack else ("The raid is beaten" if outpost else "The gate held"), STYLE.grace)
			_duck_for_sting()
			if attack:
				SoundPlayer.sfx(&"siege_gate_break")
				SoundPlayer.sfx(&"attack_taken")
			else:
				SoundPlayer.sfx(&"siege_won")
		"fell":
			if attack:
				_banner("The attack failed: the land is held", STYLE.health.lightened(0.2))
			elif outpost:
				_banner("The raid broke through", STYLE.health.lightened(0.2))
			else:
				_banner("The gate fell" if result.reason == "gate" else "You fell, and no one raised you", STYLE.health.lightened(0.2))
			_duck_for_sting()
			if result.reason == "gate" and not attack:
				SoundPlayer.sfx(&"siege_gate_break")
			SoundPlayer.sfx(&"attack_repelled" if attack else &"siege_lost")
		_:
			_banner("You gave up the siege", STYLE.bone)
	_banner_ticks = 0
	if attack or outpost:
		# The Kingdom is not settled here: the caller gets the result and settles it (the army's dead, the spoils).
		paid = {"spoils": int(result.get("spoils", 0))}
		if online != null:
			_settle_online(result, retreat)
		else:
			_settled = true
		if _on_done.is_valid():
			_on_done.call(bool(result.won), result.lost.duplicate(), int(result.get("spoils", 0)))
	elif online != null:
		_settle_online(result, retreat)
	elif kingdom_code == "":
		paid = account.realm.apply_battle(result, character.name, int(Time.get_unix_time_from_system()), KINGDOM, battle, account.realm.tree_ranks())
		AccountStore.save(account, account_path)
		_settled = true
	else:
		_ask({"op": "realm_battle", "won": result.won, "lost": result.lost}, func(a: Dictionary):
			paid = a.get("paid", {}) if a.get("ok", false) else {}
			_settled = true)
	_settle_tick()


var _chest_result := {}


## An online siege ended for this player. A server pays each player's XP and chest ("SIEGEPAY"), and the settler's game
## reports the result for the Kingdom, once ("SIEGE"); everyone hears what was paid. A player who gives up while friends
## still fight leaves the siege: their lane holds, and the siege is not theirs to settle.
func _settle_online(result: Dictionary, retreat: bool) -> void:
	if retreat and online.present().size() > 1:
		_siege_in = true
		_pay_in = true
		_settled = true
		online.link.leave_descent()
		return
	if server_pays:
		online.link.ask_server("SIEGEPAY|%d|%d|%d" % [xp_banked, 1 if result.won else 0, run.enemy_level])
	if online.settler():
		if not online.report(result.won, result.lost):
			_siege_in = true
	# The server's answers set `_settled`; without a server (a test) there is nothing to wait for.
	if not server_pays:
		_siege_in = true
		_pay_in = true
		_settled = true


## Once the Kingdom has settled the siege (at once on the device, or when the server answers), the loot summary is
## queued for the courtyard.
func _settle_tick() -> void:
	if _summary_pushed:
		return
	_settle_wait += 1
	if not _settled and _settle_wait < SERVER_WAIT_TICKS:
		return
	_summary_pushed = true
	var note := summary_note()
	var lesson := view.coach.lesson() if ViewSettings.hints_enabled() else ""
	if loot != null:
		RunLoot.push("The siege", loot, _chest_result, xp_paid, levels_gained, note, lesson)
	else:
		RunLoot.push_none("The siege", 0, xp_paid, levels_gained, note, lesson)


## The lines under the loot summary: how it ended, the spoils and Renown, the soldiers lost, the repair bill.
func summary_note() -> String:
	var lines: Array[String] = []
	var race := str(run.race_id).capitalize()
	match outcome:
		"won":
			if outpost:
				lines.append("The raid is beaten: the %s were thrown back from the %s." % [race, LAND_NAMES.get(str(_levels.get("kind", "")), "land")])
			else:
				lines.append(("The gate fell: the %s land is taken." % race) if attack else "The gate held against the %s at threat %d." % [race, threat])
		"fell":
			if attack:
				lines.append("The attack failed: the %s land is held." % race)
			elif outpost:
				lines.append("The raid broke through: the %s overran the %s." % [race, LAND_NAMES.get(str(_levels.get("kind", "")), "land")])
			else:
				lines.append("The gate fell." if _saved_result.reason == "gate" else "You fell and no soldier raised you.")
		_:
			lines.append("You gave up the siege.")
	if int(paid.get("spoils", 0)) > 0:
		lines.append("Spoils: %d gold to the treasury. Renown: %d." % [int(paid.spoils), int(paid.get("renown", 0))])
	if int(paid.get("repair", 0)) > 0:
		lines.append("Repairs: %d gold from the treasury." % int(paid.repair))
	var lost_total := 0
	var parts: Array[String] = []
	for kind in _saved_result.get("lost", {}):
		lost_total += int(_saved_result.lost[kind])
		parts.append("%d %s" % [int(_saved_result.lost[kind]), kind])
	if lost_total > 0:
		lines.append("Soldiers lost: %s." % ", ".join(parts))
	elif not run.allies.is_empty():
		lines.append("No soldier was lost.")
	if outcome == "won" and not attack and threat < battle.max_threat and int(paid.get("spoils", 0)) > 0:
		lines.append("Threat %d is open." % mini(threat + 1, battle.max_threat))
	return "\n".join(lines)


func leave() -> void:
	if online != null:
		_leave_online()
		return
	get_tree().paused = false
	if (attack or outpost) and BattleSetup.return_scene != "":
		if BattleSetup.return_scene == COURTYARD:
			# A march from the map table: back beside it in the keep's hall.
			CourtyardScene.arrive_at = &"map"
		open_scene.call(BattleSetup.return_scene)
		return
	CourtyardScene.arrive_at = &"marshal"
	open_scene.call(COURTYARD)


## Back to the Online courtyard, in the same room, at the Marshal.
func _leave_online() -> void:
	if server_pays and VaultSync.service() != null:
		VaultSync.service().refresh()
	_left = true
	online.link.leave_descent()
	online.link.release_listeners()
	var back: Dictionary = online.resume.duplicate()
	back.link = online.link
	get_tree().paused = false
	OnlineMode.resume = back
	# An attack marched from the map table comes back beside it in the keep's hall (its map asks the server afresh).
	CourtyardScene.arrive_at = &"map" if online.from_throne else &"marshal"
	open_scene.call(ONLINE)


func _exit_tree() -> void:
	if online != null and not _left:
		online.link.leave_descent()


# --- Pause ---

func _build_pause() -> void:
	_pause_root = Control.new()
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.theme = UiTheme.build(STYLE)
	_pause_root.visible = false
	_layer.add_child(_pause_root)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 28)
	title.text = "Paused"
	column.add_child(title)
	var words := Label.new()
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.text = "Hold the Order button and push a direction (or press 1, 2, 3) to tell your battalion what to do. Giving up counts as a lost siege. Online, the game goes on while this menu is open, and leaving hands your lane to its soldiers."
	column.add_child(words)
	_resume = Button.new()
	_resume.text = "Resume"
	_resume.custom_minimum_size = Vector2(0, 48)
	_resume.pressed.connect(_toggle_pause)
	column.add_child(_resume)
	var out := Button.new()
	out.text = "Leave the siege" if online != null and online.ids.size() > 1 else "Give up the siege"
	out.custom_minimum_size = Vector2(0, 48)
	out.pressed.connect(func():
		_pause_root.visible = false
		finish(true))
	column.add_child(out)


func _toggle_pause() -> void:
	if not _fighting:
		return
	_pause_root.visible = not _pause_root.visible
	touch.release_all()
	if _pause_root.visible:
		_resume.grab_focus()
	else:
		bindings.poll()


func _input(event: InputEvent) -> void:
	var pressed: bool = ((event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START))
	if not pressed or character == null:
		return
	get_viewport().set_input_as_handled()
	if _fighting:
		_toggle_pause()
	elif outcome != "" and _summary_pushed:
		leave()


# --- The HUD ---

## The HUD over the field, in window pixels: the gate's strength, the wave and the clock, the order in force, the
## pointer to the gate when it is off screen, the order wheel, the event lines and the end panel.
func _draw_overlay() -> void:
	if run == null or view == null:
		return
	var screen := ArenaView.screen_rect(view).size
	_draw_gate_bar(screen)
	_draw_clock(screen)
	_draw_order_badge(screen)
	_draw_gate_pointer(screen)
	if wheel.open:
		_draw_wheel()
	var y := 150.0
	for line in _feed:
		var fade := clampf(float(line.ticks) / 60.0, 0.0, 1.0)
		_text(line.text, Vector2(24, y), 16, Color(line.color, fade))
		y += 22.0
	var watching := _watch_text()
	if watching != "" and outcome == "":
		_text(watching, Vector2(screen.x * 0.5 - 90.0, screen.y - 132.0), 20, STYLE.grace)
		if _watchable().size() > 1:
			_text("Left / Right: next friend", Vector2(screen.x * 0.5 - 90.0, screen.y - 108.0), 14, Color(STYLE.grace, 0.8))
	if outcome != "":
		_draw_end(screen)


## The gate's strength across the top: a notched bar in gold (red when low), the gate's glyph at its left and its
## percent under it.
func _draw_gate_bar(screen: Vector2) -> void:
	var ratio := painter.gate_ratio()
	var bar := Rect2(Vector2(screen.x / 2.0 - GATE_BAR_WIDTH / 2.0, GATE_BAR_TOP), Vector2(GATE_BAR_WIDTH, GATE_BAR_HEIGHT))
	_overlay.draw_rect(bar.grow(4.0), STYLE.ink)
	_overlay.draw_rect(bar.grow(2.0), STYLE.grace_dark)
	_overlay.draw_rect(bar, STYLE.stone_dark)
	var fill := STYLE.grace if ratio > GATE_LOW else STYLE.health
	_overlay.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), fill)
	_overlay.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y * 0.28)), Color(STYLE.grace_pale, 0.5))
	for k in range(1, GATE_BAR_NOTCHES):
		var x := bar.position.x + bar.size.x * k / GATE_BAR_NOTCHES
		_overlay.draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color(STYLE.ink, 0.5), 1.5)
	var glyph := ItemIcons.menu_texture(&"siege_gate")
	if glyph != null:
		_overlay.draw_texture_rect(glyph, Rect2(Vector2(bar.position.x - GATE_GLYPH - 6.0, bar.get_center().y - GATE_GLYPH / 2.0),
			Vector2(GATE_GLYPH, GATE_GLYPH)), false)
	_centered("%s  %d%%" % ["THEIR GATE" if attack else "THE GATE", ceili(ratio * 100.0)], Vector2(screen.x / 2.0, bar.end.y + 22.0), 16, STYLE.bone)


func _draw_clock(screen: Vector2) -> void:
	if attack:
		var remaining := maxi(battle.attack_clock_ticks - run.tick, 0) / CombatSim.TICKS_PER_SECOND
		_centered("Defenders %d    %02d:%02d" % [run.enemies_alive(), remaining / 60, remaining % 60],
			Vector2(screen.x / 2.0, GATE_BAR_TOP + GATE_BAR_HEIGHT + 46.0), 16, STYLE.bone)
		return
	var left := maxi(battle.clock_ticks - run.tick, 0) / CombatSim.TICKS_PER_SECOND
	var wave_text := "Warlord" if run.warlord >= 0 else ("Wave %d / %d" % [maxi(_wave, 0) + 1, battle.waves_of(threat)] if _wave >= 0 else "Waves: %d" % battle.waves_of(threat))
	var text := "%s    %02d:%02d    Enemies %d" % [wave_text, left / 60, left % 60, run.enemies_alive()]
	_centered(text, Vector2(screen.x / 2.0, GATE_BAR_TOP + GATE_BAR_HEIGHT + 46.0), 16, STYLE.bone)


## The order in force at the top right: a glyph (two chevrons forward, a bar, two chevrons back) in a ring.
func _draw_order_badge(screen: Vector2) -> void:
	var at := Vector2(screen.x - 54.0, 56.0)
	_overlay.draw_circle(at, 28.0, Color(STYLE.ink, 0.8))
	_overlay.draw_arc(at, 28.0, 0.0, TAU, 32, STYLE.grace_dark, 2.0)
	_order_glyph(at, run.orders[_pk], 40.0)
	if online != null:
		# The lane this player leads, under the badge.
		_centered(LANE_NAMES[run.player_lane[_pk]], at + Vector2(0.0, 46.0), 14, STYLE.grace)


## An order's icon (art/icons/menu/order_*.png), `size` across, dimmed when `lit` is false.
func _order_glyph(at: Vector2, order: int, size: float, lit := true) -> void:
	var tex := ItemIcons.menu_texture(ORDER_ICONS[clampi(order, 0, ORDER_ICONS.size() - 1)]) if order > 0 else null
	if tex == null:
		return
	_overlay.draw_texture_rect(tex, Rect2(at - Vector2(size, size) / 2.0, Vector2(size, size)), false,
		Color.WHITE if lit else Color(1, 1, 1, 0.6))


## While the gate is off screen, a gold arrow on the screen's edge points at it, behind a badge with the gate's glyph
## in a ring that shows its strength.
func _draw_gate_pointer(screen: Vector2) -> void:
	var gate_at := view.window_pos(run.gate_pos_px() * CombatSim.UNITS_PER_PX)
	var seen := Rect2(Vector2.ZERO, screen).grow(-GATE_SEEN_MARGIN)
	if seen.has_point(gate_at):
		return
	var middle := screen / 2.0
	var dir := (gate_at - middle).normalized()
	var limit := Rect2(Vector2(POINTER_MARGIN.x, POINTER_TOP), screen - Vector2(POINTER_MARGIN.x * 2.0, POINTER_TOP + POINTER_BOTTOM))
	var t := INF
	for k in 2:
		if absf(dir[k]) > 0.001:
			var edge: float = limit.end[k] if dir[k] > 0.0 else limit.position[k]
			t = minf(t, (edge - middle[k]) / dir[k])
	var at := middle + dir * t
	var tip := at + dir * POINTER_ARROW
	var side := dir.orthogonal() * POINTER_ARROW_HALF
	_overlay.draw_colored_polygon(PackedVector2Array([tip, at + side, at - side]), STYLE.grace)
	_overlay.draw_polyline(PackedVector2Array([tip, at + side, at - side, tip]), STYLE.ink, 2.0)
	var badge := at - dir * 8.0
	var ratio := painter.gate_ratio()
	_overlay.draw_circle(badge, POINTER_BADGE + 3.0, STYLE.ink)
	_overlay.draw_circle(badge, POINTER_BADGE, STYLE.stone_dark)
	_overlay.draw_arc(badge, POINTER_BADGE, -PI / 2.0, -PI / 2.0 + TAU * ratio, 32, STYLE.grace if ratio > GATE_LOW else STYLE.health, 4.0)
	var glyph := ItemIcons.menu_texture(&"siege_gate")
	if glyph != null:
		var g := POINTER_BADGE * 1.3
		_overlay.draw_texture_rect(glyph, Rect2(badge - Vector2(g, g) / 2.0, Vector2(g, g)), false)


## The wheel round the character while the Order button is held: up Push, the sides Hold, down Fall back.
func _draw_wheel() -> void:
	var middle := view.window_pos(sim.fighters[_me].pos) + Vector2(0.0, -WHEEL_UP)
	var wedges := [[BattleConfig.ORDER_PUSH, Vector2(0, -WHEEL_REACH)], [BattleConfig.ORDER_HOLD, Vector2(-WHEEL_REACH, 0)],
		[BattleConfig.ORDER_HOLD, Vector2(WHEEL_REACH, 0)], [BattleConfig.ORDER_FALL_BACK, Vector2(0, WHEEL_REACH)]]
	for wedge in wedges:
		var at: Vector2 = middle + wedge[1]
		var lit: bool = wedge[0] == wheel.highlight
		var current: bool = wedge[0] == run.orders[_pk]
		_overlay.draw_circle(at, 26.0, Color(STYLE.grace_dark if lit else STYLE.ink, 0.9))
		_overlay.draw_arc(at, 26.0, 0.0, TAU, 28, STYLE.grace if (lit or current) else STYLE.bone.darkened(0.3), 3.0 if lit else 2.0)
		_order_glyph(at, wedge[0], 36.0, lit or current)


func _draw_end(screen: Vector2) -> void:
	var seconds := run.tick / CombatSim.TICKS_PER_SECOND
	var lines: Array[String] = [
		{"won": "The land is taken" if attack else ("The raid is beaten" if outpost else "The gate held"),
			"fell": "The attack failed: the land is held" if attack else ("The raid broke through" if outpost else ("The gate fell" if _saved_result.reason == "gate" else "You fell")),
			"left": "You gave up the siege"}[outcome],
		"Time %02d:%02d   Kills %d   Gate %d / %d" % [seconds / 60, seconds % 60, run.kills, _saved_result.gate_left, _saved_result.gate_max],
		"Experience +%d%s" % [xp_paid, "   Level up! Visit the Trainer" if levels_gained > 0 else ""],
	]
	if _summary_pushed:
		lines.append("Press %s to leave" % bindings.use_names())
		touch.interact_name = "Leave"
	else:
		lines.append("Counting the spoils...")
	var y := 300.0
	for text in lines:
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var rect := Rect2(Vector2(screen.x / 2.0 - width / 2.0 - 14.0, y), Vector2(width + 28.0, 34.0))
		_overlay.draw_rect(rect, Color(STYLE.ink, 0.85))
		_overlay.draw_rect(rect, STYLE.grace_dark, false, 2.0)
		_overlay.draw_string(_font, rect.position + Vector2(14.0, 23.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, STYLE.grace)
		y += 44.0


func _text(text: String, at: Vector2, size: int, color: Color) -> void:
	_overlay.draw_string(_font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(STYLE.ink, 0.9 * color.a))
	_overlay.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _centered(text: String, at: Vector2, size: int, color: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(text, Vector2(at.x - width / 2.0, at.y), size, color)
