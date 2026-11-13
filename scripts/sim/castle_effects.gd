class_name CastleEffects
extends RefCounted
## What the castle's buildings do for a siege, read through four small functions so BattleRunner never knows about
## buildings (docs/design/castle.md). Integer math only.


## The gate's strength in percent of its base (Walls and gate): 100 with none.
static func gate_percent(state: KingdomState, castle: CastleConfig) -> int:
	return 100 + castle.gate_percent_per_level * state.building_level(&"walls")


## Levels added to every soldier (Barracks).
static func soldier_level_bonus(state: KingdomState, castle: CastleConfig) -> int:
	return state.building_level(&"barracks") / maxi(castle.barracks_levels_per_soldier_level, 1)


## The percent of the gold price a hire costs (Barracks): 100 with none.
static func hire_gold_percent(state: KingdomState, castle: CastleConfig) -> int:
	return maxi(100 - castle.barracks_gold_percent_per_level * state.building_level(&"barracks"), 0)


## Archers on the wall (Watchtower).
static func wall_archers(state: KingdomState, castle: CastleConfig) -> int:
	return castle.archers_at(state.building_level(&"watchtower"))


## The same by building level, for a castle that is not the Kingdom's (a defender's kit): the gate's percent at Walls
## level `walls`, and the archers on the wall at Watchtower level `tower`.
static func gate_percent_at(walls: int, castle: CastleConfig) -> int:
	return 100 + castle.gate_percent_per_level * walls


static func wall_archers_at(tower: int, castle: CastleConfig) -> int:
	return castle.archers_at(tower)
