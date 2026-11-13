class_name WorldGenerator
extends RefCounted
## Makes a region's map from its data and a seed (docs/design/open-world.md): a
## lattice of cells, the outpost at the south, the leaning gate at the north,
## the camps, landmarks and the Crypt's mouth in cells of their own, a few fat
## obstacles between them (monsters have no pathfinding, so walls stay sparse)
## and the ground in patches. Integer math, the dungeon generator's random
## numbers (DungeonRng), so Online sends only the seed. Numbers Proposed.

## The soldiers a camp of each purpose holds: rank -> count (the Fighter camp's Fighter is added by `fighter`).
const PACKS := {
	&"cook": {&"grunt": 5, &"champion": 1},
	&"gambling": {&"grunt": 6, &"champion": 1},
	&"smithy": {&"grunt": 4, &"champion": 2},
	&"bomb_shed": {&"grunt": 5, &"champion": 1, &"elite": 1},
	&"pig_pen": {&"grunt": 4, &"champion": 1},
	# The orcs' camps (Warcamp marches).
	&"warband": {&"grunt": 5, &"champion": 2},
	&"blood_pit": {&"grunt": 5, &"champion": 2},
	&"war_forge": {&"grunt": 4, &"champion": 2, &"elite": 1},
	&"drum_hall": {&"grunt": 5, &"champion": 1, &"elite": 1},
	&"wolf_pen": {&"grunt": 4, &"champion": 2},
	# The Deepmoss (troll lands)
	&"stew_pit": {&"grunt": 4, &"champion": 2},
	&"toll_bridge": {&"grunt": 5, &"champion": 1, &"elite": 1},
	&"quarry": {&"grunt": 4, &"champion": 2},
	&"moss_farm": {&"grunt": 5, &"champion": 1},
	&"bone_den": {&"grunt": 4, &"champion": 1, &"elite": 1},
}
## How many of a camp's or a patrol's Grunts carry the race's bow (Ricardo 2026-11-06: a single archer per pack, so the
## arrows' poise never stacks into a stagger lock). The Grunt that carries it is the second of the pack.
const ARCHERS_PER_PACK := 1
## The ground kinds and how often a fresh patch picks each.
const GROUNDS := {&"moss": 46, &"mud": 22, &"water": 10, &"reeds": 12, &"rocks": 6, &"midden": 4}
const CAMP_RADIUS := 280
## A cell's places keep this far from an obstacle, and from each other.
const CLEAR_PX := 430
const MAX_PARTY := 4
## Where the four braziers stand round the outpost: angles (degrees, 270 is north) and radius.
const BRAZIER_ANGLES: Array[int] = [205, 240, 300, 335]
const BRAZIER_RADIUS := 240
## The arena posts of Gutrot's yard: how far from its heart, and their size.
const POST_DISTANCE := 230
const POST_SIZE := 70


static func generate(region: WorldRegion, seed_value: int, party_size := 1, monster_level := 0) -> WorldMap:
	var rng := DungeonRng.new(seed_value * 977 + 31)
	var map := WorldMap.new()
	map.region = region
	map.seed_value = seed_value
	map.party_size = clampi(party_size, 1, MAX_PARTY)
	map.monster_level = clampi(monster_level if monster_level > 0 else region.levels.x, region.levels.x, region.levels.y)
	map.half_px = region.half_px
	var n := region.cells
	var cell := region.half_px * 2 / n
	# The outpost in the middle of the south row, the leaning gate north of the middle.
	var outpost_cell := Vector2i(n / 2, n - 1)
	var gate_cell := Vector2i(n / 2, 0)
	map.outpost = _cell_point(map, outpost_cell, cell, Vector2i.ZERO)
	map.spawn = map.outpost + Vector2i(0, -60)
	map.waypoint = map.outpost + Vector2i(0, -150)
	map.region_gate = _cell_point(map, gate_cell, cell, Vector2i.ZERO)
	# Cells for the camps and landmarks: not next to the outpost or the gate.
	var free: Array = []
	for cy in n:
		for cx in n:
			var at := Vector2i(cx, cy)
			if _cheb(at, outpost_cell) >= 2 and _cheb(at, gate_cell) >= 1:
				free.append(at)
	free = rng.shuffled(free)
	var taken := 0
	map.crypt_gate = _cell_point(map, free[taken], cell, Vector2i(250, 250))
	taken += 1
	map.hoard_gate = _cell_point(map, free[taken], cell, Vector2i(250, 250))
	taken += 1
	map.mast = _cell_point(map, free[taken], cell, Vector2i(250, 250))
	taken += 1
	map.spring = _cell_point(map, free[taken], cell, Vector2i(250, 250))
	taken += 1
	var fighters := RaceFighters.of_race(_race_of(region))
	for k in region.camp_purposes.size():
		var purpose := region.camp_purposes[k]
		var center := _cell_point(map, free[taken], cell, Vector2i(220, 220))
		taken += 1
		map.camps.append(_make_camp(map, rng, k, purpose, center, fighters))
	for id in region.boss_camps:
		var heart := _cell_point(map, free[taken], cell, Vector2i(160, 160))
		taken += 1
		map.camps.append(_make_boss_camp(map, map.camps.size(), id, heart))
	_make_patrols(map, rng)
	_make_hard_and_ambush(map, fighters)
	map.quartermaster = map.outpost + Vector2i(150, 70)
	map.board = map.outpost + Vector2i(-150, -60)
	# The braziers at the outpost, one a boss, in an arc round the leaning gate.
	for a in BRAZIER_ANGLES:
		var step: int = a * CombatSim.ORBIT_STEPS / 360
		map.braziers.append(map.outpost + Vector2i(CombatSim.ORBIT_COS[step] * BRAZIER_RADIUS / 1000,
			CombatSim.ORBIT_COS[(step + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS] * BRAZIER_RADIUS / 1000))
	_make_obstacles(map, rng, cell, free.slice(taken))
	_make_ground(map, rng)
	_make_decor(map, rng)
	return map


## The arena of a race's god (docs/design/goblin-lands.md, section 5): one yard round the middle with the god in it,
## the party at the south end, the waypoint a few steps behind them (Interact there leaves). The landmarks of a
## zone stand far off the map so nothing can be used by accident.
static func generate_arena(region: WorldRegion, seed_value: int, party_size := 1, monster_level := 0) -> WorldMap:
	var map := WorldMap.new()
	map.region = region
	map.seed_value = seed_value
	map.arena = true
	map.party_size = clampi(party_size, 1, MAX_PARTY)
	map.monster_level = clampi(monster_level if monster_level > 0 else region.levels.x, region.levels.x, region.levels.y)
	map.half_px = region.half_px
	var far := Vector2i(99000, 99000)
	map.mast = far
	map.spring = far
	map.crypt_gate = far
	map.hoard_gate = far
	map.region_gate = far
	map.outpost = Vector2i(0, region.half_px - 200)
	map.outpost_radius = 0
	map.spawn = map.outpost
	map.waypoint = map.outpost + Vector2i(0, 120)
	var god_unit := String(region.god.unit).trim_prefix(region.unit_prefix)
	map.camps.append({"id": 0, "purpose": &"boss", "boss": StringName(god_unit), "god": true,
		"center": Vector2i(0, -300), "radius": region.boss_radius, "chest": Vector2i(0, 400), "fighter": false,
		"spawns": [{"rank": &"boss", "unit": region.god.unit, "tile": Vector2i.ZERO, "pos": Vector2i(0, -300),
			"fighter": &""}]})
	var n := maxi(map.half_px * 2 / WorldMap.PATCH_PX, 1)
	for r in n:
		var row := []
		for c in n:
			var d := maxi(absi(c - n / 2), absi(r - n / 2))
			row.append(&"midden" if d <= 1 else &"mud")
		map.ground.append(row)
	return map


static func _race_of(region: WorldRegion) -> StringName:
	var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % region.theme)
	return theme.race


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## The middle of a cell, moved by up to `jitter` pixels each way.
static func _cell_point(map: WorldMap, at: Vector2i, cell: int, jitter: Vector2i) -> Vector2i:
	var rng := DungeonRng.new(map.seed_value * 131 + at.x * 17 + at.y * 53 + jitter.x)
	var p := Vector2i(-map.half_px + at.x * cell + cell / 2, -map.half_px + at.y * cell + cell / 2)
	if jitter != Vector2i.ZERO:
		p += Vector2i(rng.range_int(-jitter.x, jitter.x), rng.range_int(-jitter.y, jitter.y))
	return p


static func _make_camp(map: WorldMap, rng: DungeonRng, index: int, purpose: StringName, center: Vector2i,
		fighters: Array[RaceFighterData]) -> Dictionary:
	var camp := {"id": index, "purpose": purpose, "center": center, "radius": CAMP_RADIUS,
		"chest": center + Vector2i(0, -40), "fighter": purpose == map.region.fighter_camp and not fighters.is_empty(),
		"spawns": []}
	var pack: Dictionary = map.region.packs.get(purpose, PACKS.get(purpose, PACKS[&"cook"]))
	for rank in [&"grunt", &"champion", &"elite"]:
		var count := int(pack.get(rank, 0))
		if rank == &"grunt":
			count += count * 35 * (map.party_size - 1) / 100
		for i in count:
			var spawn := _spawn(rng, center, rank, camp.spawns.size(), &"")
			spawn["archer"] = rank == &"grunt" and i >= 1 and i <= ARCHERS_PER_PACK
			camp.spawns.append(spawn)
	if camp.fighter:
		var picked := fighters[rng.range_int(0, fighters.size() - 1)]
		camp.spawns.append(_spawn(rng, center, &"fighter", camp.spawns.size(), picked.id))
	return camp


## Hard camps and the wandering ambush (open-world.md section 4), from a random stream of their own so the rest of
## the map is the same as before: `region.hard_camps` ordinary camps are marked `hard`, and one Race Fighter is
## named to ambush the party. Numbers Proposed.
static func _make_hard_and_ambush(map: WorldMap, fighters: Array[RaceFighterData]) -> void:
	var rng := DungeonRng.new(map.seed_value * 613 + 71)
	var plain: Array = []
	for c in map.camps:
		if not c.has("boss"):
			plain.append(c)
	plain = rng.shuffled(plain)
	for i in mini(map.region.hard_camps, plain.size()):
		plain[i]["hard"] = true
	if not fighters.is_empty() and map.region.ambush_after_ticks > 0:
		map.ambush = {"fighter": fighters[rng.range_int(0, fighters.size() - 1)].id,
			"after": map.region.ambush_after_ticks, "angle": rng.range_int(0, 359)}


## Patrols (open-world.md): groups of 2 to 3 that walk there and back between two camps, by a bend in the middle.
static func _make_patrols(map: WorldMap, rng: DungeonRng) -> void:
	var camps: Array[Dictionary] = []
	for c in map.camps:
		if not c.has("boss"):
			camps.append(c)
	if camps.size() < 2:
		return
	for i in map.region.patrol_count:
		var a: Vector2i = camps[i % camps.size()].center + Vector2i(170, 170)
		var b: Vector2i = camps[(i + 2) % camps.size()].center + Vector2i(170, 170)
		var mid := (a + b) / 2 + Vector2i(rng.range_int(-350, 350), rng.range_int(-350, 350))
		var patrol := {"id": i, "loop": [a, mid, b, mid] as Array[Vector2i], "spawns": []}
		var ranks: Array[StringName] = [&"grunt", &"grunt"]
		if i % 2 == 0:
			ranks.append(&"champion")
		for k in ranks.size():
			patrol.spawns.append({"rank": ranks[k], "tile": Vector2i(k % 3, 0), "off": Vector2i(-70 + 70 * k, 40 * (k % 2)),
				"archer": ranks[k] == &"grunt" and k >= 1 and k <= ARCHERS_PER_PACK})
		map.patrols.append(patrol)


## A field boss's yard (docs/design/goblin-lands.md, section 4): the boss alone at its heart; FieldBoss brings the
## rest (piglets, fires, plates). Gutrot's yard also holds four posts.
static func _make_boss_camp(map: WorldMap, index: int, id: StringName, center: Vector2i) -> Dictionary:
	var radius := map.region.boss_radius
	var camp := {"id": index, "purpose": &"boss", "boss": id, "center": center, "radius": radius,
		"chest": center + Vector2i(0, (-1 if center.y > 0 else 1) * (radius - 150)), "fighter": false,
		"spawns": [{"rank": &"boss", "unit": StringName("%s%s" % [map.region.unit_prefix, id]), "tile": Vector2i.ZERO, "pos": center,
			"fighter": &""}]}
	if id == &"gutrot":
		for k in 4:
			var at := center
			var step := (k * 2 + 1) * CombatSim.ORBIT_STEPS / 8
			at += Vector2i(CombatSim.ORBIT_COS[step] * POST_DISTANCE / 1000,
				CombatSim.ORBIT_COS[(step + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS] * POST_DISTANCE / 1000)
			map.obstacles.append({"rect": Rect2i(at - Vector2i(POST_SIZE, POST_SIZE) / 2, Vector2i(POST_SIZE, POST_SIZE)),
				"kind": &"post", "camp": index})
	return camp


## A soldier's place on a ring round the camp's heart; `tile.x` varies its gear.
static func _spawn(rng: DungeonRng, center: Vector2i, rank: StringName, k: int, fighter: StringName) -> Dictionary:
	var angle := rng.range_int(0, 359)
	var r := rng.range_int(110, 230)
	var offset := Vector2i(CombatSim.ORBIT_COS[angle * CombatSim.ORBIT_STEPS / 360] * r / 1000,
		CombatSim.ORBIT_COS[(angle * CombatSim.ORBIT_STEPS / 360 + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS] * r / 1000)
	return {"rank": rank, "tile": Vector2i(k % 3, 0), "pos": center + offset, "fighter": fighter}


static func _make_obstacles(map: WorldMap, rng: DungeonRng, cell: int, spare: Array) -> void:
	var kinds := [&"reeds", &"wagon", &"crates", &"boat", &"reeds"]
	var avoid: Array[Vector2i] = map.places()
	avoid.append(map.outpost)
	for c in map.camps:
		if c.has("boss"):
			for d in [Vector2i(-350, 0), Vector2i(350, 0), Vector2i(0, -350), Vector2i(0, 350)]:
				avoid.append(c.center + d)
	for at in spare + _all_cells(map):
		if rng.chance(55):
			continue
		for i in rng.range_int(1, 2):
			var size := Vector2i(rng.range_int(140, 320), rng.range_int(110, 240))
			var c := _cell_point(map, at, cell, Vector2i.ZERO) + Vector2i(rng.range_int(-380, 380), rng.range_int(-380, 380))
			var rect := Rect2i(c - size / 2, size)
			if _clear(map, rect, avoid):
				map.obstacles.append({"rect": rect, "kind": kinds[rng.range_int(0, kinds.size() - 1)]})


static func _all_cells(map: WorldMap) -> Array:
	var out := []
	for cy in map.region.cells:
		for cx in map.region.cells:
			out.append(Vector2i(cx, cy))
	return out


## Whether `rect` keeps clear of every place in `avoid`, the outpost's ring, the map edge and other obstacles.
static func _clear(map: WorldMap, rect: Rect2i, avoid: Array[Vector2i]) -> bool:
	if not map.bounds().grow(-200).encloses(rect):
		return false
	var grown := rect.grow(CLEAR_PX)
	for p in avoid:
		if grown.has_point(p):
			return false
	if rect.grow(map.outpost_radius).has_point(map.outpost):
		return false
	for o in map.obstacles:
		if rect.grow(120).intersects(o.rect):
			return false
	return true


static func _make_ground(map: WorldMap, rng: DungeonRng) -> void:
	var n := map.half_px * 2 / WorldMap.PATCH_PX
	for r in n:
		var row := []
		for c in n:
			var kind: StringName = rng.pick_weighted(map.region.ground_weights if not map.region.ground_weights.is_empty() else GROUNDS)
			if rng.chance(55) and c > 0:
				kind = row[c - 1]
			elif rng.chance(55) and r > 0:
				kind = map.ground[r - 1][c]
			row.append(kind)
		map.ground.append(row)
	# The places stand on dry ground: the outpost on moss, camps on mud.
	_set_ground(map, map.outpost, &"moss", 1)
	_set_ground(map, map.crypt_gate, &"rocks", 0)
	_set_ground(map, map.hoard_gate, &"midden", 0)
	_set_ground(map, map.mast, &"moss", 0)
	_set_ground(map, map.spring, &"moss", 0)
	for camp in map.camps:
		_set_ground(map, camp.center, &"mud", 0)


static func _set_ground(map: WorldMap, p: Vector2i, kind: StringName, grow: int) -> void:
	var n: int = map.ground.size()
	var c0 := clampi((p.x + map.half_px) / WorldMap.PATCH_PX, 0, n - 1)
	var r0 := clampi((p.y + map.half_px) / WorldMap.PATCH_PX, 0, n - 1)
	for r in range(maxi(r0 - grow, 0), mini(r0 + grow, n - 1) + 1):
		for c in range(maxi(c0 - grow, 0), mini(c0 + grow, n - 1) + 1):
			map.ground[r][c] = kind


## What each purpose puts round its heart: kind and offset, drawn by the view.
const CAMP_DECOR := {
	&"cook": [[&"cauldron", Vector2i(0, 0)], [&"rack", Vector2i(-150, -60)], [&"tent", Vector2i(140, -110)], [&"fire", Vector2i(0, 70)]],
	&"gambling": [[&"barrel", Vector2i(0, 0)], [&"tent", Vector2i(-160, -100)], [&"banner", Vector2i(150, -90)], [&"fire", Vector2i(70, 80)]],
	&"smithy": [[&"anvil", Vector2i(0, 0)], [&"tent", Vector2i(150, -110)], [&"fire", Vector2i(-90, 50)], [&"banner", Vector2i(-150, -90)]],
	&"bomb_shed": [[&"bomb_crate", Vector2i(0, 0)], [&"tent", Vector2i(-150, -110)], [&"bomb_crate", Vector2i(120, 60)], [&"fire", Vector2i(-50, 90)]],
	&"pig_pen": [[&"pen", Vector2i(0, 0)], [&"tent", Vector2i(160, -110)], [&"banner", Vector2i(-150, -90)], [&"fire", Vector2i(-80, 80)]],
	&"warband": [[&"banner", Vector2i(0, 0)], [&"tent", Vector2i(-160, -100)], [&"tent", Vector2i(160, -100)], [&"fire", Vector2i(0, 80)]],
	&"blood_pit": [[&"pen", Vector2i(0, 0)], [&"banner", Vector2i(-150, -90)], [&"banner", Vector2i(150, -90)], [&"fire", Vector2i(70, 90)]],
	&"war_forge": [[&"anvil", Vector2i(0, 0)], [&"fire", Vector2i(-100, 40)], [&"tent", Vector2i(150, -110)], [&"rack", Vector2i(-150, -90)]],
	&"drum_hall": [[&"barrel", Vector2i(0, 0)], [&"barrel", Vector2i(60, 40)], [&"tent", Vector2i(-160, -100)], [&"banner", Vector2i(150, -90)], [&"fire", Vector2i(-60, 80)]],
	&"wolf_pen": [[&"pen", Vector2i(0, 0)], [&"rack", Vector2i(150, -90)], [&"tent", Vector2i(-160, -100)], [&"fire", Vector2i(80, 80)]],
	&"stew_pit": [[&"cauldron", Vector2i(0, 0)], [&"cauldron", Vector2i(-130, 50)], [&"rack", Vector2i(140, -70)], [&"fire", Vector2i(0, 80)]],
	&"toll_bridge": [[&"barrel", Vector2i(0, 0)], [&"banner", Vector2i(-150, -90)], [&"banner", Vector2i(150, -90)], [&"fire", Vector2i(60, 80)]],
	&"quarry": [[&"anvil", Vector2i(0, 0)], [&"bomb_crate", Vector2i(130, 50)], [&"rack", Vector2i(-150, -60)], [&"fire", Vector2i(-80, 80)]],
	&"moss_farm": [[&"pen", Vector2i(0, 0)], [&"tent", Vector2i(150, -110)], [&"rack", Vector2i(-150, -70)], [&"fire", Vector2i(70, 80)]],
	&"bone_den": [[&"tent", Vector2i(-150, -110)], [&"rack", Vector2i(0, 0)], [&"banner", Vector2i(150, -90)], [&"fire", Vector2i(-60, 80)]],
}


static func _make_decor(map: WorldMap, rng: DungeonRng) -> void:
	for camp in map.camps:
		for d in map.region.decor.get(camp.purpose, CAMP_DECOR.get(camp.purpose, [])):
			map.decor.append({"kind": d[0], "pos": camp.center + d[1], "seed": rng.next_int() & 0xFFFF,
				"camp": camp.id})
	for camp in map.camps:
		if camp.get("hard", false):
			map.decor.append({"kind": &"hard_banner", "pos": camp.center + Vector2i(0, -200), "seed": camp.id, "camp": camp.id})
	# The outpost: a ring of cart walls with a gap to the north, a lit sign, the board, the waypoint.
	map.decor.append({"kind": &"waypoint", "pos": map.waypoint, "seed": 1, "camp": -1})
	map.decor.append({"kind": &"board", "pos": map.board, "seed": 2, "camp": -1})
	map.decor.append({"kind": &"quartermaster", "pos": map.quartermaster, "seed": 6, "camp": -1})
	map.decor.append({"kind": &"sign", "pos": map.outpost + Vector2i(150, -60), "seed": 3, "camp": -1})
	map.decor.append({"kind": &"fire", "pos": map.outpost + Vector2i(0, 40), "seed": 4, "camp": -1})
	for k in 8:
		var a := k * CombatSim.ORBIT_STEPS / 8
		if k == 6:
			continue
		var r := map.outpost_radius - 40
		map.decor.append({"kind": &"cart", "seed": k + 10, "camp": -1,
			"pos": map.outpost + Vector2i(CombatSim.ORBIT_COS[a] * r / 1000,
				CombatSim.ORBIT_COS[(a + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS] * r / 1000)})
	# Reed clumps and stones scattered on the ground kinds that grow them.
	for i in 120:
		var p := Vector2i(rng.range_int(-map.half_px + 100, map.half_px - 100), rng.range_int(-map.half_px + 100, map.half_px - 100))
		var g := map.ground_at(p)
		var kind: StringName = {&"reeds": &"reed", &"water": &"reed", &"moss": &"tuft", &"mud": &"puddle",
			&"rocks": &"stone", &"midden": &"junk"}[g]
		if _near_place(map, p, 200):
			continue
		map.decor.append({"kind": kind, "pos": p, "seed": rng.next_int() & 0xFFFF, "camp": -1})


static func _near_place(map: WorldMap, p: Vector2i, px: int) -> bool:
	for q in map.places():
		if absi(q.x - p.x) < px and absi(q.y - p.y) < px:
			return true
	return false
