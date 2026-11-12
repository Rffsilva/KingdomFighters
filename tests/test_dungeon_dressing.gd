extends SceneTree
## Headless tests for the dungeon set dressing (art only): every look's props
## are well formed, placement is the same for the same seed and differs between
## seeds, wall art and lights sit on wall faces that look onto the floor, and
## dressing never changes the map's solid walls. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_dressing.gd

const Dressing := preload("res://scripts/game/dungeon_dressing.gd")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const LOOKS: DungeonLooks = preload("res://art/style/dungeon_looks.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const THEMES: Array[DungeonTheme] = [preload("res://data/dungeons/themes/crypt.tres"),
		preload("res://data/dungeons/themes/graveyard.tres"),
		preload("res://data/dungeons/themes/warcamp.tres"), preload("res://data/dungeons/themes/troll_caverns.tres"),
		preload("res://data/dungeons/themes/ember_forge.tres"), preload("res://data/dungeons/themes/dragons_roost.tres")]

var _failures: Array[String] = []


func _init() -> void:
	var view := ArenaView.new()
	for theme in THEMES:
		var look := LOOKS.look_of(theme.id)
		_check(look != null, "%s has a look" % theme.id)
		if look == null:
			continue
		_test_props(theme, look)
		_test_placement(theme, look, view)
	_test_gust(view)
	if _failures.is_empty():
		print("test_dungeon_dressing: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)



## Torches knocked by Skills: a Special near a torch ducks and leans its flame away, a Combo hit does not, and it stands again.
func _test_gust(view: ArenaView) -> void:
	var theme: DungeonTheme = THEMES[0]
	var map := DungeonGenerator.generate(theme, 3, 7, 2, 10)
	var d := Dressing.new(map, LOOKS.look_of(theme.id), STYLE, view, map.wall_rects(), 22.0)
	var torch := Vector2(500, 300)
	d.gust(torch + Vector2(-60, 0), ImpactWeight.RUNG_COMBO, 100)
	_check(d.gust_at(torch, 100) == Vector2.ZERO, "a Combo hit leaves the torches alone")
	d.gust(torch + Vector2(-60, 0), ImpactWeight.RUNG_SPECIAL, 100)
	var g := d.gust_at(torch, 102)
	_check(g.x > 0.4 and g.y > 0.0, "a Special nearby ducks the flame and leans it away (%s)" % g)
	_check(d.gust_at(torch + Vector2(900, 0), 102) == Vector2.ZERO, "a far torch is not knocked")
	_check(d.gust_at(torch, 100 + Dressing.GUST_TICKS) == Vector2.ZERO, "the flame stands again")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_props(theme: DungeonTheme, look: DungeonLook) -> void:
	_check(look.props.size() >= 10, "%s has a set of dressing" % theme.id)
	var placements := {}
	for p in look.props:
		placements[p.placement] = true
		var known: Array[StringName] = Dressing.FLOOR_KINDS if p.placement == "floor" \
			else (Dressing.WALL_KINDS if p.placement == "wall" else Dressing.ROOM_KINDS)
		_check(known.has(p.kind), "%s: %s is a %s kind" % [theme.id, p.kind, p.placement])
		_check(p.every >= 1, "%s: %s has a density" % [theme.id, p.kind])
		for r in p.rooms:
			_check(Dressing.ROOMS.has(r), "%s: %s names a real room kind (%s)" % [theme.id, p.kind, r])
		if p.light.a > 0.0:
			_check(p.light_radius > 0.0, "%s: a light has a radius" % theme.id)
	for need in ["floor", "wall"]:
		_check(placements.has(need), "%s has %s dressing" % [theme.id, need])
	var wall_kinds := {}
	for p in look.props:
		if p.placement == "wall":
			wall_kinds[p.kind] = true
	_check(wall_kinds.size() >= 4, "%s has several kinds of wall art" % theme.id)


func _signature(d) -> Array:
	var out := []
	for item in d.wall_items:
		out.append([item.wall, item.pos, item.prop.kind, item.h])
	for rug in d.rugs:
		out.append([rug.rect, rug.prop.kind])
	return out


func _test_placement(theme: DungeonTheme, look: DungeonLook, view: ArenaView) -> void:
	var map := DungeonGenerator.generate(theme, 3, 7, 2, 10)
	var walls := map.wall_rects()
	var a := Dressing.new(map, look, STYLE, view, walls, 22.0)
	var b := Dressing.new(map, look, STYLE, view, map.wall_rects(), 22.0)
	_check(_signature(a) == _signature(b), "%s: the same seed dresses the same" % theme.id)
	var other := DungeonGenerator.generate(theme, 3, 8, 2, 10)
	var c := Dressing.new(other, look, STYLE, view, other.wall_rects(), 22.0)
	_check(_signature(a) != _signature(c), "%s: another seed dresses differently" % theme.id)
	_check(a.wall_items.size() >= 10, "%s: the walls carry art (%d)" % [theme.id, a.wall_items.size()])
	_check(not a.lights.is_empty(), "%s has light sources" % theme.id)
	var origin := map.origin_px()
	for item in a.wall_items:
		var w: Rect2i = walls[item.wall]
		var tile := Vector2i((item.pos.x - origin.x) / map.tile_size, (item.pos.y - origin.y) / map.tile_size)
		_check(map.is_floor(tile), "%s: wall art looks onto the floor" % theme.id)
		_check(item.pos.x > w.position.x and item.pos.x < w.end.x and item.pos.y == w.end.y,
			"%s: wall art is on its wall's face" % theme.id)
	for light in a.lights:
		_check(map.is_floor(Vector2i((light.pos - origin) / map.tile_size)), "%s: a light shines on the floor" % theme.id)
	for rug in a.rugs:
		var r: Rect2i = rug.rect
		_check(r.size.x >= map.tile_size * 3 and r.size.y >= map.tile_size * 2, "%s: a rug fits its room" % theme.id)
	_check(map.wall_rects() == walls, "%s: dressing leaves the solid walls alone" % theme.id)
