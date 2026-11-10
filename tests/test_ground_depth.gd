extends SceneTree
## Ground depth (2026-11-10, view only): the floors' steps, the land's terraces and the
## Survivor field's shelves come from the map alone (so every player sees the same ones and
## nothing moves between frames), stay low enough to walk over, and keep clear of what they must.

const DungeonPainter := preload("res://scripts/game/dungeon_painter.gd")
const WorldPainter := preload("res://scripts/game/world_painter.gd")
const Survivors := preload("res://scripts/game/survivors.gd")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")


func _initialize() -> void:
	var failures := 0
	failures += _dungeon()
	failures += _terraces()
	failures += _shelves()
	# View only: a step the feet don't follow has to stay low.
	for h in [DungeonPainter.STEP_HEIGHT, WorldPainter.TERRACE_HEIGHT, Survivors.SHELF_HEIGHT]:
		if h < 6.0 or h > 18.0:
			print("FAIL a step is ", h, " px: too low to read or too tall to walk over without climbing")
			failures += 1
	for h in WorldPainter.ARENA_STEPS:
		if h < 6.0 or h > 18.0:
			print("FAIL an arena step is ", h, " px")
			failures += 1
	if WorldPainter.ARENA_RINGS.size() != WorldPainter.ARENA_STEPS.size():
		print("FAIL every arena ring needs its step height")
		failures += 1
	failures += _platform_and_kerbs()
	print("test_ground_depth: ", "ok" if failures == 0 else "%d failures" % failures)
	quit(1 if failures > 0 else 0)


func _dungeon() -> int:
	var failures := 0
	var stepped := 0
	var view := ArenaView.new()
	for theme_id in [&"crypt", &"graveyard", &"warcamp"]:
		var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % theme_id)
		var map := DungeonGenerator.generate(theme, 3, 7, 2, 10)
		var painter := DungeonPainter.new(map, STYLE, view, null, theme_id)
		var again := DungeonPainter.new(DungeonGenerator.generate(theme, 3, 7, 2, 10), STYLE, view, null, theme_id)
		for y in map.size.y:
			for x in map.size.x:
				var t := Vector2i(x, y)
				var level := painter.level_at(t)
				if level != again.level_at(t):
					print("FAIL ", theme_id, ": the same map gave two floor levels at ", t)
					return failures + 1
				if level == 0:
					continue
				stepped += 1
				var room := map.room_at(t)
				if not map.is_floor(t) or room < 0:
					print("FAIL ", theme_id, ": a step outside a room's floor at ", t)
					failures += 1
				elif map.rooms[room].kind == &"trap":
					print("FAIL ", theme_id, ": a trap room's floor is stepped at ", t)
					failures += 1
				elif not map.rooms[room].rect.grow(-DungeonPainter.STEP_INSET).has_point(t):
					print("FAIL ", theme_id, ": a step on a room's rim (doors and the walk along the walls stay level) at ", t)
					failures += 1
				if absi(level) > 2:
					print("FAIL ", theme_id, ": level ", level, " at ", t)
					failures += 1
		# A co-op descent's plain floor has no steps.
		var plain := DungeonPainter.new(map, STYLE, view, null, theme_id, true)
		for room in map.rooms:
			if plain.level_at(room.rect.get_center()) != 0:
				print("FAIL ", theme_id, ": the low detail floor is stepped")
				failures += 1
				break
	view.free()
	if stepped == 0:
		print("FAIL no dungeon floor has a step")
		failures += 1
	return failures


func _terraces() -> int:
	var failures := 0
	var pieces := 0
	for y in range(-20, 20):
		for x in range(-20, 20):
			var a := Depth.cell_ledges(x, y, 64.0, WorldPainter.hill_height, WorldPainter.TERRACE_LEVELS, WorldPainter.TERRACE_WOBBLE)
			var b := Depth.cell_ledges(x, y, 64.0, WorldPainter.hill_height, WorldPainter.TERRACE_LEVELS, WorldPainter.TERRACE_WOBBLE)
			if a != b:
				print("FAIL a cell's ledges changed between two calls at ", Vector2i(x, y))
				return failures + 1
			for piece in a:
				pieces += 1
				var cell := Rect2(Vector2(x, y) * 64.0, Vector2(64.0, 64.0)).grow(0.01)
				if not cell.has_point(piece[0]) or not cell.has_point(piece[1]):
					print("FAIL a ledge leaves its cell at ", Vector2i(x, y))
					failures += 1
				# A contour that leaves a cell through an edge enters the next one at the same point.
				for end in [piece[0], piece[1]]:
					var p: Vector2 = end
					var next := Vector2i(x, y)
					if is_equal_approx(p.x, x * 64.0):
						next.x -= 1
					elif is_equal_approx(p.x, (x + 1) * 64.0):
						next.x += 1
					elif is_equal_approx(p.y, y * 64.0):
						next.y -= 1
					else:
						next.y += 1
					var met := false
					for other in Depth.cell_ledges(next.x, next.y, 64.0, WorldPainter.hill_height, WorldPainter.TERRACE_LEVELS, WorldPainter.TERRACE_WOBBLE):
						if p.is_equal_approx(other[0]) or p.is_equal_approx(other[1]):
							met = true
					if not met:
						print("FAIL a ledge ends in the middle of the land at ", p)
						failures += 1
	# Shelves, not a maze: ledges cross a small share of the cells.
	if pieces < 40 or pieces > 500:
		print("FAIL ", pieces, " ledge pieces in 1600 cells")
		failures += 1
	return failures


func _shelves() -> int:
	var counts := {-1: 0, 0: 0, 1: 0}
	for y in range(-24, 24):
		for x in range(-24, 24):
			var level := Survivors.shelf_at(Vector2i(x, y))
			if not counts.has(level) or level != Survivors.shelf_at(Vector2i(x, y)):
				print("FAIL the Survivor field's shelf at ", Vector2i(x, y), " is ", level)
				return 1
			counts[level] += 1
	# Mostly the middle shelf, with real low and high ground.
	if counts[0] < counts[-1] or counts[0] < counts[1] or counts[-1] < 60 or counts[1] < 60:
		print("FAIL the Survivor field's shelves are lopsided: ", counts)
		return 1
	return 0


## The plain arena's platform keeps to the lane and off the arena's rim, a small arena has
## none, and a rug shrinks to one floor level.
func _platform_and_kerbs() -> int:
	var failures := 0
	var CourtyardPainter = load("res://scripts/game/courtyard_painter.gd")
	var Dressing = load("res://scripts/game/dungeon_dressing.gd")
	for h in [ArenaView.PLATFORM_HEIGHT, CourtyardPainter.KERB_HEIGHT, CourtyardPainter.DAIS_HEIGHT]:
		if h < 6.0 or h > 18.0:
			print("FAIL a platform, kerb or dais is ", h, " px")
			failures += 1
	var cells := ArenaView.platform_cells(16, 9)
	if not cells.has_area() or cells.position.x < 1 or cells.end.x > 15 or cells.position.y < 1 or cells.end.y > 8:
		print("FAIL the platform ", cells, " must lie inside a 16 by 9 arena's rim")
		failures += 1
	if ArenaView.platform_cells(5, 9).has_area() or ArenaView.platform_cells(16, 4).has_area():
		print("FAIL a small arena has no platform")
		failures += 1
	# A room 9 by 7 whose middle (2 tiles in) is raised: a rug 7 by 3 shrinks to the middle.
	var raised := Rect2i(2, 2, 5, 3)
	var level_at := func(t: Vector2i) -> int: return 1 if raised.has_point(t) else 0
	var fitted: Rect2i = Dressing.level_rect(Rect2i(1, 2, 7, 3), level_at)
	if fitted != Rect2i(2, 2, 5, 3):
		print("FAIL a rug over a step became ", fitted)
		failures += 1
	if Dressing.level_rect(Rect2i(3, 2, 3, 3), level_at) != Rect2i(3, 2, 3, 3):
		print("FAIL a rug on one level must stay as it is")
		failures += 1
	return failures
