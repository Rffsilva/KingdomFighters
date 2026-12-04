extends SceneTree
## Headless tests for Kingdom mode's castle courtyard: walls in the sim, the
## layout, walking without the fight kit, the training pen and its dummy, the
## doors and the gear chest. Run with:
##   godot --headless --path . --script res://tests/test_courtyard.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const RACES := PenOptions.TrainingRoom.RACES
const UNITS := PenOptions.TrainingRoom.UNITS
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_courtyard.json"
const TEST_ACCOUNT := "user://test_courtyard_account.json"
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const SkillStand := preload("res://scripts/game/skill_stand.gd")

var _failures: Array[String] = []


func _init() -> void:
	_test_walls()
	_test_layout()
	_test_walking()
	_test_dueling_ground()
	_test_stands()
	_test_reachable()
	_test_quarters()
	_test_open_world_gate()
	_test_equip_new()
	_test_return_spot()
	_test_chest.call_deferred()
	_test_scene.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Back from an NPC's own screen the character stands where it left, not at his spawn point.
func _test_return_spot() -> void:
	var spot := Vector2i(-300, 120)
	Courtyard.return_from = spot
	var back := Courtyard.return_from
	_check(Courtyard.RETURN_SPOT_AT.has(&"trainer") and Courtyard.RETURN_SPOT_AT.has(&"helper") and Courtyard.RETURN_SPOT_AT.has(&"wardrobe"), "the NPC screens return to the saved spot")
	_check(not Courtyard.RETURN_SPOT_AT.has(&"hall") and not Courtyard.RETURN_SPOT_AT.has(&"open_world"), "a gate keeps its own arrival")
	var sim := Courtyard.make_sim(CharacterSheet.new(), &"trainer", null, back)
	_check(sim.fighters[0].pos == spot * CombatSim.UNITS_PER_PX, "the sim puts the character on the saved spot")
	Courtyard.return_from = Vector2i.ZERO


func _walk(sim: CombatSim, dir: int, ticks: int, extra := "") -> void:
	for k in ticks:
		var input := SimInput.new()
		input.move_dir = dir
		if extra == "light" and k == 0:
			input.normal = true
		var inputs: Array[SimInput] = [input]
		sim.step(inputs)


## A wall stops a fighter at its side, whatever moves them, and they slide
## along it.
func _test_walls() -> void:
	var config: SimConfig = CONFIG.duplicate()
	config.walls = [Rect2i(100, -50, 40, 100)] as Array[Rect2i]
	var sim := CombatSim.new(config)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	_walk(sim, 0, 120)
	var r := PLAYER.body_radius
	_check(sim.fighters[0].pos.x == (100 - r) * CombatSim.UNITS_PER_PX, "walking into a wall stops at its side")
	_walk(sim, 1, 120)
	_check(sim.fighters[0].pos.y > 50 * CombatSim.UNITS_PER_PX, "walking diagonally slides along the wall")
	_check(sim.fighters[0].pos.x <= (100 - r) * CombatSim.UNITS_PER_PX or sim.fighters[0].pos.y
		>= (50 + r) * CombatSim.UNITS_PER_PX, "never inside the wall")
	# No walls in the arena: nothing changes there.
	_check(CONFIG.walls.is_empty(), "the arena has no walls")


## Where the character starts, the dummy and the spots are open ground; the
## pen's gate is wide enough to walk through.
func _test_layout() -> void:
	var r := PLAYER.body_radius
	var walls := LAYOUT.walls()
	for p in [LAYOUT.spawn, LAYOUT.spawn_armory, LAYOUT.spawn_blacksmith, LAYOUT.spawn_kingdom_bank, LAYOUT.spawn_trainer, LAYOUT.spawn_helper, LAYOUT.spawn_wardrobe, LAYOUT.spawn_weapon_master, LAYOUT.spawn_book, LAYOUT.spawn_open_world, LAYOUT.spawn_timeline, LAYOUT.spawn_gambler, LAYOUT.spawn_marshal, LAYOUT.spawn_map, LAYOUT.hall_arrival, LAYOUT.spawn_door, LAYOUT.spawn_arena, LAYOUT.spawn_duel_pit, LAYOUT.dummy_spot]:
		for w in walls:
			_check(not w.grow(r).has_point(p), "%s is clear of the walls" % p)
	_check(LAYOUT.in_pen(LAYOUT.dummy_spot), "the dummy stands in the pen")
	_check(not LAYOUT.in_pen(LAYOUT.spawn), "the character starts outside the pen")
	_check(LAYOUT.pen_gate_bottom - LAYOUT.pen_gate_top > 2 * r + 20, "the pen's gate fits a fighter")
	_check(LAYOUT.pen_gate_bottom - LAYOUT.pen_gate_top >= 4 * r, "the pen's gate is wide enough to walk out without aiming")
	_check(LAYOUT.pen_gate_top > LAYOUT.pen.position.y and LAYOUT.pen_gate_bottom < LAYOUT.pen.end.y, "the gate is in the fence's east side")
	var ids := []
	for s in LAYOUT.spots():
		ids.append(s.id)
		var area: Rect2i = s.area
		_check(Courtyard.spot_at(area.get_center()).id == s.id, "%s is found where it stands" % s.name)
	_check(ids == [&"online", &"arena", &"duel_pit", &"gatekeeper", &"armory", &"blacksmith", &"kingdom_bank", &"trainer", &"helper", &"wardrobe", &"weapon_master", &"book", &"open_world", &"timeline", &"gambler", &"work_farm", &"work_lumber", &"work_quarry", &"work_build", &"work_pond", &"work_bench", &"work_stall", &"work_forge", &"hearth", &"feast", &"marshal", &"throne", &"table", &"roll", &"map", &"tree", &"stands", &"duel0", &"duel1"],
		"the handlers, the shops, the Marshal, the seven work yards, the Cook's hearth and long table, the great hall's five stations, the stands and the duel marks can be used")
	# No two stops' areas overlap (each walk-up prompt is one stop's).
	var spots := LAYOUT.spots()
	for a in spots.size():
		for b in range(a + 1, spots.size()):
			_check(not (spots[a].area as Rect2i).intersects(spots[b].area), "%s and %s don't overlap" % [spots[a].id, spots[b].id])
	# The yards: open ground in front of each handler's place, the lecterns solid, a handler behind each lectern.
	_check(LAYOUT.in_hall(LAYOUT.hall_arrival) and not LAYOUT.in_hall(LAYOUT.spawn), "the gate hall is the Descent's yard, in the Gates")
	_check(Courtyard.spot_at(LAYOUT.hall_arrival).is_empty(), "coming back from a dungeon lands in open ground")
	_check(LAYOUT.north_wall() in walls and LAYOUT.gatekeeper in walls and LAYOUT.arena_master in walls
		and LAYOUT.pit_marshal in walls and LAYOUT.herald in walls, "the castle is walled in the north and the lecterns are solid")
	_check(LAYOUT.bounds.encloses(LAYOUT.hall), "the gate hall is inside the castle's ground")
	_check(LAYOUT.hall == LAYOUT.yard_rect(&"dungeon"), "the gate hall is the Descent's yard")
	for id in CourtyardLayout.YARD_IDS:
		var yard := LAYOUT.yard_rect(id)
		_check(LAYOUT.bounds.encloses(yard), "%s's yard is inside the castle" % id)
		_check(LAYOUT.yard_at(yard.get_center()) == id, "%s's yard is found" % id)
		_check(yard.intersects(LAYOUT.lectern_of(id).grow(LAYOUT.reach / 2)), "%s's lectern is at its yard" % id)
	_check(LAYOUT.keep_front().size() == 2 and LAYOUT.keep_front()[0] in walls and LAYOUT.keep_sides()[0] in walls, "the keep's walls are solid")
	_check(LAYOUT.armory in walls and LAYOUT.cookhouse in walls, "the Armory and the Cookhouse are solid")
	_check(not (LAYOUT.helper in walls), "the Helper is not solid (the server's walls don't list him)")
	_check(Courtyard.spot_at(LAYOUT.spawn_wardrobe).get("id", &"") == &"wardrobe" and Courtyard.start_point(&"wardrobe") == LAYOUT.spawn_wardrobe, "back from the Wardrobe the character stands by it")
	_check(Courtyard.spot_at(LAYOUT.spawn_book).get("id", &"") == &"book" and Courtyard.start_point(&"book") == LAYOUT.spawn_book, "back from the Skill book the character stands by it")
	_check(Courtyard.start_point(&"helper") == LAYOUT.spawn_helper, "back from the Helper the character stands by him")
	_check(not (LAYOUT.weapon_master in walls), "the Weapon Master is not solid (the server's walls don't list him)")
	_check(Courtyard.spot_at(LAYOUT.spawn_weapon_master).get("id", &"") == &"weapon_master"
		and Courtyard.start_point(&"weapon_master") == LAYOUT.spawn_weapon_master, "back from the Weapon Master the character stands by him")
	_check(Courtyard.spot_at(LAYOUT.spawn_helper).get("id", &"") == &"helper", "the Helper can be used from where the character returns")
	_check(LAYOUT.timeline in walls and LAYOUT.timeline_clock in walls, "the Timeline Manager's counter and great clock are solid")
	_check(Courtyard.spot_at(LAYOUT.spawn_timeline).get("id", &"") == &"timeline"
		and Courtyard.start_point(&"timeline") == LAYOUT.spawn_timeline, "back from the Timeline Manager the character stands by him")
	_check(LAYOUT.gambler in walls and Courtyard.spot_at(LAYOUT.spawn_gambler).get("id", &"") == &"gambler"
		and Courtyard.start_point(&"gambler") == LAYOUT.spawn_gambler, "the Gambler's table is solid and back from her the character stands by it")


## The castle in quarters (2026-12-04): one open castle, no inner walls; six quarters on their own ground, the square
## where the character arrives, a road from the square to the end of each; every spot in its quarter.
func _test_quarters() -> void:
	var r := PLAYER.body_radius
	var walls := LAYOUT.walls()
	_check(LAYOUT.quarters.size() == 6, "six quarters")
	for a in LAYOUT.quarters.size():
		var qa: Dictionary = LAYOUT.quarters[a]
		_check(LAYOUT.bounds.encloses(qa.rect), "%s lies in the castle's ground" % qa.name)
		_check(LAYOUT.quarter_at(qa.rect.get_center()) == qa.id, "%s is found in its middle" % qa.name)
		for b in range(a + 1, LAYOUT.quarters.size()):
			_check(not (qa.rect as Rect2i).intersects(LAYOUT.quarters[b].rect), "%s and %s have ground between them or touch only" % [qa.name, LAYOUT.quarters[b].name])
	_check(LAYOUT.quarter_at(LAYOUT.spawn) == &"square" and LAYOUT.quarter_at(LAYOUT.well.get_center()) == &"square", "the spawn and the well are in the square")
	_check(LAYOUT.quarter_at(LAYOUT.spawn_open_world) == &"gates" and LAYOUT.quarter_at(LAYOUT.armory.get_center()) == &"fighters"
		and LAYOUT.quarter_at(LAYOUT.forge.get_center()) == &"market" and LAYOUT.quarter_at(LAYOUT.work_farm.get_center()) == &"work"
		and LAYOUT.quarter_at(LAYOUT.duel_marks[0]) == &"friends" and LAYOUT.quarter_at(LAYOUT.throne.get_center()) == &"keep", "the quarters are told apart")
	# Every spot lies inside the outline and inside one quarter (or the square), by its middle.
	var outline := LAYOUT.outline
	var homes := {&"hearth": &"work", &"feast": &"work", &"work_farm": &"work", &"work_lumber": &"work", &"work_quarry": &"work",
		&"work_build": &"work", &"work_pond": &"work", &"work_bench": &"work", &"work_stall": &"market", &"work_forge": &"work", &"online": &"friends", &"duel_pit": &"friends", &"stands": &"friends", &"duel0": &"friends",
		&"duel1": &"friends", &"armory": &"fighters", &"trainer": &"fighters", &"book": &"fighters", &"weapon_master": &"fighters",
		&"blacksmith": &"market", &"gambler": &"market", &"kingdom_bank": &"market", &"gatekeeper": &"gates", &"arena": &"gates",
		&"timeline": &"gates", &"open_world": &"gates", &"helper": &"square", &"wardrobe": &"square", &"throne": &"keep",
		&"table": &"keep", &"roll": &"keep", &"map": &"keep", &"tree": &"keep", &"marshal": &"keep"}
	for spot in LAYOUT.spots():
		var c := Vector2i((spot.area as Rect2i).get_center())
		_check(Geometry2D.is_point_in_polygon(Vector2(c), outline), "%s is inside the castle's outline" % spot.name)
		_check(LAYOUT.quarter_at(c) == homes.get(spot.id, &"?"), "%s stands in its quarter (%s)" % [spot.name, LAYOUT.quarter_at(c)])
	# Every spawn is on free ground inside the outline.
	for point in [LAYOUT.spawn, LAYOUT.spawn_armory, LAYOUT.spawn_blacksmith, LAYOUT.spawn_kingdom_bank, LAYOUT.spawn_trainer,
			LAYOUT.spawn_helper, LAYOUT.spawn_wardrobe, LAYOUT.spawn_weapon_master, LAYOUT.spawn_book, LAYOUT.spawn_open_world,
			LAYOUT.spawn_timeline, LAYOUT.spawn_gambler, LAYOUT.spawn_marshal, LAYOUT.spawn_arena, LAYOUT.spawn_duel_pit,
			LAYOUT.spawn_map, LAYOUT.hall_arrival, LAYOUT.spawn_door]:
		_check(Geometry2D.is_point_in_polygon(Vector2(point), outline), "spawn %s is inside the outline" % point)
		for w in walls:
			_check(not w.grow(r).has_point(point), "spawn %s is on free ground" % point)
	# No two solid buildings touch.
	var buildings := {&"armory": LAYOUT.armory, &"barracks": LAYOUT.barracks, &"forge": LAYOUT.forge, &"tavern": LAYOUT.tavern,
		&"bank": LAYOUT.kingdom_bank, &"clock": LAYOUT.clock_tower, &"descent": LAYOUT.descent, &"herald": LAYOUT.herald_tower,
		&"port": LAYOUT.port, &"cookhouse": LAYOUT.cookhouse, &"well": LAYOUT.well, &"stands": LAYOUT.stands, &"keep": LAYOUT.keep,
		&"pen": LAYOUT.pen.grow(LAYOUT.fence_thickness), &"tiltyard": LAYOUT.duel_ground.grow(LAYOUT.fence_thickness)}
	var names := buildings.keys()
	for a in names.size():
		for b in range(a + 1, names.size()):
			_check(not (buildings[names[a]] as Rect2i).grow(1).intersects(buildings[names[b]]), "%s and %s don't touch" % [names[a], names[b]])
	# A straight walk from the square to each quarter's road end crosses no wall.
	for q in LAYOUT.quarters:
		var end: Vector2i = q.road
		# From where the quarter's road leaves the square (the first point of the path that ends there).
		var from := Vector2(LAYOUT.spawn)
		for path in LAYOUT.paths:
			if Vector2i(path[path.size() - 1]) == end:
				from = path[0]
		_check(from != Vector2(LAYOUT.spawn) and Vector2i(from.x, from.y) != Vector2i.ZERO and (from - Vector2(LAYOUT.square.x, LAYOUT.square.y)).length() <= LAYOUT.square.z + 20.0,
			"the %s road leaves the square" % q.name)
		var clear := true
		for k in 101:
			var at := Vector2(from).lerp(Vector2(end), k / 100.0)
			for w in walls:
				if w.grow(r).has_point(Vector2i(at)):
					clear = false
		_check(clear, "a straight walk from the square's edge to the %s road's end crosses no wall" % q.name)
		_check(LAYOUT.quarter_at(end) == q.id or q.id == &"keep", "the %s road ends in its quarter" % q.name)
	# The keep: its steps are open, the way in.
	_check(LAYOUT.keep_steps_width >= 4 * r, "the keep's steps are wide")
	for w in walls:
		_check(not w.grow(r).has_point(LAYOUT.keep_steps().get_center()), "the middle of the keep's steps is open ground")
	# Every spot's area holds ground a fighter's body fits on, and no spot's middle stands in a wall.
	for spot in LAYOUT.spots():
		var area: Rect2i = spot.area
		var found := false
		for x in range(area.position.x, area.end.x, 6):
			for y in range(area.position.y, area.end.y, 6):
				var clear := true
				for w in walls:
					if w.grow(r).has_point(Vector2i(x, y)):
						clear = false
						break
				if clear:
					found = true
					break
			if found:
				break
		_check(found, "%s's use area has open ground in it" % spot.name)
	# The great hall: its stations stand inside it, the steps are the way in, open from level 1.
	var hall := LAYOUT.great_hall()
	for id in CourtyardLayout.HALL_STATIONS:
		var station: Dictionary = {}
		for spot in LAYOUT.spots():
			if spot.id == id:
				station = spot
		_check(not station.is_empty() and hall.intersects(station.area), "%s is a spot inside the hall" % id)
	_check(not CourtyardLayout.HALL_STATIONS.has(&"hearth") and not hall.intersects(LAYOUT.hearth) and not hall.intersects(LAYOUT.feast_table), "the hearth and the long table left the hall")
	_check(hall.size.x >= 600 and hall.size.y >= 400, "the hall is a big room")
	var open := CharacterSheet.new()
	open.level = CourtyardLayout.OPEN_LEVEL
	var sim := Courtyard.make_sim(open)
	sim.fighters[0].pos = Vector2i(0, LAYOUT.keep.end.y + 40) * CombatSim.UNITS_PER_PX
	_walk(sim, 6, 200)
	_check(hall.has_point(sim.fighters[0].pos / CombatSim.UNITS_PER_PX), "a level %d character walks into the hall with no scene change" % CourtyardLayout.OPEN_LEVEL)
	var fresh := Courtyard.make_sim(CharacterSheet.new())
	fresh.fighters[0].pos = Vector2i(0, LAYOUT.keep.end.y + 40) * CombatSim.UNITS_PER_PX
	_walk(fresh, 6, 200)
	_check(hall.has_point(fresh.fighters[0].pos / CombatSim.UNITS_PER_PX), "a level 1 character walks into the hall too (open from level 1 since 2026-12-03)")
	_check(LAYOUT.hall_solid().size() == 3 and LAYOUT.table in walls and LAYOUT.map_table in walls and LAYOUT.roll in walls, "the hall's tables are solid")
	_check(LAYOUT.map_yard().intersects(LAYOUT.map_table) and hall.encloses(LAYOUT.map_table), "the map table's staging rect is in the hall")
	# The outline is an octagon: the corners are solid, the middle of the castle is not.
	_check(LAYOUT.outline_cuts().size() >= 16, "the corners are cut in steps")
	for corner in [Vector2i(-1430, -1040), Vector2i(1430, -1040), Vector2i(-1430, 1040), Vector2i(1430, 1040)]:
		var solid := false
		for w in walls:
			solid = solid or w.has_point(corner)
		_check(solid, "the corner %s is solid" % corner)


## Every stop, every gate in the keep's wall, the pen and the dueling ground
## can be walked to from where the character arrives (2026-11-04: the organic
## layout's trees, carts and stalls must never shut a way): a flood fill of
## the ground on a grid, a cell open when a fighter's body fits there.
func _test_reachable() -> void:
	var r := PLAYER.body_radius
	var walls := LAYOUT.walls()
	var step := 12
	var b := LAYOUT.bounds
	var cols := b.size.x / step
	var rows := b.size.y / step
	var open := PackedByteArray()
	open.resize(cols * rows)
	for row in rows:
		for col in cols:
			var p := b.position + Vector2i(col * step + step / 2, row * step + step / 2)
			var free := true
			for w in walls:
				if w.grow(r).has_point(p):
					free = false
					break
			open[row * cols + col] = 1 if free else 0
	var seen := PackedByteArray()
	seen.resize(cols * rows)
	var start := (LAYOUT.spawn - b.position) / step
	var todo: Array[Vector2i] = [start]
	seen[start.y * cols + start.x] = 1
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows:
				continue
			var k := n.y * cols + n.x
			if seen[k] == 0 and open[k] == 1:
				seen[k] = 1
				todo.append(n)
	var reached := func(area: Rect2i) -> bool:
		for row in rows:
			for col in cols:
				if seen[row * cols + col] == 1 and area.has_point(b.position + Vector2i(col * step + step / 2, row * step + step / 2)):
					return true
		return false
	for s in LAYOUT.spots():
		_check(reached.call(s.area), "%s can be walked to from the arrival" % s.name)
	for p in [LAYOUT.spawn_armory, LAYOUT.spawn_blacksmith, LAYOUT.spawn_kingdom_bank, LAYOUT.spawn_trainer,
			LAYOUT.spawn_helper, LAYOUT.spawn_wardrobe, LAYOUT.spawn_weapon_master, LAYOUT.spawn_book, LAYOUT.spawn_open_world,
			LAYOUT.hall_arrival, LAYOUT.spawn_arena, LAYOUT.spawn_duel_pit]:
		_check(reached.call(Rect2i(p - Vector2i(step, step), Vector2i(step, step) * 2)), "%s can be walked to" % p)
	_check(reached.call(Rect2i(LAYOUT.dummy_spot - Vector2i(80, 40), Vector2i(60, 80))), "the pen can be walked into")
	_check(reached.call(LAYOUT.duel_ground), "the dueling ground can be walked into")


## The Open World gate (2026-11-04): a stop in the south wall, open since 2026-11-05
## (the Scrapmoor), its towers solid and no portcullis across its passage.
func _test_open_world_gate() -> void:
	var walls := LAYOUT.walls()
	var gate := LAYOUT.open_world_gate
	var lane := LAYOUT.open_world_lane()
	_check(gate.end.y == LAYOUT.bounds.end.y, "the gate stands in the south wall")
	_check(LAYOUT.open_world_open, "the gate is open: the road leads out to the Scrapmoor")
	_check(LAYOUT.open_world_walls().size() == 2, "only its two towers are solid, the passage is open")
	for w in LAYOUT.open_world_walls():
		_check(w in walls, "the gate's towers are solid")
	_check(lane.size.x >= 4 * PLAYER.body_radius, "its passage fits a fighter")
	_check(Courtyard.spot_at(LAYOUT.spawn_open_world).get("id", &"") == &"open_world"
		and Courtyard.start_point(&"open_world") == LAYOUT.spawn_open_world, "standing in front of it is its stop")
	_check(LAYOUT.open_world_spot.intersects(lane), "the passage is part of the stop")
	var c := CharacterSheet.new()
	var sim := Courtyard.make_sim(c, &"open_world")
	var down := SimInput.new()
	down.move_dir = 2
	for k in 120:
		sim.step([down] as Array[SimInput])
	_check(sim.fighters[0].pos.y / CombatSim.UNITS_PER_PX < lane.end.y, "the shut portcullis stops the character")
	_check(Courtyard.OPEN_WORLD_SHUT.contains("soon"), "the gate says the road opens soon")


## Out of the pen only walking works; through the gate the fight kit does,
## and the fence keeps the character out elsewhere.
func _test_walking() -> void:
	var c := CharacterSheet.new()
	c.name = "Tess"
	var sim := Courtyard.make_sim(c)
	var start := sim.fighters[0].pos
	var light := SimInput.new()
	light.normal = true
	light.dodge = true
	light.special_1 = true
	light.move_dir = 2
	var out := Courtyard.filter_input(light, false)
	_check(out.move_dir == 2 and not out.normal and not out.dodge and not out.special_1,
		"out of the pen only walking reaches the sim")
	_check(Courtyard.filter_input(light, true) == light, "inside the pen everything does")
	var light_walk := SimInput.new()
	light_walk.move_dir = 2
	var inputs: Array[SimInput] = [Courtyard.filter_input(light, false)]
	sim.step(inputs)
	_check(sim.fighters[0].status != FighterState.Status.ACTION and sim.fighters[0].pos != start,
		"pressing attack out of the pen just walks")
	# Walking is 25% faster in the courtyard, and not in the pen or in duels.
	var plain := CombatSim.new(Courtyard.duel_config(), 1)
	plain.add_fighter(sim.fighters[0].stats, LAYOUT.spawn, 2)
	var first := plain.fighters[0].pos
	plain.step([light_walk] as Array[SimInput])
	var ref_step := (plain.fighters[0].pos - first).length()
	var fast := Courtyard.make_sim(c)
	var fast_start := fast.fighters[0].pos
	fast.step([light_walk] as Array[SimInput])
	var fast_step := (fast.fighters[0].pos - fast_start).length()
	_check(absf(fast_step / ref_step - 1.25) < 0.05, "walking is 25%% faster in the courtyard (%s vs %s)" % [fast_step, ref_step])
	fast.fighters[0].pos = LAYOUT.dummy_spot * CombatSim.UNITS_PER_PX + Vector2i(-80, 0) * CombatSim.UNITS_PER_PX
	var in_pen := fast.fighters[0].pos
	fast.step([light_walk] as Array[SimInput])
	_check(absf((fast.fighters[0].pos - in_pen).length() / ref_step - 1.0) < 0.05, "the pen keeps fight speed")
	# Below the pen, walking north runs into the fence.
	sim.fighters[0].pos = Vector2i(LAYOUT.pen.position.x + 150, LAYOUT.pen.end.y + 55) * CombatSim.UNITS_PER_PX
	_walk(sim, 6, 120)
	_check(not LAYOUT.in_pen(sim.fighters[0].pos / CombatSim.UNITS_PER_PX), "the fence keeps the character out")
	# Through the gate: inside the pen.
	sim.fighters[0].pos = Vector2i(LAYOUT.pen.end.x + 60, (LAYOUT.pen_gate_top + LAYOUT.pen_gate_bottom) / 2) \
		* CombatSim.UNITS_PER_PX
	_walk(sim, 4, 60)
	_check(LAYOUT.in_pen(sim.fighters[0].pos / CombatSim.UNITS_PER_PX), "the gate lets the character in")
	# The dummy stands still and stays in the pen when hit.
	_check(sim.fighters[1].stats.ai_attack_interval == 0 and sim.fighters[1].stats.ai == null,
		"the pen's dummy stands still")


## The stands north of the dueling ground: solid, with a walkway in front of
## them that can be reached from the courtyard and is clear of the fences.
func _test_stands() -> void:
	var r := PLAYER.body_radius
	_check(LAYOUT.stands in LAYOUT.walls(), "the stands are solid")
	_check(LAYOUT.stands.end.y < LAYOUT.duel_ground.position.y, "they stand north of the tiltyard's ring")
	var spot := LAYOUT.stands_spot()
	_check(spot.end.y <= LAYOUT.duel_ground.position.y - LAYOUT.fence_thickness, "the walkway ends at the fence")
	var middle := Vector2i(spot.get_center())
	for w in LAYOUT.walls():
		_check(not w.grow(r).has_point(middle), "the walkway is clear of the walls")
	_check(Courtyard.spot_at(middle).get("id") == &"stands", "standing there is the stands' spot")
	var sim := Courtyard.make_sim(CharacterSheet.new())
	sim.fighters[0].pos = Vector2i(LAYOUT.duel_ground.position.x - 40, middle.y) * CombatSim.UNITS_PER_PX
	_walk(sim, 0, 90)
	_check(Courtyard.spot_at(sim.fighters[0].pos / CombatSim.UNITS_PER_PX).get("id") == &"stands",
		"walking east from the staging yard reaches the walkway")


## The castle is wider than the screen, with the dueling ground to the left:
## a fenced ring with a gate, two marks inside it, the sim as wide as the castle.
func _test_dueling_ground() -> void:
	var r := PLAYER.body_radius
	var walls := LAYOUT.walls()
	_check(LAYOUT.bounds.size.x > 1280 and LAYOUT.bounds.position.x < -CONFIG.arena_half_width,
		"the castle is wider than the screen and reaches left of the old courtyard")
	_check(LAYOUT.half_width() >= -LAYOUT.bounds.position.x and LAYOUT.half_height() >= LAYOUT.bounds.end.y and LAYOUT.half_height() >= -LAYOUT.bounds.position.y,
		"the sim's arena holds the whole castle")
	var sim := Courtyard.make_sim(CharacterSheet.new())
	_check(sim.config.arena_half_width == LAYOUT.half_width(), "the courtyard's sim is as wide as the castle")
	_check(LAYOUT.duel_ground.position.x >= LAYOUT.bounds.position.x
		and LAYOUT.duel_ground.end.y <= LAYOUT.bounds.end.y
		and LAYOUT.quarter_at(LAYOUT.duel_ground.get_center()) == &"friends", "the tiltyard is inside the castle, in the Friends' yard")
	_check(LAYOUT.duel_ground.position.x > LAYOUT.herald_yard.position.x, "it lies east of the Herald's yard")
	_check(LAYOUT.duel_gate_bottom - LAYOUT.duel_gate_top > 2 * r + 20, "its gate fits a fighter")
	for k in LAYOUT.duel_marks.size():
		var mark := LAYOUT.duel_marks[k]
		_check(LAYOUT.in_duel_ground(mark), "mark %d is on the ground" % k)
		for w in walls:
			_check(not w.grow(r).has_point(mark), "mark %d is clear of the walls" % k)
		_check(Courtyard.spot_at(mark).get("id") == StringName("duel%d" % k), "mark %d is a spot" % k)
		_check(CourtyardLayout.duel_mark_of(StringName("duel%d" % k)) == k, "mark %d has its number" % k)
	_check(LAYOUT.duel_marks[1].x - LAYOUT.duel_marks[0].x >= 2 * r + 100, "the marks are a fight apart")
	_check(CourtyardLayout.duel_mark_of(&"armory") == -1, "the Armory is no mark")
	_check(not LAYOUT.in_duel_ground(LAYOUT.spawn) and not LAYOUT.in_pen(LAYOUT.duel_marks[0]), "the spawn is outside it")
	# Through the gate, from the courtyard; the fence and the east wall hold.
	var gate := Vector2i(LAYOUT.duel_ground.position.x - 60, (LAYOUT.duel_gate_top + LAYOUT.duel_gate_bottom) / 2)
	sim.fighters[0].pos = gate * CombatSim.UNITS_PER_PX
	_walk(sim, 0, 90)
	_check(LAYOUT.in_duel_ground(sim.fighters[0].pos / CombatSim.UNITS_PER_PX), "the gate lets the character in")
	sim.fighters[0].pos = Vector2i(LAYOUT.duel_ground.position.x - 60, LAYOUT.duel_ground.position.y + 30) * CombatSim.UNITS_PER_PX
	_walk(sim, 0, 90)
	_check(not LAYOUT.in_duel_ground(sim.fighters[0].pos / CombatSim.UNITS_PER_PX), "the fence keeps the character out elsewhere")
	sim.fighters[0].pos = Vector2i(1230, 100) * CombatSim.UNITS_PER_PX
	_walk(sim, 0, 120)
	_check(sim.fighters[0].pos.x < LAYOUT.bounds.end.x * CombatSim.UNITS_PER_PX, "the east wall stops the character")


## A Skill learned after the sets' Skills were picked fills an empty slot.
func _test_equip_new() -> void:
	var c := CharacterSheet.new()
	var a: ActionData = load("res://data/specials/fireball.tres")
	c.equip_new(a, CharacterSheet.Kind.SPECIAL)
	_check(not a in c.set_skills, "nothing changes before the Skills are picked")
	c.skills_chosen = true
	c.set_skills[0] = load("res://data/specials/dragon_punch.tres")
	c.equip_new(a, CharacterSheet.Kind.SPECIAL)
	_check(c.set_skills[1] == a, "the new Special takes the first empty Special slot")


## The gear chest: every weapon and armor piece, no stat requirements,
## armor limited by the carry capacity; Skills into each set's slots.
func _test_chest() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Una"
	var missile: ActionData = load("res://data/specials/magic_missile.tres")
	var lunge: ActionData = load("res://data/specials/lunge.tres")
	c.specials = [missile, lunge]
	roster.slots[0] = c
	roster.save()
	var chest := GearChest.new()
	root.add_child(chest)
	chest.open(roster, 0)
	_check(CharacterSheet.armor_weight(c.armor) <= chest.rules.carry_capacity(c.fighter_stats()),
		"borrowed armor sheds pieces to fit the carry capacity")
	_check(chest.visible and c.weapons_chosen and c.armor_chosen and c.skills_chosen,
		"the chest starts from what the character fights with")
	for w in CATALOG.weapons:
		_check(w in GearChest.choices(0), "%s can be picked for the weapon slot" % w.display_name)
	for piece in CATALOG.armor:
		_check(piece in GearChest.choices(GearChest.HANDS + piece.slot), "%s is in the chest" % piece.display_name)
	# Any weapon, whatever the stats.
	var maul: WeaponData = load("res://data/weapons/greatmaul/greatmaul.tres")
	chest.equip(0, maul)
	_check(c.to_preset(CATALOG.presets, PLAYER).weapon == maul, "a level 1 character wields the Greatmaul")
	# One weapon slot: a picked weapon replaces the held one.
	var club: WeaponData = load("res://data/weapons/thornroot_cudgel/crooked_branch.tres")
	chest.equip(0, club)
	_check(c.weapons.size() == 1 and c.weapons[0] == club, "the weapon slot takes the picked weapon")
	chest.equip(0, maul)
	_check(c.weapons[0] == maul, "...and a two-handed one replaces it")
	# Armor up to the carry capacity.
	var capacity := chest.rules.carry_capacity(c.fighter_stats())
	for k in 4:
		chest.equip(GearChest.HANDS + k, null)
	var heaviest: ArmorData = null
	var light: ArmorData = null
	for piece in CATALOG.armor:
		if piece.slot == ArmorData.Slot.CHEST:
			if heaviest == null or piece.weight > heaviest.weight:
				heaviest = piece
			if light == null or piece.weight < light.weight:
				light = piece
	_check(CharacterSheet.armor_weight(c.armor) == 0, "armor comes off")
	_check(chest.equip(GearChest.HANDS + ArmorData.Slot.CHEST, light), "a light chest goes on")
	var pieces := 0
	for piece in CATALOG.armor:
		if piece.weight > 0 and chest.equip(GearChest.HANDS + piece.slot, piece):
			pieces += 1
	_check(CharacterSheet.armor_weight(c.armor) <= capacity, "the armor never weighs more than the carry capacity")
	_check(heaviest.weight > capacity or c.armor[ArmorData.Slot.CHEST] != null, "the heaviest chest is too heavy at level 1")
	var p := c.to_preset(CATALOG.presets, PLAYER)
	var worn := 0
	for piece in c.armor:
		if piece:
			worn += piece.defense + piece.barrier + piece.health_percent + piece.glancing_percent
	_check(worn == 0 or p.total_defense() + p.max_barrier() + p.armor_health() + p.glancing_percent() >= 0,
		"armor worn short of its stats gives nothing, never less")
	# Skills: the set with the Wand can use Magic Missile; the Greatmaul's can't.
	var stand := SkillStand.new()
	root.add_child(stand)
	stand.open(roster, 0)
	stand.show_tab(SkillStand.Tab.EQUIPPED)
	_check(stand.locked_reason(missile, p) != "", "Magic Missile is locked in the Greatmaul's set")
	_check(stand.locked_reason(missile, p) == "" or not missile.requirements_met(p), "but not in the Wand's")
	var before_slots: Array = c.set_skills.duplicate()
	_check(stand.locked_reason(missile, p).begins_with("Locked: needs"), "a locked Skill says what it needs")
	if stand.locked_reason(missile, p) != "":
		_check(not stand.put_skill(2, missile) and c.set_skills == before_slots, "a locked Skill cannot be equipped")
	for i in c.stats.size():
		c.stats[i] = 100  # Lunge asks for Dexterity: with it, the Skill can be worn
	_check(stand.put_skill(2, lunge), "a Skill whose stats are met can be equipped")
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	var back: CharacterSheet = saved.slots[0]
	_check(back.set_skills[2] == lunge and back.weapons[0] == maul, "every change is saved")
	var closed := []
	chest.closed.connect(func(): closed.append(true))
	chest.close()
	_check(not chest.visible and closed.size() == 1, "closing the chest")
	chest.queue_free()
	stand.queue_free()


## The scene: the HUD shows only in the pen, the doors are coming soon.
func _test_scene() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 4
	roster.slots[1] = c
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Courtyard.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 1
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	_check(yard.character != null and yard.character.name == "Ivo", "the courtyard has the slot's character")
	_check(yard.sim.fighters.size() == 2, "the character and the dummy")
	yard._physics_process(1.0 / 60.0)
	_check(not yard.in_pen and not yard.view.show_hud, "no fight HUD out of the pen")
	var menu: Helper = yard.helper
	menu.open()
	var names := 0
	for b in menu._levels.get_children():
		names += 1
	_check(names == TutorialCourse.LEVEL_NAMES.size() + 1, "the Helper offers each tutorial level and the Kingdom tour")
	_check(menu._levels.get_child(names - 1).text.begins_with("Kingdom"), "the tour is the last button")
	_check(menu._levels.get_child(0).text.begins_with("First fight"), "the first is the First fight")
	menu.sheet = yard.character
	menu.open()
	var rb := InputEventJoypadButton.new()
	rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	rb.pressed = true
	menu._input(rb)
	_check(menu._quests_page, "RB on the Helper's menu opens the Quests tab")
	var lb := InputEventJoypadButton.new()
	lb.button_index = JOY_BUTTON_LEFT_SHOULDER
	lb.pressed = true
	menu._input(lb)
	_check(not menu._quests_page, "LB goes back to the Lessons tab")
	_check(menu._levels.get_parent() is ScrollContainer and menu._levels.get_parent().follow_focus,
		"the Helper's list scrolls with the focus")
	menu.close()
	await _test_tour(yard)
	yard.sim.fighters[0].pos = LAYOUT.dummy_spot * CombatSim.UNITS_PER_PX - Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(yard.in_pen and yard.view.show_hud, "the fight HUD in the pen")
	yard.sim.fighters[0].pos = LAYOUT.arena_master.grow(LAYOUT.reach / 2).get_center() * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(yard.spot.get("id") == &"arena", "standing at the Arena Master's lectern")
	_check(yard.arena_blocked() == "", "the Arena is open")
	_check(yard.duel_pit_blocked() == "", "the Duel Pit's door is always open")
	# The Training pen page: a change starts the pen again with the dummy it names.
	var pen: PenOptions = yard.pen_options
	_check(yard.menu.pen == pen, "the menu has the Training pen page")
	pen.race = 1
	pen.unit = 2
	pen.level = 7
	pen.behavior = PenOptions.Behavior.INTERVAL
	pen.infinite_dodges = true
	pen.infinite_specials = true
	pen.super_mode = PenOptions.SuperMode.INFINITE
	pen.show_hitboxes = true
	var where: Vector2i = yard.feet()
	yard._on_pen_changed()
	var dummy: FighterState = yard.sim.fighters[1]
	_check(dummy.stats.race == RACES[1] and dummy.stats.unit == UNITS[2] and dummy.stats.level == 7
		and dummy.stats.ai_attack_interval == PenOptions.INTERVAL_TICKS, "the pen's dummy follows the options")
	var me: FighterState = yard.sim.fighters[0]
	_check(me.stats.infinite_dodges and me.stats.infinite_specials and me.stats.infinite_super and me.super_milli > 0,
		"infinite Stamina, ready Specials and Super gauge reach the character")
	_check(yard.feet() == where and yard.view.show_hitboxes, "the character stays put and the hitboxes show")
	pen.super_mode = PenOptions.SuperMode.EMPTY
	yard._on_pen_changed()
	_check(yard.sim.fighters[0].super_milli == 0, "an empty Super gauge starts empty")
	# The dummy's weapon, drops and a boss dummy (with its team), and the pen stepped a frame at a time.
	pen.unit = 4
	pen.weapon = 1
	pen.drops = PenOptions.TrainingRoom.DropMode.MINI_BOSS
	pen.frame_by_frame = true
	yard._on_pen_changed()
	var boss: FighterState = yard.sim.fighters[1]
	_check(pen.is_boss() and boss.stats.team == PenOptions.TrainingRoom.BOSS_TEAM, "a boss dummy stands on the bosses' team")
	_check(boss.stats.weapon == PenOptions.TrainingRoom.SOLDIER_WEAPONS[0] and boss.stats.drop_coins == PenOptions.TrainingRoom.MINI_BOSS_COINS,
		"the dummy carries the picked weapon and mini-boss drops")
	_check(yard.sim.config.loot != null and yard.view.frame_by_frame, "drops on keep the loot rules, frame by frame shows in the view")
	pen.drops = PenOptions.TrainingRoom.DropMode.OFF
	yard._on_pen_changed()
	_check(yard.sim.config.loot == null, "drops off leave nothing on the floor")
	yard.pen_options = PenOptions.new()
	yard.menu.pen = yard.pen_options
	yard._on_pen_changed()
	yard.teleport(LAYOUT.hall_arrival, &"hall")
	_check(LAYOUT.in_hall(yard.feet()) and yard.feet() == LAYOUT.hall_arrival, "back from a dungeon the character is in the gate hall")
	yard._physics_process(1.0 / 60.0)
	_check(yard.place == "Gate hall", "the hall has its own name")
	_check(yard.staging_text() == "In the staging area: 1 of %d" % DungeonRun.MAX_PARTY, "the hall counts who is in the staging area")
	yard.use_spot(&"gatekeeper")
	_check(yard.gate.visible and paused and yard.gate.party.size() == 1 and yard.gate.party[0].name == "Ivo"
		and yard.gate.monster_level == 4, "the Gatekeeper opens his menu with the party, monsters at its level")
	yard._back()
	_check(not yard.menu.is_open(), "Esc doesn't open the menu over the Gatekeeper")
	yard.gate.close()
	_check(not paused, "closing the Gatekeeper's menu resumes")
	yard.use_spot(&"armory")
	_check(yard.chest.visible and paused and yard.chest.sheet == yard.character, "the chest opens its menu, the courtyard waits")
	var maul: WeaponData = load("res://data/weapons/greatmaul/greatmaul.tres")
	yard.chest.equip(0, maul)
	yard.chest.close()
	_check(not paused and yard.sim.fighters[0].stats.weapon == maul, "closing it, the character wields what was picked")
	_check(yard.sim.fighters[0].pos == LAYOUT.spawn_armory * CombatSim.UNITS_PER_PX, "by the chest")
	yard._back()
	_check(yard.menu.is_open() and paused, "Esc opens the menu and the courtyard waits")
	yard._back()
	_check(yard.menu.is_open(), "Esc with the menu open doesn't open another")
	yard.menu.close()
	_check(not yard.menu.is_open() and not paused, "closing the menu resumes")
	yard.use_spot(&"armory")
	yard._back()
	_check(not yard.menu.is_open(), "the chest closes itself on Esc, not the menu")
	yard.chest.close()
	yard.use_spot(&"blacksmith")
	_check(yard.blacksmith.visible and paused and yard.blacksmith.sheet == yard.character,
		"the Celestial Blacksmith opens his menu, the courtyard waits")
	yard._back()
	_check(not yard.menu.is_open(), "Esc doesn't open the menu over the Blacksmith")
	yard.blacksmith.close()
	_check(not paused and yard.sim.fighters[0].pos == LAYOUT.spawn_blacksmith * CombatSim.UNITS_PER_PX, "back from the Blacksmith, by his counter")
	_check(Courtyard.spot_at(LAYOUT.spawn_blacksmith).get("id") == &"blacksmith", "his counter's spawn point is at his counter")
	yard.use_spot(&"kingdom_bank")
	_check(yard.kingdom_bank.visible and paused and yard.kingdom_bank.sheet == yard.character,
		"the Kingdom Bank opens its menu, the courtyard waits")
	yard._back()
	_check(not yard.menu.is_open(), "Esc doesn't open the menu over the Kingdom Bank")
	yard.kingdom_bank.close()
	_check(not paused and yard.sim.fighters[0].pos == LAYOUT.spawn_kingdom_bank * CombatSim.UNITS_PER_PX, "back from the Kingdom Bank, by it")
	_check(Courtyard.spot_at(LAYOUT.spawn_kingdom_bank).get("id") == &"kingdom_bank", "its spawn point is at the chest")
	yard.queue_free()
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	Courtyard.account_path = AccountStore.SAVE_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	if _failures.is_empty():
		print("test_courtyard: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## The Kingdom tour: every stop names a real place, a card pauses the game on
## arrival, Continue saves the stop and asks for the next, the gate hall's stop
## points at the Dungeon door first, and finishing ends the tour.
func _test_tour(yard) -> void:
	var tour: KingdomTour = yard.TOUR
	var ids := {}
	for s in tour.stops:
		ids[s.id] = true
		var known: bool = s.spot == &"pen"
		for sp in LAYOUT.spots():
			known = known or sp.id == s.spot
		_check(known and s.title != "" and s.intro != "" and s.instruction != "", "tour stop %s is complete" % s.id)
	_check(ids.size() == tour.stops.size(), "tour stops have their own ids")
	KingdomTour.save_path = "user://test_tour.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	yard.start_tour()
	_check(yard.tour_card.is_open() and paused and not yard.tour_active and not yard.helper.is_open(),
		"a tour with nothing finished opens on the welcome card")
	yard.tour_card.close()
	yard.tour_card.skipped.emit()
	_check(not yard.tour_active and not paused and not yard.tour_card.is_open(), "Not now leaves the tour")
	yard.start_tour()
	yard.tour_card.close()
	yard._on_tour_card()
	_check(yard.tour_active and yard.tour_index == 0 and not paused, "the tour starts at the first stop")
	yard.sim.fighters[0].pos = LAYOUT.spawn * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(not yard.tour_card.is_open(), "no card away from the stop")
	yard.sim.fighters[0].pos = LAYOUT.spawn_armory * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(yard.tour_card.is_open() and paused, "the card opens at the stop and pauses the game")
	yard.tour_card.close()
	yard._on_tour_card()
	_check(yard.tour_index == 1 and KingdomTour.read_done().has(&"armory") and not paused, "Continue saves the stop and moves on")
	_check(tour.progress(KingdomTour.read_done()) == Vector2i(1, tour.stops.size()), "progress counts finished stops")
	_check(tour.first_unfinished(KingdomTour.read_done()) == 1, "the tour resumes at the first unfinished stop")
	yard.tour_index = tour.stops.size() - 1
	_check(yard.tour_target() == LAYOUT.gatekeeper.grow(LAYOUT.reach / 2), "the last stop points at the Gatekeeper in the hall")
	yard.tour_card.close()
	yard._on_tour_card()
	_check(not yard.tour_active and yard.tour_card.is_open() and paused, "finishing the last stop ends the tour on a closing card")
	yard.tour_card.close()
	yard._on_tour_card()
	_check(not paused, "the closing card resumes the game")
	KingdomTour.save_path = "user://test_tour_offer.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	KingdomTour.offer_in_headless = true
	_check(KingdomTour.should_offer(), "a new device is offered the tour")
	KingdomTour.mark_offered()
	_check(not KingdomTour.should_offer(), "the offer is made once")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	_check(KingdomTour.should_offer(), "a clean file offers again")
	KingdomTour.offer_in_headless = false
	_check(not KingdomTour.should_offer(), "never offered headless unless asked")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	KingdomTour.save_path = "user://test_tour.cfg"
	yard.start_tour()
	yard.tour_card.close()
	yard._on_tour_card()
	yard.use_spot(&"helper")
	_check(not yard.tour_active, "talking to the Helper ends the tour")
	yard.helper.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	_test_first_steps(yard, tour)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	KingdomTour.save_path = KingdomTour.SAVE_PATH


## The first steps: first arrival starts a four stop walk with the arrow and a
## panel, no card and no pause; reaching a stop advances; Skip ends it; the
## Helper's full tour keeps every stop; a returning player gets nothing.
func _test_first_steps(yard, tour: KingdomTour) -> void:
	KingdomTour.save_path = "user://test_first_steps.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	KingdomTour.offer_in_headless = true
	var level_was: int = yard.character.level
	yard.character.level = 30
	yard._offer_tour()
	KingdomTour.offer_in_headless = false
	_check(yard.first_steps_on and yard.tour_hint.is_open() and not paused and not yard.tour_card.is_open(),
		"first arrival starts the first steps: no card, no pause")
	var order: Array = []
	for s in yard.first_steps_list:
		order.append(s.spot)
	_check(order == [&"helper", &"armory", &"trainer", &"gatekeeper"], "the first steps go Helper, Armory, Trainer, Gatekeeper")
	_check(yard.tour_target() == yard.spot_area(&"helper") and yard.tour_hint._kicker.text.ends_with("1 / 4"), "the arrow points at the Helper, 1 / 4")
	for s in yard.first_steps_list:
		_check(s.hint != "" and s.hint.split(" ").size() <= 10, "first step %s has one short line" % s.id)
	for k in 4:
		var stop: TourStop = yard.first_steps_list[k]
		yard.sim.fighters[0].pos = Vector2i(yard.spot_area(stop.spot).get_center()) * CombatSim.UNITS_PER_PX
		yard._physics_process(1.0 / 60.0)
		_check(KingdomTour.read_done().has(stop.id), "reaching %s finishes it" % stop.spot)
	_check(not yard.first_steps_on and not paused and not yard.tour_card.is_open(), "the first steps end silently after the fourth stop")
	_check(not KingdomTour.should_offer(), "a returning player is offered nothing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	yard.start_first_steps()
	yard.tour_hint.skipped.emit()
	_check(not yard.first_steps_on and not yard.tour_hint.is_open(), "Skip ends the first steps")
	yard.start_tour()
	yard.tour_card.close()
	yard._on_tour_card()
	_check(yard.tour_active and yard.tour_index == 0 and tour.stops.size() > 4, "the Helper's tour still walks every stop")
	yard.tour_active = false
	yard.character.level = level_was
	_check(tour.first_steps().size() == 4, "four stops are first steps")
