extends Node2D
## An online Arena party (Online mode, docs/design/arena.md): the party that
## stood in the Arena's yard fights waves of soldiers together in one game on
## rollback netcode through the room's host (OnlineArena, ArenaGame). This scene
## draws it and listens, like dungeon.gd does for a co-op descent. After a
## round the party has a moment to decide (the next round starts by itself): a
## player who walks out in that time opens the chest of the last round cleared,
## one who walks out at any other time forfeits it (the XP of their kills is
## kept). A player who falls stays down; the run ends when the party has fallen.
## Through the game server the server pays (ArenaKeeper); in a peer to peer
## room the XP and the chest go to this player's own roster and Armory.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const ARENA_CONFIG: ArenaConfig = preload("res://data/arena/arena_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const ONLINE := "res://scenes/online.tscn"
const COURTYARD := "res://scenes/courtyard.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const ChestReveal := preload("res://scripts/game/chest_reveal.gd")
const CourtyardMenu := preload("res://scripts/game/courtyard_menu.gd")
const CourtyardScene := preload("res://scripts/game/courtyard.gd")
## A slow frame plays at most this many ticks to catch up (see dungeon.gd).
const MAX_CATCH_UP_TICKS := 2
const DEFAULT_CATCH_UP_TICKS := 8
## Ticks a wave's banner stays up, and the ticks after the end before Use leaves.
const BANNER_TICKS := 150
## The camera's follow speed (as the dungeon's).
const CAMERA_FOLLOW := 0.15
## Ticks the server has to answer a walk out before the scene stops waiting for the chest.
const CHEST_WAIT := 600
const LEAVE_DELAY := 60
## Ticks between reports of this game's kills to the server, and between the
## games the party keeps for continuing (15 seconds, like a dungeon's).
const REPORT_TICKS := 300
const CHECKPOINT_TICKS := 900
static var roster_path := ""
static var account_path := ""

var online: OnlineArena
var roster: CharacterRoster
var account: AccountChest
var character: CharacterSheet
var sim: CombatSim
var waves: ArenaWaves
var me := 0
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
var menu: CourtyardMenu
var reveal: ChestReveal
var xp_bar: XpBar
## "", "cashed" (walked out with the chest), "left" (walked out without it) or
## "fell" (the party fell).
var outcome := ""
var xp_gained := 0
var levels_gained := 0
var server_pays := false
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
var _end_ticks := 0
var _banner_ticks := 0
var _xp_banked := 0
var _last_report := ""
var _chest_asked := false
var _left := false
var _overlay := Node2D.new()
## The tracked quest, shown at the top left.
var _quest := QuestTracker.new()
var _font: Font


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	Engine.max_physics_steps_per_frame = MAX_CATCH_UP_TICKS
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	online = OnlineArena.current
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if online == null or character == null:
		_leave_scene.call_deferred()
		return
	SoundPlayer.music(&"arena")
	view = ArenaView.new()
	view.bindings = bindings
	view.show_hitboxes = false
	view.plain_hud = true
	view.show_opponent = false
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_child(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(_back)
	add_child(touch)
	# The party plays on behind the menu: an online Arena never pauses.
	menu = CourtyardMenu.new(bindings, "Walk out of the Arena", false)
	menu.closed.connect(_on_menu_closed)
	menu.leave_pressed.connect(_walk_out)
	add_child(menu)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	reveal = ChestReveal.new()
	reveal.closed.connect(_on_menu_closed)
	layer.add_child(reveal)
	xp_bar = XpBar.new()
	layer.add_child(xp_bar)
	account = AccountStore.load_saved(account_path)
	me = online.side
	sim = online.game.sim
	waves = online.game.waves
	view.sim = sim
	view.hud_fighter = me
	touch.fighter = me
	touch.sim = sim
	view.clear_popups()
	online.link.ended.connect(_on_link_ended)
	server_pays = online.link.transport is WsHubTransport
	if server_pays:
		online.link.server_said.connect(_on_server_said)
	view.center_on(sim.fighters[me].pos)
	SoundPlayer.sfx(&"jingle_fight")


func _exit_tree() -> void:
	Engine.max_physics_steps_per_frame = DEFAULT_CATCH_UP_TICKS


func _physics_process(_delta: float) -> void:
	if online == null or sim == null:
		return
	_quest.update(character, account)
	var state := bindings.poll()
	online.link.poll()
	online.link.idle_tick()
	if _left:
		_end_ticks += 1
		if _chest_asked and _end_ticks > CHEST_WAIT:
			_chest_asked = false
		var use: bool = state.normal.pressed or Input.is_action_just_pressed("ui_accept")
		if use and _end_ticks > LEAVE_DELAY and not reveal.visible and not _chest_asked:
			_go_back_online()
		_overlay.queue_redraw()
		return
	if not online.ready:
		# A newcomer waits for the party's game to reach them.
		if online.called_off:
			OnlineMode.notice = "That party's game could not be joined. Try again from the Arena Master."
			_go_back_online()
		_overlay.queue_redraw()
		return
	# The party goes on behind a menu: the character just stands.
	var typed := 0 if reveal.visible or menu.is_open() else NetInput.pack(bindings.sim_input(state))
	var advanced := online.step(typed)
	if online.desynced():
		OnlineMode.notice = "The party's games went out of step. Try the Arena again."
		_go_back_online()
		return
	if advanced:
		view.on_step(sim.events)
		_read_events(waves.events)
		if sim.tick % REPORT_TICKS == 0:
			_report_to_server()
		if server_pays and sim.tick % CHECKPOINT_TICKS == 0:
			_keep_for_continuing()
	if not online.session.late_events.is_empty():
		view.play_late(online.session.late_events)
		online.session.late_events.clear()
	if online.game.over() and outcome == "":
		_finish("fell")
	view.center_on(sim.fighters[_followed()].pos, CAMERA_FOLLOW)
	xp_bar.show_sheet(character, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), XP_CONFIG,
			maxi(waves.kill_xp[me] - _xp_banked, 0))
	if _banner_ticks > 0:
		_banner_ticks -= 1
		if _banner_ticks == 0:
			view.banner = ""
	_overlay.queue_redraw()


## The fighter the camera follows: this player's, or a teammate who still
## stands once this one is down.
func _followed() -> int:
	if sim.fighters[me].status != FighterState.Status.KO:
		return me
	for p in online.game.seated_players():
		if sim.fighters[p].status != FighterState.Status.KO:
			return p
	return me


func _read_events(events: Array[Dictionary]) -> void:
	for e in events:
		match e.type:
			&"wave":
				view.banner = "Hard wave!" if e.hard else "Wave %d" % waves.wave_in_round(e.wave)
				view.banner_color = view.STYLE.health.lightened(0.25) if e.hard else view.STYLE.grace
				view.hard_wave_ticks = view.HARD_WAVE_TICKS if e.hard else 0
				_banner_ticks = BANNER_TICKS
				SoundPlayer.sfx(&"jingle_hard_wave" if e.hard else &"jingle_fight")
			&"round_cleared":
				character.note_quest("arena_round", e.round)
				roster.save()
				SoundPlayer.sfx(&"jingle_round_win")
				view.banner = ""
				_report_to_server()


func _finish(result: String) -> void:
	outcome = result
	_end_ticks = 0
	view.banner_color = view.STYLE.grace
	view.banner = "The party fell"
	SoundPlayer.sfx(&"jingle_defeat")
	_report_to_server()
	if server_pays:
		online.link.ask_server("CKPT|-")
	_bank_local_xp()
	_left = true
	online.link.leave_descent()
	RunLoot.push_none("Arena", 0, xp_gained, levels_gained, "The party fell in round %d. The loot is lost, the XP is kept." % (waves.rounds_cleared + 1))


## Whether a walk out now opens the chest of the last round cleared: after a
## round, while the party decides, for a player still standing.
func chest_open() -> bool:
	return outcome == "" and waves.phase == ArenaWaves.Phase.DECISION and waves.rounds_cleared >= 1 \
			and sim.fighters[me].status != FighterState.Status.KO


## Walking out (the menu's button): the chest of the last round when it is the
## moment, else a forfeit of it; the kills' XP is kept.
func _walk_out() -> bool:
	if _left or not online.ready:
		_go_back_online()
		return true
	var rounds := waves.rounds_cleared
	if chest_open():
		_open_chest(rounds)
		return true
	outcome = "left"
	_report_to_server()
	_bank_local_xp()
	RunLoot.push_none("Arena", 0, xp_gained, levels_gained, "You left the party's Arena in round %d. The loot is lost, the XP is kept." % (waves.rounds_cleared + 1))
	online.link.leave_descent()
	_go_back_online()
	return true


func _open_chest(rounds: int) -> void:
	outcome = "cashed"
	_end_ticks = 0
	_left = true
	touch.release_all()
	touch.visible = false
	var level := waves.chest_level(rounds)
	var chest_xp := waves.chest_xp(rounds, character.level)
	view.banner_color = view.STYLE.grace
	view.banner = "Walked out"
	SoundPlayer.sfx(&"jingle_victory")
	if server_pays:
		_chest_asked = true
		online.link.ask_server("ARENA|%d|%d|%d|%d|%d" % [waves.kill_xp[me], chest_xp, level, rounds, waves.fighters_beaten])
		online.link.leave_descent()
		return
	var loot := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, level, waves.mode, character.archetype,
			online.seed_value + rounds, me, rounds >= ARENA_CONFIG.rounds_per_cycle, character.fighter_stats(), waves.fighters_beaten)
	var result := account.receive(loot, CHEST_CONFIG)
	AccountStore.save(account, account_path)
	waves.kill_xp[me] += chest_xp
	_bank_local_xp()
	online.link.leave_descent()
	# The loot summary waits in the Online courtyard (RunLoot), like every other mode's.
	RunLoot.push("Arena", loot, result, waves.kill_xp[me], levels_gained, _summary_note())


func _on_server_said(text: String) -> void:
	if not text.begins_with("CHEST|"):
		return
	_chest_asked = false
	var answer: Variant = JSON.parse_string(text.substr(6))
	if not answer is Dictionary or answer.is_empty():
		return
	var rounds := waves.rounds_cleared
	var loot := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, waves.chest_level(rounds), waves.mode, character.archetype,
			online.seed_value + rounds, me, bool(answer.boss), character.fighter_stats(), waves.fighters_beaten)
	var sold: Array[LootItem] = []
	for k in answer.sold:
		if int(k) < loot.gear.size():
			sold.append(loot.gear[int(k)])
	levels_gained += int(answer.levels)
	xp_gained += int(answer.xp)
	if int(answer.levels) > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	RunLoot.push("Arena", loot, {"stored": [], "sold": sold, "gold": int(answer.gold)}, xp_gained, levels_gained, _summary_note())


## The line under the loot summary: how the walk out went.
func _summary_note() -> String:
	return "Round %d cleared. You walked out of the party's Arena." % waves.rounds_cleared


## The game this player keeps for the party to continue (the server's slot).
func _keep_for_continuing() -> void:
	var text := online.checkpoint_text()
	if text != "":
		online.link.ask_server("CKPT|" + text)


## What this game made so far, for the server to pay: the XP of this player's kills.
func _report_to_server() -> void:
	if not server_pays:
		return
	var text := "ARENA|%d|0|0|%d|%d" % [waves.kill_xp[me], waves.rounds_cleared, waves.fighters_beaten]
	if text != _last_report:
		_last_report = text
		online.link.ask_server(text)


## Without the server: the XP of the kills goes to this player's own character.
func _bank_local_xp() -> int:
	if server_pays:
		xp_gained = maxi(xp_gained, waves.kill_xp[me])
		return 0
	var fresh := waves.kill_xp[me] - _xp_banked
	if fresh <= 0:
		return 0
	_xp_banked += fresh
	xp_gained += fresh
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var levels := character.gain_xp(fresh, rules, XP_CONFIG)
	levels_gained += levels
	if levels > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	roster.save()
	return levels


func _on_link_ended(reason: String) -> void:
	OnlineMode.notice = reason
	get_tree().paused = false
	open_scene.call(ONLINE)


## Leaves the party's game and puts the Online courtyard back, in the same
## room, in the Arena yard. The new levels wait to be picked in Kingdom mode.
func _go_back_online() -> void:
	if server_pays and VaultSync.service() != null:
		VaultSync.service().refresh()
	online.link.leave_descent()
	online.link.release_listeners()
	var back: Dictionary = online.resume.duplicate()
	back.link = online.link
	OnlineMode.resume = back
	CourtyardScene.arrive_at = &"arena"
	OnlineArena.current = null
	open_scene.call(ONLINE)


func _leave_scene() -> void:
	OnlineArena.current = null
	open_scene.call(COURTYARD)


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
	if menu != null and not menu.is_open() and not _left:
		touch.release_all()
		touch.visible = false
		menu.open()


func _on_menu_closed() -> void:
	bindings.poll()
	touch.visible = touch.wants_visible()


func _draw_overlay() -> void:
	if online != null and online.ready and not _left:
		_quest.draw(_overlay, _font, STYLE, Vector2(24, 36), 470.0)
	if waves == null:
		return
	var lines: Array[String] = []
	if not online.ready:
		lines.append("Joining the party's Arena...")
	elif _left:
		lines.append({"cashed": "You walked out", "left": "You left the Arena", "fell": "The party fell"}.get(outcome, ""))
		lines.append("Rounds cleared: %d    Kills: %d" % [waves.rounds_cleared, waves.kills])
		lines.append("Experience: +%d%s" % [xp_gained, "   Level up! Visit the Trainer" if levels_gained > 0 else ""])
		if _end_ticks > LEAVE_DELAY and not reveal.visible and not _chest_asked:
			lines.append("Press %s to go back to the yard" % bindings.use_names())
	else:
		var shown := maxi(waves.wave, 1)
		lines.append("Round %d   Wave %d / %d%s" % [waves.round_of(shown), waves.wave_in_round(shown),
			ARENA_CONFIG.waves_per_round, "   HARD" if waves.is_hard(shown) else ""])
		if waves.phase == ArenaWaves.Phase.DECISION:
			var left := maxi(ArenaGame.DECISION_TICKS - online.game.decision_ticks, 0) / CombatSim.TICKS_PER_SECOND
			lines.append("Round %d cleared. The next starts in %d s. Menu: walk out with your chest" % [waves.rounds_cleared, left])
	var y := 18.0 if online.ready and not _left else 400.0
	for text in lines:
		_panel_line(text, y, 18)
		y += 44.0


func _panel_line(text: String, y: float, size: int) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(Vector2(640 - width / 2.0 - 14, y), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85))
	_overlay.draw_rect(rect, STYLE.grace_dark, false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, STYLE.grace)
