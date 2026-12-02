class_name QuestGuide
extends RefCounted
## Where the tracked quest wants the player to go (2026-11-02, docs/design/guidance.md):
## the courtyard's guide arrow points at this stop. It only reads the quest and
## the character, and maps a quest's goal (and flag key) to a stop of the
## courtyard (`CourtyardLayout.spots`, or `PEN`). Add a line here when a quest
## with a new goal or flag is written (tests/test_guidance.gd checks every quest).

## The training pen is not a spot of its own in `CourtyardLayout.spots`.
const PEN := &"pen"

## Where a quest's goal sends the player when its flag key does not say.
const GOAL_SPOTS := {
	"level": &"gatekeeper",
	"spent": &"trainer",
	"floors": &"gatekeeper",
	"tutorial": &"helper",
	"tour": &"helper",
	"skill_level": &"armory",
	"armory": &"gatekeeper",
	"bank": &"kingdom_bank",
	"geared": &"armory",
	"gear_level": &"blacksmith",
	"worn_tier": &"armory",
	"worn_level": &"blacksmith",
	"worn_gems": &"armory",
	"worn_full": &"armory",
	"world_bosses": &"open_world",
	"world_gods": &"open_world",
}

## A "flag" quest counts an event; the event says the stop.
const FLAG_SPOTS := {
	"met_helper": &"helper",
	"visit_armory": &"armory",
	"skill_tree_set": &"armory",
	"visit_bank": &"kingdom_bank",
	"visit_blacksmith": &"blacksmith",
	"visit_pen": PEN,
	"upgrade_failed": &"blacksmith",
	"upgrades_done": &"blacksmith",
	"survivors_best_seconds": &"arena",
	"world_outings": &"open_world",
	"world_chests": &"open_world",
	"world_camps_cleared": &"open_world",
	"world_bounties": &"open_world",
}

## What the "Next:" line calls each stop.
const NAMES := {
	&"helper": "the Helper",
	&"weapon_master": "the Weapon Master",
	&"timeline": "the Timeline Manager",
	&"gambler": "the Gambler",
	&"open_world": "the Open World gate",
	&"armory": "the Armory",
	&"kingdom_bank": "the Kingdom Bank",
	&"blacksmith": "the Celestial Blacksmith",
	&"trainer": "the Trainer",
	&"gatekeeper": "the Gatekeeper",
	&"arena": "the Warden at the sally port",
	&"duel_pit": "the Pit Marshal at the tiltyard",
	&"online": "the Herald's tower",
	&"wardrobe": "the Wardrobe",
	&"book": "the Skill book",
	&"combat_master": "the Combat Master",
	PEN: "the training pen",
}


## The stop of one quest ("" when it has none).
static func spot_of(quest: QuestBook.Quest) -> StringName:
	if quest == null:
		return &""
	if quest.goal == "flag":
		return FLAG_SPOTS.get(quest.key, &"")
	return GOAL_SPOTS.get(quest.goal, &"")


## The stop to walk to now: the tracked quest's, and nothing while no quest is
## tracked or once every quest is done.
static func spot_for(sheet: CharacterSheet) -> StringName:
	if sheet == null:
		return &""
	# The first Skill a quest teaches: the Skill book shows what comes next.
	if int(sheet.quest_flags.get(SkillQuests.BOOK_NEW, 0)) > 0:
		return &"book"
	var q := QuestBook.active(sheet)
	if q != null:
		return spot_of(q)
	return &""


## "Next: the Armory" for the stop, "" for none.
static func next_text(spot: StringName) -> String:
	if spot == &"":
		return ""
	return "Next: %s" % NAMES.get(spot, String(spot))
