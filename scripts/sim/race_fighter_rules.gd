class_name RaceFighterRules
extends Resource
## How the named Fighters of every race grow with the monster level, and who
## they are (data/race_fighters/rules.tres, written by
## tools/gen_race_fighters.py). **Proposed** numbers, 2026-10-28: a Fighter is
## kept near what a player of that level would have, a little behind on gear.

## Every Fighter, race by race.
@export var fighters: Array[RaceFighterData] = []

@export_group("Gear")
## The monster level from which it wears gear tier 1, 2, 3 and 4: where a
## player's stat points reach each tier's requirement (6 points a level: 30
## points at level 5, 60 at 10, 90 at 15).
@export var tier_levels: Array[int] = [1, 5, 10, 15]
## The levels from which its gear is Uncommon and Rare (1 and 2 attributes).
@export var rarity_levels: Array[int] = [8, 16]
## Attributes: the levels from which they are medium and large.
@export var attribute_size_levels: Array[int] = [10, 20]
## The upgrade level (+1 to +12) starts after this monster level and reaches
## `gear_level_max` at the top level.
@export var gear_level_from := 5
@export var gear_level_max := 12

@export_group("Skills")
## The monster level at which the 1st, 2nd, ... Special, Super and 2-bar Super in
## the Fighter's lists are learned.
@export var special_levels: Array[int] = [1, 1, 8, 14, 20, 26]
@export var super_levels: Array[int] = [1, 12, 24]
@export var ultimate_levels: Array[int] = [1, 20]
## The monster level from which its Skills have their tier I, tier II upgrade
## and Mutation.
@export var upgrade_levels: Array[int] = [10, 18, 26]


## How many of `levels` a fighter of `level` has reached.
static func reached(levels: Array[int], level: int) -> int:
	var n := 0
	for l in levels:
		if level >= l:
			n += 1
	return n
