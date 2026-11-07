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
	var yard := _button(page, WorldRun.boss_name(region, a))
	check(yard != null and not yard.disabled, "a fallen boss's yard can be pressed")
	var standing := _button(page, WorldRun.boss_name(region, region.boss_camps[2]))
	check(standing != null and standing.disabled, "a standing boss's yard can't")
	yard.pressed.emit()
	check(not WorldRun.beaten_of(sheet, region).has(a) and saves[0] == 1, "the hourglass rewinds the yard and saves")
	var clock := _button(page, "Rewind all")
	check(clock != null and not clock.disabled, "the great clock is there")
	clock.pressed.emit()
	check(WorldRun.beaten_of(sheet, region).has(b), "the first strike only asks")
	clock = _button(page, "Strike again")
	check(clock != null, "the second strike is offered")
	clock.pressed.emit()
	check(WorldRun.beaten_of(sheet, region).is_empty() and saves[0] == 2, "the second strike rewinds the region")
	check(_button(page, "Rewind all").disabled, "nothing left to rewind")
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

	print("test_timeline: ", "all passed" if failures == 0 else "%d failed" % failures)
	quit(1 if failures > 0 else 0)
	return false


func _ids(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(list)
	return out


func _button(page: Node, starts: String) -> Button:
	for n in page.find_children("*", "Button", true, false):
		if (n as Button).text.begins_with(starts):
			return n
	return null
