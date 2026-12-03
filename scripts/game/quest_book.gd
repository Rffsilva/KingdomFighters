class_name QuestBook
extends RefCounted
## The Kingdom quests (docs/design/quests.md): an ordered chain of main quests
## that walks a character through every part of the Kingdom up to level 30 and
## maxed out gear, plus side quests for friends that never block it. The quests
## are data (data/quests.json, written by tools/gen_quests.py). Progress is read
## from the character and the account (a quest done before it came up counts
## the moment it does) or from event counters the places note on the sheet
## (`CharacterSheet.note_quest`); finished quests are saved on the sheet, so
## progress is per character and travels with it online and offline.
## Rewards (gold and jewels) go to the account chest when a quest finishes.

const PATH := "res://data/quests.json"
const JEWEL_NAMES := ["Power", "Chance", "Chaos"]
## `CharacterSheet.quest_active` when the player chose to track nothing ("" is
## the default: the first taken quest).
const NO_TRACK := "none"

## What a quest measures (its `goal`).
const GOALS := ["level", "spent", "floors", "flag", "tutorial", "tour", "skill_level", "armory", "bank",
	"geared", "gear_level", "worn_tier", "worn_level", "worn_gems", "worn_full", "world_bosses", "world_gods"]


## One quest.
class Quest:
	extends RefCounted
	var id := ""
	var chapter := ""
	var title := ""
	var text := ""
	var hint := ""
	var goal := ""
	var key := ""
	var target := 1
	var gold := 0
	var jewels: Array[int] = [0, 0, 0]
	var side := false

	func reward_text() -> String:
		var parts: Array[String] = []
		if gold > 0:
			parts.append("%d gold" % gold)
		for k in jewels.size():
			if jewels[k] > 0:
				parts.append("%d Jewel%s of %s" % [jewels[k], "s" if jewels[k] > 1 else "", JEWEL_NAMES[k]])
		return ", ".join(parts)


## What the quests read besides the sheet: the account's chest and the
## tutorial and tour progress saved on the device.
class Context:
	extends RefCounted
	var chest := AccountChest.new()
	## Tutorial level -> (lessons done, lessons).
	var tutorial := {}
	## The first steps of the Kingdom tour: (stops done, stops).
	var tour := Vector2i.ZERO

	## The context as it stands on this device.
	static func live(account: AccountChest) -> Context:
		var c := Context.new()
		c.chest = account if account != null else AccountChest.new()
		var tutorial_script := load("res://scripts/game/tutorial.gd")
		for level in 3:
			c.tutorial[level] = tutorial_script.saved_level_progress(level)
		var tour: KingdomTour = load("res://data/tutorial/kingdom_tour.tres")
		if tour != null:
			c.tour = tour.first_steps_progress(KingdomTour.read_done())
		return c


static var _quests: Array[Quest] = []
static var _chapters: Array[Dictionary] = []


static func _load() -> void:
	if not _quests.is_empty():
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary:
		return
	for c in data.get("chapters", []):
		_chapters.append({"id": str(c.id), "name": str(c.name)})
	for e in data.get("quests", []):
		var quest := Quest.new()
		quest.id = str(e.id)
		quest.chapter = str(e.chapter)
		quest.title = str(e.title)
		quest.text = str(e.text)
		quest.hint = str(e.get("hint", ""))
		quest.goal = str(e.goal)
		quest.key = str(e.get("key", ""))
		quest.target = maxi(int(e.get("target", 1)), 1)
		quest.gold = maxi(int(e.get("gold", 0)), 0)
		var jewels: Array = e.get("jewels", [])
		for k in mini(jewels.size(), 3):
			quest.jewels[k] = maxi(int(jewels[k]), 0)
		quest.side = bool(e.get("side", false))
		_quests.append(quest)


## Every quest, main chain first (in order), then the side quests.
static func all() -> Array[Quest]:
	_load()
	return _quests


static func main_chain() -> Array[Quest]:
	var out: Array[Quest] = []
	for q in all():
		if not q.side:
			out.append(q)
	return out


static func side_quests() -> Array[Quest]:
	var out: Array[Quest] = []
	for q in all():
		if q.side:
			out.append(q)
	return out


static func chapters() -> Array[Dictionary]:
	_load()
	return _chapters


static func chapter_name(id: String) -> String:
	for c in chapters():
		if c.id == id:
			return c.name
	return id


static func find(id: String) -> Quest:
	for q in all():
		if q.id == id:
			return q
	return null


static func is_done(sheet: CharacterSheet, quest: Quest) -> bool:
	return quest.id in sheet.quests_done


## The next main quest of the chain (null when the chain is finished), taken
## or not.
static func current(sheet: CharacterSheet) -> Quest:
	for q in main_chain():
		if not is_done(sheet, q):
			return q
	return null


## Whether the character has the quest. A main quest is taken by itself the
## moment the one before it finishes (2026-11-11: nothing to configure from
## level 1 to 30), so the chain's next quest is always taken and the ones after
## it are not yet. A side quest is taken at the Helper. A finished quest was taken.
static func is_accepted(sheet: CharacterSheet, quest: Quest) -> bool:
	if is_done(sheet, quest):
		return true
	if not quest.side:
		return quest == current(sheet)
	return quest.id in sheet.quests_accepted


## What the Helper offers: every side quest not taken (the main chain needs no
## taking).
static func offered(sheet: CharacterSheet) -> Array[Quest]:
	var out: Array[Quest] = []
	for q in side_quests():
		if not is_accepted(sheet, q):
			out.append(q)
	return out


## The quests taken and not finished: the main one first, then side quests.
static func taken(sheet: CharacterSheet) -> Array[Quest]:
	var out: Array[Quest] = []
	for q in all():
		if is_accepted(sheet, q) and not is_done(sheet, q):
			out.append(q)
	return out


## The quest the top bar tracks: the one the player picked while it is taken
## and not finished, else the first taken one (null when none is, or when the
## player untracked everything).
static func active(sheet: CharacterSheet) -> Quest:
	if sheet.quest_active == NO_TRACK:
		return null
	var picked := find(sheet.quest_active)
	if picked != null and is_accepted(sheet, picked) and not is_done(sheet, picked):
		return picked
	var list := taken(sheet)
	return list[0] if not list.is_empty() else null


## Takes an offered side quest and tracks it. Returns whether it was offered.
static func accept(sheet: CharacterSheet, quest: Quest) -> bool:
	if quest == null or not quest.side or is_accepted(sheet, quest):
		return false
	sheet.quests_accepted.append(quest.id)
	sheet.quest_active = quest.id
	return true


## Picks the quest to track. Returns whether it is taken and not finished.
static func track(sheet: CharacterSheet, quest: Quest) -> bool:
	if quest == null or not is_accepted(sheet, quest) or is_done(sheet, quest):
		return false
	sheet.quest_active = quest.id
	return true


## Stops tracking: the top bar shows no quest until one is picked or taken.
static func untrack(sheet: CharacterSheet) -> void:
	sheet.quest_active = NO_TRACK


## (finished, total) of the main chain.
static func chain_progress(sheet: CharacterSheet) -> Vector2i:
	var n := 0
	var all_main := main_chain()
	for q in all_main:
		if is_done(sheet, q):
			n += 1
	return Vector2i(n, all_main.size())


## How far the character is toward a quest's goal, in the goal's own units
## (compare with `quest.target`).
static func value(sheet: CharacterSheet, quest: Quest, ctx: Context) -> int:
	match quest.goal:
		"level":
			return sheet.level
		"spent":
			return sheet.picked()
		"floors":
			return sheet.floors_cleared(StringName(quest.key))
		"flag":
			return int(sheet.quest_flags.get(quest.key, 0))
		"tutorial":
			var p: Vector2i = ctx.tutorial.get(int(quest.key), Vector2i.ZERO)
			return 1 if p.y > 0 and p.x >= p.y else 0
		"tour":
			return 1 if ctx.tour.y > 0 and ctx.tour.x >= ctx.tour.y else 0
		"skill_level":
			# The highest level one of the character's Skills has reached.
			var most := 1
			for a in sheet.specials + sheet.supers:
				most = maxi(most, sheet.skill_level(a))
			return most
		"armory":
			return ctx.chest.pieces.size()
		"bank":
			return ctx.chest.kingdom.size()
		"geared":
			var n := 0
			for p in _pieces(sheet, ctx.chest):
				if p.attributes > 0:
					n += 1
			return n
		"gear_level":
			var most := 0
			for p in _pieces(sheet, ctx.chest):
				most = maxi(most, p.level)
			return most
		"world_bosses":
			return WorldRun.bosses_beaten(sheet)
		"world_gods":
			return WorldRun.gods_beaten(sheet)
		"worn_tier":
			return _worn_min(sheet, "tier")
		"worn_level":
			return _worn_min(sheet, "level")
		"worn_gems":
			var n := 0
			for p in _worn(sheet):
				n += p.attributes
			return n
		"worn_full":
			var n := 0
			for p in _worn(sheet):
				if p.slots > 0 and p.attributes >= p.slots:
					n += 1
			return n
	return 0


static func met(sheet: CharacterSheet, quest: Quest, ctx: Context) -> bool:
	return value(sheet, quest, ctx) >= quest.target


## "2 / 5" style progress for the tracker, "" for a quest that is a yes or no.
static func progress_text(sheet: CharacterSheet, quest: Quest, ctx: Context) -> String:
	if quest.target <= 1 and quest.goal not in ["level", "spent", "floors"]:
		return ""
	return "%d / %d" % [mini(value(sheet, quest, ctx), quest.target), quest.target]


## The tracker's two lines: the title ("Quest 12 / 62: Your first +1") and
## the progress with where to go. Shared by the courtyard, the dungeon and the
## Arena, so they always say the same.
static func tracker_lines(sheet: CharacterSheet, ctx: Context) -> PackedStringArray:
	var q := active(sheet)
	if q == null:
		if not taken(sheet).is_empty():
			return PackedStringArray(["No quest tracked", "Pick one in the quest log (Esc menu) or at the Helper."])
		var next := current(sheet)
		return PackedStringArray(["All quests done" if next == null else "No quest tracked",
			"" if next == null else "Pick one in the quest log (Esc menu) or at the Helper."])
	var p := chain_progress(sheet)
	var title := ("Quest %d / %d: %s" % [p.x + 1, p.y, q.title]) if not q.side else "Side quest: " + q.title
	var progress := progress_text(sheet, q, ctx)
	return PackedStringArray([title, (progress + "   " if progress != "" else "") + q.hint])


## Finishes every taken quest whose goal is met: the main chain in order (it
## stops at the first one not met) and each taken side quest on its own. The rewards go to
## the account chest (`ctx.chest`). Returns the quests finished now.
static func refresh(sheet: CharacterSheet, ctx: Context) -> Array[Quest]:
	var done: Array[Quest] = []
	for q in all():
		if is_done(sheet, q):
			continue
		if q.side:
			continue
		if not is_accepted(sheet, q):
			break
		if met(sheet, q, ctx):
			sheet.quests_done.append(q.id)
			done.append(q)
		else:
			break
	# A side quest after the first unmet main quest is still checked.
	for q in side_quests():
		if not is_done(sheet, q) and is_accepted(sheet, q) and met(sheet, q, ctx):
			sheet.quests_done.append(q.id)
			done.append(q)
	for q in done:
		pay(ctx.chest, q)
	return done


## Puts a quest's reward in the account chest.
static func pay(chest: AccountChest, quest: Quest) -> void:
	chest.gold += quest.gold
	for k in 3:
		chest.jewels[k] += quest.jewels[k]


## A short line for what a batch of finished quests paid.
static func summary(done: Array[Quest]) -> String:
	if done.is_empty():
		return ""
	var gold := 0
	var jewels := [0, 0, 0]
	for q in done:
		gold += q.gold
		for k in 3:
			jewels[k] += q.jewels[k]
	var total := Quest.new()
	total.gold = gold
	total.jewels.assign(jewels)
	var head := "Quest complete: %s" % done[0].title if done.size() == 1 else "%d quests complete" % done.size()
	var reward := total.reward_text()
	return head if reward == "" else "%s   (%s)" % [head, reward]


# --- What the character holds ---

## Every piece the character can use, as {tier, level, attributes (count), slots}:
## the worn ones, the owned ones, the Armory and the Bank.
static func _pieces(sheet: CharacterSheet, chest: AccountChest) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in sheet.weapons:
		if item != null:
			out.append(_describe(item))
	for item in sheet.armor:
		if item != null:
			out.append(_describe(item))
	for item in sheet.owned:
		if not _is_worn(sheet, item):
			out.append(_describe(item))
	for p in chest.pieces + chest.kingdom:
		out.append({"tier": p.tier(), "level": p.gear_level, "attributes": p.attributes.size(), "slots": GearAttributes.TABLE.slots(p.rarity)})
	return out


static func _is_worn(sheet: CharacterSheet, item) -> bool:
	return (item is WeaponData and item in sheet.weapons) or (item is ArmorData and item in sheet.armor)


## The main hand and the 4 armor pieces worn (a missing slot is a piece of tier 0, level 0).
static func _worn(sheet: CharacterSheet) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append(_describe(sheet.weapons[0]) if sheet.weapons[0] != null else _describe(null))
	for item in sheet.armor:
		out.append(_describe(item))
	return out


static func _worn_min(sheet: CharacterSheet, field: String) -> int:
	var lowest := 1 << 30
	for p in _worn(sheet):
		lowest = mini(lowest, int(p[field]))
	return lowest


static func _describe(item) -> Dictionary:
	if item == null:
		return {"tier": 0, "level": 0, "attributes": 0, "slots": 0}
	return {"tier": item.tier, "level": item.gear_level, "attributes": item.attributes.size(), "slots": GearAttributes.TABLE.slots(int(item.rarity))}
