extends SceneTree
## Golden trace of CourtyardLayout (where things stand in the castle) for the TypeScript port.
##   godot --headless --path . --script res://tools/golden/trace_courtyard.gd -- <out.json>
## Every query of data/kingdom/courtyard.tres: the places' rectangles, the quarters, the spots, the fences and walls, and
## quarter_at, in_hall and yard_at over a grid of points.

const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_courtyard.json"
	var ids := ["online", "arena", "duel_pit", "nope"]
	var spots := LAYOUT.spots()
	var spot_ids: Array = spots.map(func(s): return str(s.id))
	var rects := {}
	for id in ids:
		rects["yard_" + id] = LAYOUT.yard_rect(StringName(id))
	for id in spot_ids:
		rects["lectern_" + id] = LAYOUT.lectern_of(StringName(id))
	var points: Array = []
	var grid: Array = []
	for x in range(-1500, 1501, 150):
		for y in range(-1100, 1101, 100):
			points.append(Vector2i(x, y))
			grid.append({"quarter": str(LAYOUT.quarter_at(Vector2i(x, y))), "hall": LAYOUT.in_hall(Vector2i(x, y)), "yard": str(LAYOUT.yard_at(Vector2i(x, y)))})
	var quarters := {}
	for q in LAYOUT.quarters:
		quarters[str(q.id)] = LAYOUT.quarter(q.id)
	GoldenCodec.write(out_path, {
		"rects": rects, "points": points, "grid": grid, "quarters": quarters, "spots": spots, "spot_ids": spot_ids,
		"marshal_yard": LAYOUT.marshal_yard(), "pit_yard": LAYOUT.pit_yard(), "great_hall": LAYOUT.great_hall(), "keep_steps": LAYOUT.keep_steps(),
		"keep_front": LAYOUT.keep_front(), "keep_sides": LAYOUT.keep_sides(), "hall_door": LAYOUT.hall_door(), "map_yard": LAYOUT.map_yard(),
		"hall_solid": LAYOUT.hall_solid(), "stands_spot": LAYOUT.stands_spot(), "fence": LAYOUT.fence(), "duel_fence": LAYOUT.duel_fence(),
		"north_wall": LAYOUT.north_wall(), "east_wall": LAYOUT.east_wall(), "south_wall": LAYOUT.south_wall(),
		"outline_cuts": LAYOUT.outline_cuts(), "dressing_walls": LAYOUT.dressing_walls(), "open_world_lane": LAYOUT.open_world_lane(),
		"marks": [CourtyardLayout.duel_mark_of(&"east"), CourtyardLayout.duel_mark_of(&"west"), CourtyardLayout.mark_ids(0), CourtyardLayout.mark_ids(1), CourtyardLayout.mark_ids(3)],
	})
	quit(0)
