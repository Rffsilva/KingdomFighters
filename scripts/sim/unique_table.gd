class_name UniqueTable
extends Resource
## Every boss unique and how often a boss drops its own (data/loot/uniques.tres,
## written by tools/gen_boss_uniques.py).

@export var uniques: Array[UniqueData] = []
## The chance, in percent, that a boss drops its unique for a player each kill;
## every kill without one adds `miss_percent` (per player, per boss) up to
## `max_percent`, and a drop resets it.
@export var base_percent := 10
@export var miss_percent := 5
@export var max_percent := 50
## A Survivors run rolls for each act boss that fell at this share (percent) of the chance above.
@export var survivors_percent := 50


func chance_percent(misses: int) -> int:
	return mini(max_percent, base_percent + miss_percent * maxi(0, misses))


## The chance for an act boss of a Survivors run: `chance_percent` at `survivors_percent`, at least 1.
func survivors_chance_percent(misses: int) -> int:
	return maxi(1, chance_percent(misses) * survivors_percent / 100)


## The unique `boss` (a unit id) drops, or null.
func of_boss(boss: StringName) -> UniqueData:
	for u in uniques:
		if u.boss == boss:
			return u
	return null


func of_id(id: StringName) -> UniqueData:
	for u in uniques:
		if u.id == id:
			return u
	return null
