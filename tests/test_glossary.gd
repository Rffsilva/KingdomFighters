extends SceneTree
## Headless tests for the Info screen's Glossary. Run with:
##   godot --headless --path . --script res://tests/test_glossary.gd

const Glossary := preload("res://scripts/game/glossary.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")

var _failures: Array[String] = []


func _init() -> void:
	var text := Glossary.text(CONFIG, Color.WHITE)
	if OS.get_cmdline_user_args().has("--print"):
		print(text)
	# Every topic the player asked about is covered.
	for term in ["Skills", "Specials", "Supers", "big Supers", "Super gauge", "Strength", "Intelligence",
			"Dexterity", "Spirit", "Speed", "Carry Weight", "Health", "Power",
			"How damage is calculated", "Armor", "Barrier", "Delayed damage", "Health regeneration",
			"Frame data", "Startup (SF)", "Active (AF)", "Recovery (RF)", "Stun", "Stagger", "Poise bar", "Cast", "Channel", "Interrupt", "Painted attacks", "Skill queue",
			"Combo chain", "Cancel", "Poise", "Add, Reduce, Increase and Decrease", "Lifesteal", "Fleetfoot",
			"Upgrade levels and jewels", "Jewel of Power", "Jewel of Chance", "Jewel of Chaos", "Celestial Blacksmith", "Races and unit types", "Goblin", "Skeleton",
			"Slippery", "Rattling Bones", "Grunt", "Champion", "Elite", "pile of bones", "Bosses", "Telegraph", "Phases", "Ward", "Bombs", "Gruk Crown-of-Nails", "Zhog the Hexmaster", "Boom the Bomb King", "The Bone King", "The Lich", "The Grave Knight", "Guard", "Rising bones", "Purposes", "Your Skills", "Skill levels and trees", "Resonance", "Combo finisher", "Displacement", "Reversal"]:
		_check(text.contains(term), "mentions %s" % term)
	# The numbers come from the data, not the text.
	var r: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(text.contains("level %d" % r.max_level), "max level from StatRules")
	_check(text.contains("multiplied by %d / (%d + Armor)" % [CONFIG.defense_scale, CONFIG.defense_scale]),
		"armor formula from SimConfig")
	# Every format placeholder was filled.
	for placeholder in ["%d", "%s", "%%"]:
		_check(not text.contains(placeholder), "no leftover %s" % placeholder)
	# Every unique's entry names what its piece needs.
	var attributes := Glossary.topic(&"attributes", CONFIG, Color.WHITE)
	for u in Uniques.TABLE.uniques:
		var needs := StatMarks.bbcode(StatMarks.requirements_of(u.piece))
		_check(needs != "" and attributes.contains("[b]%s[/b]  %s" % [u.display_name, needs]), "unique %s shows its requirement" % u.display_name)
	# Buffs: every effect's icon and its tiers' values, from data/buff_tiers.tres.
	var tiers: BuffTiers = preload("res://data/buff_tiers.tres")
	_check(text.contains("Buffs") and text.contains("art/ui/buffs/poise.svg"),
		"buff icons")
	_check(text.contains("+%d damage" % tiers.hit_damage[0]),
		"buff tier values from BuffTiers")
	# The retired rules are gone from the text.
	for old in ["[b]Hitstun[/b]", "[b]blockstun[/b]", "Frame advantage", "[b]Link[/b]"]:
		_check(not text.contains(old), "no %s" % old)
	_check(text.contains("Hits do not interrupt"), "hits do not interrupt")

	# Every status look has its icon, and the Glossary shows the control icons.
	for id in SkillIcons.LOOKS.status_types:
		_check(ResourceLoader.exists("res://art/icons/status/%s.png" % id), "status icon %s" % id)
	for id in ["stunned", "rooted", "slowed", "knockback", "interrupted"]:
		_check(text.contains("status/%s.png" % id), "the Glossary shows the %s icon" % id)

	_test_picture_view()
	_test_view_input.call_deferred()


func _finish() -> void:
	if _failures.is_empty():
		print("test_glossary: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAILED: ", f)
		quit(1)


## The view on a pad: focusing a part in the list shows it, right reads it (the page takes the focus and
## down scrolls it), B goes back to the same part in the list.
func _test_view_input() -> void:
	var v := GlossaryView.new()
	v.custom_minimum_size = Vector2(1200, 600)
	root.add_child(v)
	for k in 3:
		await process_frame
	_check(v.current == &"basics", "the Glossary opens on its first part")
	(v.buttons[&"races"] as Control).grab_focus()
	await process_frame
	_check(v.current == &"races", "focusing a part shows it")
	_press("ui_right")
	await process_frame
	_check(root.gui_get_focus_owner() == v.reader, "right reads the part")
	for k in 4:
		_press("ui_down")
	await process_frame
	_check(v.reader.scroll_vertical > 0, "down scrolls the part being read")
	_press("ui_cancel")
	await process_frame
	_check(root.gui_get_focus_owner() == v.buttons[&"races"], "B goes back to the part in the list")
	v.queue_free()
	_finish()


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	root.push_input(e)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	root.push_input(up)


## The Glossary in pictures (polish round 7): every part has an icon and a place in the list, and its
## entries carry the same words and numbers as the part's text (they are cut from it, never rewritten).
func _test_picture_view() -> void:
	var listed: Array = []
	for g in GlossaryView.GROUPS:
		listed.append_array(g[1])
	for id in Glossary.TOPICS:
		_check(GlossaryView.part_icon(id) != null, "Glossary part %s has an icon" % id)
		_check(listed.count(id) == 1, "Glossary part %s is in the list once" % id)
	_check(listed.size() == Glossary.TOPICS.size(), "the list holds only Glossary parts")
	var tags := RegEx.create_from_string("\\[[^\\]]*\\]")
	var digits := RegEx.create_from_string("\\d+")
	for id in Glossary.TOPICS:
		var blocks := Glossary.blocks(id, CONFIG, Color.WHITE)
		_check(not blocks.is_empty(), "part %s has blocks" % id)
		var joined := ""
		for b in blocks:
			joined += " %s %s" % [b.title, b.text]
		var want := _numbers(tags.sub(Glossary.topic(id, CONFIG, Color.WHITE), " ", true), digits)
		var got := _numbers(tags.sub(joined, " ", true), digits)
		_check(want == got, "part %s shows every number of its text (%d of %d)" % [id, got.size(), want.size()])
		for term in ["Strength", "Jewel of Chaos", "Goblin", "Grunt", "Status effects"]:
			for b in blocks:
				if b.kind == &"entry" and b.title == term:
					_check(not GlossaryView.entry_icon(term).is_empty(), "the entry %s has an icon" % term)
	# Every race, unit type, Fighter and unique the Races and Attributes parts list carries its picture.
	for id in [&"races", &"attributes", &"stats", &"gear_levels"]:
		for b in Glossary.blocks(id, CONFIG, Color.WHITE):
			if b.kind == &"entry":
				_check(not GlossaryView.entry_icon(b.title).is_empty(), "the %s entry %s has an icon" % [id, b.title])
	_check(Glossary.blocks(&"open_world", CONFIG, Color.WHITE).any(func(b): return b.kind == &"lands"), "the Open World shows its lands")
	# The Buffs and Attributes tables are picture rows: every effect and every attribute has a picture
	# and its values as chips (to-do sweep, 2026-11-12).
	_check(Glossary.blocks(&"buffs", CONFIG, Color.WHITE).any(func(b): return b.kind == &"buff_rows"), "Buffs shows its table as rows")
	_check(Glossary.blocks(&"attributes", CONFIG, Color.WHITE).any(func(b): return b.kind == &"attribute_rows"), "Attributes shows its table as rows")
	var buffs: Control = GlossaryView._buff_rows(GlossaryView.TEXT_SIZE)
	_check(buffs.get_child_count() == BuffTiers.Effect.size(), "a row per buff effect")
	for row in buffs.get_children():
		_check(row.get_meta(&"pic").texture != null, "buff %s has a picture" % row.get_meta(&"name").text)
		_check(row.get_meta(&"words").get_children().filter(func(c): return c.is_in_group(&"glossary_chip")).size() == 3,
			"buff %s shows its three tiers" % row.get_meta(&"name").text)
	buffs.free()
	var attrs: Control = GlossaryView._attribute_rows(GlossaryView.TEXT_SIZE)
	var shown := 0
	for row in attrs.get_children():
		if row.has_meta(&"attribute"):
			shown += 1
			_check(row.get_meta(&"pic").texture != null, "attribute %s has a picture" % row.get_meta(&"attribute"))
	var live := GearAttributes.TABLE.attributes.filter(func(g): return g.retired_into == &"").size()
	_check(shown == live, "a row per attribute (%d of %d)" % [shown, live])
	attrs.free()
	# Each land's band ends on its god's portrait (to-do sweep, 2026-11-12).
	var strip: Control = GlossaryView._lands(GlossaryView.TEXT_SIZE)
	var gods := strip.find_children("God", "TextureRect", true, false)
	var with_god := WorldRun.REGIONS.filter(func(r): return r.arena != null and r.arena.god != null).size()
	_check(gods.size() == with_god, "every land's god has a portrait in the lands strip (%d of %d)" % [gods.size(), with_god])
	for g in gods:
		_check(g.texture != null, "%s has a portrait" % g.tooltip_text)
	strip.free()


func _numbers(text: String, digits: RegEx) -> Array:
	var out: Array = []
	for m in digits.search_all(text):
		out.append(m.get_string())
	out.sort()
	return out


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
