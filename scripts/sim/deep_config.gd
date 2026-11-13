class_name DeepConfig
extends Resource
## The numbers of the Deep (docs/design/the-deep.md, Proposed 2026-11-11): the climb past the Dragon's Roost. A Deep
## run at Depth D is one boss floor of a theme drawn from the seed, played at monster level `base_level` + D against
## a sand clock. All numbers are Proposed. Integer math only: the sim reads this.

@export_group("Opening")
## The character level the Deep opens at, and the dungeon floor that must be beaten first.
@export var open_level := 30
@export var open_theme: StringName = &"dragons_roost"
@export var open_floor := 3
## The deepest Depth step 1 builds (the Gatekeeper says "deeper soon" past it).
@export var last_depth := 10

@export_group("Depth")
## Depth D plays at monster level `base_level` + D.
@export var base_level := 30
## The floor a Deep run plays: a theme's last floor (its boss floor) when 0, else this floor number.
@export var floor_number := 0
## Enemies of a Deep run may be this level (a boss stands three above the monsters).
@export var max_enemy_level := 50

@export_group("Elite packs")
## From this Depth every pack has an Elite, and one Grunt in `champion_every` of a pack becomes a Champion.
@export var elite_from_depth := 6
@export var champion_every := 3

@export_group("The guardian")
## Every this many Depths the floor ends on the boss and a Race Fighter together.
@export var fighter_every := 5

@export_group("The clock")
## The sand clock, in ticks (12 minutes at 60 ticks a second).
@export var clock_ticks := 43200
## The sand shows a warning colour in the last this many ticks.
@export var clock_warn_ticks := 7200

@export_group("Pay")
## The Depths whose chest rolls extra jewels, and how many.
@export var jewel_roll_depths: Array[int] = [5, 10]
@export var extra_jewel_rolls := 1
## At a Depth with a Race Fighter (`fighter_every`) the chest also rolls this many Fighter gear and jewel rolls, as
## a Fighter that guards a dungeon floor's chests does (ChestConfig.fighter_*).
@export var fighter_chest_rolls := 1
## Every this many Depths the guardian's unique drops at this percent of its normal chance (200 = double).
@export var unique_every := 5
@export var unique_chance_percent := 200
## A character's first clear of each Depth pays this jewel (a ChestLoot.Jewel) this many times.
@export var first_clear_jewel := 2
@export var first_clear_jewels := 1


## Whether `depth` is a Depth step 1 has (1 to last_depth).
func is_built(depth: int) -> bool:
	return depth >= 1 and depth <= last_depth


## The monsters' level at `depth`.
func monster_level(depth: int) -> int:
	return base_level + depth


## The Depth a monster level means (0 for a level of a normal dungeon, which never passes `base_level`).
func depth_of(monster_level: int) -> int:
	return maxi(monster_level - base_level, 0)


## Whether Depth `depth` has Elite packs.
func elite_packs(depth: int) -> bool:
	return depth >= elite_from_depth


## Whether Depth `depth` ends on the boss and a Race Fighter together.
func fighter_depth(depth: int) -> bool:
	return depth > 0 and fighter_every > 0 and depth % fighter_every == 0


## The Fighters the chest of `depth` counts as beaten (the Race Fighter of a fifth Depth).
func fighters_beaten(depth: int) -> int:
	return fighter_chest_rolls if fighter_depth(depth) else 0


## Extra jewel rolls the chest of `depth` adds.
func jewel_rolls(depth: int) -> int:
	return extra_jewel_rolls if depth in jewel_roll_depths else 0


## The percent the guardian's unique chance is multiplied by at `depth` (100 is normal).
func unique_percent(depth: int) -> int:
	return unique_chance_percent if depth > 0 and unique_every > 0 and depth % unique_every == 0 else 100


## The theme index (in DungeonRun.THEMES) a Deep run with `seed_value` plays: drawn from the seed.
func theme_index(seed_value: int, theme_count: int) -> int:
	return DungeonRng.new(seed_value * 64 + 9000011).range_int(0, theme_count - 1)
