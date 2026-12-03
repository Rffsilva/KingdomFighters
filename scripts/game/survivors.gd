extends Node2D
## Survivor mode (docs/design/survivors.md): a 20 minute run on open
## ground against endless monsters of the six races, act by act, a boss at
## the end of each. The player only moves, dashes, parries and fires the Super:
## the kit fights by itself (AutoCombat). Kills drop soul shards;
## each run level pauses the game on 3 cards. The run's XP, gold and (after 5
## minutes) loot (a summary in the courtyard) go to the character and the Armory. Solo.
## The rules are in SurvivorRun and SurvivorCards; this scene draws and listens.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const RUN_CONFIG: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const LOOKS: DungeonLooks = preload("res://art/style/dungeon_looks.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const ChestReveal := preload("res://scripts/game/chest_reveal.gd")
## Floor tiles, in pixels, and how much the act's look tints them.
const TILE := 128
## The field's shelves (ground depth 2026-11-10, view only): a slow height field over the
## tiles (`Depth.rolling`), cut at SHELF_LEVELS; each shelf's edge is a low stone step.
const SHELF_WAVES := [[Vector2(0.55, 0.21), 2.0, 0.4], [Vector2(-0.23, 0.47), 1.7, 1.9], [Vector2(0.9, -0.6), 0.6, 2.6]]
const SHELF_LEVELS := [-1.2, 1.3]
const SHELF_HEIGHT := 12.0
const SHELF_FACE_DARK := 0.25
const SHELF_TINT := 0.09
## Frames a banner stays up, and before Use leaves after the end.
const BANNER_TICKS := 180
const LEAVE_DELAY := 60
## Ticks after the run-level cards open in which no press picks one.
const CARD_LOCKOUT_TICKS := 20
## A shard on screen: its size by worth, and how fast it bobs.
const SHARD_SIZE := 5.0
const SHARD_BIG := 9.0
static var roster_path := ""
static var account_path := ""

var roster: CharacterRoster
var account: AccountChest
var character: CharacterSheet
var sim: CombatSim
var run: SurvivorRun
var cards: SurvivorCards
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
## "", "won", "fell" or "left" once the run is over.
var outcome := ""
var levels_gained := 0
var xp_banked := 0
## The same XP as the character is paid (with the Training yard), for what the end screens show.
var xp_paid := 0
var loot_text := ""
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
var _seed := 1
var _fighting := false
var _resumed := false
var _end_ticks := 0
var _banner_ticks := 0
var _layer: CanvasLayer
var _cards_root: Control
var _cards_row: HBoxContainer
## A card not in focus: darker, never see-through (the horde must not show
## behind its text).
const CARD_DIM := Color(0.68, 0.68, 0.68, 1.0)

var _cards_title: Label
var _hand: Array[Dictionary] = []
var _nav := CardNav.new()
var _cards_locked := false
var _pause_root: Control
var _resume: Button
var _reveal: ChestReveal
var _overlay := Node2D.new()
var _font: Font
var _look: DungeonLook


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	account = AccountStore.load_saved(account_path)
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if character == null:
		open_scene.call(COURTYARD)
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
	touch.menu_pressed.connect(_toggle_pause)
	add_child(touch)
	_layer = CanvasLayer.new()
	add_child(_layer)
	_build_cards()
	_build_pause()
	get_tree().set_auto_accept_quit(false)
	var reveal_layer := CanvasLayer.new()
	reveal_layer.layer = 20
	add_child(reveal_layer)
	_reveal = ChestReveal.new()
	reveal_layer.add_child(_reveal)
	start_run()


# --- The run ---

func start_run() -> void:
	var kept := SurvivorSave.read() if SurvivorSave.fits(CharactersScreen.courtyard_slot, character.name) else {}
	SurvivorSave.resume_next = false
	outcome = ""
	levels_gained = 0
	xp_banked = 0
	xp_paid = 0
	loot_text = ""
	_end_ticks = 0
	_seed = int(kept.seed) if not kept.is_empty() else randi()
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = RUN_CONFIG.field_half_px
	config.arena_half_height = RUN_CONFIG.field_half_px
	sim = CombatSim.new(config, _seed)
	sim.cache_stats = true
	cards = SurvivorCards.new(character, RUN_CONFIG, _seed)
	sim.add_fighter(cards.stats(), Vector2i.ZERO, 2)
	run = SurvivorRun.new(RUN_CONFIG, sim, _seed)
	_resumed = false
	if not kept.is_empty():
		if SurvivorSave.restore(kept, sim, run, cards):
			_resumed = true
		else:
			# A kept run this build can't read: begin again.
			sim = CombatSim.new(config, _seed)
			sim.cache_stats = true
			cards = SurvivorCards.new(character, RUN_CONFIG, _seed)
			sim.add_fighter(cards.stats(), Vector2i.ZERO, 2)
			run = SurvivorRun.new(RUN_CONFIG, sim, _seed)
			SurvivorSave.clear()
	view.sim = sim
	view.hud_fighter = 0
	view.bounds = Rect2i(Vector2i(-RUN_CONFIG.field_half_px, -RUN_CONFIG.field_half_px),
		Vector2i(RUN_CONFIG.field_half_px, RUN_CONFIG.field_half_px) * 2)
	view.banner = ""
	view.clear_popups()
	view.center_on(sim.fighters[0].pos)
	touch.sim = sim
	touch.fighter = 0
	touch.visible = touch.wants_visible()
	_cards_root.visible = false
	_pause_root.visible = false
	bindings.poll()
	_fighting = true
	_set_act(run.act)
	if _resumed:
		_banner("Run resumed", STYLE.grace)


func _set_act(act: int) -> void:
	var theme := run.themes[act]
	_look = LOOKS.look_of(theme.id)
	SoundPlayer.music(theme.id if theme.id in SoundPlayer.TRACKS else &"arena")
	SoundPlayer.ambience(SoundPlayer.bed_for(theme.id))
	# A Survivor run is open ground, whatever the act's theme.
	SoundPlayer.space(SoundSpace.open())


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	if not _fighting:
		if outcome != "":
			_end_ticks += 1
			var use: bool = bindings.poll().interact.pressed
			if use and _end_ticks > LEAVE_DELAY and not _reveal.visible:
				leave()
		_overlay.queue_redraw()
		return
	if _cards_root.visible:
		_card_input()
		return
	if _pause_root.visible or _reveal.visible:
		return
	run.step()
	sim.step([bindings.sim_input(bindings.poll())] as Array[SimInput])
	if run.tick % SurvivorSave.AUTOSAVE_TICKS == 0:
		save_run()
	view.on_step(sim.events)
	if WeaponMastery.note_events(character, 0, sim.events) > 0:
		_banner(WeaponMastery.rank_line(character), STYLE.grace)
	_read_events()
	view.center_on(sim.fighters[0].pos, 0.2)
	if _banner_ticks > 0:
		_banner_ticks -= 1
		if _banner_ticks == 0:
			view.banner = ""
	if run.levels_waiting > 0 and _fighting:
		_show_cards()
	_overlay.queue_redraw()


func _banner(text: String, color: Color) -> void:
	view.banner = text
	view.banner_color = color
	_banner_ticks = BANNER_TICKS


func _read_events() -> void:
	for e in run.events:
		match e.type:
			"act":
				if e.act > 0:
					_set_act(e.act)
				_banner("Act %d: %s" % [e.act + 1, e.name], STYLE.grace)
				SoundPlayer.sfx(&"jingle_fight")
			"boss":
				_banner(("The last boss: %s" if e.last else "%s comes") % e.name, STYLE.health.lightened(0.25))
				view.hard_wave_ticks = view.HARD_WAVE_TICKS
				SoundPlayer.sfx(&"jingle_hard_wave")
				if e.last:
					var boss_unit: UnitData = sim.fighters[e.fighter].stats.unit
					SoundPlayer.music(SoundPlayer.boss_track(boss_unit.id if boss_unit else &""))
			"fighter":
				_banner("%s wants a duel" % e.name, STYLE.barrier.lightened(0.2))
			"boss_down":
				# The silence, the toll and the family's call on the act's own instrument (SoundScore.sting).
				var sting := SoundScore.sting(SoundScore.land_of(SoundPlayer.playing()))
				if SoundScore.has(sting):
					SoundPlayer.fall(sting)
				else:
					SoundPlayer.sfx(&"jingle_round_win")
			"level_up":
				SoundPlayer.sfx(&"jingle_levelup")
			"won":
				finish("won")
			"fell":
				finish("fell")


# --- Cards ---

func _build_cards() -> void:
	_cards_root = Control.new()
	_cards_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cards_root.theme = UiTheme.build(STYLE)
	_cards_root.visible = false
	_layer.add_child(_cards_root)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cards_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cards_root.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	_cards_title = Label.new()
	_cards_title.theme_type_variation = &"TitleLabel"
	_cards_title.add_theme_font_size_override("font_size", 30)
	_cards_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_cards_title)
	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 18)
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_cards_row)
	var hint := Label.new()
	hint.text = "Left / right to choose, %s to pick" % bindings.use_names()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(STYLE.bone, 0.7)
	column.add_child(hint)


func _show_cards() -> void:
	var f := sim.fighters[0]
	_hand = cards.draw(run.pull_bonus_px, f.health_milli * 100 / maxi(f.max_health() * 1000, 1))
	if _hand.is_empty():
		run.card_picked()
		return
	touch.release_all()
	for child in _cards_row.get_children():
		child.queue_free()
	_cards_title.text = "Run level %d" % (run.run_level - run.levels_waiting + 1)
	_nav.reset()
	for k in _hand.size():
		var card: Dictionary = _hand[k]
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 260)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s\n%s\n\n%s" % [card.title, _kind_line(card), card.text]
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = false
		b.icon = CardIcons.texture(card)
		if card.kind == "stat" and card.stat < StatMarks.KEYS.size():
			b.add_theme_color_override("font_color", StatMarks.color(StatMarks.KEYS[card.stat]).lerp(Color.WHITE, 0.45))
		b.pressed.connect(pick_card.bind(k))
		# No press counts for a moment, so a player mashing in the fight
		# never picks a card by accident (2026-11-03).
		b.disabled = true
		# The highlight is the scene's own (CardNav), not Godot's focus, so
		# Enter never presses a button a second time.
		b.focus_mode = Control.FOCUS_NONE
		_cards_row.add_child(b)
	_cards_locked = true
	_cards_root.visible = true
	_highlight()
	get_tree().create_timer(CARD_LOCKOUT_TICKS / 60.0).timeout.connect(_unlock_cards)


## Left and right move the highlight, Interact picks it.
func _card_input() -> void:
	var chosen := _nav.update(bindings, bindings.poll(), _hand.size())
	_highlight()
	if chosen and not _cards_locked:
		pick_card(_nav.index)


## The highlighted card gets a bright border and the others dim.
func _highlight() -> void:
	var k := 0
	for child in _cards_row.get_children():
		if not child is Button or child.is_queued_for_deletion():
			continue
		var on: bool = k == _nav.index
		# Dimmed, never see-through: the horde must not show behind the text.
		child.modulate = Color.WHITE if on else CARD_DIM
		for name in ["normal", "hover", "pressed", "disabled"]:
			if on:
				var box := StyleBoxFlat.new()
				box.bg_color = Color(STYLE.void_color, 0.9).lightened(0.12)
				box.border_color = STYLE.grace
				box.set_border_width_all(4)
				box.set_corner_radius_all(6)
				box.set_content_margin_all(12)
				child.add_theme_stylebox_override(name, box)
			else:
				var off := StyleBoxFlat.new()
				off.bg_color = Color(STYLE.void_color, 1.0).lightened(0.06)
				off.border_color = Color(STYLE.bone, 0.25)
				off.set_border_width_all(2)
				off.set_corner_radius_all(6)
				off.set_content_margin_all(12)
				child.add_theme_stylebox_override(name, off)
		k += 1


## The cards answer presses again once the lockout is over.
func _unlock_cards() -> void:
	_cards_locked = false
	for child in _cards_row.get_children():
		if child is Button:
			child.disabled = false


func _kind_line(card: Dictionary) -> String:
	match card.kind:
		"empower":
			return "Empower"
		"upgrade":
			return "Skill upgrade"
		"stat":
			return "Training"
		"magnet", "heal", "boon":
			return "Boon"
		"evolve":
			return "Evolution"
	return ""


## Card `index` of the hand is picked: it takes effect, the run goes on (or
## the next run level's cards come).
func pick_card(index: int) -> void:
	if index < 0 or index >= _hand.size():
		return
	var card := _hand[index]
	match card.kind:
		"magnet":
			run.pull_bonus_px += RUN_CONFIG.magnet_step_px
		"heal":
			var f := sim.fighters[0]
			sim.heal(f, f.max_health() * 10 * RUN_CONFIG.heal_percent)
		_:
			if cards.apply(card):
				run.set_player_stats(cards.stats())
	run.card_picked()
	SoundPlayer.sfx(&"potion_pickup")
	_cards_root.visible = false
	bindings.poll()
	if run.levels_waiting > 0:
		_show_cards()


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
	words.text = ("You move, dodge and defend; the Super is yours to fire, even while you walk. "
		+ "Everything else fights by itself. Leaving keeps the XP and gold so far.")
	column.add_child(words)
	_resume = Button.new()
	_resume.text = "Resume"
	_resume.custom_minimum_size = Vector2(0, 48)
	_resume.pressed.connect(_toggle_pause)
	column.add_child(_resume)
	var out := Button.new()
	out.text = "Leave the run"
	out.custom_minimum_size = Vector2(0, 48)
	out.pressed.connect(func():
		_pause_root.visible = false
		finish("left"))
	column.add_child(out)
	var keep := Button.new()
	keep.text = "Save and go to the courtyard"
	keep.custom_minimum_size = Vector2(0, 48)
	keep.pressed.connect(func():
		save_run()
		leave())
	column.add_child(keep)


## Keeps the run on the device so it can be continued (SurvivorSave).
func save_run() -> void:
	if _fighting and sim != null and run != null:
		# What the run counted so far goes into the character now: a run left
		# and continued later starts a fresh tally, so the kills before it
		# (the earlier acts' races) would be lost otherwise.
		if character != null and roster != null and view.super_tally.save_into(character):
			roster.save()
		SurvivorSave.store(SurvivorSave.pack(CharactersScreen.courtyard_slot, character.name, sim, run, cards, _seed))


func _exit_tree() -> void:
	get_tree().set_auto_accept_quit(true)


## Closing the window or the tab keeps the run.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_run()
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			get_tree().quit()


func _toggle_pause() -> void:
	if not _fighting or _cards_root.visible:
		return
	_pause_root.visible = not _pause_root.visible
	if _pause_root.visible:
		save_run()
	touch.release_all()
	if _pause_root.visible:
		_resume.grab_focus()
	else:
		bindings.poll()


func _input(event: InputEvent) -> void:
	var pressed: bool = ((event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START))
	if not pressed or character == null or _reveal.visible:
		return
	get_viewport().set_input_as_handled()
	if _fighting:
		_toggle_pause()
	elif outcome != "":
		leave()


# --- The end ---

## Ticks a run must last for its chest: the config's, less Early chest's seconds.
func _chest_ticks() -> int:
	var sooner := PassiveEffects.percent(KingdomDues.my_ranks(account), &"survivor_chest")
	return maxi(RUN_CONFIG.chest_after_ticks - sooner * CombatSim.TICKS_PER_SECOND, 0)


## The chest's passive perks (Lucky find, Loot sack).
func _perks() -> Dictionary:
	var ranks := KingdomDues.my_ranks(account)
	var perks := PassiveEffects.survivor_perks(ranks)
	perks["gold"] = PassiveEffects.percent(ranks, &"survivor_lump")
	return perks

## The run is over: its XP goes to the character, and a run that lasted long
## enough rolls a chest into the Armory.
func finish(result: String) -> void:
	if outcome != "":
		return
	outcome = result
	_fighting = false
	SurvivorSave.clear()
	_end_ticks = 0
	touch.visible = false
	touch.release_all()
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	xp_banked = run.xp
	var chest_xp := 0
	var loot: ChestLoot = null
	var result_of := {}
	if run.tick >= _chest_ticks() or result == "won":
		loot = ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, RUN_CONFIG.chest_depth(run.boss_kills.size()), run.top_level, character.archetype, _seed, 0,
			result == "won", character.fighter_stats(), run.bosses_killed, &"", 0, run.boss_kills, account.unique_misses, true, 0, false, _perks(), RUN_CONFIG.chest_bonus())
		result_of = account.receive(loot, CHEST_CONFIG)
		chest_xp = XpRules.chest_xp(XP_CONFIG, run.top_level, run.top_level, character.level, RUN_CONFIG.kill_xp_bonus_percent) * RUN_CONFIG.xp_percent / 100
	account.gold += PassiveEffects.more(KingdomDues.my_ranks(account), &"survivor_coins", sim.gold)
	AccountStore.save(account, account_path)
	xp_paid = character.xp_with_bonus(xp_banked + chest_xp, rules, KingdomDues.xp_tenths(account))
	levels_gained = character.gain_xp(xp_banked + chest_xp, rules, XP_CONFIG, KingdomDues.xp_tenths(account))
	xp_banked += chest_xp
	character.bump_quest("survivors_runs")
	# Quick study: a run may count for more on the Skill quests, decided by the run's seed.
	if PassiveEffects.quick_study(KingdomDues.my_ranks(account), _seed):
		character.bump_quest("survivors_runs")
	view.super_tally.save_into(character)
	character.note_quest("survivors_best_seconds", run.tick / CombatSim.TICKS_PER_SECOND)
	roster.save()
	match result:
		"won":
			_banner("Victory", STYLE.grace)
			SoundPlayer.sfx(&"jingle_victory")
		"fell":
			_banner("You fell", STYLE.health.lightened(0.2))
			SoundPlayer.sfx(&"jingle_defeat")
		_:
			_banner("You left the field", STYLE.bone)
	_banner_ticks = 0
	# The loot summary waits in the courtyard (RunLoot); the run's end screen only says the numbers.
	if loot != null:
		RunLoot.push("Survivor mode", loot, result_of, xp_paid, levels_gained, _summary_note(result), _lesson())
	else:
		RunLoot.push_none("Survivor mode", sim.gold, xp_paid, levels_gained, _summary_note(result), _lesson())


## The one lesson of the run for the summary (RunCoach), "" with Hints off.
func _lesson() -> String:
	return view.coach.lesson() if ViewSettings.hints_enabled() else ""


## The line under the loot summary: how the run ended.
func _summary_note(result: String) -> String:
	var words: String = {"won": "You survived all %d acts.", "fell": "You fell in act %d.", "left": "You left the field in act %d."}[result]
	words = words % (run.themes.size() if result == "won" else run.act + 1)
	if run.tick < _chest_ticks() and result != "won":
		words += " Survive %d minutes to bring loot home." % (_chest_ticks() / 3600)
	var learned := view.super_tally.learned_note()
	return words + ("\n" + learned if learned != "" else "")


func leave() -> void:
	get_tree().paused = false
	open_scene.call(COURTYARD)


# --- Drawing ---

## The field: the act's floor stones, tile by tile on screen only, and a
## dark rim past its edge.
func _draw_floor(canvas: CanvasItem) -> void:
	var void_color: Color = _look.void_color if _look else STYLE.void_color
	canvas.draw_rect(Rect2(-80, -280, 1440, 1280), void_color)
	var stones := [STYLE.stone_dark, STYLE.stone, STYLE.stone_light]
	if _look and _look.floor_colors.size() == 3:
		stones = _look.floor_colors
	var screen := ArenaView.screen_rect(view).size
	var top_left := _to_field(Vector2(-TILE, -TILE))
	var bottom_right := _to_field(screen + Vector2(TILE, TILE))
	var half := RUN_CONFIG.field_half_px
	var t0 := Vector2i((top_left / TILE).floor()).clamp(Vector2i(-half / TILE, -half / TILE), Vector2i(half / TILE, half / TILE))
	var t1 := Vector2i((bottom_right / TILE).ceil()).clamp(Vector2i(-half / TILE, -half / TILE), Vector2i(half / TILE, half / TILE))
	for y in range(t0.y, t1.y):
		for x in range(t0.x, t1.x):
			var top := view.to_screen(Vector2i(x * TILE, y * TILE) * CombatSim.UNITS_PER_PX)
			var rect := Rect2(top, Vector2(TILE, TILE * ArenaView.Y_SCALE))
			var base: Color = stones[absi(x * 73856093 ^ y * 19349663) % 3]
			var shelf := shelf_at(Vector2i(x, y))
			base = base.lightened(shelf * SHELF_TINT) if shelf > 0 else base.darkened(-shelf * SHELF_TINT)
			TerrainArt.draw_floor(canvas, rect, x * 7 + y * 3 + (x * y) % 5, base)
	# Ground depth (2026-11-10): the field is paved in shelves, a stone step along each one's edge.
	Depth.steps(canvas, STYLE, Rect2i(t0, t1 - t0), Vector2(TILE, TILE * ArenaView.Y_SCALE),
		func(t: Vector2i) -> Vector2: return view.to_screen(t * TILE * CombatSim.UNITS_PER_PX), shelf_at, SHELF_HEIGHT,
		func(t: Vector2i) -> Color: return Color(stones[absi(t.x * 73856093 ^ t.y * 19349663) % 3]).darkened(SHELF_FACE_DARK))
	_draw_shards(canvas)


## The shelf a field tile lies on: -1 the low ground, 0, or 1 the high (see SHELF_WAVES).
static func shelf_at(t: Vector2i) -> int:
	var h := Depth.rolling(t.x + 0.5, t.y + 0.5, SHELF_WAVES)
	var level := -1
	for cut in SHELF_LEVELS:
		if h > cut:
			level += 1
	return level


## Screen pixels to field pixels (the inverse of view.to_screen).
func _to_field(p: Vector2) -> Vector2:
	var q := p + view.camera - ArenaView.ARENA_CENTER
	return Vector2(q.x, q.y / ArenaView.Y_SCALE)


## Soul shards: small bright attributes on the floor, bigger the more they're worth.
func _draw_shards(canvas: CanvasItem) -> void:
	if run == null:
		return
	var screen := Rect2(Vector2(-20, -20), ArenaView.screen_rect(view).size + Vector2(40, 40))
	var glow := STYLE.mana.lightened(0.45)
	var core := STYLE.grace.lightened(0.5)
	for k in run.shard_pos.size():
		var at := view.to_screen(run.shard_pos[k])
		if not screen.has_point(at):
			continue
		var size := SHARD_BIG if run.shard_value[k] >= 8 else SHARD_SIZE
		var bob := sin((sim.tick + k * 13) * 0.12) * 2.0
		var c := at + Vector2(0, -6 + bob)
		canvas.draw_circle(c, size * 1.6, Color(glow, 0.18))
		canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -size), c + Vector2(size * 0.7, 0),
			c + Vector2(0, size), c + Vector2(-size * 0.7, 0)]), glow)
		canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -size * 0.55), c + Vector2(size * 0.35, 0),
			c + Vector2(0, size * 0.3), c + Vector2(-size * 0.35, 0)]), core)


## Where the player's bars and Super gauge end at the top left, in view pixels
## before the phone's HUD scale (ArenaView._draw_hud).
const PHONE_BARS_END := 480.0


## The run's HUD: the clock and act at the top, the run level's bar under
## it, kills and gold; the end summary once it's over.
func _draw_overlay() -> void:
	if run == null:
		return
	var screen := ArenaView.screen_rect(view).size
	var seconds := run.tick / CombatSim.TICKS_PER_SECOND
	var clock := "%02d:%02d" % [seconds / 60, seconds % 60]
	var act_name := run.themes[run.act].name
	# On a phone the clock and the counts grow to touch size, each about its edge;
	# the clock's group then sits between the player's bars and the counts.
	var k := UiTheme.hud_scale()
	var right := "Kills %d   Gold %d" % [run.kills, sim.gold]
	var width := _font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var mid := screen.x / 2.0
	var half := 150.0
	if k > 1.0:
		var from := PHONE_BARS_END * k
		var to := screen.x - (width + 24.0) * k
		mid = (from + to) / 2.0
		half = clampf((to - from) / k / 2.0 - 10.0, 60.0, 150.0)
	_overlay.draw_set_transform(Vector2(mid, 0) * (1.0 - k), 0.0, Vector2(k, k))
	_centered(clock, Vector2(mid, 30), 30, STYLE.grace)
	_centered("Act %d  %s" % [run.act + 1, act_name], Vector2(mid, 54), 15, Color(STYLE.bone, 0.85))
	# The run level's bar, under the clock.
	var bar := Rect2(Vector2(mid - half, 64), Vector2(half * 2.0, 10))
	_overlay.draw_rect(bar.grow(2), Color(STYLE.ink, 0.85))
	var share := float(run.shards) / maxf(run.shards_for(run.run_level + 1), 1.0)
	_overlay.draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), STYLE.mana.lightened(0.25))
	_overlay.draw_rect(bar.grow(2), STYLE.grace_dark, false, 2.0)
	_centered("Run level %d" % run.run_level, Vector2(mid, 94), 14, STYLE.grace)
	_overlay.draw_set_transform(Vector2(screen.x, 0) * (1.0 - k), 0.0, Vector2(k, k))
	_overlay.draw_string(_font, Vector2(screen.x - width - 24, 30), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, STYLE.bone)
	_overlay.draw_set_transform(screen / 2.0 * (1.0 - k), 0.0, Vector2(k, k))
	if outcome == "":
		_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var lines: Array[String] = [
		{"won": "You survived", "fell": "You fell", "left": "You left the field"}[outcome],
		"Time %s   Kills %d   Bosses %d   Run level %d" % [clock, run.kills, run.bosses_killed, run.run_level],
		"Experience +%d%s   Gold +%d" % [xp_paid, "   Level up! Visit the Trainer" if levels_gained > 0 else "", sim.gold],
	]
	if run.tick < _chest_ticks() and outcome != "won":
		lines.append("Survive %d minutes to bring loot home" % (_chest_ticks() / 3600))
	if _end_ticks > LEAVE_DELAY:
		lines.append("Press %s to leave" % bindings.use_names())
		touch.interact_name = "Leave"
	var y := 300.0
	for text in lines:
		_panel_line(text, y, 18)
		y += 44.0
	_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _centered(text: String, at: Vector2, size: int, color: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_overlay.draw_string(_font, Vector2(at.x - width / 2.0 + 1, at.y + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(STYLE.ink, 0.9))
	_overlay.draw_string(_font, Vector2(at.x - width / 2.0, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _panel_line(text: String, y: float, size: int) -> void:
	var screen := ArenaView.screen_rect(view).size
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(Vector2(screen.x / 2.0 - width / 2.0 - 14, y), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85))
	_overlay.draw_rect(rect, STYLE.grace_dark, false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, STYLE.grace)
