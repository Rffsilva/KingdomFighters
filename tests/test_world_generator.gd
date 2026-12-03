extends SceneTree
## Headless tests for the Open World's map generator (WorldGenerator): the same seed gives the same
## map, every place is inside the map and clear of the obstacles, every place can be walked to
## (a flood fill over the walls), camps keep apart and hold their packs, the party size grows
## the packs, and the ground is filled. Run with:
##   godot --headless --path . --script res://tests/test_world_generator.gd

const REGION: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const SEEDS := 20
const ZONES := ["scrapmoor", "warcamp", "deepmoss", "barrowfields", "ember_marches", "cinderspine"]

var _failures: Array[String] = []


func _init() -> void:
	_test_determinism()
	_test_places()
	_test_reachable()
	_test_camps()
	_test_party()
	_test_ground()
	_test_branches()
	if _failures.is_empty():
		print("test_world_generator: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _sig(m: WorldMap) -> int:
	var parts: Array[String] = []
	for c in m.camps:
		parts.append("%s%s%d%s" % [c.purpose, c.center, c.spawns.size(), c.spawns[0].pos])
		for sp in c.spawns:
			parts.append("%s" % sp.pos)
	for o in m.obstacles:
		parts.append("%s%s" % [o.kind, o.rect])
	parts.append("%s%s%s%s" % [m.mast, m.spring, m.crypt_gate, m.ground])
	return "".join(parts).hash()


func _test_determinism() -> void:
	for s in [1, 7, 4242]:
		_check(_sig(WorldGenerator.generate(REGION, s, 1, 3)) == _sig(WorldGenerator.generate(REGION, s, 1, 3)),
			"seed %d gives the same map twice" % s)
	_check(_sig(WorldGenerator.generate(REGION, 1, 1, 3)) != _sig(WorldGenerator.generate(REGION, 2, 1, 3)),
		"different seeds give different maps")


func _test_places() -> void:
	for s in SEEDS:
		var m := WorldGenerator.generate(REGION, s + 1, 1, 3)
		_check(m.camps.size() >= 8 + REGION.boss_camps.size() and m.camps.size() <= 12 + REGION.boss_camps.size(), "seed %d has about ten camps and the boss yards (%d)" % [s, m.camps.size()])
		for p in m.places():
			_check(m.bounds().grow(-100).has_point(p), "seed %d: place %s is inside the map" % [s, p])
			for o in m.obstacles:
				_check(not o.rect.grow(60).has_point(p), "seed %d: place %s is clear of obstacle %s" % [s, p, o.rect])
		for o in m.obstacles:
			_check(m.bounds().encloses(o.rect), "seed %d: obstacle %s inside the map" % [s, o.rect])
			if o.kind != &"wild":
				_check(m.is_open(o.rect.get_center()), "seed %d: obstacle %s stands on open ground" % [s, o.rect])
			_check(not o.rect.grow(m.outpost_radius).has_point(m.outpost), "seed %d: the outpost's ring is open" % s)
		for c in m.camps:
			for sp in c.spawns:
				for o in m.obstacles:
					_check(not o.rect.has_point(sp.pos), "seed %d: soldier at %s is out of the walls" % [s, sp.pos])


## A flood fill on a 60 px grid over the walls reaches every place from the spawn.
func _test_reachable() -> void:
	for s in SEEDS:
		var m := WorldGenerator.generate(REGION, s + 1, 1, 3)
		var step := 60
		var n := m.half_px * 2 / step
		var blocked := {}
		for o in m.obstacles:
			var r: Rect2i = o.rect.grow(20)
			for y in range((r.position.y + m.half_px) / step, (r.end.y + m.half_px) / step + 1):
				for x in range((r.position.x + m.half_px) / step, (r.end.x + m.half_px) / step + 1):
					blocked[Vector2i(x, y)] = true
		var start := Vector2i((m.spawn.x + m.half_px) / step, (m.spawn.y + m.half_px) / step)
		var seen := {start: true}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var to: Vector2i = at + d
				if to.x < 0 or to.y < 0 or to.x >= n or to.y >= n or seen.has(to) or blocked.has(to):
					continue
				seen[to] = true
				queue.append(to)
		for p in m.places():
			var cell := Vector2i((p.x + m.half_px) / step, (p.y + m.half_px) / step)
			_check(seen.has(cell), "seed %d: place %s can be walked to" % [s, p])


func _test_camps() -> void:
	for s in SEEDS:
		var m := WorldGenerator.generate(REGION, s + 1, 1, 3)
		for a in m.camps.size():
			for b in range(a + 1, m.camps.size()):
				var d: Vector2i = m.camps[a].center - m.camps[b].center
				_check(d.length() >= 600, "seed %d: camps %d and %d keep apart" % [s, a, b])
			var c: Dictionary = m.camps[a]
			var d2: Vector2i = c.center - m.outpost
			_check(maxi(absi(d2.x), absi(d2.y)) > m.outpost_radius + 300, "seed %d: camp %d is outside the outpost" % [s, a])
			_check(c.spawns.size() >= (1 if c.has("boss") else 5), "seed %d: camp %d holds a pack" % [s, a])
		var fighters := 0
		for c in m.camps:
			for sp in c.spawns:
				if sp.rank == &"fighter":
					fighters += 1
					_check(sp.fighter != &"" and RaceFighters.find(sp.fighter) != null, "a Race Fighter is named")
		_check(fighters == 1, "seed %d: one Race Fighter leads the pig pen" % s)


func _test_party() -> void:
	var solo := WorldGenerator.generate(REGION, 5, 1, 3)
	var four := WorldGenerator.generate(REGION, 5, 4, 3)
	var a := 0
	var b := 0
	for k in solo.camps.size():
		a += solo.camps[k].spawns.size()
		b += four.camps[k].spawns.size()
	_check(b > a, "a party of four meets bigger packs (%d vs %d)" % [b, a])
	_check(WorldGenerator.generate(REGION, 5, 1, 99).monster_level == REGION.levels.y, "the monster level stays in the band")


func _test_ground() -> void:
	var m := WorldGenerator.generate(REGION, 9, 1, 3)
	_check(m.ground.size() == m.half_px * 2 / WorldMap.PATCH_PX, "the ground has its rows")
	_check(m.ground_at(m.outpost) == &"moss", "the outpost stands on moss")
	for c in m.camps:
		_check(m.ground_at(c.center) == &"mud", "camp %d stands on mud" % c.id)


## The carved tree (specs/open-world-branches.md), in all six zones.
func _test_branches() -> void:
	for z in ZONES:
		var region: WorldRegion = load("res://data/world/regions/%s.tres" % z)
		_check(region.layout_seed != 0 and region.half_px == 6000 and region.cells == 10, "%s: a fixed, bigger land" % z)
		var a := WorldGenerator.generate(region, 11, 1, region.levels.x)
		var b := WorldGenerator.generate(region, 4242, 1, region.levels.x)
		var a2 := WorldGenerator.generate(region, 11, 1, region.levels.x)
		_check(a.open_cells == b.open_cells and a.gate == b.gate and a.hub == b.hub and a.hoard_gate == b.hoard_gate,
			"%s: the layout is the same for every outing seed" % z)
		_check(_sig(a) == _sig(a2), "%s: the same seed gives an identical map" % z)
		for k in a.camps.size():
			if a.camps[k].has("boss"):
				_check(a.camps[k].center == b.camps[k].center, "%s: boss yard %d stands in the same place" % [z, k])
		_check(a.branches.size() == 4, "%s: four branches" % z)
		var open := {}
		for c in a.open_cells:
			open[c] = true
		# Flood fill over open cells from the gate's cell reaches every place.
		var seen := {a.cell_of(a.gate): true}
		var queue: Array = [a.cell_of(a.gate)]
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if open.has(at + d) and not seen.has(at + d):
					seen[at + d] = true
					queue.append(at + d)
		_check(seen.size() == open.size(), "%s: every open cell is reached from the gate" % z)
		for p in a.places() + a.braziers + [a.outpost, a.spawn, a.quartermaster, a.board]:
			_check(seen.has(a.cell_of(p)) and a.is_open(p), "%s: %s is on open ground reached from the gate" % [z, p])
		for k in a.camps.size():
			var c: Dictionary = a.camps[k]
			for sp in c.spawns:
				_check(a.is_open(sp.pos), "%s: soldier of camp %d on open ground" % [z, k])
		var bosses: Array[Vector2i] = []
		for c in a.camps:
			if c.has("boss"):
				bosses.append(a.cell_of(c.center))
		_check(bosses.size() == region.boss_camps.size(), "%s: a yard per boss" % z)
		for br in a.branches:
			var tip: Vector2i = br[br.size() - 1]
			_check(bosses.has(tip), "%s: a boss yard at the tip %s" % [z, tip])
			var neighbours := 0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				neighbours += 1 if open.has(tip + d) else 0
			_check(neighbours == 1, "%s: the tip %s is a leaf" % [z, tip])
			_check(br.size() >= 4 and br.size() <= 5, "%s: a branch of 4 to 5 cells" % z)
		_check(a.hoard_gate.length() <= 1500.0, "%s: the Hoard Gate is near the middle" % z)
		for p in a.places():
			for o in a.obstacles:
				_check(not o.rect.has_point(p), "%s: place %s is not inside a wall" % [z, p])
		for i in a.camps.size():
			for j in range(i + 1, a.camps.size()):
				_check(Vector2(a.camps[i].center - a.camps[j].center).length() >= 600.0, "%s: camps %d and %d keep apart" % [z, i, j])
		for pt in a.patrols:
			for p in pt.loop:
				_check(a.is_open(p), "%s: a patrol walks on open ground" % z)
		_check(a.is_open(a.gate) and not a.is_open(Vector2i(-5900, -5900)), "%s: the gate is open, the far corner solid" % z)
