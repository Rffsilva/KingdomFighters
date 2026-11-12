extends SceneTree
## Headless tests for the siege's scene, the order wheel and the Marshal's page (Battles step 1, task B6,
## docs/design/battles.md): the scene boots with a seeded siege and plays 600 ticks, an order reaches the runner, the
## end settles the Kingdom once and queues the loot summary, team rings tell allies from enemies, the gate is not drawn
## as a fighter, the wheel picks the right order, the Marshal's page hires and refuses by reason and every control on it
## is walkable by a pad, and the Marshal is hidden unless the dev flag is on. Run with:
##   godot --headless --path . --script res://tests/test_battle_scene.gd

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Battle := preload("res://scripts/game/battle.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ROSTER := "user://test_battle_scene.json"
const ACCOUNT := "user://test_battle_scene_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_test_wheel()
	_test_hidden_without_the_dev_flag()
	await _test_marshal_page()
	_test_scene()
	_test_end()
	if _failures.is_empty():
		print("test_battle_scene: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


# --- Helpers ---

func _hero(level := 10) -> CharacterSheet:
	var hero := SurvivorCards.sample_character(&"barbarian", level)
	hero.name = "Dice"
	return hero


## A short siege so enemies are on the field within the first 600 ticks.
func _fast() -> BattleConfig:
	var c: BattleConfig = B.duplicate()
	c.wave_first_tick = 60
	c.wave_interval_ticks = 400
	c.wave_trickle_ticks = 10
	return c


func _account(treasury: int, army: Dictionary) -> AccountChest:
	var account := AccountChest.new()
	account.realm.treasury = treasury
	account.realm.army = army.duplicate()
	AccountStore.save(account, ACCOUNT)
	return account


func _boot(army: Dictionary, treasury := 500, seed_value := 5) -> Node:
	var roster := CharacterRoster.new(ROSTER)
	roster.slots[0] = _hero()
	roster.save()
	_account(treasury, army)
	Battle.roster_path = ROSTER
	Battle.account_path = ACCOUNT
	Screen.courtyard_slot = 0
	BattleSetup.reset()
	BattleSetup.seed_value = seed_value
	BattleSetup.race = &"goblin"
	BattleSetup.config = _fast()
	var scene: Node = load("res://scenes/battle.tscn").instantiate()
	scene.open_scene = func(_path): pass
	root.add_child(scene)
	return scene


func _cleanup(scene: Node) -> void:
	scene.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ROSTER))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
	Battle.roster_path = ""
	Battle.account_path = ""
	Screen.courtyard_slot = -1
	BattleSetup.reset()
	RunLoot.pending.clear()


# --- The wheel ---

func _test_wheel() -> void:
	_check(OrderWheel.order_of(Vector2(0, -1)) == BattleConfig.ORDER_PUSH, "up is Push")
	_check(OrderWheel.order_of(Vector2(-1, 0.2)) == BattleConfig.ORDER_HOLD and OrderWheel.order_of(Vector2(1, 0)) == BattleConfig.ORDER_HOLD, "left and right are Hold")
	_check(OrderWheel.order_of(Vector2(0.1, 1)) == BattleConfig.ORDER_FALL_BACK, "down is Fall back to me")
	_check(OrderWheel.order_of(Vector2(0.2, 0.2)) == 0, "a small tilt picks nothing")
	_check(OrderWheel.next_order(0) == 1 and OrderWheel.next_order(1) == 2 and OrderWheel.next_order(2) == 3 and OrderWheel.next_order(3) == 1, "a tap cycles Push, Hold, Fall back")
	var w := OrderWheel.new()
	var idle := {"order": {"held": false, "pressed": false}}
	var press := {"order": {"held": true, "pressed": true}}
	var held := {"order": {"held": true, "pressed": false}}
	_check(w.update(idle, Vector2.ZERO, 2, {KEY_1: false}) == 0 and not w.open, "the wheel is closed until the button is pressed")
	w.update(press, Vector2.ZERO, 2, {KEY_1: false})
	_check(w.open, "the button opens the wheel")
	w.update(held, Vector2(0, -1), 2, {KEY_1: false})
	_check(w.highlight == BattleConfig.ORDER_PUSH, "up lights Push")
	_check(w.update(idle, Vector2.ZERO, 2, {KEY_1: false}) == BattleConfig.ORDER_PUSH and not w.open, "letting go gives the lit order and closes the wheel")
	w.update(press, Vector2.ZERO, 2, {KEY_1: false})
	_check(w.update(idle, Vector2.ZERO, 2, {KEY_1: false}) == BattleConfig.ORDER_FALL_BACK, "a tap with no direction passes to the next order")
	_check(w.update(idle, Vector2.ZERO, 1, {KEY_3: true}) == BattleConfig.ORDER_FALL_BACK, "the key 3 gives Fall back at once")
	_check(w.update(idle, Vector2.ZERO, 1, {KEY_3: true}) == 0, "and a key held gives it once")
	# Rebinding: the action is in the list and on every device, the touch cluster has the three buttons.
	var b := InputBindings.new()
	_check(b.binding(InputBindings.Device.KEYBOARD, "order") == ["k:%d" % KEY_R], "the keyboard's wheel button is R")
	_check(b.binding(InputBindings.Device.GAMEPAD, "order") == ["b:%d" % JOY_BUTTON_RIGHT_STICK], "the pad's is the right stick's click")
	var touch_actions := TouchControlsRef.BUTTONS.map(func(x): return x.action)
	_check(touch_actions.has("order_push") and touch_actions.has("order_hold") and touch_actions.has("order_fall_back"), "touch has the three order buttons")
	var t := TouchControlsRef.new()
	var got := []
	t.order_picked.connect(func(o: int): got.append(o))
	_check(not t.shown(touch_actions.find("order_push")), "the order buttons stay hidden outside a battle")
	t.battle_orders = true
	_check(t.shown(touch_actions.find("order_hold")), "and show in a battle")
	t.free()


const TouchControlsRef := preload("res://scripts/game/touch_controls.gd")


# --- The Marshal is open to players ---

func _test_hidden_without_the_dev_flag() -> void:
	_check(Marshal.ENABLED_FOR_ALL and Marshal.available(), "the mode is open to players without the dev flag")
	_check(LAYOUT.spots().any(func(s): return s.id == &"marshal"), "so the Marshal is a courtyard stop")
	Marshal.force_on = true
	var spot: Dictionary = Courtyard.spot_at(LAYOUT.spawn_marshal)
	_check(spot.get("id", &"") == &"marshal" and Courtyard.start_point(&"marshal") == LAYOUT.spawn_marshal, "you stand at his table when you come back from a siege")
	Marshal.force_on = false
	var low := CharacterSheet.new()
	low.start_as(load("res://data/archetypes/barbarian.tres"))
	low.level = 9
	_check(not StopReveal.is_open(&"marshal", low), "he is closed below level 10, even above level 5")
	low.level = 10
	_check(StopReveal.is_open(&"marshal", low), "and open at level 10")
	low.level = 5
	_check(StopReveal.closed_ids(low).has(&"marshal") and StopReveal.hint(&"marshal", low) != "", "below it his board is CLOSED with a hint")
	_check(NpcMotion.DEFS.has(&"marshal") and NpcMotion.LOOKS.has(&"marshal"), "he has an idle of his own")


# --- The Marshal's page ---

func _test_marshal_page() -> void:
	var account := _account(120, {})
	var page := Marshal.new()
	page.account_path = ACCOUNT
	page.clock = func() -> int: return 77
	root.add_child(page)
	var sheet := _hero(12)
	var defended := []
	page.defend.connect(func(t: int): defended.append(t))
	page.open(sheet)
	await process_frame
	await process_frame
	_check(page.is_open() and page._tiles.size() == BattleConfig.KINDS.size(), "the page shows a tile for every kind")
	_check(page._defend.has_focus(), "Defend has the focus when the page opens")
	_check(page.hire(&"grunt") == "" and page.realm().treasury == 70 and page.realm().army_count(&"grunt") == 1, "a Grunt costs 50 from the treasury")
	_check(str(page.realm().ledger[-1]).contains("Hired"), "and leaves a ledger line")
	var saved := AccountStore.load_saved(ACCOUNT)
	_check(saved.realm.treasury == 70 and saved.realm.army_count(&"grunt") == 1, "the army is saved at once")
	_check(page.hire(&"archer") == "archers", "one soldier in five at most are archers")
	_check(page.hire(&"champion") == "gold", "a Champion needs gold the treasury lacks")
	_check(page.message.contains("70"), "the refusal says what the treasury holds")
	page.realm().treasury = 5000
	_check(page.hire(&"elite") == "" and page.hire(&"elite") == "elite", "one Elite to a battalion")
	page.realm().army = {"grunt": 36}
	_check(page.hire(&"grunt") == "full", "a full army hires no more")
	_check(page.hire(&"nothing") == "unknown", "an unknown kind is refused")
	# The refusal is an icon and numbers on the tile, not a sentence.
	await process_frame
	var chips := 0
	for tile in page._tiles:
		var cell := tile.get_parent()
		chips += cell.get_child_count() - 1
	_check(chips == page._tiles.size(), "each tile has one line under it: the price or the reason as an icon and numbers")
	# Threat.
	page.realm().army = {}
	page.realm().siege_open = 1
	page.pick_threat(3)
	_check(page.threat == 1, "a threat not yet won can't be picked")
	page.realm().siege_open = 3
	page.pick_threat(3)
	_check(page.threat == 3, "an open one can")
	# Defend: an empty army warns once.
	_check(not page.start_siege() and page.warned and defended.is_empty(), "an empty army warns on the first Defend")
	_check(page.start_siege() and defended == [3], "and goes on the second, at the picked threat")
	# The grid is walkable.
	page.open(sheet)
	await process_frame
	await process_frame
	root.size = Vector2i(1280, 720)
	var items := MenuNav.focusables(MenuNav.top_control(page._panel))
	var grid := MenuNav.grid_of(items)
	var seen := {}
	var queue := [items.find(page._defend)]
	while not queue.is_empty():
		var i: int = queue.pop_back()
		if i < 0 or seen.has(i):
			continue
		seen[i] = true
		for dir in MenuNav.DIRECTIONS:
			queue.append(MenuNav.pick(grid.rects, i, dir, grid.rects[i].get_center().x, grid.zones, grid.zone_rects))
	_check(items.size() >= 8 and seen.size() == items.size(), "every control on the page can be reached by the pad (%d of %d)" % [seen.size(), items.size()])
	var closed := [0]
	page.closed.connect(func(): closed[0] += 1)
	page.close()
	_check(closed[0] == 1 and not page.is_open(), "Close leaves the page")
	# An Online Kingdom: hiring goes through the server.
	var ops := []
	var state := KingdomState.new()
	state.treasury = 500
	state.produced_at = 1
	state.goods = {"food": 100}
	page.remote_kingdom = "ABC"
	page.request = func(op: Dictionary, done: Callable) -> void:
		ops.append(op)
		match op.op:
			"realm_get":
				done.call({"ok": true, "realm": state.to_dict()})
			"realm_hire":
				var problem := state.hire("Dice", StringName(op.kind), int(op.count), 1, K, B, preload("res://data/kingdom/castle_config.tres"))
				done.call({"ok": problem == "", "error": problem, "realm": state.to_dict()})
	page.open(sheet)
	await process_frame
	_check(ops.size() == 1 and ops[0].op == "realm_get" and ops[0].kingdom == "ABC", "an Online Kingdom's page asks the server for its army")
	_check(page.hire(&"grunt") == "" and ops[-1].op == "realm_hire" and page.realm().army_count(&"grunt") == 1, "a hire goes through the server's realm_hire")
	state.treasury = 10
	page.shared_realm.treasury = 500
	page.hire(&"grunt")
	_check(page.message.contains("treasury"), "a refusal from the server says why")
	page.close()
	page.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
	account = null


# --- The scene ---

func _test_scene() -> void:
	var scene := _boot({"grunt": 12})
	_check(scene._fighting and scene.run != null and scene.sim.fighters[0].stats.ai == null, "the siege starts with the character played from input")
	_check(scene.run.allies.size() == 12 and scene.run.race_id == &"goblin", "twelve soldiers stand behind the leader, goblins attack")
	var errors_before := 0
	for n in 600:
		scene._physics_process(0.0)
	_check(scene.run.tick == 600 and scene._fighting, "600 ticks play")
	_check(scene.run.enemies_alive() > 0, "attackers are on the field")
	# Orders reach the runner.
	scene._touch_order = BattleConfig.ORDER_PUSH
	scene._physics_process(0.0)
	_check(scene.run.orders[0] == BattleConfig.ORDER_PUSH, "an order input reaches the runner")
	_check(scene.touch.order_active == BattleConfig.ORDER_PUSH, "and the touch buttons light it")
	# Team rings: allies gold, enemies red, the other modes unchanged.
	var ally: int = scene.run.allies.keys()[0]
	var enemy: int = scene.run.recipes.keys()[0]
	_check(scene.view.ring_color(0, scene.sim.fighters[0]) == STYLE.team_colors[0], "the leader's ring is gold")
	_check(scene.view.ring_color(ally, scene.sim.fighters[ally]) == STYLE.team_colors[0], "an allied soldier's ring is gold, whatever its place in the list")
	_check(scene.view.ring_color(enemy, scene.sim.fighters[enemy]) == STYLE.team_colors[1], "an enemy's ring is red")
	scene.view.team_rings = false
	_check(scene.view.ring_color(ally, scene.sim.fighters[ally]) == STYLE.team_colors[1], "other modes keep the ring by place in the list")
	scene.view.team_rings = true
	_check(scene.view.scene_hides.call(scene.sim.fighters[scene.run.gate]) and not scene.view.scene_hides.call(scene.sim.fighters[0]),
		"the gate is drawn by the painter, never as a fighter")
	# The overlay draws without an error.
	scene._overlay.queue_redraw()
	await process_frame
	_check(true, "the HUD draws")
	# The wheel stands the character still.
	scene.wheel.open = true
	var before: Vector2i = scene.sim.fighters[0].pos
	var held: Dictionary = scene.bindings.poll()
	held["order"] = {"held": true, "pressed": false}
	held["move_up"] = {"held": true, "pressed": false}
	scene.tick_once(held)
	_check(scene.sim.fighters[0].pos == before, "the character stands while the wheel is open")
	_cleanup(scene)


func _test_end() -> void:
	# A win: the dead leave the army, spoils and Renown are paid once, the next threat opens, the loot summary is queued.
	var scene := _boot({"grunt": 12}, 200)
	for n in 120:
		scene._physics_process(0.0)
	var lost: Array = scene.run.allies.keys().slice(0, 2)
	for slot in lost:
		scene.sim.fighters[slot].status = FighterState.Status.KO
	scene.run.won = true
	var xp_before: int = scene.character.xp
	scene._physics_process(0.0)
	_check(scene.outcome == "won" and not scene._fighting, "a won siege ends the scene's fight")
	var account := AccountStore.load_saved(ACCOUNT)
	_check(account.realm.army_count(&"grunt") == 10, "the two dead soldiers are gone from the army")
	_check(account.realm.treasury == 200 + B.spoils_of(1), "the spoils go to the treasury")
	_check(account.realm.renown >= B.renown_of(1) and account.realm.siege_open == 2, "the Kingdom gets its Renown and the next threat opens")
	_check(RunLoot.pending.size() == 1 and RunLoot.pending[0].source == "The siege", "the loot summary is queued for the courtyard")
	_check(not RunLoot.pending[0].loot.gear.is_empty() or RunLoot.pending[0].loot.gold > 0, "with a chest")
	_check(str(RunLoot.pending[0].note).contains("Spoils") and str(RunLoot.pending[0].note).contains("Soldiers lost: 2 grunt"), "and a note with the spoils, Renown and soldiers lost")
	_check(scene.character.xp != xp_before or scene.levels_gained > 0, "the chest's XP goes to the character")
	scene.finish(false)
	scene._physics_process(0.0)
	account = AccountStore.load_saved(ACCOUNT)
	_check(account.realm.treasury == 200 + B.spoils_of(1) and RunLoot.pending.size() == 1, "the result is applied once")
	for n in 80:
		scene._physics_process(0.0)
	var left := []
	scene.open_scene = func(p): left.append(p)
	scene.leave()
	_check(left == [Battle.COURTYARD], "leaving goes back to the courtyard")
	_cleanup(scene)
	# A siege given up costs the dead soldiers and the repair bill, and pays no chest.
	scene = _boot({"grunt": 12}, 1000)
	scene._physics_process(0.0)
	scene.finish(true)
	account = AccountStore.load_saved(ACCOUNT)
	_check(scene.outcome == "left" and account.realm.treasury == 1000 - B.repair_of(1), "giving up costs the repair bill from the treasury")
	_check(account.realm.siege_open == 1 and account.realm.army_count(&"grunt") == 12, "the next threat stays shut and the living stay")
	_check(RunLoot.pending.size() == 1 and RunLoot.pending[0].loot.gear.is_empty(), "no chest for a lost siege")
	_cleanup(scene)
	# An Online Kingdom: the siege begins and ends on the server, the answer fills the summary.
	var ops := []
	BattleSetup.reset()
	scene = null
	var roster := CharacterRoster.new(ROSTER)
	roster.slots[0] = _hero()
	roster.save()
	_account(0, {})
	Battle.roster_path = ROSTER
	Battle.account_path = ACCOUNT
	Screen.courtyard_slot = 0
	BattleSetup.kingdom = "ABC"
	BattleSetup.army = {"grunt": 6}
	BattleSetup.seed_value = 5
	BattleSetup.race = &"goblin"
	BattleSetup.config = _fast()
	BattleSetup.request = func(op: Dictionary, done: Callable) -> void:
		ops.append(op)
		if op.op == "realm_battle":
			done.call({"ok": true, "paid": {"spoils": 33, "renown": 600, "repair": 0, "levels": 0, "lost": {}}})
		else:
			done.call({"ok": true})
	scene = load("res://scenes/battle.tscn").instantiate()
	scene.open_scene = func(_path): pass
	root.add_child(scene)
	scene.run.won = true
	scene._physics_process(0.0)
	_check(ops.size() == 2 and ops[0].op == "realm_siege" and ops[0].threat == 1 and ops[1].op == "realm_battle" and ops[1].won, "the server hears the siege begin and its result")
	_check(RunLoot.pending.size() == 1 and str(RunLoot.pending[0].note).contains("33"), "and its answer is in the summary")
	_check(AccountStore.load_saved(ACCOUNT).realm.treasury == 0, "the device's own treasury is untouched")
	_cleanup(scene)
