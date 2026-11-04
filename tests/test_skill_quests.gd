extends SceneTree
## Headless tests for the Skill quests and the Skill book (skill rework 2 step
## 4, docs/design/skill-rework.md sections 4, 5 and 11; SkillQuests,
## SuperTally's counters, the Armory's book tab). Run with:
##   godot --headless --path . --script res://tests/test_skill_quests.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const POOLS := "res://data/skill_pools.json"
const GearChest := preload("res://scripts/game/gear_chest.gd")
const TEST_SAVE := "user://test_skill_quests.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_data()
	_test_learning()
	_test_tally()
	_test_leftovers()
	_test_book.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("test_skill_quests: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## Every pool Skill past the fixed kit is in exactly one theme of its
## archetype, and the counts grow along each theme.
func _test_data() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	for arch in ARCHETYPES.archetypes:
		var themes := SkillQuests.themes(arch.id)
		_check(not themes.is_empty(), "%s has Skill quests" % arch.id)
		var seen := {}
		for t in themes:
			var last := 0
			if t.family in ["Weapon", "Class"]:
				_check(t.steps.size() <= 7, "%s %s: a ladder holds at most 7 Skills" % [arch.id, t.id])
			for step in t.steps:
				# A Boss trophy counts its own boss: no growing count.
				if not step.has("counter"):
					# A weapon or class ladder's first Skill needs only stats (count 0).
					# The Ascension (needs_stats) asks for stats alone too.
					var free: bool = int(step.count) == 0 and (t.family in ["Weapon", "Class"] or step.get("needs_stats", false))
					if free:
						_check(step == t.steps[0] or step.has("level"), "%s %s: a zero count is the first step or a level lock" % [arch.id, t.id])
					else:
						_check(int(step.count) > last, "%s %s: the counts grow" % [arch.id, t.id])
						last = int(step.count)
				_check(not seen.has(step.skill), "%s: %s is in one theme" % [arch.id, step.skill])
				seen[step.skill] = true
				_check(SkillQuests.skill_of(step) != null, "%s exists" % step.skill)
			for step in t.steps:
				_check(step.has("text") or "%d" in str(t.text) or step.get("needs_stats", false), "%s %s has a quest line with its count" % [arch.id, t.id])
		var kit := arch.fixed_kit([arch.weapons[0], arch.weapons[1]])
		for kind in ["special", "super", "ultimate"]:
			for path in pools[String(arch.id)][kind]:
				var a: ActionData = load(path)
				_check(seen.has(path) or a in kit, "%s's %s is learned by a quest" % [arch.id, a.id])


func _test_learning() -> void:
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var t := SkillQuests.theme(&"barbarian", "melee_strength_0")
	var free := SkillQuests.skill_of(t.steps[0])
	var learned_free := SkillQuests.learn_earned(c)
	_check(c.knows(free) and SkillQuests.is_visible(c, t), "a ladder's first Skill comes with the stats, no quest")
	# A ladder whose first Skill is not known learns it on stats alone.
	var other := SkillQuests.theme(&"barbarian", "hyperarmor_strength_0")
	_check(c.knows(SkillQuests.skill_of(other.steps[0])), "the Hyperarmor ladder's first Skill is learned with Strength 6")
	_check(c.quest_flags.get(SkillQuests.BOOK_NEW, 0) == 0, "a free Skill does not send the guide to the book")
	var first: Dictionary = t.steps[1]
	var a := SkillQuests.skill_of(first)
	_check(SkillQuests.learn_earned(c).is_empty(), "nothing more is learned at 0")
	SkillQuests.add(c, str(t.counter), int(first.count) - 1)
	_check(SkillQuests.learn_earned(c).is_empty() and not c.knows(a), "one short teaches nothing")
	SkillQuests.add(c, str(t.counter), 1)
	var learned := SkillQuests.learn_earned(c)
	_check(learned == [a] and c.knows(a), "reaching the count teaches the theme's next Skill")
	_check(SkillQuests.next_step(c, t) == t.steps[2], "the next step moves on")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.knows(a) and SkillQuests.value(back, t) == int(first.count), "the counter and the Skill are saved")
	_check(SkillQuests.quest_text(t, first).contains(str(int(first.count))), "the quest line names its count")


func _test_tally() -> void:
	var player: FighterStats = BASE.duplicate()
	player.weapon = load("res://data/weapons/war_hammer/war_hammer.tres")
	player.off_hand = null
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 20, 0), 4)
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 90:
		var input := SimInput.new()
		input.normal = i % 30 == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	_check(int(tally.quest_counts.get("hits_melee", 0)) >= 1, "a Melee weapon's hits count for Melee (%s)" % str(tally.quest_counts))
	var c := CharacterSheet.new()
	c.archetype = &"barbarian"
	c.stats = [6, 0, 0, 0, 0, 0, 0]
	_check(tally.save_into(c) and SkillQuests.value(c, SkillQuests.theme(&"barbarian", "melee_strength_0")) >= 1,
		"the run's hits go into the character")
	# A Survivor run adds a quarter, keeping the rest for next time; bosses count in full.
	var s := CharacterSheet.new()
	s.archetype = &"barbarian"
	var survivor := SuperTally.new()
	survivor.share_percent = SuperTally.SURVIVOR_SHARE
	survivor.quest_counts = {"hits_melee": 6, "boss_goblin_bomb_king": 1}
	survivor.save_into(s)
	_check(int(s.quest_flags.get("skillq:hits_melee", 0)) == 1 and int(s.quest_flags.get("skillq:boss_goblin_bomb_king", 0)) == 1,
		"a Survivor run counts a quarter of the hits, a boss in full (%s)" % str(s.quest_flags))
	survivor.quest_counts = {"hits_melee": 2}
	survivor.save_into(s)
	_check(int(s.quest_flags.get("skillq:hits_melee", 0)) == 2, "what was short of a hit carries over (%s)" % str(s.quest_flags))
	# A Survivor run saved in pieces (pause, close, continue) loses no race kills.
	for n in [3, 5, 4]:
		survivor.quest_counts = {"kills_skeleton": n}
		survivor.save_into(s)
	_check(int(s.quest_flags.get("skillq:kills_skeleton", 0)) == 3, "skeleton kills saved in pieces add up (%s)" % str(s.quest_flags))


## Equipping from the book, the hidden boss hints, the tracker line, the
## first-time pointer and the boss met in a fight.
func _test_leftovers() -> void:
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var p := c.fighter_stats()
	# Equip: a Special goes in place of the slot filled longest ago.
	var specials := c.specials.filter(func(a): return CharacterSheet.meets(a, p) and CharacterSheet.usable(a, CharacterSheet.hands(p)))
	var t := SkillQuests.theme(&"barbarian", "bare__0")
	var free := SkillQuests.skill_of(t.steps[0]) if not t.is_empty() else null
	if free != null and free.is_special:
		c.learned(CharacterSheet.Kind.SPECIAL).append(free)
		p = c.fighter_stats()
		var k := SkillQuests.equip(c, free, p, -1)
		_check(k in [0, 1] and c.set_skills[k] == free, "a learned Special is equipped from the book (%d)" % k)
		var again := SkillQuests.equip(c, free, p, k)
		_check(again == k, "equipping it again keeps its slot")
		_check(SkillQuests.equip(c, free, p, k) == k and c.set_skills.count(free) == 1, "never in two slots")
	_check(specials.size() >= 1, "the kit has a usable Special")
	var unknown := SkillQuests.skill_of(SkillQuests.theme(&"barbarian", "melee_strength_0").steps[-1])
	_check(SkillQuests.equip(c, unknown, p) == -1, "a Skill not learned can't be equipped")
	# Boss hints.
	var bosses := SkillQuests.theme(&"barbarian", "bosses")
	var step: Dictionary = bosses.steps[0]
	_check(SkillQuests.quest_text_for(c, bosses, step) == SkillQuests.HIDDEN_BOSS, "a boss not met hides its name")
	var unit := str(step.counter).trim_prefix("boss_")
	SkillQuests.add(c, "seen_" + unit, 1)
	_check(SkillQuests.quest_text_for(c, bosses, step).begins_with("Defeat ") and SkillQuests.quest_text_for(c, bosses, step) != SkillQuests.HIDDEN_BOSS,
		"once met, the trophy names its boss")
	# Deed hints: the count stays secret until a fifth of the way.
	var guard := SkillQuests.theme(&"barbarian", "deed_parry")
	var dstep: Dictionary = guard.steps[0]
	_check(str(guard.get("hint", "")) != "", "the Perfect guard deed has a hint")
	c.quest_flags.erase(SkillQuests.counter_key(guard))
	SkillQuests.add(c, "perfect_parries", 1)
	_check(SkillQuests.quest_text_for(c, guard, dstep) == str(guard.hint) and SkillQuests.progress_text(c, guard, dstep) == "",
		"a deed barely started shows its hint, not its count")
	SkillQuests.add(c, "perfect_parries", int(dstep.count) / 5)
	_check(SkillQuests.quest_text_for(c, guard, dstep).begins_with("Land "), "a fifth of the way, the deed names its count")
	c.quest_flags.erase(SkillQuests.counter_key(guard))
	# The Ascension counts nothing: it names the stats it needs, no count, no hint.
	var ascension := SkillQuests.theme(&"barbarian", "form")
	_check(str(ascension.counter) == "" and int(ascension.steps[0].count) == 0 and not ascension.has("hint"), "the Ascension has no counter")
	_check(SkillQuests.quest_text_for(c, ascension, ascension.steps[0]) == "Reach 122 Strength" and SkillQuests.progress_text(c, ascension, ascension.steps[0]) == "",
		"the Ascension asks for its stats (%s)" % SkillQuests.quest_text_for(c, ascension, ascension.steps[0]))
	# Tracker and pointer.
	var melee := SkillQuests.theme(&"barbarian", "melee_strength_0")
	SkillQuests.add(c, str(melee.counter), int(melee.steps[1].count) - 1)
	var line := SkillQuests.tracker_line(c)
	_check(line.contains("Melee"), "the tracker names the closest Skill quest (%s)" % line)
	_check(QuestGuide.spot_for(c) != &"book", "no book pointer before a Skill is learned")
	SkillQuests.add(c, str(melee.counter), 1)
	SkillQuests.learn_earned(c)
	_check(QuestGuide.spot_for(c) == &"book", "the first Skill a quest teaches points at the book")
	c.quest_flags.erase(SkillQuests.BOOK_NEW)
	c.quest_flags[SkillQuests.BOOK_SEEN] = 1
	SkillQuests.add(c, str(melee.counter), int(melee.steps[2].count))
	SkillQuests.learn_earned(c)
	_check(QuestGuide.spot_for(c) != &"book", "only the first time")
	# A boss in the fight is met.
	var player: FighterStats = BASE.duplicate()
	var boss: FighterStats = DUMMY.duplicate()
	boss.race = load("res://data/races/goblin.tres")
	boss.unit = load("res://data/units/goblin_bomb_king.tres")
	boss.team = 1
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(boss, Vector2i(300, 0), 4)
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 3:
		sim.step([SimInput.new(), SimInput.new()])
		tally.observe(sim, 0, sim.events)
	_check(int(tally.quest_counts.get("seen_goblin_bomb_king", 0)) == 1, "a boss in the fight is met, once (%s)" % str(tally.quest_counts))


## A press on the page already shown (a tap on a phone) rebuilds it without
## scrolling either column back to the top or moving the focus off the tile.
func _test_book_keeps_place(chest) -> void:
	chest.show_tab(GearChest.Tab.BOOK)
	var tiles: Array = chest._focusables(chest._list)
	_check(tiles.size() >= 3, "the book page has tiles to press (%d)" % tiles.size())
	if tiles.size() < 3:
		return
	var list_scroll: ScrollContainer = chest._list.get_parent()
	var slots_scroll: ScrollContainer = chest._slots.get_parent()
	# Short columns (as on a phone), so both scroll; then scroll them down.
	for scroll in [list_scroll, slots_scroll]:
		scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		scroll.custom_minimum_size = Vector2(scroll.custom_minimum_size.x, 60)
	await process_frame
	await process_frame
	# Tap the third tile: it takes the focus and its column scrolls to it.
	slots_scroll.scroll_vertical = 30
	tiles[2].grab_focus()
	await process_frame
	await process_frame
	var list_before := list_scroll.scroll_vertical
	var slots_before := slots_scroll.scroll_vertical
	chest._refresh(false)
	await process_frame
	await process_frame
	var again: Array = chest._focusables(chest._list)
	_check(chest.get_viewport().gui_get_focus_owner() == again[2], "a press keeps the focus on the pressed tile, not the first")
	_check(list_scroll.scroll_vertical == list_before, "a press keeps the page's scroll (%d, was %d)" % [list_scroll.scroll_vertical, list_before])
	_check(slots_scroll.scroll_vertical == slots_before, "a press keeps the pages list's scroll (%d, was %d)" % [slots_scroll.scroll_vertical, slots_before])
	_check(list_before > 0 and slots_before > 0, "the test window is small enough to scroll both columns (%d, %d)" % [list_before, slots_before])


func _test_book() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.name = "Reader"
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var t := SkillQuests.theme(&"barbarian", "melee_strength_0")
	SkillQuests.add(c, str(t.counter), int(t.steps[1].count))
	roster.slots[0] = c
	roster.save()
	var chest: GearChest = GearChest.new()
	chest.account_path = "user://test_skill_quests_account.json"
	root.add_child(chest)
	chest.next_tab = GearChest.Tab.BOOK
	chest.open(roster, 0)
	_check(chest.tab == GearChest.Tab.BOOK, "the lectern opens the Armory on its Skill book")
	_check(c.knows(SkillQuests.skill_of(t.steps[1])), "opening the book teaches what the counts reached")
	var labels: Array = chest.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check(labels.any(func(s): return s.begins_with("Melee (Strength) I  2/")), "the Melee page lists 1 learned (%s)" % str(labels.slice(0, 8)))
	_check("Super forge" in labels, "the book has a Super forge page")
	chest.picked = SkillQuests.visible_themes(c).size()
	chest._refresh(false)
	labels = chest.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check(labels.any(func(s): return s.begins_with("[x] ") or s.begins_with("[  ] ") or s.begins_with("Locked: ")),
		"the forge page shows the equipped Super's modifiers (%s)" % str(labels.slice(0, 12)))
	# Reveal rules: the book shows a page only for what the character has met.
	var page_names := SkillQuests.visible_themes(c).map(func(x): return x.name)
	_check(page_names.any(func(n): return n.begins_with("Melee")) and page_names.any(func(n): return n.begins_with("Hyperarmor")) and page_names.any(func(n): return n.begins_with("Bare hands")), "weapon and class pages show at once (%s)" % str(page_names))
	_check(not page_names.any(func(n): return n in ["Goblins", "Skeletons", "Boss trophies", "Perfect guard"]), "race, boss and deed pages wait (%s)" % str(page_names))
	_check("Ascension" in page_names, "the Ascension page is always there (%s)" % str(page_names))
	_check(not page_names.any(func(n): return n.begins_with("Healing") or n.begins_with("Mark") or n.begins_with("Familiars")),
		"a Barbarian sees no pages for stats it has not got (%s)" % str(page_names))
	c.stats[3] = 12 # Spirit
	page_names = SkillQuests.visible_themes(c).map(func(x): return x.name)
	_check(page_names.any(func(n): return n.begins_with("Healing")), "Spirit points open the Healing page, whatever the archetype (%s)" % str(page_names))
	c.stats[3] = 0
	SkillQuests.add(c, "kills_skeleton", 1)
	SkillQuests.add(c, "seen_goblin_bomb_king", 1)
	SkillQuests.add(c, "perfect_parries", 1)
	page_names = SkillQuests.visible_themes(c).map(func(x): return x.name)
	_check(page_names.any(func(n): return n.begins_with("Skeleton")) and not page_names.any(func(n): return n.begins_with("Goblin")), "one skeleton kill opens the Skeleton page only (%s)" % str(page_names))
	_check("Boss trophies" in page_names and "Perfect guard" in page_names, "a boss met and a Perfect parry open their pages (%s)" % str(page_names))
	chest.close()
	chest.open(roster, 0)
	_check(chest.tab == GearChest.Tab.EQUIPMENT, "the Armory itself still opens on Equipment")
	await _test_book_keeps_place(chest)
	chest.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_skill_quests_account.json"))
	_finish()
