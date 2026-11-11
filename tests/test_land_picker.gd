extends SceneTree
## The Open World gate's land picker (2026-11-11): which lands are open to a character (WorldRun.is_open,
## open_zones, go) and its window (WorldGate): a tile per land in the order of their levels, the suited land
## focused, a land above the character locked, a press goes there.

var failures := 0
var _done := false


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", what)


func _sheet(level: int) -> CharacterSheet:
	var s := CharacterSheet.new()
	s.level = level
	return s


func _initialize() -> void:
	var zones := WorldRun.zones_by_level()
	check(zones.size() == WorldRun.REGIONS.size() and zones.size() >= 6, "every land is listed")
	for i in range(1, zones.size()):
		check(zones[i - 1].levels.x < zones[i].levels.x, "the lands are in the order of their levels")
	check(zones[0].levels.x == 1, "the first land opens at level 1")
	check(WorldRun.open_zones(_sheet(1)).size() == 1, "a new character has one land: nothing to pick")
	check(WorldRun.open_zones(_sheet(5)).size() == 1, "and still one at the top of its band")
	check(WorldRun.open_zones(_sheet(6)).size() == 2, "the second land opens at its first level")
	check(WorldRun.open_zones(_sheet(30)).size() == zones.size(), "level 30 can walk to every land")
	check(not WorldRun.is_open(zones[0].arena, 30), "a god's arena is not a land to pick")
	# Go: the suited land by default, the picked one when it is open, monsters clamped into its band.
	var veteran := _sheet(30)
	check(WorldRun.go(veteran).region == zones[-1], "Go alone still picks the land that suits the level")
	var back := WorldRun.go(veteran, zones[0])
	check(back.region == zones[0] and back.monster_level == zones[0].levels.y, "a level 30 can go back to the first land, monsters at its top level")
	var early := WorldRun.go(_sheet(3), zones[-1])
	check(early.region == zones[0], "a land above the character falls back to the suited one")
	check(not WorldRun.god_beaten(veteran, zones[0]), "no god beaten yet")
	veteran.note_quest(WorldRun.boss_flag(zones[0].arena.god.id))
	check(WorldRun.god_beaten(veteran, zones[0]), "a god's fall is read from the sheet")
	check(WorldRun.zone_by_id(zones[2].id) == zones[2] and WorldRun.zone_by_id(&"nowhere") == null, "a land is found by id")


## The window, once the tree runs.
func _process(_delta: float) -> bool:
	if _done:
		return false
	_done = true
	var zones := WorldRun.zones_by_level()
	WorldGate.last_pick = &""
	var page := WorldGate.new()
	root.add_child(page)
	var got: Array[WorldRegion] = []
	page.picked.connect(func(z): got.append(z))
	var sheet := _sheet(12)
	sheet.note_quest(WorldRun.boss_flag(zones[0].boss_camps[0]))
	page.open(sheet)
	check(page.is_open(), "the picker opens")
	var suited := WorldRun.zone_for(12)
	for zone in zones:
		var t := page.tile(zone.id)
		check(t != null and t.text.begins_with(zone.name), "%s has a tile" % zone.name)
		check(t.disabled == (zone.levels.x > 12), "%s is %s at level 12" % [zone.name, "locked" if zone.levels.x > 12 else "open"])
		check(t.icon != null, "%s shows its emblem" % zone.name)
	check(page.tile(zones[0].id).text.contains("●○○○"), "a land shows its braziers lit")
	check(page.tile(zones[-1].id).text.contains("Opens at level %d" % zones[-1].levels.x), "a locked land says when it opens")
	check(page._first == page.tile(suited.id), "the land that suits the character is focused")
	page.tile(zones[0].id).pressed.emit()
	check(got.size() == 1 and got[0] == zones[0] and not page.is_open(), "a press picks the land and shuts the window")
	page.open(sheet)
	check(page._first == page.tile(zones[0].id), "the last land picked is focused next time")
	var closed := [0]
	page.closed.connect(func(): closed[0] += 1)
	page.close()
	check(closed[0] == 1 and got.size() == 1, "Stay closes it without going anywhere")
	WorldGate.last_pick = zones[-1].id
	page.open(sheet)
	check(page._first == page.tile(suited.id), "a remembered land that is locked is not focused")
	page.close()
	page.free()
	WorldGate.last_pick = &""

	print("test_land_picker: ", "all passed" if failures == 0 else "%d failed" % failures)
	quit(1 if failures > 0 else 0)
	return false
