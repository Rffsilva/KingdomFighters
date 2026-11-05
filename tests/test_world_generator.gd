extends SceneTree
## Headless tests for the Open World's map generator (WorldGenerator): the same seed gives the same
## map, every place is inside the map and clear of the obstacles, every place can be walked to
## (a flood fill over the walls), camps keep apart and hold their packs, the party size grows
## the packs, and the ground is filled. Run with:
##   godot --headless --path . --script res://tests/test_world_generator.gd

const REGION: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const SEEDS := 60

var _failures: Array[String] = []


func _init() -> void:
	_test_determinism()
	_test_places()
	_test_reachable()
	_test_camps()
	_test_party()
	_test_ground()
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
		parts.append("%s%s%d" % [c.purpose, c.center, c.spawns.size()])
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
		_check(m.camps.size() == REGION.camp_purposes.size() + REGION.boss_camps.size(), "seed %d has every camp" % s)
		for p in m.places():
			_check(m.bounds().grow(-100).has_point(p), "seed %d: place %s is inside the map" % [s, p])
			for o in m.obstacles:
				_check(not o.rect.grow(60).has_point(p), "seed %d: place %s is clear of obstacle %s" % [s, p, o.rect])
		for o in m.obstacles:
			_check(m.bounds().encloses(o.rect), "seed %d: obstacle %s inside the map" % [s, o.rect])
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
				_check(maxi(absi(d.x), absi(d.y)) >= 700, "seed %d: camps %d and %d keep apart" % [s, a, b])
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
