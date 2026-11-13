extends "res://scripts/game/courtyard.gd"
## Online mode's courtyard: Kingdom mode's courtyard with the other players
## of the room in it (OnlineWorld). The character, the doors, the Armory
## and the training pen work as alone; the others are seen walking about
## (and swinging in the pen, at a dummy of their own screen). Nothing pauses:
## the room goes on while the chest's menu is open. Esc opens the menu (the
## room goes on behind it); its last button leaves the room.
## On the dueling ground a player stands on a mark and presses Use to be
## ready; when both marks have a player they fight a real match (Duel) while
## the others can watch from the stands (DuelWatcher). Esc gives a duel up.
## At the Gatekeeper a player asks the host to go down: everyone standing in
## the gate hall goes into the dungeon together (OnlineDescent, played in the
## dungeon scene, which hands the room back when the party is done).
## Needs `link` (a WorldLink that is open) before it is added to the tree.

const ONLINE := "res://scenes/online.tscn"
const OFFLINE := "res://scenes/courtyard.tscn"
const NAME_HEIGHT := 112.0
const SURVIVORS_PARTY := "res://scenes/survivors_party.tscn"
const WardenDesk := preload("res://scripts/game/warden_desk.gd")

var link: WorldLink
var world: OnlineWorld
## The server's code, shown to everyone in it (set by the lobby).
var room_code := ""
## The duel this player is fighting, or null.
var duel: Duel
## The duel under way that this player isn't in, played from the duelists'
## inputs, and whether they sit in the stands to watch it.
var watcher: DuelWatcher
## The Pit Marshal's challenge card: pick a player in the yard, or answer a challenge.
var challenge_card: DuelChallengeCard
var watching := false
## In a Kingdom's room (signed in with an account).
var account_room := false
## In a Kingdom's room: the Kingdom and the character's slot, to go back in
## when the connection drops.
var kingdom := {}
var slot := -1
## The room comes back from a dungeon (OnlineMode.resume).
var resumed := false
## The room's link goes on to the dungeon scene: don't close it.
var _handing_off := false
## Changes scene; tests swap it to stay on the courtyard.
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
## The shop menu (chest, Blacksmith, ...) that was open when the duel began: it
## closes when the duel ends.
var _shop_closed_by_duel: Control


func _ready() -> void:
	place = "Online courtyard"
	leave_text = "Leave server"
	offline_text = "Go offline (same character)"
	pause_in_menu = false
	tour_hint_mode = true
	super._ready()
	if sim == null:
		return
	check_quests()
	for shop in [chest, blacksmith]:
		shop.gear_changed.connect(_on_gear_changed)
	link.ended.connect(_on_ended)
	link.marks_changed.connect(_on_marks_changed)
	link.duel_started.connect(_on_duel_started)
	link.duel_ended.connect(_on_duel_ended)
	link.duel_packet.connect(func(packet: String): if duel: duel.receive(packet, Time.get_ticks_msec()))
	link.duel_watch_packet.connect(func(side: int, packet: String): if watcher: watcher.receive(side, packet))
	link.spawn = LAYOUT.spawn * CombatSim.UNITS_PER_PX
	link.hall = LAYOUT.hall
	link.arena_yard = LAYOUT.yard_rect(LAYOUT.arena_door_x)
	link.pit_yard = LAYOUT.yard_rect(LAYOUT.duel_pit_door_x)
	challenge_card = DuelChallengeCard.new()
	add_child(challenge_card)
	challenge_card.picked.connect(func(id: int): link.challenge(id); _say("You challenged %s." % _name_of(id)))
	challenge_card.answered.connect(func(from: int, accept: bool): link.answer_challenge(from, accept))
	link.challenged.connect(_on_challenged)
	link.challenge_answered.connect(_on_challenge_answered)
	link.world_yard = LAYOUT.open_world_spot
	link.siege_yard = LAYOUT.marshal_yard()
	desk = WardenDesk.new()
	desk.process_mode = Node.PROCESS_MODE_ALWAYS
	desk.closed.connect(_on_gate_closed)
	desk.start.connect(_on_arena_start)
	desk.join.connect(_on_join)
	desk.resume.connect(_on_resume)
	gate.get_parent().add_child(desk)
	link.descent_started.connect(_on_descent_started)
	link.descent_refused.connect(_say)
	# The host draws the theme of a Deep run from its seed, so the card cannot show it before Go.
	gate.deep_theme_known = false
	gate.board_wanted.connect(func(): link.ask_server("BOARD"))
	link.server_said.connect(_on_board_said)
	gate.join.connect(_on_join)
	gate.resume.connect(_on_resume)
	gate.close_live.connect(_on_close_live)
	if resumed:
		link.update_sheet(character)
		if character.has_pending():
			_say("Level up! The Trainer in your own castle (Kingdom mode) picks your new level.")


## The throne room: the room's link goes in with the player (it stays open, the hall is another place of the same
## room) and comes back through OnlineMode.resume.
func _enter_throne_room() -> void:
	if StopReveal.hint(&"throne", character) != "" or duel:
		return
	var room = load("res://scripts/game/throne_room.gd")
	room.roster_path = roster_path
	room.account_path = account_path
	room.kingdom = _bank_kingdom()
	room.online = {"link": link, "back": {"code": room_code, "account": account_room, "kingdom": kingdom,
		"slot": CharactersScreen.courtyard_slot}}
	link.release_listeners()
	_handing_off = true
	arrive_at = &"throne"
	get_tree().paused = false
	open_scene.call("res://scenes/throne_room.tscn")


## The server's copy of this character moves to the same spot.
func moved_to(at: StringName) -> void:
	if link:
		link.ask_teleport(String(at))


func start(at := &"") -> void:
	super.start(at)
	link.set_place(WorldLink.PLACE_COURTYARD)
	if world == null:
		world = OnlineWorld.new(link, sim, CATALOG.presets, BASE)
		world.roster_changed.connect(func(): view.clear_popups())
	else:
		world.set_sim(sim)
	_on_marks_changed()


## A Training pen setting changed: the pen starts again in a new sim of this screen only (the dummy is local, it never
## enters the room's state), and the other players stand in it where they were.
func _on_pen_changed() -> void:
	super._on_pen_changed()
	if world != null:
		world.set_sim(sim)


func step_world(mine: SimInput) -> void:
	# The room goes on behind the chest's menu or the stands' seat: the
	# character just stands.
	world.step(SimInput.new() if _menu_up() or watching else mine)


func _physics_process(delta: float) -> void:
	if duel:
		_duel_tick()
	else:
		super._physics_process(delta)
		_leave_mark_if_walked_off()
		_watch_tick()


## The chest opens without pausing the room; a duel mark makes the player
## ready (or not).
func use_spot(id: StringName) -> void:
	var closed := closed_reason(id)
	if closed != "":
		_say(closed)
		return
	if CourtyardLayout.duel_mark_of(id) >= 0:
		_use_mark(CourtyardLayout.duel_mark_of(id))
		return
	if id == &"duel_pit":
		_open_challenge_card()
		return
	if id == &"arena":
		_open_desk()
		return
	if id == &"stands":
		_sit(not watching)
		return
	if id == &"trainer":
		_visit_trainer()
		return
	if id == &"wardrobe":
		_visit_wardrobe()
		return
	if id == &"timeline":
		# The room goes on while the page is open.
		touch.release_all()
		touch.visible = false
		timeline.open(character)
		return
	if id == &"gambler":
		# The room goes on while the page is open.
		touch.release_all()
		touch.visible = false
		gambler.open(character)
		return
	if id == &"marshal":
		# The room goes on while the page is open; the army and the treasury are the Kingdom server's.
		touch.release_all()
		touch.visible = false
		_open_marshal()
		return
	if id == &"weapon_master":
		# The room goes on while the page is open.
		touch.release_all()
		touch.visible = false
		weapon_master.open(character)
		return
	if id == &"helper":
		# Quests and the tour work in the room; a lesson leaves it (see _on_lesson).
		tour_active = false
		touch.release_all()
		touch.visible = false
		character.note_quest("met_helper")
		helper.sheet = character
		helper.ctx = QuestBook.Context.live(AccountStore.load_saved(account_path))
		helper.lesson_picked = _on_lesson
		helper.open()
		return
	if id == &"open_world":
		# The party standing at the gate goes out together (WorldGame): the host takes whoever is there.
		if not LAYOUT.open_world_open:
			_say(OPEN_WORLD_SHUT)
			return
		var under_way := link.joinable_world_runs()
		if not under_way.is_empty():
			# A party is out on the moor with a seat free: the gate takes this player to them.
			OnlineOuting.want_arena = false
			_say("The gate opens, and the road leads to your friends...")
			link.request_join(under_way[0])
			return
		if OnlineOuting.want_arena:
			# The party came back from a land whose gate of the braziers stands open: this press goes to its god.
			var from := OnlineOuting.arena_zone if OnlineOuting.arena_zone != null else WorldRun.zone_for(character.level)
			OnlineOuting.want_arena = false
			OnlineOuting.arena_zone = null
			_request_world(from.arena if from.arena != null else from)
			return
		if WorldRun.open_zones(character).size() > 1:
			# The room goes on while the picker is open.
			touch.release_all()
			touch.visible = false
			world_gate.open(character)
			return
		_request_world(WorldRun.zone_for(character.level))
		return
	var shop := _shop_of(id)
	if shop:
		touch.release_all()
		touch.visible = false
		shop.open(roster, CharactersScreen.courtyard_slot)
		return
	super.use_spot(id)


func is_online() -> bool:
	return true


## Online, the Herald is how you leave the room, and the Duel Pit is marks: only
## the shops and the Combat Master can be closed.
func closed_reason(id: StringName) -> String:
	if id == &"online" or id == &"duel_pit":
		return ""
	return super.closed_reason(id)


## Everyone standing in the gate hall, this player first.
func staging_party() -> Array[Dictionary]:
	var out := super.staging_party()
	for id in link.remotes:
		var f := world.fighter_of(id)
		if f and not link.is_delving(id) and LAYOUT.in_hall(f.pos / CombatSim.UNITS_PER_PX):
			out.append({"name": link.remotes[id].sheet.name, "level": link.remotes[id].sheet.level,
				"archetype": link.remotes[id].sheet.archetype, "deep": DeepRules.open_depth(link.remotes[id].sheet)})
	return out


## The fighters standing in the Survive yard, this player first.
func survivor_party() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"name": character.name, "level": character.level, "archetype": character.archetype}]
	var yard := LAYOUT.yard_rect(LAYOUT.arena_door_x)
	for id in link.remotes:
		var f := world.fighter_of(id)
		if f and not link.is_delving(id) and yard.has_point(f.pos / CombatSim.UNITS_PER_PX):
			out.append({"name": link.remotes[id].sheet.name, "level": link.remotes[id].sheet.level,
				"archetype": link.remotes[id].sheet.archetype})
	return out


## Parties on the field with a seat free, and the kept run (the Warden's Join buttons).
func joinable_survivors() -> Array:
	var out: Array = []
	for run in link.joinable_arena_runs():
		var info: Dictionary = link.runs[run]
		out.append({"run": run, "text": "Join the Survivors party on the field   (%s)" % ", ".join(PackedStringArray(info.names))})
	for save in link.continuable_arena():
		var info: Dictionary = link.saved_runs[save]
		var closes := int(info.get("closes_in", -1))
		out.append({"resume": save, "text": "Continue the kept Survivors run   (%s)%s" % [
			", ".join(PackedStringArray(info.names)), "" if closes < 0 else "   closes in %d min" % ceili(closes / 60.0)]})
	return out


func _open_desk() -> void:
	get_tree().paused = false
	touch.release_all()
	touch.visible = false
	desk.sheet = character
	desk.open(survivor_party(), true, "", joinable_survivors())


## The Warden takes the party in the yard onto the field.
func _on_arena_start() -> void:
	_on_gate_closed()
	_say("The Warden opens the field...")
	link.request_survivors()


## Parties down a dungeon with a free seat (the Gatekeeper's Join buttons).
func joinable_runs() -> Array:
	var out: Array = []
	for run in link.joinable_runs():
		var info: Dictionary = link.runs[run]
		var theme: DungeonTheme = DungeonRun.THEMES[info.theme] if info.theme < DungeonRun.THEMES.size() else null
		out.append({"run": run, "text": "Enter the live dungeon: %s, level %d   (%s)" % [
			theme.name if theme else "a dungeon", info.level, ", ".join(PackedStringArray(info.names))]})
	for save in link.continuable():
		var info: Dictionary = link.saved_runs[save]
		var theme: DungeonTheme = DungeonRun.THEMES[info.theme] if info.theme < DungeonRun.THEMES.size() else null
		var closes := int(info.get("closes_in", -1))
		out.append({"resume": save, "text": "Enter the live dungeon%s: %s, level %d   (%s)%s" % [
			" (won, chests waiting)" if info.get("cleared", false) else "",
			theme.name if theme else "a dungeon", info.level, ", ".join(PackedStringArray(info.names)),
			"" if closes < 0 else "   closes in %d min" % ceili(closes / 60.0)]})
	return out


## The Gatekeeper sends this player down to a party that is already there.
func _on_join(run: int) -> void:
	_on_gate_closed()
	_say("The Gatekeeper opens the gate...")
	link.request_join(run)


## The Gatekeeper sends this player down the dungeon the party left unfinished.
func _on_resume(save: int) -> void:
	_on_gate_closed()
	_say("The Gatekeeper opens the gate...")
	link.request_resume(save)


## The Gatekeeper closes the live dungeon (the server pays the chests nobody opened).
func _on_close_live() -> void:
	_on_gate_closed()
	link.request_close()


## The server's answer to the Gatekeeper's "BOARD": this week's best times of the Kingdom ("BOARD|json").
func _on_board_said(text: String) -> void:
	if not text.begins_with("BOARD|"):
		return
	var data = JSON.parse_string(text.substr(6))
	if data is Array:
		gate.board = data.filter(func(e): return e is Dictionary)
		if gate.visible:
			gate._refresh(false)


## The party in the hall goes down together once someone asks the Gatekeeper:
## the host takes whoever stands in the hall and starts the dungeon for them.
func _on_descend(run: DungeonRun) -> void:
	_on_gate_closed()
	_say("The Gatekeeper opens the gate...")
	link.request_descent(DungeonRun.THEMES.find(run.theme), run.level, run.monster_level, run.mode, gate.daily, gate.weekly and run.is_deep())


## The host started a descent: the ones in the party go down (the dungeon
## scene takes the room's link over), the rest see who left.
func _on_descent_started(setup: Dictionary, ids: Array) -> void:
	if not ids.has(link.my_id) or duel:
		return
	var back := {"code": room_code, "account": account_room, "kingdom": kingdom,
		"slot": CharactersScreen.courtyard_slot}
	if int(setup.get("theme", 0)) == SurvivorGame.SURVIVOR_KIND:
		OnlineSurvivors.current = OnlineSurvivors.new(link, setup, ids, back)
		_handing_off = true
		get_tree().paused = false
		open_scene.call(SURVIVORS_PARTY)
		return
	if WorldLink.is_siege_setup(setup):
		OnlineSiege.current = OnlineSiege.new(link, setup, ids, back)
		_handing_off = true
		get_tree().paused = false
		open_scene.call(BATTLE_SCENE)
		return
	if WorldLink.is_world_setup(setup):
		OnlineOuting.current = OnlineOuting.new(link, setup, ids, back)
		_handing_off = true
		get_tree().paused = false
		open_scene.call(WorldRun.SCENE)
		return
	DungeonRun.current = OnlineDescent.new(link, setup, ids, back).run
	_handing_off = true
	get_tree().paused = false
	open_scene.call(DUNGEON)


## The Survive door is open in Online mode: the Warden takes the party in its
## yard onto the field together (docs/design/survivors.md, Online).
func arena_blocked() -> String:
	return ""


## Online mode's real duels start on the marks of the Duel Pit yard and of the dueling ground.
func duel_pit_blocked() -> String:
	return "Stand on a chalk mark in this yard (or on the dueling ground, west of the keep) and Use: the duel starts when someone stands on the other mark."


func _spot_text(id: StringName) -> String:
	if id == &"stands":
		return "Stand up" if watching else "Take a seat and watch the duels"
	if CourtyardLayout.duel_mark_of(id) < 0:
		return super._spot_text(id)
	var mark := CourtyardLayout.duel_mark_of(id)
	if link.my_mark() == mark:
		return "Waiting for an opponent on the other mark   (Use to step back)"
	if link.marks[mark] >= 0:
		return "%s waits here" % _name_of(link.marks[mark])
	return "Stand ready for a duel"


## A piece was upgraded, set or worn: the room (and a duel that starts with the
## shop still open) sees the character as it is now, not when the shop closes.
func _on_gear_changed() -> void:
	link.update_sheet(character)


func _on_chest_closed() -> void:
	super._on_chest_closed()
	link.update_sheet(character)


func _on_timeline_closed() -> void:
	super._on_timeline_closed()
	link.update_sheet(character)


func _on_gambler_closed() -> void:
	super._on_gambler_closed()
	link.update_sheet(character)


## Defend in an Online Kingdom (docs/design/battles.md, Online lanes): the Marshal rides out with whoever stands round
## his map table, at most three; the one who pressed Defend leads the middle lane, the others the side lanes.
func _on_marshal_defend(threat: int) -> void:
	_say("The Marshal sounds his horn...")
	link.request_siege(threat)
	touch.visible = touch.wants_visible()
	_use_cooldown = USE_COOLDOWN_TICKS


## The party standing at the gate goes out to `region` (a zone or a god's arena).
func _request_world(region: WorldRegion) -> void:
	_say("The gate opens...")
	link.request_world(WorldRun.index_of(region), clampi(character.level, region.levels.x, region.levels.y))


## The land picked at the gate: the party goes there, and the controls come back.
func _on_land_picked(zone: WorldRegion) -> void:
	_on_world_gate_closed()
	_request_world(zone)


func _on_blacksmith_closed() -> void:
	super._on_blacksmith_closed()
	link.update_sheet(character)


## In a Kingdom on the game server the bank is the Kingdom's, kept there.
func _bank_kingdom() -> String:
	return str(kingdom.get("code", "")) if account_room else ""


func _on_kingdom_bank_closed() -> void:
	super._on_kingdom_bank_closed()
	link.update_sheet(character)


## The shop menu a spot opens, or null: they open over the room without
## pausing it, like the Armory.
func _shop_of(id: StringName) -> Control:
	match id:
		&"armory":
			return chest
		&"book":
			chest.next_tab = GearChest.Tab.BOOK
			return chest
		&"blacksmith":
			return blacksmith
		&"kingdom_bank":
			return kingdom_bank
	return null


## Whether a screen outside the room can be visited: a Kingdom's player
## leaves the room for it and the lobby takes them back in (the same way it
## does after a lost connection). A room without an account closes with its
## host, so there is no way back.
func _can_visit(what: String) -> bool:
	if account_room and not kingdom.is_empty():
		return true
	_say("%s is outside this server: join a Kingdom's room to visit, or go offline." % what)
	return false


## The Wardrobe is the Characters screen: pick, edit or create a character,
## then back into the room with the one picked.
func _visit_wardrobe() -> void:
	if not _can_visit("The Wardrobe"):
		return
	return_from = feet()
	OnlineMode.visit_back = {"slot": slot, "kingdom": kingdom}
	CharactersScreen.courtyard_slot = slot
	CharactersScreen.wardrobe_open = true
	link.close()
	open_scene.call(CHARACTERS)


## The Helper's lessons are the Tutorial scene: back into the room after.
func _on_lesson(level: int) -> void:
	if not _can_visit("The Helper's lessons"):
		helper.close()
		return
	return_from = feet()
	OnlineMode.visit_back = {"slot": slot, "kingdom": kingdom}
	link.close()
	helper.teach_now(level)


## The room goes on behind the Helper's menu.
func _menu_up() -> bool:
	return super._menu_up() or helper.is_open() or (challenge_card != null and challenge_card.is_open())


func _on_helper_closed() -> void:
	super._on_helper_closed()
	link.update_sheet(character)


## The Trainer's pages are on the Characters screen.
func _visit_trainer() -> void:
	if not _can_visit("The Trainer"):
		return
	return_from = feet()
	OnlineMode.rejoin = {"slot": slot, "kingdom": kingdom, "tries": 0}
	CharactersScreen.trainer_slot = slot
	CharactersScreen.courtyard_slot = slot
	CharactersScreen.trainer_back = ONLINE
	link.close()
	open_scene.call(CHARACTERS)


# --- Duels ---

## The Pit Marshal: pick a player standing in the yard to challenge.
func _open_challenge_card() -> void:
	if link.dueling():
		_say("A duel is under way.")
		return
	var entries: Array = []
	for id in link.players_in_pit():
		entries.append({"id": id, "sheet": link.remotes[id].sheet})
	challenge_card.open_pick(entries)


## Someone challenged this player: the card shows their banner (a duel under way, or a card already open, declines).
func _on_challenged(from: int) -> void:
	if link.dueling() or duel != null or not link.remotes.has(from) or challenge_card.is_open():
		link.answer_challenge(from, false)
		return
	SoundPlayer.window_opened()
	challenge_card.open_challenge(from, link.remotes[from].sheet)


func _on_challenge_answered(id: int, result: int) -> void:
	var who := _name_of(id)
	_say("%s declined the duel." % who if result == WorldLink.CHALLENGE_DECLINED else "%s is not in the yard any more." % who)


func _name_of(id: int) -> String:
	if id == link.my_id:
		return character.name
	return link.remotes[id].sheet.name if link.remotes.has(id) else "Someone"


func _use_mark(mark: int) -> void:
	if link.dueling():
		_say("A duel is under way.")
	elif link.my_mark() == mark:
		link.ready_at(-1)
		_say("You stepped back.")
	elif link.marks[mark] >= 0:
		_say("That mark is taken.")
	else:
		link.ready_at(mark)
		_say("Ready. The duel starts when someone stands on the other mark.")


## Standing ready only lasts while the player stays on their mark.
func _leave_mark_if_walked_off() -> void:
	var mark := link.my_mark()
	if mark >= 0 and not spot.get("id", &"") in CourtyardLayout.mark_ids(mark):
		link.ready_at(-1)


func _marks_lit() -> Array[bool]:
	var lit: Array[bool] = [link.marks[0] >= 0, link.marks[1] >= 0]
	return lit


func _on_marks_changed() -> void:
	if painter:
		painter.marks_taken = _marks_lit()


## The fighter a duelist fights with. This player's own is built from the
## code the others got, so both games are the same.
func _duel_fighter(id: int) -> FighterStats:
	var sheet: CharacterSheet = character
	if id != link.my_id:
		sheet = link.remotes[id].sheet
	else:
		var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
		sheet = CharacterSheet.from_code(link.my_code, rules)
		if sheet == null:
			sheet = character
	return sheet.to_preset(CATALOG.presets, BASE)


## Takes a seat in the stands, or gets up.
func _sit(down: bool) -> void:
	watching = down
	if down:
		_say("You sit down. Use or Esc stands you up." if link.dueling() else "You sit down to watch. The next duel shows here.")
	else:
		_show_world()


func _on_duel_started(match_seed: int, ids: Array) -> void:
	var side := ids.find(link.my_id)
	if side < 0:
		_say("%s and %s are dueling." % [_name_of(ids[0]), _name_of(ids[1])])
		if link.remotes.has(ids[0]) and link.remotes.has(ids[1]):
			var presets: Array[FighterStats] = [_duel_fighter(ids[0]), _duel_fighter(ids[1])]
			watcher = DuelWatcher.new(match_seed, presets, LAYOUT.duel_marks, duel_config())
		return
	if not link.remotes.has(ids[1 - side]):
		link.report_duel(ids[1 - side])
		return
	watching = false
	for shop in [chest, blacksmith, kingdom_bank]:
		if shop.visible:
			shop.visible = false
			_shop_closed_by_duel = shop
	var presets: Array[FighterStats] = [_duel_fighter(ids[0]), _duel_fighter(ids[1])]
	duel = Duel.new(match_seed, side, ids, presets, LAYOUT.duel_marks, duel_config())
	# Buttons still held from the world don't count as presses.
	bindings.poll()
	touch.fighter = side
	var names: Array[String] = []
	for k in 2:
		names.append("P%d  %s%s" % [k + 1, presets[k].display_name, "  (you)" if k == side else ""])
	view.versus_names = names
	view.rounds_to_win = Duel.ROUNDS
	view.show_hud = true
	view.clear_popups()
	_sync_duel_view()


func _on_duel_ended(winner: int, ids: Array) -> void:
	watcher = null
	if duel:
		duel = null
		touch.fighter = 0
		_show_world()
		bindings.poll()
		if _shop_closed_by_duel:
			var shop := _shop_closed_by_duel
			_shop_closed_by_duel = null
			shop.closed.emit()
	elif watching:
		_show_world()
	if winner >= 0:
		_say("%s won the duel against %s." % [_name_of(winner), _name_of(ids[1 - ids.find(winner)])])
	else:
		_say("The duel was called off.")


## The view shows the courtyard again.
func _show_world() -> void:
	touch.sim = sim
	view.sim = sim
	var none: Array[String] = []
	view.versus_names = none
	view.round_wins = []
	view.rounds_to_win = 0
	view.round_number = 0
	view.banner = ""
	view.clear_popups()


## A seated player sees the duel, from the duelists' inputs.
func _watch_tick() -> void:
	if not watching or watcher == null:
		return
	if watcher.step():
		view.on_step(watcher.match_state.sim.events)
	var m := watcher.match_state
	if view.sim != m.sim:
		view.clear_popups()
	var names: Array[String] = []
	for k in 2:
		var who := _name_of(link.duelists[k]) if link.dueling() else "P%d" % (k + 1)
		names.append("P%d  %s" % [k + 1, who])
	view.versus_names = names
	view.rounds_to_win = Duel.ROUNDS
	view.show_hud = true
	view.sim = m.sim
	view.round_wins = m.wins
	view.round_number = m.round_number
	view.banner = m.banner()
	view.center_on(_duel_middle())


func _duel_middle() -> Vector2i:
	return (LAYOUT.duel_marks[0] + LAYOUT.duel_marks[1]) / 2 * CombatSim.UNITS_PER_PX


func _sync_duel_view() -> void:
	var m := duel.match_state
	view.sim = m.sim
	touch.sim = m.sim
	view.round_wins = m.wins
	view.round_number = m.round_number
	view.banner = m.banner()


func _duel_tick() -> void:
	# The room goes on behind the duel: the character just stands at its mark.
	world.step(SimInput.new())
	if duel == null:
		return
	var packed := NetInput.pack(bindings.sim_input(bindings.poll()))
	var advanced := duel.step(packed, Time.get_ticks_msec())
	for packet in duel.session.outgoing:
		link.send_duel_packet(packet)
	duel.session.outgoing.clear()
	_sync_duel_view()
	if advanced:
		view.on_step(duel.match_state.sim.events)
	view.center_on(_duel_middle(), CAMERA_FOLLOW)
	if duel.over() and not duel.reported:
		duel.reported = true
		link.report_duel(duel.winner_id())
	_overlay.queue_redraw()


## The Herald's Online opens the Online lobby (servers and Kingdoms), leaving the room.
func _on_herald_online() -> void:
	if duel:
		_on_gate_closed()
		_say("Give up the duel first.")
		return
	get_tree().paused = false
	link.close()
	OnlineMode.notice = ""
	open_scene.call(ONLINE)


func _on_ended(reason: String) -> void:
	get_tree().paused = false
	if account_room and reason == WorldLink.LOST and not kingdom.is_empty():
		OnlineMode.rejoin = {"slot": slot, "kingdom": kingdom, "tries": 0}
	else:
		OnlineMode.notice = reason
	get_tree().change_scene_to_file(ONLINE)


## Esc: stands up from the stands and gives a duel up, otherwise the menu.
func _back() -> void:
	if watching or duel:
		_leave()
	else:
		super._back()


func _leave() -> void:
	if watching:
		_sit(false)
		return
	if duel:
		# Esc gives the duel up, the room stays.
		if not duel.reported:
			duel.reported = true
			link.report_duel(duel.opponent())
		return
	link.close()
	OnlineMode.notice = ""
	get_tree().change_scene_to_file(ONLINE)


## Leaves the room and walks into the offline castle with the same character
## (the local roster's slot, which the room already uses).
func _go_offline() -> void:
	link.close()
	OnlineMode.notice = ""
	open_scene.call(OFFLINE)


func _exit_tree() -> void:
	if link and not _handing_off:
		link.close()


## The base overlay, then each player's name over their head and the
## server's code and players at the right.
func _draw_overlay() -> void:
	if duel:
		_overlay.draw_string(_font, Vector2(500, 700), "Esc gives up the duel", HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(STYLE.bone, 0.75))
		return
	if watching and watcher and view.sim == watcher.match_state.sim:
		_overlay.draw_string(_font, Vector2(500, 700), "Use or Esc stands up", HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(STYLE.bone, 0.75))
		return
	super._draw_overlay()
	if sim == null or world == null:
		return
	if link.dueling():
		_bubble(view.window_pos(_duel_middle()) + Vector2(0, -150), "Duel: %s vs %s" % [
			_name_of(link.duelists[0]), _name_of(link.duelists[1])], STYLE.grace)
	_name_tag(sim.fighters[0], character.name, STYLE.grace, own_color(), FamilyColor.parse(character.family_color))
	for id in link.remotes:
		var f := world.fighter_of(id)
		if f:
			_name_tag(f, link.remotes[id].sheet.name + (" (down the dungeon)" if link.is_delving(id) else ""),
				STYLE.bone, DungeonMinimap.player_color(STYLE, id), FamilyColor.parse(link.remotes[id].sheet.family_color))
	var y := 262.0
	_overlay.draw_string(_title_font, Vector2(1010, y), "Server %s" % room_code, HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
		STYLE.grace)
	_overlay.draw_string(_font, Vector2(1010, y + 22), "%d of %d players" % [link.count(), WorldLink.MAX_PLAYERS],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STYLE.bone, 0.8))
	var line := y + 46.0
	var colors := _player_colors()
	var names := _player_names()
	for k in names.size():
		draw_color_square(Vector2(1010, line - 13), colors[k], 14.0)
		_overlay.draw_string(_font, Vector2(1032, line), names[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.bone)
		line += 20.0


func own_color() -> Color:
	return DungeonMinimap.player_color(STYLE, link.my_id if link and link.my_id >= 0 else 0)


func other_dots() -> Array:
	var out := []
	if world == null:
		return out
	for id in link.remotes:
		var f := world.fighter_of(id)
		if f:
			out.append({"pos": Vector2(f.pos / CombatSim.UNITS_PER_PX), "color": DungeonMinimap.player_color(STYLE, id)})
	return out


## The colors of `_player_names`, in the same order.
func _player_colors() -> Array[Color]:
	var out: Array[Color] = [own_color()]
	for id in link.remotes:
		out.append(DungeonMinimap.player_color(STYLE, id))
	return out


## Everybody's name and level, this player first.
func _player_names() -> Array[String]:
	var out: Array[String] = ["%s (you)  Lv %d" % [character.name, character.level]]
	for id in link.remotes:
		var s: CharacterSheet = link.remotes[id].sheet
		out.append("%s  Lv %d%s" % [s.name, s.level, "  (down)" if link.is_delving(id) else ""])
	return out


func _name_tag(f: FighterState, text: String, color: Color, square: Color, family := Color(1, 1, 1, 0)) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at := view.window_pos(f.pos) - Vector2(width / 2.0 - 9.0, NAME_HEIGHT)
	# A thin band of the player's family color under the name.
	if family.a > 0.0:
		_overlay.draw_rect(Rect2(at + Vector2(-22, 5), Vector2(width + 22, 3)), family)
	draw_color_square(at + Vector2(-22, -12), square, 13.0)
	_overlay.draw_string(_font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(STYLE.ink, 0.9))
	_overlay.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
