extends SceneTree
## Headless tests for Online mode: the replica rules in the sim, the room
## (joining, leaving, full, quiet players), and three players walking about
## through a slow, lossy link, each on a sim of their own. Run with:
##   godot --headless --path . --script res://tests/test_online_world.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const Yard := preload("res://scripts/game/online_courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_online_world.json"

var _failures: Array[String] = []
var _current := ""


## A pretend internet: texts are delivered after `latency` ticks, and the
## unordered channel loses `loss` percent of them.
class Net:
	extends RefCounted
	var tick := 0
	var latency := 0
	var loss := 0
	var rng := RandomNumberGenerator.new()
	var rooms := {}
	var in_flight: Array[Dictionary] = []

	func _init() -> void:
		rng.seed = 7

	func post(to, from: String, channel: String, text: String) -> void:
		if channel == "inp" and loss > 0 and rng.randi_range(0, 99) < loss:
			return
		in_flight.append({"at": tick + latency, "to": to, "from": from, "channel": channel, "text": text})


class Loop:
	extends HubTransport
	var net: Net
	var id: String
	var upstream: Loop
	var guests := {}
	var open := false

	func _init(network: Net, name: String) -> void:
		net = network
		id = name

	func is_supported() -> bool:
		return true

	func host() -> void:
		net.rooms["ROOM2"] = self
		open = true
		hosting.emit("ROOM2")

	func join(code: String) -> void:
		var room: Loop = net.rooms.get(code)
		if room == null:
			failed.emit("No server with that code.")
			return
		upstream = room
		room.guests[id] = self
		open = true
		room.peer_joined.emit(id)
		connected.emit()

	func send(peer: String, channel: String, text: String) -> void:
		var target: Loop = guests.get(peer) if upstream == null else upstream
		if target and target.open:
			net.post(target, id if upstream else "", channel, text)

	func kick(peer: String) -> void:
		var g: Loop = guests.get(peer)
		if g:
			guests.erase(peer)
			net.post(g, "", "close", "")

	func poll() -> void:
		for m in net.in_flight.duplicate():
			if m.to == self and m.at <= net.tick:
				net.in_flight.erase(m)
				if m.channel == "close":
					open = false
					closed.emit()
				elif open:
					message.emit(m.from if upstream == null else "", m.channel, m.text)

	func close() -> void:
		if not open:
			return
		open = false
		if upstream:
			upstream.guests.erase(id)
			upstream.peer_left.emit(id)
		else:
			for g in guests.values():
				net.post(g, "", "close", "")
			guests.clear()


## One player: a sheet, a sim of their own, the link and the world around it.
class Player:
	extends RefCounted
	var name: String
	var sheet: CharacterSheet
	var transport: Loop
	var link: WorldLink
	var sim: CombatSim
	var world: OnlineWorld
	var ended := ""
	## The duel this player fights, and how duels ended for them: [winner, ...].
	var duel: Duel
	## What a player who isn't in the duel watches, and its wins when it ended.
	var watcher: DuelWatcher
	var watched_wins: Array[int] = []
	var results: Array[int] = []
	var started := 0

	func fighter() -> FighterState:
		return sim.fighters[0]


func _init() -> void:
	var tests: Array[Callable] = [
		test_a_replica_cant_hit_or_be_hit,
		test_remove_fighter_fixes_indexes,
		test_joining_a_room,
		test_a_full_room_and_a_bad_hello,
		test_leaving_and_closing,
		test_quiet_players_are_dropped,
		test_changing_character,
		test_walkers_agree_on_a_good_link,
		test_walkers_agree_on_a_bad_link,
		test_lost_inputs_jump_instead_of_drifting,
		test_swings_are_seen,
		test_marks_start_a_duel,
		test_a_duel_is_fought_through_the_host,
		test_a_duelist_who_leaves_loses,
		test_replicas_are_not_pushed,
		test_a_skip_ahead_is_eased,
		test_every_message_to_a_guest_has_a_letter_of_its_own,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	_scenes.call_deferred()


## Puts the character on the stop `id` and runs a tick.
func _stand_at(yard, spot_id: StringName) -> void:
	yard.sim.fighters[0].pos = yard.spot_area(spot_id).get_center() * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)


## The Kingdom tour in the room: a side panel, nothing pauses, it moves on as the player
## reaches each stop, skips closed stops, can be skipped, and shares its done flag with
## the offline tour.
func _test_tour_hint(yard, _net, _guest) -> void:
	var tour: KingdomTour = yard.TOUR
	var saved_path := KingdomTour.save_path
	KingdomTour.save_path = "user://test_online_tour.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	_check(yard.tour_hint_mode, "the Online courtyard walks the tour with the panel")
	for s in tour.stops:
		_check(s.hint != "" and s.hint.length() <= 60, "tour stop %s has one short line" % s.id)
	var level: int = yard.character.level
	yard.character.level = 1
	KingdomTour.offer_in_headless = true
	_check(KingdomTour.should_offer(), "a new device is offered the tour in the room")
	yard._offer_tour()
	_check(yard.tour_hint_on and yard.tour_hint.is_open() and not KingdomTour.should_offer(), "the offer shows the panel, once")
	KingdomTour.offer_in_headless = false
	yard.skip_hint_tour()
	yard.start_tour()
	_check(yard.tour_hint_on and yard.tour_hint.is_open() and not paused and not yard.tour_card.is_open() and not yard.tour_active,
		"the tour starts as a panel: no card, no pause")
	_check(yard.tour_index == 0 and yard.tour_hint._title.text == tour.stops[0].title, "the panel names the first stop")
	yard._physics_process(1.0 / 60.0)
	_check(yard.tour_hint._way.text.begins_with("Walk "), "the panel says which way to walk")
	_stand_at(yard, &"armory")
	_check(KingdomTour.read_done().has(&"armory") and yard.tour_index > 0 and not paused,
		"reaching the stop finishes it and moves to the next")
	_check(yard.tour_hint._title.text == tour.stops[yard.tour_index].title, "the panel shows the next stop")
	# Closed for a new character: those stops between are passed.
	var passed := 0
	for k in range(1, yard.tour_index):
		passed += int(yard.closed_reason(tour.stops[k].spot) != "")
	_check(passed == yard.tour_index - 1 and yard.closed_reason(tour.stops[yard.tour_index].spot) == "",
		"closed stops are skipped")
	# Skip.
	yard.tour_hint.skipped.emit()
	_check(not yard.tour_hint_on and not yard.tour_hint.is_open() and not paused, "Skip closes the panel")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_TAB
	key.pressed = true
	yard.tour_hint.show_stop(1, 2, null, "A", "b")
	var got := []
	yard.tour_hint.skipped.connect(func(): got.append(1))
	yard.tour_hint._input(key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_BACK
	pad.pressed = true
	yard.tour_hint._input(pad)
	_check(got.size() == 2, "Tab and the pad's View button skip too")
	yard.tour_hint.hide_panel()
	_check(KingdomTour.read_done().has(&"armory"), "a skipped tour keeps what was done")
	# The Helper restarts it at the first stop not finished.
	yard.start_tour()
	_check(yard.tour_hint_on and not KingdomTour.read_done().has(tour.stops[yard.tour_index].id) and yard.closed_reason(tour.stops[yard.tour_index].spot) == "",
		"the Helper restarts the tour at a stop not done yet")
	# Finishing: every stop reached ends on a closing line, and the offline tour sees the flag.
	yard.character.level = 30
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	yard.start_tour()
	var open_stops := 0
	for st in tour.stops:
		open_stops += int(yard.closed_reason(st.spot) == "")
	var guard := 0
	while yard.tour_hint_on and guard < 40:
		guard += 1
		var stop: TourStop = tour.stops[yard.tour_index]
		_stand_at(yard, stop.spot)
	_check(not yard.tour_hint_on and yard.tour_hint.is_done() and KingdomTour.read_done().size() == open_stops,
		"reaching the last stop ends the tour on a closing line")
	_check(tour.progress(KingdomTour.read_done()).x == open_stops,
		"the offline tour counts the stops done in the room")
	yard.tour_hint.hide_panel()
	yard.character.level = level
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	KingdomTour.save_path = saved_path


func _scenes() -> void:
	_current = "scenes"
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[0] = _sheet("Una")
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Screen.courtyard_slot = 0
	var net := Net.new()
	var host := _player(net, "Una")
	host.transport.host()
	var link := WorldLink.new(host.transport, true, roster.slots[0], _rules())
	var yard = Yard.new()
	yard.link = link
	yard.room_code = "ROOM2"
	root.add_child(yard)
	_check(yard.world != null and yard.sim.fighters.size() == 2, "the online courtyard starts as the character and the dummy")
	var guest := _player(net, "Gil")
	_join(guest)
	for k in 5:
		net.tick += 1
		yard._physics_process(1.0 / 60.0)
		guest.world.step(SimInput.new())
	_check(yard.sim.fighters.size() == 3, "a guest who joins shows up in the courtyard")
	yard.use_spot(&"armory")
	_check(yard.chest.visible and not paused, "the Armory opens without pausing the room")
	var before: int = guest.link.remotes[0].next_frame
	for k in 30:
		net.tick += 1
		yard._physics_process(1.0 / 60.0)
		guest.world.step(SimInput.new())
	_check(guest.link.remotes[0].next_frame > before, "the room goes on behind the chest")
	yard.chest.close()
	_check(yard.sim.fighters.size() == 3 and yard.world.fighter_of(1) != null, "the other player is still there after the chest")
	# The Training pen page is there: a change starts the pen again in this screen's sim, the other player stays.
	_check(yard.pen_options != null and yard.menu.pen == yard.pen_options, "the Online courtyard has the Training pen page")
	yard.pen_options.behavior = PenOptions.cycle(yard.pen_options.behavior, 1, PenOptions.BEHAVIOR_NAMES.size())
	yard._on_pen_changed()
	_check(yard.sim.fighters.size() == 3 and yard.world.fighter_of(1) != null and yard.world.fighter_of(1) in yard.sim.fighters,
		"a pen change keeps the other player in the new sim")
	_check(yard.link.remotes.size() == 1, "and the dummy never enters the room (the link knows only the players)")
	# A new character finds the shops closed (StopReveal); from level 5 they open.
	yard.use_spot(&"blacksmith")
	_check(not yard._shop_of(&"blacksmith").visible, "a new character finds the Celestial Blacksmith closed in the room too")
	yard.character.level = StopReveal.OPEN_ALL_LEVEL
	for shop_id in [&"blacksmith", &"kingdom_bank"]:
		yard.use_spot(shop_id)
		var shop: Control = yard._shop_of(shop_id)
		_check(shop.visible and not paused, "the %s opens without pausing the room" % shop_id)
		shop.close()
		_check(not shop.visible and yard.sim.fighters.size() == 3, "and closes with the room still there")
	yard.use_spot(&"online")
	_check(yard.herald_menu.visible and not paused, "the Herald's menu opens in the room")
	yard.herald_menu.close()
	_check(not yard.herald_menu.visible and yard.sim.fighters.size() == 3, "the Herald's menu closes with the room still there")
	var left := []
	yard.open_scene = func(path: String): left.append(path)
	yard.use_spot(&"trainer")
	yard.use_spot(&"wardrobe")
	_check(left.is_empty() and not yard.link._over and OnlineMode.visit_back.is_empty(),
		"the Trainer and the Wardrobe stay out of a room without a Kingdom")
	yard.use_spot(&"helper")
	_check(yard.helper.is_open() and not paused, "the Helper opens without pausing the room")
	yard.helper.close()
	_test_tour_hint(yard, net, guest)
	yard.open_scene = func(_path: String): pass
	_check(guest.link.remotes[0].sheet.name == "Una", "and the host's character was sent on")
	yard._back()
	_check(yard.menu.is_open() and not paused, "Esc opens the menu without pausing the room")
	before = guest.link.remotes[0].next_frame
	for k in 30:
		net.tick += 1
		yard._physics_process(1.0 / 60.0)
		guest.world.step(SimInput.new())
	_check(guest.link.remotes[0].next_frame > before and yard.link != null and not yard.link._over,
		"the room goes on behind the menu, Esc doesn't leave it")
	yard._back()
	_check(yard.menu.is_open(), "Esc with the menu open doesn't open it again")
	yard.menu.close()
	_check(not yard.menu.is_open(), "the menu closes")
	_yard_duel(net, yard, guest)
	_yard_watch(net, yard, guest)
	yard.herald_menu.open(true)
	var lobby_path := []
	yard.open_scene = func(path: String): lobby_path.append(path)
	yard.herald_menu.online_picked.emit()
	_check(lobby_path == [yard.ONLINE] and yard.link._over, "picking Online at the Herald opens the Online lobby")
	yard.account_room = true
	yard.kingdom = {"code": "KING"}
	yard.slot = 0
	yard.open_scene = func(path: String): left.append(path)
	yard.use_spot(&"wardrobe")
	_check(left == [yard.CHARACTERS] and yard.link._over and OnlineMode.visit_back.slot == 0 and Screen.wardrobe_open,
		"in a Kingdom's room the Wardrobe leaves it and remembers the way back")
	Screen.wardrobe_open = false
	_check(OnlineMode.visit_return(1) == yard.ONLINE and OnlineMode.rejoin.slot == 1 and OnlineMode.visit_back.is_empty(),
		"the visit comes back into the room with the character picked")
	OnlineMode.rejoin = {}
	yard.account_room = false
	yard.kingdom = {}
	yard.queue_free()
	ServerEndpoint.forced_off = true
	var lobby = load("res://scenes/online.tscn").instantiate()
	root.add_child(lobby)
	_check(lobby.slot == 0 and not lobby._host_button.disabled, "the lobby picks the first character")
	lobby.queue_free()
	ServerEndpoint.forced_off = false
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	_finish()


## The online courtyard's side of a duel: standing on a mark, the fight in
## the view, giving it up.
func _yard_duel(net: Net, yard, guest: Player) -> void:
	_duelist(guest)
	var tick := func(n: int, with_duel := false):
		for k in n:
			net.tick += 1
			yard._physics_process(1.0 / 60.0)
			guest.world.step(SimInput.new())
			if with_duel and guest.duel:
				guest.duel.step(0, net.tick * 16)
				for packet in guest.duel.session.outgoing:
					guest.link.send_duel_packet(packet)
				guest.duel.session.outgoing.clear()
	yard.sim.fighters[0].pos = LAYOUT.duel_marks[0] * CombatSim.UNITS_PER_PX
	tick.call(3)
	_check(yard.spot.get("id", &"") == &"duel0", "the first duel mark is a spot")
	yard._use_cooldown = 0
	yard.use_spot(&"duel0")
	tick.call(3)
	_check(yard.link.my_mark() == 0 and yard.painter.marks_taken[0], "using the mark makes the player ready, and the mark stays lit")
	yard.sim.fighters[0].pos += Vector2i(400, 0) * CombatSim.UNITS_PER_PX
	tick.call(2)
	_check(yard.link.my_mark() == -1, "walking off the mark takes it back")
	yard.sim.fighters[0].pos = LAYOUT.duel_marks[0] * CombatSim.UNITS_PER_PX
	tick.call(3)
	yard.use_spot(&"duel0")
	guest.link.ready_at(1)
	tick.call(5)
	_check(yard.duel != null and guest.duel != null, "both marks start the duel")
	_check(yard.view.sim == yard.duel.match_state.sim and yard.view.versus_names.size() == 2, "the view shows the duel")
	tick.call(60, true)
	_check(yard.duel.match_state.sim.tick > 30, "the duel advances")
	yard._back()
	tick.call(10, true)
	_check(yard.duel == null and yard.view.sim == yard.sim and yard.view.versus_names.is_empty(), "giving up puts the courtyard back")
	_check(guest.results == [1], "and the other player wins")
	# The Duel Pit yard's chalk marks work the same: they are the same two places in the room's queue.
	yard.sim.fighters[0].pos = LAYOUT.pit_marks[0] * CombatSim.UNITS_PER_PX
	tick.call(3)
	_check(yard.spot.get("id", &"") == &"pit0", "the Duel Pit yard's mark is a spot")
	yard._use_cooldown = 0
	yard.use_spot(&"pit0")
	tick.call(3)
	_check(yard.link.my_mark() == 0 and yard.painter.marks_taken[0], "using the pit mark makes the player ready")
	guest.link.ready_at(1)
	tick.call(5)
	_check(yard.duel != null and guest.duel != null, "a pit mark and the other mark start the duel")
	yard._back()
	tick.call(10, true)
	_check(yard.duel == null, "and giving up ends it")
	_check(yard.link != null and not yard.link._over, "the room stays open")
	# The Pit Marshal's challenge: pick a player in the yard, they accept, and the ordinary duel starts.
	var gid: int = guest.link.my_id
	yard.link.pit_yard = LAYOUT.yard_rect(LAYOUT.duel_pit_door_x)
	yard.sim.fighters[0].pos = LAYOUT.pit_marks[0] * CombatSim.UNITS_PER_PX
	tick.call(3)
	yard._use_cooldown = 0
	yard.use_spot(&"duel_pit")
	_check(yard.challenge_card.is_open() and yard.link.players_in_pit().is_empty(), "the Marshal's card opens (nobody else is in the yard yet)")
	yard.challenge_card.close()
	guest.fighter().pos = LAYOUT.pit_marks[1] * CombatSim.UNITS_PER_PX
	guest.world.step(SimInput.new())
	tick.call(10)
	_check(yard.link.players_in_pit().size() == 1 and yard.link.players_in_pit()[0] == gid, "the other player standing in the yard is listed")
	var got := {"challenged": -1, "answers": []}
	guest.link.challenged.connect(func(from: int): got.challenged = from)
	guest.link.challenge_answered.connect(func(id: int, result: int): got.answers.append([id, result]))
	yard.use_spot(&"duel_pit")
	_check(yard.challenge_card.is_open() and yard._menu_up(), "the card lists them and the courtyard waits")
	yard.challenge_card._opened = 0
	yard.challenge_card.buttons[0].pressed.emit()
	tick.call(5)
	_check(got.challenged == 0, "the other player is challenged")
	guest.link.answer_challenge(0, false)
	tick.call(5)
	_check(yard.duel == null and not yard.link.dueling(), "a decline starts no duel")
	guest.link.challenge(0)
	tick.call(5)
	_check(yard.challenge_card.is_open() and yard.challenge_card.challenger == gid, "a challenge to the host shows the card with the challenger")
	yard.challenge_card._opened = 0
	yard.challenge_card.buttons[0].pressed.emit()
	tick.call(5)
	_check(yard.duel != null and guest.duel != null, "accepting starts the dueling ground's duel")
	yard._back()
	tick.call(10, true)
	# Not in the yard: no challenge.
	guest.fighter().pos = LAYOUT.spawn * CombatSim.UNITS_PER_PX
	tick.call(5)
	yard.sim.fighters[0].pos = LAYOUT.pit_marks[0] * CombatSim.UNITS_PER_PX
	tick.call(3)
	guest.link.challenge(0)
	tick.call(5)
	_check(not yard.challenge_card.is_open() or yard.challenge_card.challenger < 0, "a player outside the yard cannot challenge")


## The online courtyard's side of watching: a seat in the stands shows the
## duel of two others, standing up (or the duel ending) the courtyard again.
func _yard_watch(net: Net, yard, guest: Player) -> void:
	var other := _player(net, "Ivo")
	_join(other)
	_duelist(other)
	guest.results.clear()
	var duelists := [guest, other]
	var tick := func(n: int):
		for k in n:
			net.tick += 1
			yard._physics_process(1.0 / 60.0)
			for p in duelists:
				p.world.step(SimInput.new())
				if p.duel == null:
					continue
				p.duel.step(NetInput.pack(_attacker(p.duel)), net.tick * 16)
				for packet in p.duel.session.outgoing:
					p.link.send_duel_packet(packet)
				p.duel.session.outgoing.clear()
				if p.duel.over() and not p.duel.reported:
					p.duel.reported = true
					p.link.report_duel(p.duel.winner_id())
	var stands := LAYOUT.stands_spot()
	yard.sim.fighters[0].pos = Vector2i(stands.get_center()) * CombatSim.UNITS_PER_PX
	tick.call(5)
	_check(yard.spot.get("id", &"") == &"stands", "the walkway in front of the stands is a spot")
	yard._use_cooldown = 0
	yard.use_spot(&"stands")
	_check(yard.watching, "using it takes a seat")
	guest.link.ready_at(0)
	other.link.ready_at(1)
	tick.call(5)
	_check(yard.duel == null and yard.watcher != null, "two others dueling: the courtyard watches, it doesn't fight")
	tick.call(150)
	_check(yard.watcher.frame > 30 and yard.view.sim == yard.watcher.match_state.sim, "from the seat the duel is in the view")
	_check(yard.view.versus_names.size() == 2, "with both fighters' bars")
	yard._back()
	tick.call(2)
	_check(not yard.watching and yard.view.sim == yard.sim, "standing up shows the courtyard again")
	yard.use_spot(&"stands")
	var ticks := 0
	while guest.results.is_empty() and ticks < 9000:
		tick.call(1)
		ticks += 1
	tick.call(5)
	_check(guest.results == [guest.link.my_id] and yard.watcher == null and yard.view.sim == yard.sim,
		"when the duel ends the seat shows the courtyard again")
	var went := []
	yard.open_scene = func(path: String): went.append(path)
	_check(yard.menu.offline_text != "", "the room's menu offers to go offline")
	yard._go_offline()
	_check(went == [Yard.OFFLINE] and yard.link._over, "going offline closes the room and opens the offline castle")
	yard._leave()


func _finish() -> void:
	if _failures.is_empty():
		print("All online world tests passed.")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


# --- Helpers ---

func _sheet(name: String) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = name
	# The attackers (Ann, Gil) are level 30 with 150 Strength: Stamina refills in 10 seconds, so a level 1 fighter mashing
	# attacks can't out-damage the Health regeneration.
	if name == "Ann" or name == "Gil":
		c.level = 30
		c.stats[0] = 150
	return c


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _player(net: Net, name: String) -> Player:
	var p := Player.new()
	p.name = name
	p.sheet = _sheet(name)
	p.transport = Loop.new(net, name)
	p.sim = Courtyard.make_sim(p.sheet)
	return p


## Opens the room as this player.
func _host(p: Player) -> void:
	p.transport.hosting.connect(func(_code):
		p.link = WorldLink.new(p.transport, true, p.sheet, _rules())
		p.link.spawn = LAYOUT.spawn * CombatSim.UNITS_PER_PX
		p.world = OnlineWorld.new(p.link, p.sim, CATALOG.presets, BASE))
	p.transport.host()


## Joins the host's room as this player; true once let in.
func _join(p: Player) -> void:
	p.transport.connected.connect(func():
		p.link = WorldLink.new(p.transport, false, p.sheet, _rules())
		p.link.ended.connect(func(reason): p.ended = reason)
		p.world = OnlineWorld.new(p.link, p.sim, CATALOG.presets, BASE))
	p.transport.join("ROOM2")


## Wires a player to duels like the online courtyard does.
func _duelist(p: Player) -> void:
	p.link.duel_started.connect(func(match_seed: int, ids: Array):
		p.started += 1
		var side := ids.find(p.link.my_id)
		var presets: Array[FighterStats] = []
		for id in ids:
			var sheet: CharacterSheet = p.sheet if id == p.link.my_id else p.link.remotes[id].sheet
			presets.append(sheet.to_preset(CATALOG.presets, BASE))
		if side < 0:
			p.watcher = DuelWatcher.new(match_seed, presets, LAYOUT.duel_marks, Courtyard.duel_config())
			return
		p.duel = Duel.new(match_seed, side, ids, presets, LAYOUT.duel_marks, Courtyard.duel_config()))
	p.link.duel_packet.connect(func(packet: String): if p.duel: p.duel.receive(packet, 0))
	p.link.duel_watch_packet.connect(func(side: int, packet: String): if p.watcher: p.watcher.receive(side, packet))
	p.link.duel_ended.connect(func(winner: int, _ids: Array):
		p.results.append(winner)
		if p.watcher:
			p.watched_wins = p.watcher.match_state.wins.duplicate()
		p.watcher = null
		p.duel = null)


## Like _run, with the duels played: `fight.call(duel)` is a duelist's input.
func _run_duels(net: Net, players: Array, ticks: int, fight: Callable) -> void:
	for k in ticks:
		net.tick += 1
		for p in players:
			p.world.step(SimInput.new())
			if p.watcher:
				p.watcher.step()
			if p.duel == null:
				continue
			var duel: Duel = p.duel
			duel.step(NetInput.pack(fight.call(duel)), net.tick * 16)
			for packet in duel.session.outgoing:
				p.link.send_duel_packet(packet)
			duel.session.outgoing.clear()
			if duel.over() and not duel.reported:
				duel.reported = true
				p.link.report_duel(duel.winner_id())


## Side 0 walks at the other and swings; side 1 stands.
func _attacker(duel: Duel) -> SimInput:
	var input := SimInput.new()
	if duel.side == 0:
		input.move_dir = 0
		input.normal = duel.match_state.sim.tick % 20 == 0
	return input


## Every player takes `ticks` ticks, each with the input `inputs.call(player, tick)` gives.
func _run(net: Net, players: Array, ticks: int, inputs: Callable) -> void:
	for k in ticks:
		net.tick += 1
		for p in players:
			var input: SimInput = inputs.call(p, net.tick)
			var in_pen := LAYOUT.in_pen(p.fighter().pos / CombatSim.UNITS_PER_PX)
			p.world.step(Courtyard.filter_input(input, in_pen))


func _idle(_p, _t) -> SimInput:
	return SimInput.new()


## Distance in pixels between two fighters.
func _px(a: FighterState, b: FighterState) -> int:
	var d := a.pos - b.pos
	return CombatSim.isqrt(d.x * d.x + d.y * d.y) / CombatSim.UNITS_PER_PX


## Walking in changing directions, each player in their own pattern.
func _wander(p: Player, t: int) -> SimInput:
	var input := SimInput.new()
	var phase := (t / 40 + p.name.hash() % 5) % 10
	input.move_dir = phase if phase < 8 else Facing.NONE
	return input


# --- The sim ---

func test_a_replica_cant_hit_or_be_hit() -> void:
	var sim := CombatSim.new(CONFIG, 1)
	var mine: FighterStats = BASE.duplicate()
	var theirs: FighterStats = BASE.duplicate()
	theirs.replica = true
	var dummy: FighterStats = DUMMY.duplicate()
	sim.add_fighter(mine, Vector2i(0, 0), 0)
	sim.add_fighter(theirs, Vector2i(60, 0), 4)
	sim.add_fighter(dummy, Vector2i(-500, 0), 0)
	var hit := SimInput.new()
	hit.normal = true
	for k in 90:
		var inputs: Array[SimInput] = [null, hit if k % 30 == 0 else null, null]
		sim.step(inputs)
	_check(sim.fighters[0].health_milli == sim.fighters[0].max_health() * 1000, "a replica's swings hurt nobody")
	_check(sim.fighters[2].health_milli == sim.fighters[2].max_health() * 1000, "a replica's swings don't hurt the dummy")
	for k in 90:
		var inputs: Array[SimInput] = [hit if k % 30 == 0 else null, null, null]
		sim.step(inputs)
	_check(sim.fighters[1].health_milli == sim.fighters[1].max_health() * 1000, "a replica can't be hit")


func test_remove_fighter_fixes_indexes() -> void:
	var sim := CombatSim.new(CONFIG, 1)
	for k in 4:
		sim.add_fighter(BASE.duplicate(), Vector2i(k * 100, 0), 0)
	var p := ProjectileState.new()
	p.owner = 3
	var gone := ProjectileState.new()
	gone.owner = 1
	sim.projectiles = [p, gone] as Array[ProjectileState]
	sim.fighters[0].connected_with = [2] as Array[int]
	sim.remove_fighter(1)
	_check(sim.fighters.size() == 3 and sim.fighters[1].pos.x == 200 * CombatSim.UNITS_PER_PX, "the fighter is gone")
	_check(sim.projectiles.size() == 1 and sim.projectiles[0].owner == 2, "its projectiles go, the others follow the shift")
	_check(sim.fighters[0].connected_with.is_empty(), "stored fighter indexes are forgotten")


# --- The room ---

func test_joining_a_room() -> void:
	var net := Net.new()
	var host := _player(net, "Hana")
	var guest := _player(net, "Gil")
	_host(host)
	_check(host.link.my_id == 0 and host.link.count() == 1, "the host is player 0, alone")
	_join(guest)
	_run(net, [host, guest], 5, _idle)
	_check(guest.link.my_id == 1, "the guest is player 1")
	_check(host.link.remotes.has(1) and host.link.remotes[1].sheet.name == "Gil", "the host sees the guest's character")
	_check(guest.link.remotes.has(0) and guest.link.remotes[0].sheet.name == "Hana", "the guest sees the host's character")
	_check(host.sim.fighters.size() == 3 and guest.sim.fighters.size() == 3, "each sim has its character, the dummy and the other")
	_check(host.sim.fighters[2].stats.replica and guest.sim.fighters[2].stats.replica, "the others are replicas")
	var third := _player(net, "Ivo")
	_join(third)
	_run(net, [host, guest, third], 5, _idle)
	_check(third.link.my_id == 2 and third.link.remotes.size() == 2, "a third player sees both")
	_check(guest.link.remotes.has(2) and guest.sim.fighters.size() == 4, "the guest hears of the newcomer through the host")
	_check(host.link.count() == 3, "three players")


func test_a_full_room_and_a_bad_hello() -> void:
	var net := Net.new()
	var host := _player(net, "Hana")
	_host(host)
	var players := [host]
	for k in WorldLink.MAX_PLAYERS - 1:
		var p := _player(net, "P%d" % k)
		_join(p)
		players.append(p)
	_run(net, players, 5, _idle)
	_check(host.link.count() == WorldLink.MAX_PLAYERS, "the room fills up")
	var late := _player(net, "Late")
	_join(late)
	_run(net, players + [late], 5, _idle)
	_check(late.ended == "The server is full." and host.link.count() == WorldLink.MAX_PLAYERS, "a full room says so and stays as it was")
	# A guest that says nothing sensible is dropped.
	var net2 := Net.new()
	var host2 := _player(net2, "Hana")
	_host(host2)
	var rude := Loop.new(net2, "Rude")
	var closed := [false]
	rude.closed.connect(func(): closed[0] = true)
	rude.join("ROOM2")
	rude.send("", "ctl", "H|this is not a character")
	_run(net2, [host2], 3, _idle)
	rude.poll()
	_check(closed[0] and host2.link.count() == 1, "a bad hello is dropped")


func test_leaving_and_closing() -> void:
	var net := Net.new()
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	var b := _player(net, "Bo")
	_host(host)
	_join(a)
	_join(b)
	_run(net, [host, a, b], 10, _idle)
	var left := []
	b.link.left.connect(func(id): left.append(id))
	a.link.close()
	_run(net, [host, b], 10, _idle)
	_check(host.link.count() == 2 and b.link.count() == 2, "a guest leaving is gone for everyone")
	_check(left == [1] and b.sim.fighters.size() == 3 and host.sim.fighters.size() == 3, "and their replica with them")
	host.link.close()
	_run(net, [b], 3, _idle)
	_check(b.ended != "", "when the host closes the server, the guests are told")


func test_quiet_players_are_dropped() -> void:
	var net := Net.new()
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	_host(host)
	_join(a)
	_run(net, [host, a], 5, _idle)
	# Ann's game freezes: the host goes on.
	_run(net, [host], WorldLink.TIMEOUT_TICKS + 5, _idle)
	_check(host.link.count() == 1, "a guest that sends nothing for ten seconds is dropped")
	var net2 := Net.new()
	var host2 := _player(net2, "Hana")
	var b := _player(net2, "Bo")
	_host(host2)
	_join(b)
	_run(net2, [host2, b], 5, _idle)
	_run(net2, [b], WorldLink.TIMEOUT_TICKS + 5, _idle)
	_check(b.ended == "Lost the connection to the server.", "a guest hears nothing from the host for ten seconds: lost")


func test_changing_character() -> void:
	var net := Net.new()
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	_host(host)
	_join(a)
	_run(net, [host, a], 5, _idle)
	var maul: WeaponData = load("res://data/weapons/greatmaul/greatmaul.tres")
	GearChest.start_from_current(a.sheet)
	a.sheet.weapons[0] = maul
	a.link.update_sheet(a.sheet)
	_run(net, [host, a], 5, _idle)
	var seen := host.world.fighter_of(1)
	_check(seen != null and seen.stats.weapon == maul and seen.stats.replica, "others see the new gear")
	_check(host.sim.fighters.size() == 3, "and still one replica of her")


# --- Walking about ---

func _walkers(latency: int, loss: int) -> void:
	var net := Net.new()
	net.latency = latency
	net.loss = loss
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	var b := _player(net, "Bo")
	_host(host)
	_join(a)
	_join(b)
	var players := [host, a, b]
	_run(net, players, 600, _wander)
	var worst := 0
	for o in players:
		for t in players:
			if o != t:
				var seen: FighterState = o.world.fighter_of(t.link.my_id)
				worst = maxi(worst, _px(seen, t.fighter()))
	_check(worst < 158, "while walking, every replica stays within %d px (worst %d)" % [158, worst])
	# Everybody stops: the replicas settle exactly where their players stand.
	_run(net, players, 120, _idle)
	worst = 0
	for o in players:
		for t in players:
			if o != t:
				worst = maxi(worst, _px(o.world.fighter_of(t.link.my_id), t.fighter()))
	_check(worst <= 3, "standing still, every replica is where its player is (off by %d px)" % worst)


func test_walkers_agree_on_a_good_link() -> void:
	_walkers(2, 0)


func test_walkers_agree_on_a_bad_link() -> void:
	_walkers(5, 20)


## A player whose packets stop for a while (a stall) is caught up with a jump,
## not left far behind.
func test_lost_inputs_jump_instead_of_drifting() -> void:
	var net := Net.new()
	net.latency = 2
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	_host(host)
	_join(a)
	var players := [host, a]
	_run(net, players, 60, _wander)
	net.loss = 100
	_run(net, players, 90, _wander)
	net.loss = 0
	_run(net, players, 60, _wander)
	_run(net, players, 120, _idle)
	_check(_px(host.world.fighter_of(1), a.fighter()) <= 3, "after a long gap the replica is back with its player")


## What a player swings in the pen is seen, harmlessly.
func test_swings_are_seen() -> void:
	var net := Net.new()
	net.latency = 2
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	_host(host)
	_join(a)
	var players := [host, a]
	_run(net, players, 10, _idle)
	var inside := LAYOUT.dummy_spot * CombatSim.UNITS_PER_PX - Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	a.fighter().pos = inside
	_run(net, players, 30, _idle)
	var swung := [false]
	var swing := func(p, t) -> SimInput:
		var input := SimInput.new()
		if p == a and t % 30 == 0:
			input.normal = true
		if p == host and host.world.fighter_of(1).status == FighterState.Status.ACTION:
			swung[0] = true
		return input
	_run(net, players, 120, swing)
	_check(swung[0], "the swing shows on the other screen")
	_check(host.sim.fighters[1].health_milli == host.sim.fighters[1].max_health() * 1000,
		"the host's dummy didn't feel it")


# --- Duels ---

func test_marks_start_a_duel() -> void:
	var net := Net.new()
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	var b := _player(net, "Bo")
	_host(host)
	_join(a)
	_join(b)
	for p in [host, a, b]:
		_duelist(p)
	_run(net, [host, a, b], 5, _idle)
	a.link.ready_at(0)
	_run(net, [host, a, b], 5, _idle)
	_check(host.link.marks == [1, -1] and b.link.marks == [1, -1] and a.link.my_mark() == 0, "everybody sees who stands on a mark")
	b.link.ready_at(0)
	_run(net, [host, a, b], 5, _idle)
	_check(host.link.marks == [1, -1] and b.link.my_mark() == -1, "a taken mark stays taken")
	a.link.ready_at(-1)
	_run(net, [host, a, b], 5, _idle)
	_check(host.link.marks == [-1, -1] and b.link.marks == [-1, -1], "stepping back frees it")
	a.link.ready_at(1)
	_run(net, [host, a, b], 3, _idle)
	host.link.ready_at(0)
	_check(host.started == 1 and host.link.duelists == [0, 1], "a player on each mark starts the duel, P1 on the left mark")
	_run(net, [host, a, b], 5, _idle)
	_check(a.started == 1 and b.started == 1 and b.link.duelists == [0, 1], "all three are told")
	_check(host.duel != null and host.duel.side == 0 and a.duel != null and a.duel.side == 1 and b.duel == null,
		"only the two play, one on each side")
	_check(host.link.marks == [-1, -1] and host.link.dueling(), "the marks are free while the duel goes on")
	b.link.ready_at(0)
	_run(net, [host, a, b], 5, _idle)
	_check(b.link.my_mark() == -1, "nobody can step up during a duel")
	var late := _player(net, "Late")
	_join(late)
	_duelist(late)
	_run(net, [host, a, b, late], 5, _idle)
	_check(late.link.duelists == [0, 1], "someone who comes in during the duel is told of it")
	var other := _player(net, "Solo")
	_check(other.link.duelists.is_empty() if other.link else true, "no duel before a room")


func test_a_duel_is_fought_through_the_host() -> void:
	var net := Net.new()
	net.latency = 2
	net.loss = 10
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	var b := _player(net, "Bo")
	var c := _player(net, "Cy")
	_host(host)
	_join(a)
	_join(b)
	_join(c)
	var players := [host, a, b, c]
	for p in players:
		_duelist(p)
	_run(net, players, 5, _idle)
	# Ann takes the left mark and attacks; Bo (a guest too) stands on the right one.
	a.link.ready_at(0)
	_run(net, players, 5, _idle)
	b.link.ready_at(1)
	_run(net, players, 5, _idle)
	_check(a.duel != null and b.duel != null and host.duel == null, "two guests duel, the host watches")
	_run_duels(net, players, 9000, _attacker)
	_check(a.results == [1] and b.results == [1] and host.results == [1], "everybody hears that Ann won (%s %s %s)" % [a.results, b.results, host.results])
	_check(not host.link.dueling() and a.duel == null and b.duel == null, "and the duel is over")
	_check(host.watched_wins == [2, 0] and c.watched_wins == [2, 0],
		"the host and a guest, in the stands, saw the same duel (wins %s %s)" % [host.watched_wins, c.watched_wins])
	_check(a.link.my_mark() == -1, "the marks are free again")
	# The host can duel too.
	a.link.ready_at(0)
	host.link.ready_at(1)
	_run(net, players, 10, _idle)
	_check(host.duel != null and a.duel != null and host.duel.side == 1, "a second duel can follow, the host on the right")
	_run_duels(net, players, 9000, _attacker)
	_check(a.results == [1, 1] and host.results == [1, 1] and b.results == [1, 1], "and ends for all the same way")


func test_a_duelist_who_leaves_loses() -> void:
	var net := Net.new()
	var host := _player(net, "Hana")
	var a := _player(net, "Ann")
	var b := _player(net, "Bo")
	_host(host)
	_join(a)
	_join(b)
	var players := [host, a, b]
	for p in players:
		_duelist(p)
	_run(net, players, 5, _idle)
	a.link.ready_at(0)
	b.link.ready_at(1)
	_run(net, players, 20, _idle)
	_check(a.duel != null and b.duel != null, "the duel starts")
	a.link.close()
	_run(net, [host, b], 10, _idle)
	_check(host.results == [2] and b.results == [2], "the one who stayed is the winner")
	_check(not host.link.dueling(), "and the host is free for another duel")
	# Someone who is only ready on a mark is let off it when they leave.
	var c := _player(net, "Cy")
	_join(c)
	_duelist(c)
	_run(net, [host, b, c], 5, _idle)
	c.link.ready_at(0)
	_run(net, [host, b, c], 5, _idle)
	_check(host.link.marks[0] == c.link.my_id, "Cy stands ready")
	c.link.close()
	_run(net, [host, b], 5, _idle)
	_check(host.link.marks == [-1, -1] and b.link.marks == [-1, -1], "and leaving frees the mark")


## Two players standing on one spot don't push each other (or slide away).
func test_replicas_are_not_pushed() -> void:
	var sim := CombatSim.new(CONFIG, 1)
	var theirs: FighterStats = BASE.duplicate()
	theirs.replica = true
	sim.add_fighter(BASE.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(theirs, Vector2i(0, 0), 4)
	for k in 30:
		sim.step([null, null] as Array[SimInput])
	_check(sim.fighters[0].pos == Vector2i(0, 0) and sim.fighters[1].pos == Vector2i(0, 0), "a replica on the same spot pushes nobody")


## A replica that is some way behind is moved onto its player, not thrown there.
func test_a_skip_ahead_is_eased() -> void:
	var f := FighterState.new(BASE.duplicate())
	f.pos = Vector2i.ZERO
	OnlineWorld.ease_onto(f, {"pos": Vector2i(8000, 0), "facing": 0, "snap": false})
	_check(f.pos.x == 4000, "a skip of 80 px is eased, half the way")
	OnlineWorld.ease_onto(f, {"pos": Vector2i(200000, 0), "facing": 0, "snap": false})
	_check(f.pos.x == 200000, "a far one still jumps")


## Two messages with one letter: the second is never read (the Duel Pit challenge once took "c", the join
## called off, and a party stalled on a join that never arrived).
func test_every_message_to_a_guest_has_a_letter_of_its_own() -> void:
	var source: String = (load("res://scripts/net/world_link.gd") as GDScript).source_code
	var body := source.substr(source.find("func _guest_gets("))
	body = body.substr(0, body.find("\nfunc ", 5))
	var seen := {}
	var twice: Array[String] = []
	for line in body.split("\n"):
		if line.begins_with("\t\t\"") and line.strip_edges().ends_with(":"):
			var label := line.strip_edges()
			if seen.has(label):
				twice.append(label)
			seen[label] = true
	_check(seen.size() > 10, "the guest's message labels were found (%d)" % seen.size())
	_check(twice.is_empty(), "no letter is used twice: %s" % [twice])
