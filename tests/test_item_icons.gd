extends SceneTree
## Headless tests for the item icons (docs/design/art-style.md, Item icons):
## every weapon and armor piece the game has an icon, found by its id, and the
## empty-slot silhouettes. Run with:
##   godot --headless --path . --script res://tests/test_item_icons.gd

## Weapons that are no item: bare fists and the training dummy's.
const NO_ICON := [&"fists", &"training_dummy"]

var _failures: Array[String] = []


func _init() -> void:
	_test_every_item_has_an_icon()
	_test_slot_silhouettes()
	_test_icon_follows_the_art_folder()
	_test_gems_loot_and_statuses()
	_test_archetypes_menu_and_small_skills()
	_test_gatekeeper_ranks_and_the_odds_gauge()
	_test_tutorial_card_icons()
	if _failures.is_empty():
		print("test_item_icons: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Every .tres under `dir` that is a `kind` (WeaponData or ArmorData).
func _items(dir: String, kind: Script) -> Array:
	var out: Array = []
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_items(dir + "/" + d, kind))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			var r := load(dir + "/" + f)
			if r and r.get_script() == kind:
				out.append(r)
	return out


func _test_every_item_has_an_icon() -> void:
	var weapons := _items("res://data/weapons", WeaponData)
	var armor := _items("res://data/armor", ArmorData)
	_check(weapons.size() > 100, "found the weapons (%d)" % weapons.size())
	_check(armor.size() > 300, "found the armor pieces (%d)" % armor.size())
	var missing := PackedStringArray()
	for item in weapons + armor:
		if item.id in NO_ICON:
			continue
		if not ItemIcons.has_icon(item):
			missing.append(item.id)
	_check(missing.is_empty(), "items without an icon (add them to tools/gen_item_icons.py): %s" % ", ".join(missing))


func _test_slot_silhouettes() -> void:
	for k in 8:
		_check(ItemIcons.slot_texture(k) != null, "slot %d has a silhouette" % k)


## Armor pieces sharing a look (the generic tiers) share the icon.
func _test_icon_follows_the_art_folder() -> void:
	var light: ArmorData = load("res://data/armor/tiers/plate/light_chest.tres")
	var mantle: ArmorData = load("res://data/armor/warlord/fur_mantle.tres")
	_check(light.art_folder() == mantle.art_folder(), "the Light Plate chest wears the Fur Mantle's look")
	_check(ItemIcons.texture(light) == ItemIcons.texture(mantle), "so it has its icon")


## Every jewel, potion and status effect, and the gold
## coin, has its icon: a new one fails here until tools/gen_item_icons.py draws it.
func _test_gems_loot_and_statuses() -> void:
	for kind in ChestLoot.Jewel.size():
		_check(ItemIcons.jewel_texture(kind) != null, "jewel %d has an icon" % kind)
	_check(ItemIcons.potion_texture(PickupState.Kind.HEALTH_POTION) != null, "the Health potion has an icon")
	_check(ItemIcons.potion_texture(PickupState.Kind.RECALL_POTION) != null, "the Mana potion has an icon")
	_check(ItemIcons.potion_texture(PickupState.Kind.HEALTH_POTION) != ItemIcons.potion_texture(PickupState.Kind.RECALL_POTION),
		"and they differ")
	_check(ItemIcons.gold_texture() != null, "the gold coin has an icon")
	var style: ArtStyle = load("res://art/style/kingdom.tres")
	var no_status := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/statuses"):
		if f.ends_with(".tres"):
			var id := StringName(f.get_basename())
			if SkillIcons.status_colored(style, id) == null:
				no_status.append(id)
	_check(no_status.is_empty(), "status effects without an icon: %s" % ", ".join(no_status))
	var icon := ItemIcon.new()
	icon.set_count(0)
	_check(icon.count == 0, "a count of 0 is kept (the icon dims)")
	icon.free()


## Every archetype has an icon (its starting main-hand weapon), the main menu's
## emblems exist, and a Skill's icon can be made small for a long list.
func _test_archetypes_menu_and_small_skills() -> void:
	var list: ArchetypeList = load("res://data/archetypes/all.tres")
	_check(list.archetypes.size() >= 10, "found the archetypes")
	for a in list.archetypes:
		_check(ItemIcons.archetype_texture(a) != null, "%s has an icon" % a.display_name)
	var ranger: ArchetypeData = load("res://data/archetypes/ranger.tres")
	_check(ranger.icon_weapon != null and ranger.icon_weapon.id == &"poacher_shortbow", "the Ranger is shown by a bow")
	_check(ItemIcons.archetype_texture(ranger) == ItemIcons.texture(ranger.icon_weapon), "the Ranger's icon is the bow's")
	var assassin: ArchetypeData = load("res://data/archetypes/assassin.tres")
	_check(ItemIcons.archetype_texture(assassin) == load("res://art/icons/archetypes/assassin.png"), "the Assassin is shown by a crystal knife")
	for key in [&"battle", &"kingdom", &"online", &"settings", &"info", &"tutorial", &"training", &"versus",
			&"online_versus", &"back", &"continue", &"ctl_keyboard", &"ctl_gamepad", &"ai", &"auto_manual",
			&"auto_survivor", &"auto_fully", &"take_field", &"join_party"]:
		_check(ItemIcons.menu_texture(key) != null, "the %s menu emblem exists" % key)
	_check(ItemIcons.menu_texture(&"continue") != ItemIcons.menu_texture(&"kingdom"), "Continue and Play have different emblems")
	var style: ArtStyle = load("res://art/style/kingdom.tres")
	var fireball: ActionData = load("res://data/specials/fireball.tres")
	var small := SkillIcons.colored(style, fireball, 32)
	_check(small != null and small.get_width() == 32, "a Skill's icon can be made 32 px")
	_check(SkillIcons.colored(style, fireball, 32) == small, "and is cached")
	_check(SkillIcons.colored(style, fireball).get_width() > 32, "next to its full size one")


## Every dungeon theme and every monster rank its levels use has an icon (the
## Gatekeeper shows them), the odds gauge keeps its percent in range, and the
## pickers of the Characters screen make an icon for a weapon, a piece, a Skill
## and an empty slot.
func _test_gatekeeper_ranks_and_the_odds_gauge() -> void:
	for theme in DungeonRun.THEMES:
		_check(ItemIcons.dungeon_texture(theme.id) != null, "dungeon %s has an emblem" % theme.id)
		for lvl in theme.levels:
			var ranks: Array = lvl.rank_weights.keys()
			ranks.append(lvl.end_rank)
			if lvl.mini_bosses > 0:
				ranks.append(lvl.mini_boss_rank)
			for rank in ranks:
				_check(ItemIcons.rank_texture(rank) != null, "%s level %d: the %s rank has an icon" % [theme.id, lvl.level, rank])
	for rank in [&"grunt", &"champion", &"elite", &"fighter", &"boss"]:
		_check(ItemIcons.rank_texture(rank) != null, "the %s rank has an icon" % rank)
	# Every dungeon boss and god has a portrait (to-do sweep, 2026-11-12), and a boss room at the
	# Gatekeeper shows the face of each boss it may hold.
	for theme in DungeonRun.THEMES:
		for id in theme.bosses:
			_check(ItemIcons.boss_texture(id) != null, "dungeon boss %s has a portrait" % id)
	for region in WorldRun.ALL:
		if region.god != null:
			_check(ItemIcons.boss_texture(region.god.unit) != null, "god %s has a portrait" % region.god.unit)
	var gate: Control = load("res://scripts/game/dungeon_gate.gd").new()
	gate._ranks = HBoxContainer.new()
	var crypt: DungeonTheme = DungeonRun.THEMES[0]
	var boss_level: DungeonLevel = null
	for lvl in crypt.levels:
		if lvl.boss_room:
			boss_level = lvl
	_check(boss_level != null, "the Crypt has a boss room level")
	if boss_level:
		gate._fill_ranks(boss_level, crypt)
		var faces := 0
		for icon in gate._ranks.find_children("*", "ItemIcon", true, false):
			if icon.has_meta(&"boss"):
				faces += 1
				_check(icon.art().texture != null, "the Gatekeeper shows %s's face" % icon.get_meta(&"boss"))
		_check(faces == crypt.bosses.size(), "a boss room shows each of its bosses (%d)" % faces)
	gate._ranks.free()
	gate.free()
	var gauge := OddsGauge.new()
	gauge.set_odds(130, OddsGauge.Fail.DESTROYED, 0)
	_check(gauge.percent == 100, "the gauge keeps its percent at most 100")
	gauge.set_odds(-5, OddsGauge.Fail.DROPS, 6)
	_check(gauge.percent == 0 and gauge.back_to == 6, "and at least 0, with the level a failure goes back to")
	gauge.free()


## A tutorial card shows the weapons, Skills and statuses of its step.
func _test_tutorial_card_icons() -> void:
	var tutorial: Node2D = load("res://scripts/game/tutorial.gd").new()
	var course: TutorialCourse = load("res://data/tutorial/course.tres")
	var holder := HBoxContainer.new()
	tutorial._card_icons = holder
	var shown := 0
	for l in course.lessons:
		for step in l.steps:
			tutorial._fill_card_icons(l, step)
			shown += holder.get_child_count()
			for child in holder.get_children():
				_check(child is ItemIcon, "%s: card icons are ItemIcons" % l.title)
			if step.goal == LessonStep.Goal.STATUS:
				_check(holder.get_child_count() >= step.statuses.size(), "%s: a status step shows its statuses" % l.title)
	_check(shown > 0, "some tutorial cards have icons")
	holder.free()
	tutorial.free()
