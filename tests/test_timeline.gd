extends SceneTree
## The Timeline Manager (2026-11-07): rewinding the Open World's boss yards (WorldTimeline) and his page
## (TimelineManager): one yard, a whole region with a second press, nothing to rewind before a boss falls.

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	var region: WorldRegion = WorldRun.REGIONS[0]
	var sheet := CharacterSheet.new()
	sheet.level = 4
	check(not WorldTimeline.can_rewind_region(sheet, region), "nothing to rewind before a boss falls")
	check(WorldTimeline.rewind_region(sheet, region) == 0, "a fresh region rewinds nothing")
	var a: StringName = region.boss_camps[0]
	var b: StringName = region.boss_camps[1]
	sheet.note_quest(WorldRun.boss_flag(a))
	sheet.note_quest(WorldRun.boss_flag(b))
	sheet.note_quest("world_bosses", 2)
	check(WorldRun.beaten_of(sheet, region).size() == 2, "two bosses beaten")
	var yards := WorldTimeline.yards(sheet, region)
	check(yards.size() == region.boss_camps.size(), "a yard per field boss")
	check(yards[0].beaten and yards[1].beaten and not yards[2].beaten, "yards show who fell")
	check(not WorldTimeline.can_rewind(sheet, region, region.boss_camps[2]), "a standing boss can't be rewound")
	check(not WorldTimeline.rewind(sheet, region, &"nobody"), "an unknown yard is refused")
	check(WorldTimeline.rewind(sheet, region, a), "one yard rewinds")
	check(WorldRun.beaten_of(sheet, region) == _ids([b]), "only that boss stands again")
	check(int(sheet.quest_flags.get("world_bosses", 0)) == 2, "quest progress is kept")
	var run := WorldRun.new(region, 7, 4)
	var map := run.make_map(1, sheet)
	check(map.beaten == _ids([b]), "the next outing's map has the rewound yard back")
	check(WorldTimeline.rewind_region(sheet, region) == 1, "the region rewinds the rest")
	check(WorldRun.beaten_of(sheet, region).is_empty(), "every boss stands again")
	check(WorldRun.boss_name(region, a) != "", "a boss has a name")

	_sheet = sheet
	_region = region


var _sheet: CharacterSheet
var _region: WorldRegion
var _done := false


## The page, once the tree runs: the hourglass rewinds one yard; the great clock asks for a second press.
func _process(_delta: float) -> bool:
	if _done:
		return false
	_done = true
	var sheet := _sheet
	var region := _region
	var a: StringName = region.boss_camps[0]
	var b: StringName = region.boss_camps[1]
	sheet.note_quest(WorldRun.boss_flag(a))
	sheet.note_quest(WorldRun.boss_flag(b))
	var page := TimelineManager.new()
	root.add_child(page)
	var saves := [0]
	page.changed.connect(func(): saves[0] += 1)
	page.open(sheet)
	check(page.is_open(), "the page opens")
	var yard := _tile(page, region, a)
	check(yard != null and yard.available and yard.state == TimelineTile.State.FALLEN, "a fallen boss's yard can be pressed")
	var standing := _tile(page, region, region.boss_camps[2])
	check(standing != null and not standing.available, "a standing boss's yard can't")
	check(standing != null and standing.focus_mode == Control.FOCUS_ALL, "a standing boss's tile still takes focus (its name shows)")
	standing.pressed.emit()
	check(saves[0] == 0 and WorldRun.beaten_of(sheet, region).size() == 2, "pressing a standing boss changes nothing")
	yard.pressed.emit()
	check(not WorldRun.beaten_of(sheet, region).has(a) and saves[0] == 1, "the hourglass rewinds the yard and saves")
	check(_tile(page, region, a).state == TimelineTile.State.REWOUND, "the rewound yard shows the hourglass")
	var clock := _tile(page, region, &"")
	check(clock != null and clock.available and not clock.pending, "the great clock is there")
	clock.pressed.emit()
	check(WorldRun.beaten_of(sheet, region).has(b), "the first strike only asks")
	clock = _tile(page, region, &"")
	check(clock != null and clock.pending, "the second strike is offered")
	clock.pressed.emit()
	check(WorldRun.beaten_of(sheet, region).is_empty() and saves[0] == 2, "the second strike rewinds the region")
	check(not _tile(page, region, &"").available, "nothing left to rewind")
	page.close()
	check(not page.is_open(), "the page closes")

	# The courtyard stop.
	var layout: CourtyardLayout = load("res://data/kingdom/courtyard.tres")
	var found := false
	for s in layout.spots():
		found = found or s.id == &"timeline"
	check(found, "the courtyard has the Timeline Manager's spot")
	check(NpcMotion.has(&"timeline"), "he has idle timing")
	check(QuestGuide.NAMES.has(&"timeline"), "the guide can name him")

	# Pictures, not words (polish round 7): every field boss has a portrait, every land an emblem,
	# and the page draws them.
	for r in WorldRun.REGIONS:
		check(ResourceLoader.exists(TimelineManager.emblem_path(r)), "%s has an emblem" % r.name)
		check(TimelineManager.emblem_path(r).contains("/land_"), "%s has an emblem of its own, not its dungeon's" % r.name)
		for id in r.boss_camps:
			check(ResourceLoader.exists(TimelineManager.portrait_path(r, id)),
				"%s has a portrait (%s)" % [WorldRun.boss_name(r, id), TimelineManager.portrait_path(r, id)])
	page.open(sheet)
	var shown := 0
	for t in page.tiles:
		if t.kind == &"boss":
			shown += 1
			check(t.tile.portrait != null, "the tile of %s shows its face" % t.id)
	check(shown == WorldRun.REGIONS.size() * 4, "a tile per field boss of every land")
	for k in ["hourglass", "great_clock", "brazier_lit", "brazier_cold"]:
		check(ResourceLoader.exists("res://art/icons/menu/%s.png" % k), "the %s glyph is there" % k)
	page.close()

	print("test_timeline: ", "all passed" if failures == 0 else "%d failed" % failures)
	quit(1 if failures > 0 else 0)
	return false


func _ids(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(list)
	return out


## The page's tile of boss `id` of `region` (the great clock for an empty id).
func _tile(page: TimelineManager, region: WorldRegion, id: StringName) -> TimelineTile:
	for t in page.tiles:
		if t.region == region.id and t.id == id and t.kind == (&"clock" if id == &"" else &"boss"):
			return t.tile
	return null
