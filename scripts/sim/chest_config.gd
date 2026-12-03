class_name ChestConfig
extends Resource
## What the end chest holds (docs/design/loot-drops.md, decided 2026-10-25):
## how many gear and jewel rolls, the tier, rarity, and jewel odds, what
## Medium and Hardcore add, the boss room bonus and the Armory. Baselines,
## expected to be tuned: every number is here.
## One loot level for every mode (2026-11-11): the gear's tier follows the
## MONSTERS' level, in bands (rows of `tier_weights`), and the chest's DEPTH
## (1 to 4: a dungeon's level, a land's camp, boss or god, how far a Survivor
## run went) moves the rarity, the jewels and the gold's share. The odds are
## weights per row, so each row can add up to anything; the last row serves
## anything past it.

enum Difficulty { EASY, MEDIUM, HARDCORE }

const TIERS := 4
const RARITIES := 3
const JEWELS := 5

@export_group("Rolls")
## Gear and jewel rolls of every chest on Easy.
@export var gear_rolls := 3
@export var jewel_rolls := 2

@export_group("Gear")
## A gear roll is a weapon this percent of the time, else an armor piece
## (its slot drawn evenly).
@export var weapon_percent := 40
## A gear roll comes from the player's own archetype this percent of the time,
## else from any archetype in the pool.
@export var own_archetype_percent := 60
## At least this many pieces of a chest are the player's own archetype's.
@export var guaranteed_own_pieces := 1
## Tier 1 to 4 weights, TIERS per band of monster levels (`tier_band_levels`
## levels a band: 1 to 5, 6 to 10, ... 26 to 30).
@export var tier_weights: Array[int] = [75, 25, 0, 0, 30, 55, 15, 0, 5, 40, 45, 10, 0, 20, 50, 30, 0, 5, 45, 50,
		0, 0, 35, 65]
@export var tier_band_levels := 5
## Normal, Uncommon and Rare weights, RARITIES per dungeon level (independent
## of the tier).
@export var rarity_weights: Array[int] = [80, 18, 2, 65, 28, 7, 50, 36, 14, 35, 42, 23]

@export_group("Usable gear")
## Gear a character can use now or soon is likelier, like the Skills a
## level-up offers (SkillOffers). A piece's weight (its tier's weight above)
## is multiplied by a percent: when the character meets every stat it needs,
## when it is short by at most `usable_lookahead_points` stat points added up,
## and when it is further off. 100 everywhere turns the bias off.
@export var usable_now_percent := 300
@export var usable_soon_percent := 150
@export var usable_far_percent := 100
@export var usable_lookahead_points := 15

@export_group("Jewels and attributes")
## Power, Chance, Chaos, Upgrade and Shuffle weights, JEWELS per dungeon level
## (Upgrade and Shuffle, 2026-11-05: they work on attributes, not upgrade levels).
@export var jewel_weights: Array[int] = [75, 25, 0, 0, 0, 75, 25, 0, 2, 4, 65, 25, 10, 4, 6, 55, 25, 20, 6, 8]
## The attribute kinds a dropped piece rolls from (attributes retired 2026-11-05).
@export var attribute_table: AttributeTable
## Small, medium and large attribute weights.
@export var attribute_weights: Array[int] = [70, 25, 5]

@export_group("Gold")
## The gold lump: this much times the monsters' level, times the depth's share
## (percent, depth 1 to 4), times the difficulty's percent.
@export var gold_per_level := 100
@export var depth_gold_percent: Array[int] = [25, 50, 75, 100]

@export_group("Difficulty")
## By Difficulty (Easy, Medium, Hardcore).
@export var extra_gear_rolls: Array[int] = [0, 1, 2]
@export var extra_jewel_rolls: Array[int] = [0, 1, 2]
@export var gold_percent: Array[int] = [100, 150, 200]
## Rarity weight moved from Normal to Rare.
@export var rarity_shift_to_rare: Array[int] = [0, 0, 10]

@export_group("Boss room")
## Cleared in a level 4 dungeon: extra rolls in every chest, the extra gear at
## least this rarity (0 Normal, 1 Uncommon, 2 Rare).
@export var boss_gear_rolls := 2
@export var boss_jewel_rolls := 1
## A weapon attribute roll leans toward the attributes that fit how the player
## fights (Skill ones with a Magic or Holy main hand, attack ones otherwise):
## their weight is this percent of the others' 100. 100 = no lean.
@export var attribute_lean_percent := 200
@export var boss_min_rarity := 1

@export_group("Race Fighters")
## A floor guarded by a named race Fighter (or an Arena run that beat some)
## adds these rolls to every chest for each Fighter beaten, from the usual
## tables and never the Fighter's own kit (Proposed, 2026-10-28). The tiers
## and rarities follow the dungeon level, as for any roll.
@export var fighter_gear_rolls := 1
@export var fighter_jewel_rolls := 1
## Most Fighters that add rolls to one chest (the Arena counts the ones beaten).
@export var fighter_rolls_max := 4

@export_group("Gambler")
## The courtyard's Gambler (2026-11-11, Proposed): gold for one piece of the character's own archetype in a chosen
## slot. The price is this times the character's level; the piece's tier follows the character's level as it
## follows the monsters' in a chest, and its rarity rolls at this depth. Never a unique (those are the bosses').
@export var gamble_gold_per_level := 100
@export var gamble_depth := 2


## What one gamble costs a character of `level`.
func gamble_price(level: int) -> int:
	return gamble_gold_per_level * maxi(level, 1)


@export_group("Armory")
## Pieces the Armory holds (2026-10-25: the account's one normal chest, shared
## by its characters, where the end chests' gear lands and anything in it can
## be worn); jewels stack in a pouch and take no room. 0 means no
## limit (Ricardo, 2026-10-25: "remove the limits of the armory").
@export var armory_capacity := 0
## A piece that doesn't fit is sold for this much times its tier times its
## rarity's multiplier (Normal, Uncommon, Rare).
@export var overflow_gold_base := 25
@export var overflow_rarity_multiplier: Array[int] = [1, 2, 4]
## The reveal warns when fewer pieces than this fit.
@export var warn_free_slots := 3

## Whether the Armory has room for one more piece when it holds `count`.
func armory_has_room(count: int) -> bool:
	return armory_capacity <= 0 or count < armory_capacity


@export_group("Kingdom Bank")
## Pieces the Kingdom Bank holds: a big dump box shared by the account's
## characters, beside the Armory. Nothing is sold when it is full: a
## piece just stays where it was.
@export var kingdom_capacity := 200


## The weights of `level`'s row in `table` (rows of `width`).
static func row(table: Array[int], width: int, level: int) -> Array[int]:
	var rows := table.size() / width
	var start := clampi(level - 1, 0, rows - 1) * width
	return table.slice(start, start + width)


## The row as a {index: weight} dictionary for DungeonRng.pick_weighted.
static func as_weights(row_values: Array[int]) -> Dictionary:
	var out := {}
	for i in row_values.size():
		out[i] = row_values[i]
	return out


## The tier weights for monsters of `monster_level`.
func tier_row(monster_level: int) -> Array[int]:
	return row(tier_weights, TIERS, band_of(monster_level))


## The band (1 and up) `monster_level` is in.
func band_of(monster_level: int) -> int:
	return (maxi(monster_level, 1) - 1) / maxi(tier_band_levels, 1) + 1


## The deepest depth the tables have a row for (4).
func max_depth() -> int:
	return rarity_weights.size() / RARITIES


## `level`'s rarity weights with `difficulty`'s shift to Rare applied.
func rarity_row(level: int, difficulty: int) -> Array[int]:
	var w := row(rarity_weights, RARITIES, level)
	var shift := mini(rarity_shift_to_rare[difficulty], w[0])
	w[0] -= shift
	w[2] += shift
	return w


## The percent a piece's weight is multiplied by when the character is
## `missing` stat points short of what it requires.
func usable_percent(missing: int) -> int:
	if missing <= 0:
		return usable_now_percent
	if missing <= usable_lookahead_points:
		return usable_soon_percent
	return usable_far_percent


func jewel_row(level: int) -> Array[int]:
	return row(jewel_weights, JEWELS, level)


## The gold lump of a chest at `depth` among monsters of `monster_level`.
func gold_for(monster_level: int, depth: int, difficulty: int) -> int:
	var share: int = depth_gold_percent[clampi(depth - 1, 0, depth_gold_percent.size() - 1)]
	return gold_per_level * maxi(monster_level, 1) * share * gold_percent[difficulty] / 10000


## What a piece that doesn't fit the Armory sells for.
func sale_value(tier: int, rarity: int) -> int:
	return overflow_gold_base * maxi(tier, 1) * overflow_rarity_multiplier[rarity]
