extends "res://scripts/game/survivors.gd"
## An online Survivors party (Online mode, docs/design/survivors.md): the party
## that stood in the Warden's yard (up to 4) survives the same field together,
## in one game on rollback netcode through the room's host (OnlineSurvivors,
## SurvivorGame). It draws and listens like the solo scene it extends. The game
## pauses for a run level until every player has picked (or 15 seconds went by,
## then the first card is picked for them): each player's 3 cards sit at the
## bottom of the screen; left / right highlights one and Interact (P, Enter, A)
## picks it, or LB / RB / LT, the keys 1 2 3 or a click; the pick travels in the input.
## Through the game server the server pays (SurvivorKeeper); in a peer to peer
## room the XP, the gold and the chest go to this player's own roster and Armory.

const ONLINE := "res://scenes/online.tscn"
const CourtyardMenu := preload("res://scripts/game/courtyard_menu.gd")
const CourtyardScene := preload("res://scripts/game/courtyard.gd")
## A slow frame plays at most this many ticks to catch up (see dungeon.gd).
const MAX_CATCH_UP_TICKS := 2
const CAMERA_FOLLOW := 0.15
## Ticks between reports of this game's XP and gold to the server, and between
## the games the party keeps for continuing (15 seconds, like a dungeon's).
const REPORT_TICKS := 300
const CHECKPOINT_TICKS := 900
## Ticks the server has to answer the chest before the scene stops waiting.
const CHEST_WAIT := 600
## Pixels between the hand of cards and the screen's bottom edge.
const HAND_MARGIN := 12

var online: OnlineSurvivors
var me := 0
var menu: CourtyardMenu
var server_pays := false
var _hand_layer: CanvasLayer
var _hand_box: PanelContainer
var _hand_row: HBoxContainer
var _hand_title: Label
var _hand_sig := ""
var _clicked := 0
var _buttons: Array[Button] = []
var _keys_held := [false, false, false]
var _left := false
var _chest_asked := false
var _last_report := ""
var _joined_music := false


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	Engine.max_physics_steps_per_frame = MAX_CATCH_UP_TICKS
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	online = OnlineSurvivors.current
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	account = AccountStore.load_saved(account_path)
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if online == null or character == null:
		_leave_scene.call_deferred()
		return
	view = ArenaView.new()
	view.zoom = ArenaView.CLOSE_ZOOM
	view.light_scene(ArenaView.ARENA_AMBIENT)
	view.bindings = bindings
	view.tips.enabled = true
	view.tips.start_run()
	view.coach.enabled = true
	view.super_tally.enabled = true
	view.super_tally.share_percent = SuperTally.SURVIVOR_SHARE
	view.super_tally.minute_counter = "survivor_minutes"
	view.show_hitboxes = false
	view.plain_hud = true
	view.show_opponent = false
	view.scroll_vertical = true
	view.live_floor = _draw_floor
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_overlay(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(_back)
	add_child(touch)
	# The party plays on behind the menu: an online run never pauses.
	menu = CourtyardMenu.new(bindings, "Leave the run", false)
	menu.over_skill_bar = true
	menu.closed.connect(_on_menu_closed)
	menu.leave_pressed.connect(_walk_out)
	add_child(menu)
	_layer = CanvasLayer.new()
	add_child(_layer)
	_build_hand()
	var reveal_layer := CanvasLayer.new()
	reveal_layer.layer = 20
	reveal_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(reveal_layer)
	_reveal = ChestReveal.new()
	_reveal.closed.connect(_on_menu_closed)
	reveal_layer.add_child(_reveal)
	me = online.side
	sim = online.game.sim
	run = online.game.run
	view.sim = sim
	view.hud_fighter = me
	view.bounds = Rect2i(Vector2i(-RUN_CONFIG.field_half_px, -RUN_CONFIG.field_half_px),
		Vector2i(RUN_CONFIG.field_half_px, RUN_CONFIG.field_half_px) * 2)
	view.clear_popups()
	touch.fighter = me
	touch.sim = sim
	online.link.ended.connect(_on_link_ended)
	server_pays = online.link.transport is WsHubTransport
	if server_pays:
		online.link.server_said.connect(_on_server_said)
	view.center_on(sim.fighters[me].pos)
	_set_act(run.act)
	SoundPlayer.sfx(&"jingle_fight")


func _exit_tree() -> void:
	if online != null and not _left:
		online.link.leave_descent()


func _physics_process(_delta: float) -> void:
	if online == null or sim == null:
		return
	var state := bindings.poll()
	online.link.poll()
	online.link.idle_tick()
	if _left:
		_end_ticks += 1
		if _chest_asked and _end_ticks > CHEST_WAIT:
			_chest_asked = false
		var use: bool = state.interact.pressed
		if use and _end_ticks > LEAVE_DELAY and not _reveal.visible and not _chest_asked:
			_go_back_online()
		_overlay.queue_redraw()
		return
	if not online.ready:
		# A newcomer waits for the party's game to reach them.
		if online.called_off:
			OnlineMode.notice = "That party's game could not be joined. Try again from the Warden."
			_go_back_online()
		_overlay.queue_redraw()
		return
	if not _joined_music:
		_joined_music = true
		_set_act(run.act)
	# The party goes on behind a menu: the character just stands.
	var typed := 0
	if not _reveal.visible and not menu.is_open():
		typed = NetInput.pack(_hand_input(bindings.sim_input(state), state))
	var advanced := online.step(typed)
	if online.desynced():
		OnlineMode.notice = "The party's games went out of step. Try the run again."
		_go_back_online()
		return
	if advanced:
		view.on_step(sim.events)
		if WeaponMastery.note_events(character, me, sim.events) > 0:
			_banner(WeaponMastery.rank_line(character), STYLE.grace)
		_read_events()
		for e in online.game.events:
			if e.type == "card":
				SoundPlayer.sfx(&"potion_pickup")
		var waiting := online.game.waiting_for_cards()
		if not waiting and sim.tick % REPORT_TICKS == 0:
			_report_to_server()
		if server_pays and not waiting and sim.tick % CHECKPOINT_TICKS == 0:
			_keep_for_continuing()
	if not online.session.late_events.is_empty():
		view.play_late(online.session.late_events)
		online.session.late_events.clear()
	if online.game.over() and outcome == "":
		finish("won" if run.won else "fell")
	view.center_on(sim.fighters[_followed()].pos, CAMERA_FOLLOW)
	if _banner_ticks > 0:
		_banner_ticks -= 1
		if _banner_ticks == 0:
			view.banner = ""
	_refresh_hand()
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


func _read_events() -> void:
	super._read_events()
	for e in run.events:
		if e.type == "revive" and e.seat == me:
			_banner("The fallen rise", STYLE.grace)


# --- Cards: the hand at the bottom of the screen ---

func _build_hand() -> void:
	_hand_layer = CanvasLayer.new()
	_hand_layer.layer = 5
	add_child(_hand_layer)
	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.theme = UiTheme.build(STYLE)
	_hand_layer.add_child(anchor)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	# It grows up from the bottom edge: a Control grows down by default, which
	# put the whole hand below the screen.
	center.grow_vertical = Control.GROW_DIRECTION_BEGIN
	center.offset_bottom = -HAND_MARGIN
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.add_child(center)
	_hand_box = PanelContainer.new()
	_hand_box.visible = false
	center.add_child(_hand_box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_hand_box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	_hand_title = Label.new()
	_hand_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hand_title)
	_hand_row = HBoxContainer.new()
	_hand_row.add_theme_constant_override("separation", 10)
	column.add_child(_hand_row)


## Shows this player's hand (when there is one) and rebuilds it when it changes.
func _refresh_hand() -> void:
	var hand: Array = online.game.hands[me] if online.ready and online.game.is_seated(me) else []
	var sig := ""
	for c in hand:
		sig += str(c.key) + ";"
	if sig == _hand_sig:
		_mark_hand(hand)
		return
	_hand_sig = sig
	_nav.reset()
	_buttons.clear()
	for child in _hand_row.get_children():
		child.queue_free()
	_hand_box.visible = not hand.is_empty()
	if hand.is_empty():
		return
	var names := ["LB / 1", "RB / 2", "LT / 3"]
	_mark_hand(hand)
	for k in hand.size():
		var card: Dictionary = hand[k]
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 150)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
		b.text = "[%s]  %s\n%s\n%s" % [names[k], card.title, _kind_line(card), card.text]
		b.icon = CardIcons.texture(card)
		b.pressed.connect(func(): _clicked = k + 1)
		_hand_row.add_child(b)
		_buttons.append(b)
	_mark_hand(hand)


## The title (with the wait left) and the highlighted card.
func _mark_hand(hand: Array) -> void:
	if hand.is_empty():
		return
	var seconds := ceili(online.game.pick_left[me] / float(CombatSim.TICKS_PER_SECOND))
	_hand_title.text = "Run level %d: left / right, %s to pick. The fight waits for everyone (%d s)" % [
			run.run_level - run.waiting[me] + 1, bindings.use_names(), seconds]
	for k in _buttons.size():
		var on: bool = k == _nav.index
		_buttons[k].modulate = Color.WHITE if on else CARD_DIM
		for name in ["normal", "hover", "pressed"]:
			if on:
				var box := StyleBoxFlat.new()
				box.bg_color = Color(STYLE.void_color, 0.9).lightened(0.12)
				box.border_color = STYLE.grace
				box.set_border_width_all(4)
				box.set_corner_radius_all(6)
				box.set_content_margin_all(10)
				_buttons[k].add_theme_stylebox_override(name, box)
			else:
				_buttons[k].remove_theme_stylebox_override(name)


## The input with the card pick in it: while a hand is up, the Special and Super
## buttons (and the keys 1 2 3, and a click) pick, and do nothing else.
func _hand_input(input: SimInput, state: Dictionary) -> SimInput:
	var hand: Array = online.game.hands[me]
	if hand.is_empty() or not online.game.is_seated(me):
		_clicked = 0
		return input
	var pick := 0
	if _nav.update(bindings, state, hand.size()):
		pick = _nav.index + 1
	if pick == 0 and state.special_1.pressed:
		pick = 1
	elif pick == 0 and state.special_2.pressed:
		pick = 2
	elif pick == 0 and state.super.pressed:
		pick = 3
	for k in 3:
		var down := Input.is_physical_key_pressed(KEY_1 + k)
		if down and not _keys_held[k] and pick == 0:
			pick = k + 1
		_keys_held[k] = down
	if pick == 0:
		pick = _clicked
	_clicked = 0
	input.special_1 = false
	input.special_2 = false
	input.special_3 = false
	input.super_move = false
	input.special_1_held = false
	input.special_2_held = false
	input.special_3_held = false
	input.super_held = false
	input.pick = pick if pick <= hand.size() else 0
	return input


# --- The end ---

## The run is over for this player (the party won or fell, or they left): the
## server pays (or this machine does, in a peer to peer room) the XP, the gold
## and, after 5 minutes, the chest.
func finish(result: String) -> void:
	if outcome != "":
		return
	outcome = result
	_left = true
	_end_ticks = 0
	touch.visible = false
	touch.release_all()
	menu.close()
	var xp := online.game.seat_xp()
	var gold := sim.gold / run.party_size()
	var chest: bool = run.tick >= maxi(RUN_CONFIG.chest_after_ticks - PassiveEffects.percent(KingdomDues.my_ranks(account), &"survivor_chest") * CombatSim.TICKS_PER_SECOND, 0) or result == "won"
	var chest_xp := XpRules.chest_xp(XP_CONFIG, run.top_level, run.top_level, character.level, RUN_CONFIG.kill_xp_bonus_percent) * RUN_CONFIG.xp_percent / 100 \
			if chest else 0
	xp_banked = xp
	match result:
		"won":
			_banner("Victory", STYLE.grace)
			SoundPlayer.sfx(&"jingle_victory")
		"fell":
			_banner("The party fell", STYLE.health.lightened(0.2))
			SoundPlayer.sfx(&"jingle_defeat")
		_:
			_banner("You left the field", STYLE.bone)
	_banner_ticks = 0
	if server_pays:
		if result != "left":
			online.link.ask_server("CKPT|-")
		_chest_asked = chest
		online.link.ask_server("SURVIVE|%d|%d|%d|%d|%d|%s" % [xp, chest_xp, run.top_level if chest else 0,
			SurvivorGame.WON_ROUNDS if result == "won" else 0, gold, ",".join(run.boss_kills)])
		online.link.leave_descent()
		return
	_pay_locally(result, xp, gold, chest, chest_xp)
	online.link.leave_descent()


## The chest's passive perks (Lucky find, Loot sack).
func _perks() -> Dictionary:
	var ranks := KingdomDues.my_ranks(account)
	var perks := PassiveEffects.survivor_perks(ranks)
	perks["gold"] = PassiveEffects.percent(ranks, &"survivor_lump")
	return perks


## Without the server: the XP, gold and chest go to this player's own character and Armory.
func _pay_locally(result: String, xp: int, gold: int, chest: bool, chest_xp_raw: int) -> void:
	var chest_xp := chest_xp_raw
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var loot: ChestLoot = null
	var result_of := {}
	if chest:
		loot = ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, RUN_CONFIG.chest_depth(run.boss_kills.size()), run.top_level, character.archetype, online.seed_value, me,
			result == "won", character.fighter_stats(), run.bosses_killed, &"", 0, run.boss_kills, account.unique_misses, true, 0, false, _perks(), RUN_CONFIG.chest_bonus())
		result_of = account.receive(loot, CHEST_CONFIG)
	account.gold += gold
	AccountStore.save(account, account_path)
	var yard := KingdomDues.xp_tenths(account)
	xp_banked = character.xp_with_bonus(xp + chest_xp, rules, yard)
	chest_xp = character.xp_with_bonus(chest_xp, rules, yard)
	levels_gained = character.gain_xp(xp + chest_xp_raw, rules, XP_CONFIG, yard)
	character.bump_quest("survivors_runs")
	view.super_tally.save_into(character)
	character.note_quest("survivors_best_seconds", run.tick / CombatSim.TICKS_PER_SECOND)
	roster.save()
	if levels_gained > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	if loot != null:
		SoundPlayer.sfx(&"chest_open")
		_reveal.show_loot(loot, result_of, chest_xp, levels_gained, view.super_tally.learned_note(), _lesson())


func _on_server_said(text: String) -> void:
	if not text.begins_with("CHEST|"):
		return
	_chest_asked = false
	var answer: Variant = JSON.parse_string(text.substr(6))
	if not answer is Dictionary or answer.is_empty():
		return
	var loot := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, RUN_CONFIG.chest_depth(run.boss_kills.size()), run.top_level, character.archetype,
			online.seed_value + SurvivorGame.WON_ROUNDS * (1 if bool(answer.boss) else 0), me,
			bool(answer.boss), character.fighter_stats(), run.bosses_killed, &"", 0, run.boss_kills,
			answer.get("misses_by", {}), true, 0, false, _perks(), RUN_CONFIG.chest_bonus())
	var sold: Array[LootItem] = []
	for k in answer.sold:
		if int(k) < loot.gear.size():
			sold.append(loot.gear[int(k)])
	# The run counts on the Skill quests here, since the server paid it. Quick study is the Kingdom's rank as the server
	# read it ("quick"), not the device's copy; the count itself is a device save with no server step.
	character.bump_quest("survivors_runs")
	if bool(answer.get("quick", false)):
		character.bump_quest("survivors_runs")
	view.super_tally.save_into(character)
	roster.save()
	SoundPlayer.sfx(&"chest_open")
	levels_gained += int(answer.levels)
	xp_banked += int(answer.xp)
	if int(answer.levels) > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	_reveal.show_loot(loot, {"stored": [], "sold": sold, "gold": int(answer.gold)}, int(answer.xp), int(answer.levels), view.super_tally.learned_note(), _lesson())


## The game this player keeps for the party to continue (the server's slot).
func _keep_for_continuing() -> void:
	var text := online.checkpoint_text()
	if text != "":
		online.link.ask_server("CKPT|" + text)


## What this game made so far, for the server to pay: this player's share of
## the kills' XP and of the gold.
func _report_to_server() -> void:
	if not server_pays:
		return
	var text := "SURVIVE|%d|0|0|0|%d" % [online.game.seat_xp(), sim.gold / run.party_size()]
	if text != _last_report:
		_last_report = text
		online.link.ask_server(text)


func _on_link_ended(reason: String) -> void:
	OnlineMode.notice = reason
	get_tree().paused = false
	open_scene.call(ONLINE)


## Leaves the party's game and puts the Online courtyard back, in the same
## room, in the Survive yard. The new levels wait to be picked in Kingdom mode.
func _go_back_online() -> void:
	if server_pays and VaultSync.service() != null:
		VaultSync.service().refresh()
	online.link.leave_descent()
	online.link.release_listeners()
	var back: Dictionary = online.resume.duplicate()
	back.link = online.link
	OnlineMode.resume = back
	CourtyardScene.arrive_at = &"arena"
	OnlineSurvivors.current = null
	open_scene.call(ONLINE)


func _leave_scene() -> void:
	OnlineSurvivors.current = null
	open_scene.call(COURTYARD)


## The menu's button: leave the run (the XP and gold so far are kept, and a
## chest if it lasted long enough).
func _walk_out() -> bool:
	if _left or not online.ready:
		_go_back_online()
		return true
	finish("left")
	# Without a chest to look at, the yard comes back at once.
	if not _reveal.visible and not _chest_asked:
		_go_back_online()
	return true


func leave() -> void:
	_go_back_online()


func _input(event: InputEvent) -> void:
	if _reveal != null and _reveal.visible:
		return
	if ((event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)):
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
	if online == null or run == null:
		return
	if not online.ready:
		_panel_line("Joining the party's run...", 400.0, 18)
		return
	super._draw_overlay()
	var y := 110.0
	for k in online.seat_ids.size():
		if online.seat_ids[k] < 0 or not online.game.is_seated(k):
			continue
		var f := sim.fighters[run.players[k]]
		var down := f.status == FighterState.Status.KO
		var text := "%s  Lv %d%s" % [online.seat_names[k], online.seat_levels[k], "  (down)" if down else ""]
		_overlay.draw_string(_font, Vector2(24, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(STYLE.bone, 0.5 if down else 0.95))
		y += 20.0


## The one lesson of the run for the summary (RunCoach), "" with Hints off.
func _lesson() -> String:
	return view.coach.lesson() if ViewSettings.hints_enabled() else ""
