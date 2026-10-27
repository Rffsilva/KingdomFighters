class_name GearPoolEntry
extends Resource
## The gear one archetype's chest rolls can find: its tiered weapons and armor
## pieces (tools/gen_gear_tiers.py writes them into data/loot/gear_pool.tres).

@export var archetype: StringName
@export var weapons: Array[WeaponData] = []
@export var armor: Array[ArmorData] = []


## Every weapon (or armor piece, limited to `slot` unless -1) of this entry.
func candidates(weapon: bool, slot := -1) -> Array:
	var out: Array = []
	for item in (weapons if weapon else armor):
		if weapon or slot < 0 or item.slot == slot:
			out.append(item)
	return out


## The piece of `kind` the roll picks for `want` tier: the nearest tier this
## entry has (the lower one when two are equally near), then `pick` among that
## tier's pieces. `slot` limits armor to one slot (-1 = any). Null when none.
func pick(rng: DungeonRng, weapon: bool, want: int, slot := -1) -> Resource:
	var pool: Array = []
	for item in (weapons if weapon else armor):
		if weapon or slot < 0 or item.slot == slot:
			pool.append(item)
	if pool.is_empty():
		return null
	var best: int = pool[0].tier
	for item in pool:
		var d := absi(item.tier - want)
		var bd := absi(best - want)
		if d < bd or (d == bd and item.tier < best):
			best = item.tier
	var tier_pool := pool.filter(func(i): return i.tier == best)
	return rng.pick(tier_pool)
