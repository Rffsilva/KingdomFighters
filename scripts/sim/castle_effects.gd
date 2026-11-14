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


# --- The estate's outbuildings (docs/design/castle-management.md, section 3): the only way they reach the game ---

## The percent more a producer makes: Mill (Food), Sawmill (Timber), Stonemason (Stone).
static func production_percent(state: KingdomState, good: StringName, castle: CastleConfig) -> int:
	var id := &""
	match str(good):
		"food": id = &"mill"
		"timber": id = &"sawmill"
		"stone": id = &"stonemason"
	return 0 if id == &"" else state.estate_level(id) * castle.out_percent_per_level(id)


## The percent more each good the Storehouse holds (Granary).
static func storage_percent(state: KingdomState, castle: CastleConfig) -> int:
	return state.estate_level(&"granary") * castle.out_percent_per_level(&"granary")


## The percent more goods in a chest's cart (Stables).
static func cart_percent(state: KingdomState, castle: CastleConfig) -> int:
	return state.estate_level(&"stables") * castle.out_percent_per_level(&"stables")


## The percent less time an order takes (Workshop), at most 90.
static func order_time_less_percent(state: KingdomState, castle: CastleConfig) -> int:
	return mini(state.estate_level(&"workshop") * castle.out_percent_per_level(&"workshop"), 90)


## The Market's rate now: {give, get} units ({0, 0} with no Market).
static func swap_rate(state: KingdomState, castle: CastleConfig) -> Dictionary:
	return castle.swap_rate(state.estate_level(&"market"))


## The percent of the soldiers who fell in a won siege that the Infirmary brings back.
static func fallen_percent(state: KingdomState, castle: CastleConfig) -> int:
	return state.estate_level(&"infirmary") * castle.out_percent_per_level(&"infirmary")


## The share of the fallen of a won siege who return, in percent: the Infirmary and the passive tree's field surgeons
## (`tree_percent`) added, never more than the config's cap.
static func fallen_back_percent(state: KingdomState, castle: CastleConfig, tree_percent: int) -> int:
	return mini(fallen_percent(state, castle) + tree_percent, castle.fallen_cap_percent)


# --- The courtyard's buildings (section 4): the only way their perks reach the game. None touches the combat sim ---

## Tenths of a percent (Vault: slots) the building gives now: its perk x the levels above 1.
static func yard_perk(state: KingdomState, id: StringName, castle: CastleConfig) -> int:
	return (state.yard_level(id) - 1) * castle.yard_perk_per_level(id)


## Percent less the Forge takes off the gold an upgrade costs (the Chaos insurance).
static func forge_percent(state: KingdomState, castle: CastleConfig) -> int:
	return yard_perk(state, &"forge", castle) / 10


## Bank slots the Vault adds to the shared Bank.
static func vault_slots(state: KingdomState, castle: CastleConfig) -> int:
	return yard_perk(state, &"vault", castle)


## Tenths of a percent more XP for a character under level 30 (Training yard).
static func training_tenths(state: KingdomState, castle: CastleConfig) -> int:
	return yard_perk(state, &"training_yard", castle)


## Percent more weapon mastery earned (School of arms).
static func school_percent(state: KingdomState, castle: CastleConfig) -> int:
	return yard_perk(state, &"school_of_arms", castle) / 10


## Percent more Skill quest progress (Library).
static func library_percent(state: KingdomState, castle: CastleConfig) -> int:
	return yard_perk(state, &"library", castle) / 10


## Percent off the Gambler's price (Dice table).
static func dice_percent(state: KingdomState, castle: CastleConfig) -> int:
	return yard_perk(state, &"dice_table", castle) / 10


## The same by plain levels ({building id: level}), for a rule that holds only the levels (a device's cache, a server's
## state): the perk of `id` in the units above.
static func yard_perk_at(levels: Dictionary, id: StringName, castle: CastleConfig) -> int:
	return (clampi(int(levels.get(str(id), 1)), 1, CastleConfig.MAX_YARD_LEVEL) - 1) * castle.yard_perk_per_level(id)


## `base` lowered by a building's percent and a passive tree's added, never more than the config's cap off.
static func less_total(base: int, building_percent: int, passive_percent: int, castle: CastleConfig) -> int:
	return base * (100 - mini(building_percent + passive_percent, castle.perk_cap_percent)) / 100


## `base` raised by a building's percent and a passive tree's added, never more than the config's cap.
static func more_total(base: int, building_percent: int, passive_percent: int, castle: CastleConfig) -> int:
	return base * (100 + mini(building_percent + passive_percent, castle.perk_cap_percent)) / 100
