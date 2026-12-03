class_name WorldLoot
extends RefCounted
## `level` is the monsters' level everywhere here: it sets the gear's tier and the gold; the region's chest depths
## set the rarity and jewel odds (ChestConfig).
## What a camp's chest holds in the Open World (docs/design/goblin-lands.md, section 6): a share of a dungeon chest,
## so a camp is worth a short fight, not a floor. Gear from the same roller (a Fighter's camp two pieces), a
## jewel rolled from the dungeon's weights with Upgrade and Shuffle at double weight, and a share of the gold.
## The chests of an outing are added together and paid when the party leaves. Numbers Proposed.


static func camp_chest(region: WorldRegion, config: ChestConfig, pool: GearPool, level: int, archetype: StringName,
		seed_value: int, camp: int, fighter_camp: bool, stats: FighterStats = null, boss_camp := false, boss_id: StringName = &"", unique_misses := 0, hard := false, perks: Dictionary = {}) -> ChestLoot:
	var depth := region.boss_chest_depth if boss_camp else region.chest_depth
	if hard and not boss_camp:
		depth = mini(depth + region.hard_chest_depth_bonus, 4)
	var rolled := ChestRoller.roll(config, pool, depth, level, 0, archetype, seed_value, camp, false, stats)
	var loot := ChestLoot.new()
	var pieces := region.boss_chest_gear if boss_camp else (region.fighter_chest_gear if fighter_camp else region.chest_gear)
	if hard and not boss_camp:
		pieces += region.hard_chest_gear_bonus
	for i in mini(pieces, rolled.gear.size()):
		loot.gear.append(rolled.gear[i])
	var weights := ChestConfig.as_weights(config.jewel_row(depth))
	for kind in [ChestLoot.Jewel.UPGRADE, ChestLoot.Jewel.SHUFFLE]:
		weights[kind] = int(weights.get(kind, 0)) * region.jewel_boost_percent / 100
	var rng := DungeonRng.new(seed_value * 53 + camp * 7919 + 11)
	var jewel_count: int = region.boss_chest_jewels if boss_camp else region.chest_jewels
	for i in jewel_count:
		loot.jewels[rng.pick_weighted(weights)] += 1
	# Attribute finder (a field boss's chest): a chance of one more jewel per jewel, from its own seed.
	if boss_camp and int(perks.get("jewel", 0)) > 0:
		var extra := DungeonRng.new(seed_value * 59 + camp * 6007 + 17)
		for i in jewel_count:
			if extra.chance(int(perks.jewel)):
				loot.jewels[extra.pick_weighted(weights)] += 1
	loot.gold = config.gold_for(level, config.max_depth(), 0) * (region.boss_gold_percent if boss_camp else region.chest_gold_percent) / 100
	# Camp raider: a camp's chest (not a boss's) pays more gold.
	if not boss_camp:
		loot.gold = loot.gold * (100 + int(perks.get("gold", 0))) / 100
	# A field boss that has a unique rolls it (the Armory counts the kills without it, like a dungeon boss's).
	if boss_camp and boss_id != &"":
		ChestRoller._roll_unique(loot, config, boss_id, unique_misses, seed_value, camp, stats, false, 100 + int(perks.get("unique", 0)))
	return loot


## The god's chest: a full dungeon chest with a boss's gear rolls (so a Rare is guaranteed) and the jewels'
## Upgrade and Shuffle at double weight, the gold in full. A god that has a unique rolls it (`unique_misses` is the
## Armory's count of kills without it).
static func god_chest(region: WorldRegion, config: ChestConfig, pool: GearPool, level: int, archetype: StringName,
		seed_value: int, stats: FighterStats = null, unique_misses := 0, perks: Dictionary = {}) -> ChestLoot:
	var boss_id: StringName = region.god.unit if region.god != null else &""
	var loot := ChestRoller.roll(config, pool, region.god_chest_depth, level, 0, archetype, seed_value, 0, true, stats, 0, boss_id, unique_misses, [], {}, false, 0, false, {"unique": int(perks.get("unique", 0))})
	var weights := ChestConfig.as_weights(config.jewel_row(region.god_chest_depth))
	for kind in [ChestLoot.Jewel.UPGRADE, ChestLoot.Jewel.SHUFFLE]:
		weights[kind] = int(weights.get(kind, 0)) * region.jewel_boost_percent / 100
	var rng := DungeonRng.new(seed_value * 53 + 4099)
	for i in region.boss_chest_jewels:
		loot.jewels[rng.pick_weighted(weights)] += 1
	return loot


## A bounty's reward: its gold and one jewel (Upgrade and Shuffle at double weight).
static func bounty(region: WorldRegion, config: ChestConfig, level: int, gold: int, seed_value: int, index: int) -> ChestLoot:
	var loot := ChestLoot.new()
	var weights := ChestConfig.as_weights(config.jewel_row(region.chest_depth))
	for kind in [ChestLoot.Jewel.UPGRADE, ChestLoot.Jewel.SHUFFLE]:
		weights[kind] = int(weights.get(kind, 0)) * region.jewel_boost_percent / 100
	var rng := DungeonRng.new(seed_value * 71 + index * 977 + 3)
	loot.jewels[rng.pick_weighted(weights)] += 1
	loot.gold = gold
	return loot


## `b` added to `a`.
static func add(a: ChestLoot, b: ChestLoot) -> void:
	a.gear.append_array(b.gear)
	for i in a.jewels.size():
		a.jewels[i] += b.jewels[i]
	a.gold += b.gold
	for good in b.cart:
		a.cart[good] = int(a.cart.get(good, 0)) + int(b.cart[good])
