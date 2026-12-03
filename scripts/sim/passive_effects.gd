class_name PassiveEffects
extends RefCounted
## What the castle's passive tree does, read through small functions so the rest of the game never knows about the
## tree (docs/design/castle-management.md, section 5). Like CastleEffects it is read-only. A passive never adds combat
## power: it changes what play pays or costs. `ranks` is a member's {passive_id: rank} (KingdomState.tree_ranks);
## an empty one changes nothing. Integer math only.

const CONFIG: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")


## The total a passive adds at the member's rank: rank x its per-rank value (percent, or seconds).
static func percent(ranks: Dictionary, id: StringName, config: PassiveTreeConfig = CONFIG) -> int:
	return clampi(int(ranks.get(str(id), 0)), 0, PassiveTreeConfig.MAX_RANK) * config.per_rank(id)


## Quick study: whether the run with `seed_value` counts one more on the Skill quests, decided by the Kingdom's ranks
## (the server's Online, sent with the run's reward; the device's solo).
static func quick_study(ranks: Dictionary, seed_value: int) -> bool:
	return posmod(seed_value, 100) < percent(ranks, &"survivor_quest")


## `base` raised by the passive: base x (100 + percent) / 100.
static func more(ranks: Dictionary, id: StringName, base: int) -> int:
	return base * (100 + percent(ranks, id)) / 100


## `base` lowered by the passive (at most half off, the cap the design gives where a building also cuts it).
static func less(ranks: Dictionary, id: StringName, base: int) -> int:
	return base * (100 - mini(percent(ranks, id), 50)) / 100


## The perks a dungeon chest reads: {rare, jewel, gold, cart (Pack mule, the id is delver_potion's)} in percent. `deep` adds the Deep's pay as "deep_gold".
static func dungeon_perks(ranks: Dictionary, deep := false) -> Dictionary:
	var out := {"rare": percent(ranks, &"delver_rare"), "jewel": percent(ranks, &"delver_jewel"),
		"gold": percent(ranks, &"delver_gold"), "cart": percent(ranks, &"delver_potion")}
	if deep:
		out["gold"] = int(out.gold) + percent(ranks, &"delver_sand")
	return out


## The perks of a Survivor run's chest: the rarity roll.
static func survivor_perks(ranks: Dictionary) -> Dictionary:
	return {"rare": percent(ranks, &"survivor_rarity")}


## The perks of the Open World's chests: {unique (a boss's), jewel (field bosses), gold (camps)} in percent.
static func world_perks(ranks: Dictionary) -> Dictionary:
	return {"gold": percent(ranks, &"wanderer_camp"), "unique": percent(ranks, &"wanderer_unique"),
		"jewel": percent(ranks, &"wanderer_boss_jewel")}


## A cart of goods raised by Caravan, whichever mode it came from.
static func cart(ranks: Dictionary, goods: Dictionary) -> Dictionary:
	return ChestRoller.scale_cart(goods, percent(ranks, &"wanderer_cart"))


## Bank slots the Kingdom Bank holds beyond its base (Deep vault).
static func bank_slots(ranks: Dictionary) -> int:
	return percent(ranks, &"artisan_vault")


## Tenths of a percent more XP for a character under the highest level (Eager pupil).
static func xp_tenths(ranks: Dictionary) -> int:
	return percent(ranks, &"delver_study") * 10


## Percent more weapon mastery earned (Drill master).
static func mastery_percent(ranks: Dictionary) -> int:
	return percent(ranks, &"warlord_drill")
