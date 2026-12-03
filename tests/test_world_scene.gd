extends SceneTree
## Headless tests for the Open World scene (world.gd) and the gate that opens it: the outing starts with the picked
## character at the outpost, a long walk plays without errors, a camp woken and cleared gives a chest the scene
## pays into the Armory at once, a fall stands the character up at the outpost with the unopened chest lost,
## leaving banks XP and gold and queues the loot summary, the view-only life stays within its cap and does
## not touch the sim, and the courtyard's gate starts the outing for a character who has earned it. Run with:
##   godot --headless --path . --script res://tests/test_world_scene.gd

const WorldScene := preload("res://scripts/game/world.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const TEST_SAVE := "user://test_world.json"
const TEST_ACCOUNT := "user://test_world_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_scene()
	_alive_layer()
	_god()
	_crypt()
	_gate()
	_desk()
	if _failures.is_empty():
		print("test_world_scene: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## The Quartermaster and the bounty board are windows with a Close (to-do sweep 2026-11-12): Interact opens them,
## every job has a picture, the character stands while one is open, walking away or Close leaves it.
func _desk() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var hero := SurvivorCards.sample_character(&"barbarian", 3)
	roster.slots[0] = hero
	roster.save()
	WorldScene.roster_path = TEST_SAVE
	WorldScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	WorldRun.current = WorldRun.go(hero)
	var scene: Node = load("res://scenes/world.tscn").instantiate()
	scene.open_scene = func(_path): pass
	root.add_child(scene)
	_check(scene.sim != null, "the outing for the desk starts")
	if scene.sim == null:
		scene.queue_free()
		return
	scene.sim.fighters[0].pos = scene.map.board * CombatSim.UNITS_PER_PX
	scene._use()
	_check(scene.desk.is_open() and scene.desk.kind == WorldDesk.Kind.BOARD, "Interact at the board opens its window")
	_check(scene.desk.marks.size() == scene.runner.bounties.size() and scene.desk.marks.size() > 0, "a row per job")
	for m in scene.desk.marks:
		_check(m.texture != null, "every job has a picture")
	_check(scene.desk._close.visible and scene.desk._close.text.begins_with("Close"), "the board has a Close")
	var tick: int = scene.sim.tick
	scene._physics_process(0.0)
	_check(scene.sim.tick == tick, "the character stands while the board is open")
	scene.desk._close.pressed.emit()
	_check(not scene.desk.is_open(), "Close leaves the board")
	scene.sim.fighters[0].pos = scene.map.quartermaster * CombatSim.UNITS_PER_PX
	scene._use()
	_check(scene.desk.is_open() and scene.desk.kind == WorldDesk.Kind.QUARTERMASTER, "the Quartermaster opens his window")
	_check(scene.desk._action.disabled, "unhurt: nothing to restock")
	scene.sim.fighters[0].pos = scene.map.spawn * CombatSim.UNITS_PER_PX + Vector2i(4000, 4000) * CombatSim.UNITS_PER_PX
	scene._physics_process(0.0)
	_check(not scene.desk.is_open(), "walking away closes it")
	scene.queue_free()


func _scene() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var hero := SurvivorCards.sample_character(&"barbarian", 3)
	roster.slots[0] = hero
	roster.save()
	WorldScene.roster_path = TEST_SAVE
	WorldScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	WorldRun.current = WorldRun.go(hero)
	var scene: Node = load("res://scenes/world.tscn").instantiate()
	var opened := []
	scene.open_scene = func(path): opened.append(path)
	root.add_child(scene)
	_check(scene.sim != null and scene.map.camps.size() >= 12, "the outing starts with its map")
	_check(WorldRun.current == null, "the outing is taken from the gate")
	var spawn: Vector2i = scene.map.spawn
	_check(scene.sim.fighters[0].pos / CombatSim.UNITS_PER_PX == spawn, "the character stands at the outpost")
	for n in 120:
		scene._physics_process(0.0)
	_edge_of_the_land(scene)
	scene.sim.fighters[0].pos = spawn * CombatSim.UNITS_PER_PX
	# Wake and clear camp 0, then open its chest.
	var runner: WorldRunner = scene.runner
	var camp: Dictionary = scene.map.camps[0]
	scene.sim.fighters[0].pos = (camp.center + Vector2i(0, 1300)) * CombatSim.UNITS_PER_PX
	for n in 40:
		scene._physics_process(0.0)
	_check(runner.camps[0].state == WorldRunner.Camp.SPAWNED, "walking near spawns the camp")
	for s in runner.camps[0].slots:
		scene.sim.fighters[s].health_milli = 0
		scene.sim.fighters[s].status = FighterState.Status.KO
	for n in 5:
		scene._physics_process(0.0)
	_check(runner.camps[0].chest == WorldRunner.Chest.READY, "the cleared camp's chest is ready")
	scene.sim.fighters[0].pos = camp.chest * CombatSim.UNITS_PER_PX
	scene._physics_process(0.0)
	_check(scene._prompt == "open the chest", "the chest offers to be opened")
	var gold_before: int = scene.account.gold
	var pieces_before: int = scene.account.pieces.size()
	scene._open_chest(0)
	_check(runner.camps[0].chest == WorldRunner.Chest.OPENED, "the chest opens")
	_check(scene.account.gold > gold_before or scene.account.pieces.size() > pieces_before, "its loot is paid into the account at once")
	_check(scene.loot_total.gold > 0, "and remembered for the summary")
	# Camp 1 cleared but its chest left: a fall loses it.
	scene.sim.fighters[0].pos = (scene.map.camps[1].center + Vector2i(0, 1300)) * CombatSim.UNITS_PER_PX
	for n in 40:
		scene._physics_process(0.0)
	for s in runner.camps[1].slots:
		scene.sim.fighters[s].health_milli = 0
		scene.sim.fighters[s].status = FighterState.Status.KO
	for n in 5:
		scene._physics_process(0.0)
	scene.sim.fighters[0].status = FighterState.Status.KO
	for n in WorldScene.FALL_TICKS + 20:
		scene._physics_process(0.0)
	_check(runner.camps[1].chest == WorldRunner.Chest.LOST, "a fall loses the unopened chest")
	_check(scene.sim.fighters[0].status != FighterState.Status.KO and not runner.failed, "and the character stands up")
	_check(scene.sim.fighters[0].pos / CombatSim.UNITS_PER_PX == spawn + Vector2i.ZERO or
		(scene.sim.fighters[0].pos / CombatSim.UNITS_PER_PX - spawn).length() < 400.0, "at the outpost")
	# Leave: XP and the coins are banked, the summary queued.
	scene.sim.gold = 37
	runner.xp = 400
	scene.finish("left")
	_check(scene.outcome == "left", "leaving ends the outing")
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	var after: CharacterSheet = saved.slots[0]
	_check(after.level > hero.level or after.xp > hero.xp, "the outing's XP goes to the character")
	_check(int(after.quest_flags.get("world_outings", 0)) == 1, "the outing is counted")
	_check(RunLoot.pending.size() == 1 and RunLoot.pending[0].source == "The Open World", "the loot summary is queued for the courtyard")
	_check(opened.has(WorldScene.COURTYARD), "leaving goes back to the courtyard")
	_check(WorldScene.CourtyardScene.arrive_at == &"open_world", "at the Open World gate")
	WorldScene.CourtyardScene.arrive_at = &""
	RunLoot.pending.clear()
	scene.queue_free()
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	WorldScene.roster_path = ""
	WorldScene.account_path = ""
	Screen.courtyard_slot = -1


## Ricardo, 2026-11-13: "you can walk outside the map" and "monsters can hide behind the minimap". At every
## corner of the land the character stays on it, the camera looks far enough past the edge that the character
## stands clear of the bars, the minimap and the Skill bar, and the minimap fades while a fighter is under it.
func _edge_of_the_land(scene: Node) -> void:
	var half: int = scene.map.half_px
	var me: FighterState = scene.sim.fighters[0]
	var clear := Rect2(Vector2(270, 150), Vector2(1280 - 270 - 215, 720 - 150 - 100))
	for corner in [Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		me.pos = corner * (half + 500) * CombatSim.UNITS_PER_PX
		scene.sim._clamp_to_arena(me)
		var px := Vector2(me.pos) / CombatSim.UNITS_PER_PX
		_check(absf(px.x) <= half + 40 and absf(px.y) <= half + 40, "the character is kept on the land at corner %s (%s)" % [corner, px])
		scene.view.center_on(me.pos, 1.0)
		var at: Vector2 = scene.view.window_pos(me.pos)
		_check(clear.has_point(at), "at corner %s the character stands clear of the HUD (%s)" % [corner, at])
	var box := Rect2(WorldScene.MAP_AT, Vector2(WorldScene.MAP_SIZE, WorldScene.MAP_SIZE))
	_check(scene.view.hud_alpha(box) == 1.0, "the minimap is solid with nobody under it")
	var under: Vector2 = scene.view.window_pos(me.pos)
	_check(scene.view.hud_alpha(Rect2(under - Vector2(40, 80), Vector2(80, 60))) == scene.view.HUD_FADED,
		"a panel fades while a fighter stands under it")
	var health := me.health_milli
	me.health_milli = 0
	_check(scene.view.hud_alpha(Rect2(under - Vector2(40, 80), Vector2(80, 60))) == 1.0, "a fallen fighter does not fade it")
	me.health_milli = health
	# The ground is painted out to the land's edge, whatever the cell size.
	_check(ceili(float(half) / WorldScene.Painter.CELL) * WorldScene.Painter.CELL >= half, "the painted ground reaches the land's edge")


## The Hoard Gate and the god's arena: barred until the four braziers burn, then it starts the god's outing; the arena
## scene plays, a boss beaten is remembered on the character, a lost fight leaves the arena.
func _god() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var hero := SurvivorCards.sample_character(&"barbarian", 4)
	roster.slots[0] = hero
	roster.save()
	WorldScene.roster_path = TEST_SAVE
	WorldScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	WorldRun.current = WorldRun.go(hero)
	var scene: Node = load("res://scenes/world.tscn").instantiate()
	var opened := []
	scene.open_scene = func(path): opened.append(path)
	root.add_child(scene)
	scene.sim.fighters[0].pos = scene.map.hoard_gate * CombatSim.UNITS_PER_PX
	scene._physics_process(0.0)
	_check(scene._prompt == "look at the Hoard Gate", "the barred gate is only looked at")
	scene._use()
	_check(opened.is_empty() and WorldRun.current == null, "a barred gate does not open")
	scene.runner.beaten.append_array([&"snaggle", &"fenwick", &"gutrot", &"mazka"])
	scene._physics_process(0.0)
	_check(scene._prompt == "enter the Hoard Gate", "four braziers: the gate can be entered")
	scene._boss_beaten(&"gutrot")
	_check(int(scene.character.quest_flags.get("world_boss_gutrot", 0)) == 1, "a beaten boss is kept on the character")
	scene._use()
	_check(opened == [WorldRun.SCENE] and WorldRun.current != null and WorldRun.current.region.god != null,
		"the gate starts the god's outing")
	scene.queue_free()
	# The arena itself.
	var arena: Node = load("res://scenes/world.tscn").instantiate()
	arena.open_scene = func(path): opened.append(path)
	root.add_child(arena)
	arena._physics_process(0.0)
	_check(arena.map.arena and arena.runner.god_fight() != null, "the arena scene holds the god's fight")
	for n in 300:
		arena._physics_process(0.0)
	_check(arena.outcome == "", "the fight plays without errors")
	# The camera looks from the player toward the god, from further back, so the whole god is on screen.
	var focus: Vector2i = arena.camera_focus()
	var hero_at: Vector2i = arena.sim.fighters[0].pos
	_check(arena.view.zoom < 1.0, "a god's arena is seen from further back")
	_check(focus != hero_at and Vector2(focus - hero_at).length() <= arena.GOD_LOOK_MAX * CombatSim.UNITS_PER_PX + 1.0,
		"the camera looks toward the god, no further than its limit")
	var fight: SkrabbaFight = arena.runner.god_fight()
	fight.retries_left = 0
	arena.runner.xp = 100
	arena.sim.fighters[0].health_milli = 0
	arena.sim.fighters[0].status = FighterState.Status.KO
	for n in 10:
		arena._physics_process(0.0)
	_check(arena.outcome == "failed", "a lost fight leaves the arena")
	_check(not RunLoot.pending.is_empty(), "with a summary for the courtyard")
	RunLoot.pending.clear()
	WorldScene.CourtyardScene.arrive_at = &""
	arena.queue_free()
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	WorldScene.roster_path = ""
	WorldScene.account_path = ""
	Screen.courtyard_slot = -1
	WorldRun.current = null


## The life layer: capped, deterministic from the seed, and it never writes the sim.
func _alive_layer() -> void:
	var region: WorldRegion = load("res://data/world/regions/scrapmoor.tres")
	var map := WorldGenerator.generate(region, 21, 1, 3)
	var a := WorldAlive.new(map)
	var b := WorldAlive.new(map)
	_check(a.things.size() > 40 and a.things.size() == b.things.size(), "the moor is full of life, the same for one seed")
	var kinds := {}
	for t in a.things:
		kinds[t.kind] = true
	for k in [&"frog", &"fly", &"rat", &"goblin", &"pig"]:
		_check(kinds.has(k), "there are %s" % k)
	var most := 0
	for step in 300:
		var at := Vector2(map.outpost) + Vector2(step * 8.0, -step * 4.0)
		a.update(at, step)
		most = maxi(most, a._active.size())
	_check(most <= WorldAlive.CAP, "at most %d things at once (%d)" % [WorldAlive.CAP, most])
	var small := WorldAlive.new(map, true)
	small.update(Vector2(map.outpost), 1)
	_check(small._active.size() <= WorldAlive.CAP_REDUCED, "Reduced effects keeps fewer")
	# A civilian by the outpost runs for its tent when the player comes close, and comes back.
	var c := WorldAlive.new(map)
	var kid := {}
	for t in c.things:
		if t.kind == &"goblin" and t.get("kid", false):
			kid = t
			break
	c.update(kid.pos + Vector2(100, 0), 10)
	_check(kid.state == &"flee", "a civilian flees from a player who comes close")
	for i in 400:
		c.update(kid.pos + Vector2(100, 0), 11 + i)
		if kid.state == &"hidden":
			break
	_check(kid.state == &"hidden", "and hides in its tent")
	for i in WorldAlive.BACK_TICKS + 400:
		c.update(kid.home + Vector2(800, 0), 500 + i)
	_check(kid.state == &"idle", "then comes back once the player is far off")


## The gate: shut to a new character until the first loot or level 3, then it starts the outing.
func _gate() -> void:
	var fresh := CharacterSheet.new()
	_check(not StopReveal.is_open(&"open_world", fresh), "the road is closed to a new character")
	fresh.level = 3
	_check(StopReveal.is_open(&"open_world", fresh), "and opens at level 3")
	var run := WorldRun.go(fresh)
	_check(run.region.id == &"scrapmoor" and run.monster_level == 3, "Go picks the Scrapmoor at the character's level")
	fresh.level = 8
	_check(WorldRun.go(fresh).region.id == &"barrowfields" and WorldRun.go(fresh).monster_level == 8, "the monsters' level stays in the region's band")
	fresh.level = 15
	_check(WorldRun.go(fresh).monster_level == WorldRun.zone_for(fresh.level).levels.y, "the monsters' level stays in the region's band")
	var late := WorldRun.go(fresh)
	_check(late.region.id == &"warcamp" and late.monster_level == 15, "a character of level 15 goes to the Bloodfields, at their top level")
	fresh.level = 20
	_check(WorldRun.go(fresh).region.id == &"deepmoss" and WorldRun.go(fresh).monster_level == 20, "a character of level 20 goes to the Deepmoss")
	_back_from_the_moor()


## Back from the moor the character lands on the Open World gate's spot; an Interact press still held from the
## waypoint must not take the road out again: the courtyard waits for Interact to be released first.
func _back_from_the_moor() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var hero := SurvivorCards.sample_character(&"barbarian", 4)
	roster.slots[0] = hero
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Courtyard.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	Courtyard.arrive_at = &"open_world"
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	_check(yard.spot_at(yard.feet()).get("id") == &"open_world", "back from the moor the character stands on the gate")
	_check(not yard._use_armed, "...and Interact is not armed until it has been released")
	yard._physics_process(1.0 / 60.0)
	_check(yard._use_armed, "...it arms once Interact is seen released")
	yard.queue_free()
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	Courtyard.account_path = AccountStore.SAVE_PATH
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## The Crypt's mouth hands the outing to the dungeon: banked, then the Crypt's first floor starts.
func _crypt() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var hero := SurvivorCards.sample_character(&"barbarian", 4)
	roster.slots[0] = hero
	roster.save()
	WorldScene.roster_path = TEST_SAVE
	WorldScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	WorldRun.current = WorldRun.go(hero)
	var scene: Node = load("res://scenes/world.tscn").instantiate()
	var opened := []
	scene.open_scene = func(path): opened.append(path)
	root.add_child(scene)
	scene.sim.fighters[0].pos = scene.map.crypt_gate * CombatSim.UNITS_PER_PX
	scene._physics_process(0.0)
	_check(scene._prompt == "go down into the Crypt", "the Crypt's mouth can be entered")
	scene._use()
	_check(opened == [WorldScene.DUNGEON] and DungeonRun.current != null and DungeonRun.current.theme.id == &"crypt",
		"it starts the Crypt")
	_check(scene.outcome == "crypt", "and the outing is banked")
	DungeonRun.current = null
	RunLoot.pending.clear()
	scene.queue_free()
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	WorldScene.roster_path = ""
	WorldScene.account_path = ""
	Screen.courtyard_slot = -1
	WorldRun.current = null
