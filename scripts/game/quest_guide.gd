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
	"mods": &"armory",
	"armory": &"gatekeeper",
	"bank": &"kingdom_bank",
	"geared": &"gemsmith",
	"gear_level": &"blacksmith",
	"worn_tier": &"armory",
	"worn_level": &"blacksmith",
	"worn_gems": &"gemsmith",
	"worn_full": &"gemsmith",
}

## A "flag" quest counts an event; the event says the stop.
const FLAG_SPOTS := {
	"met_helper": &"helper",
	"visit_armory": &"armory",
	"super_mod_set": &"armory",
	"visit_bank": &"kingdom_bank",
	"visit_blacksmith": &"blacksmith",
	"visit_gemsmith": &"gemsmith",
	"visit_pen": PEN,
	"gem_combine": &"gemsmith",
	"gem_prime": &"gemsmith",
	"gem_salvage": &"gemsmith",
	"gems_combined": &"gemsmith",
	"gems_set": &"gemsmith",
	"merge_done": &"blacksmith",
	"merges_done": &"blacksmith",
	"upgrade_failed": &"blacksmith",
	"upgrades_done": &"blacksmith",
	"survivors_best_seconds": &"arena",
}

## What the "Next:" line calls each stop.
const NAMES := {
	&"helper": "the Helper",
	&"weapon_master": "the Weapon Master",
	&"armory": "the Armory",
	&"kingdom_bank": "the Kingdom Bank",
	&"blacksmith": "the Celestial Blacksmith",
	&"gemsmith": "the Gemsmith",
	&"trainer": "the Trainer",
	&"gatekeeper": "the Gatekeeper",
	&"arena": "the Survive door",
	&"duel_pit": "the Duel Pit",
	&"online": "the Herald",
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


## The stop to walk to now: the tracked quest's, the Helper while no quest is
## taken (he hands them out), and nothing once every quest is done.
static func spot_for(sheet: CharacterSheet) -> StringName:
	if sheet == null:
		return &""
	# The first Skill a quest teaches: the Skill book shows what comes next.
	if int(sheet.quest_flags.get(SkillQuests.BOOK_NEW, 0)) > 0:
		return &"book"
	var q := QuestBook.active(sheet)
	if q != null:
		return spot_of(q)
	return &"helper" if QuestBook.current(sheet) != null else &""


## "Next: the Gemsmith" for the stop, "" for none.
static func next_text(spot: StringName) -> String:
	if spot == &"":
		return ""
	return "Next: %s" % NAMES.get(spot, String(spot))
