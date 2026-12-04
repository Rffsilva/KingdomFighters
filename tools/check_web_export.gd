extends SceneTree
## Checks the web export kept the sound bank, the attribute table and the tutorial's demos: the export converts the
## lessons to binary, and a conversion that drops a property (a
## PackedStringArray did) leaves Show me with nothing to play.
## Run after exporting:
## godot --headless --path . --script res://tools/check_web_export.gd

const COURSE := "res://data/tutorial/course.tres"
const PACK := "res://build/web/index.pck"


func _initialize() -> void:
	var before := _demos(load(COURSE))
	if not ProjectSettings.load_resource_pack(PACK):
		push_error("Can't load %s: export first." % PACK)
		quit(1)
		return
	var after := _demos(ResourceLoader.load(COURSE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP))
	if after != before:
		push_error("The web export lost tutorial demos: %d steps have one in the project, %d in the export." % [before, after])
		quit(1)
		return
	print("Web export keeps all %d tutorial demos." % after)
	# The sound bank is a plain file: it only ships if the export filter names it.
	var bank := SoundBank.load_file()
	if bank.names().size() < 100:
		push_error("The web export lost the sound bank (%d sounds)." % bank.names().size())
		quit(1)
		return
	print("Web export keeps the sound bank (%d sounds)." % bank.names().size())
	# The attribute table: every kind with its three values and its effect.
	var attributes: AttributeTable = ResourceLoader.load("res://data/attributes/attribute_table.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var ok: bool = attributes != null and attributes.attributes.size() == 48
	if ok:
		for g in attributes.attributes:
			ok = ok and g.values.size() == 3 and g.values[2] > 0 and g.description != ""
		ok = ok and attributes.slots_by_rarity == [0, 1, 2, 1] and attributes.two_handed_percent == 120
	if not ok:
		push_error("The web export lost part of the attribute table.")
		quit(1)
		return
	print("Web export keeps the attribute table (%d attributes)." % attributes.attributes.size())
	quit(0)


## How many steps of the course have a demo.
static func _demos(course: TutorialCourse) -> int:
	var n := 0
	for lesson in course.lessons:
		for step in lesson.steps:
			if not step.demo.is_empty():
				n += 1
	return n
