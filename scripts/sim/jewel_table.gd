class_name JewelTable
extends Resource
## Upgrade levels +1 to +12 and the jewels that raise them (docs/design/
## equipment-and-loot.md, Gear tiers, rarity and upgrade level, decided
## 2026-10-25): every level is a multiplier on top of everything the piece
## gives, and each step needs one jewel, with a chance of success. Every
## number is here (data/loot/jewel_table.tres). The arrays are by the level
## reached: entry 0 is +0 to +1, entry 11 is +11 to +12.

## A piece's value at +N is (100 + N × this) percent of its value at +0.
@export var percent_per_level := 5
@export var max_level := 12
## The jewel (ChestLoot.Jewel) each step takes: Power to +5, Chance to +9,
## Chaos to +12.
@export var jewel_by_level: Array[int] = [0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2]
## The chance of success (percent) of each step.
@export var success_percent: Array[int] = [100, 100, 100, 100, 100, 75, 75, 75, 75, 50, 50, 50]
## Where a failed step leaves the piece: this level (never above where it
## was), or -1: the piece is destroyed, its attributes with it.
@export var fail_to: Array[int] = [0, 0, 0, 0, 0, 6, 6, 6, 6, -1, -1, -1]
@export_group("Extra jewels")
## From this level reached, more jewels of any kind can be added to a step,
## each raising its chance by its kind's percent (Power, Chance, Chaos), up
## to the cap.
@export var extra_jewels_from_level := 10
@export var extra_jewel_percent: Array[int] = [2, 5, 10]
@export var max_success_percent := 75
@export_group("Insurance")
## Gold that keeps a piece whole when a step that would destroy it fails (2026-11-11, Proposed): this times the
## piece's tier, times the step's share (percent, by the level reached; 0: the step can't be insured). The gold is
## paid on every insured try, whatever comes of it; an insured failure leaves the piece at the level it had.
@export var insurance_gold_per_tier := 1250
@export var insurance_step_percent: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 100, 200, 300]
@export_group("Looks")
## The gear's color grows more intense up to this level; a shine pulses over
## it from the second; a glow rings it from the third (see SpriteRig).
@export var intensity_until_level := 5
@export var shine_from_level := 3
@export var glow_from_level := 10


## The percent of its +0 value a piece at `level` is worth.
func level_percent(level: int) -> int:
	return 100 + percent_per_level * clampi(level, 0, max_level)


## The jewel the step from `level` takes (-1 at the top).
func jewel_for(level: int) -> int:
	return jewel_by_level[level] if level >= 0 and level < max_level else -1


## Whether the step from `level` can take extra jewels.
func takes_extras(level: int) -> bool:
	return level + 1 >= extra_jewels_from_level


## The chance (percent) of the step from `level` with `extras` added (a count
## per jewel kind).
func chance(level: int, extras: Array[int] = []) -> int:
	if level < 0 or level >= max_level:
		return 0
	var c := success_percent[level]
	if not takes_extras(level) or extras.is_empty():
		return c
	for kind in mini(extras.size(), extra_jewel_percent.size()):
		c += maxi(extras[kind], 0) * extra_jewel_percent[kind]
	return mini(c, maxi(max_success_percent, success_percent[level]))


## What insuring the step from `level` costs a piece of `tier` (0: it can't be insured, or has nothing to lose).
func insurance_gold(level: int, tier: int) -> int:
	if level < 0 or level >= insurance_step_percent.size() or failed_level(level) >= 0:
		return 0
	return insurance_gold_per_tier * maxi(tier, 1) * insurance_step_percent[level] / 100


## The level a failed step from `level` leaves (-1: destroyed).
func failed_level(level: int) -> int:
	var to := fail_to[level]
	return -1 if to < 0 else mini(level, to)
