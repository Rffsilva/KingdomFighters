class_name KingdomConfig
extends Resource
## The numbers of a Kingdom's own progression (docs/design/kingdom.md, Proposed 2026-11-11): Renown, the Kingdom's
## level, and the treasury's ledger. Everything that grows besides a character belongs to the Kingdom.

@export_group("Renown")
## Renown a Kingdom level costs: `renown_per_level` x the level being left (level 1 to 2 costs one, 2 to 3 two, ...).
@export var renown_per_level := 27000
## The highest Kingdom level.
@export var max_level := 30
## XP a character at its highest level earns becomes Renown, this percent of it.
@export var xp_renown_percent := 100
## XP a character BELOW the highest level earns also gives the Kingdom this percent of it as Renown, without losing any
## of the XP (Proposed 2026-12-03: a new friend adds to the Kingdom from level 1).
@export var renown_share_percent := 10
## Renown for a field boss beaten in the lands, and for a god.
@export var field_boss_renown := 1500
@export var god_renown := 6000
## The most Renown one report may add (a character's whole outing, far above any honest one).
@export var report_cap := 200000

@export_group("Rewards")
## Each Kingdom level pays every member one jewel, picked from this many kinds.
@export var reward_choices := 2
## The jewel kinds (ChestLoot.Jewel) a level's reward is drawn from.
@export var reward_kinds: Array[int] = [0, 1, 2, 3, 4]

@export_group("Treasury")
## Lines the ledger keeps (the oldest fall off).
@export var ledger_lines := 40
## The gifts the Bank's Treasury page offers, in gold.
@export var gift_sizes: Array[int] = [100, 1000, 10000]

@export_group("Deeds")
## Deeds the Kingdom remembers (docs/design/shared-castle.md, Proposed 2026-12-07): the oldest fall off.
@export var deed_lines := 40
## The longest name a deed keeps (a boss, a land).
@export var deed_name_length := 40


## Renown needed to leave `level` (0 at the highest).
func renown_to_next(level: int) -> int:
	return 0 if level >= max_level else renown_per_level * maxi(level, 1)


## The jewel kinds offered for reaching `level`: `reward_choices` different kinds, the same for everyone.
func reward_options(level: int) -> Array[int]:
	var out: Array[int] = []
	if reward_kinds.is_empty():
		return out
	var at := (level * 2) % reward_kinds.size()
	while out.size() < mini(reward_choices, reward_kinds.size()):
		out.append(reward_kinds[at % reward_kinds.size()])
		at += 1 + level % 2
		while out.size() < mini(reward_choices, reward_kinds.size()) and reward_kinds[at % reward_kinds.size()] in out:
			at += 1
	return out
