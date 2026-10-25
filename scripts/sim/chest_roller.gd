class_name ChestRoller
extends RefCounted
## Rolls a player's end chest (docs/design/loot-drops.md). Each chest rolls
## alone, from the dungeon seed and the player's slot, with DungeonRng (integer
## math), so every machine agrees and teammates change nothing. Only the dungeon
## level moves the odds, never the character's level.


## `archetype` is the player's archetype id; `slot` the player's slot (0 to 3).
static func roll(config: ChestConfig, pool: GearPool, level: int, difficulty: int, archetype: StringName,
		dungeon_seed: int, slot: int, boss_room_cleared := false) -> ChestLoot:
	var rng := DungeonRng.new(dungeon_seed * 31 + slot * 7919 + 101)
	var loot := ChestLoot.new()
	var tiers := ChestConfig.as_weights(config.tier_row(level))
	var rarities := ChestConfig.as_weights(config.rarity_row(level, difficulty))
	var base_rolls: int = config.gear_rolls + config.extra_gear_rolls[difficulty]
	var own := 0
	for i in base_rolls:
		var force_own := config.guaranteed_own_pieces - own >= base_rolls - i
		var piece := _roll_piece(rng, config, pool, tiers, rarities, archetype, force_own)
		if piece:
			loot.gear.append(piece)
			if piece.archetype == archetype:
				own += 1
	if boss_room_cleared:
		for i in config.boss_gear_rolls:
			var piece := _roll_piece(rng, config, pool, tiers, rarities, archetype, false)
			if piece:
				piece.rarity = maxi(piece.rarity, config.boss_min_rarity)
				loot.gear.append(piece)
	var jewel_rolls: int = config.jewel_rolls + config.extra_jewel_rolls[difficulty]
	if boss_room_cleared:
		jewel_rolls += config.boss_jewel_rolls
	var jewels := ChestConfig.as_weights(config.jewel_row(level))
	for i in jewel_rolls:
		loot.jewels[rng.pick_weighted(jewels)] += 1
	var gems := ChestConfig.as_weights(config.gem_weights)
	var table: GemTable = config.gem_table
	if table:
		loot.gems.resize(table.code_count())
		loot.gems.fill(0)
	for i in config.gem_rolls:
		var size: int = rng.pick_weighted(gems)
		if table == null:
			continue
		# The face first (weapon or armor), then one of its kinds.
		var face := GemData.Face.WEAPON if rng.chance(table.weapon_gem_percent) else GemData.Face.ARMOR
		var kinds := table.kinds_of_face(face)
		if kinds.is_empty():
			continue
		loot.gems[table.code(kinds[rng.range_int(0, kinds.size() - 1)], size)] += 1
	loot.gold = config.gold_for(level, difficulty)
	return loot


static func _roll_piece(rng: DungeonRng, config: ChestConfig, pool: GearPool, tiers: Dictionary,
		rarities: Dictionary, archetype: StringName, force_own: bool) -> LootItem:
	if pool.entries.is_empty():
		return null
	var tier: int = rng.pick_weighted(tiers) + 1
	var weapon := rng.chance(config.weapon_percent)
	var slot := rng.range_int(0, 3)
	var own := force_own or rng.chance(config.own_archetype_percent)
	var entry: GearPoolEntry = pool.entry_of(archetype) if own else null
	if entry == null:
		entry = rng.pick(pool.entries)
	var item := entry.pick(rng, weapon, tier, -1 if weapon else slot)
	if item == null:
		item = entry.pick(rng, not weapon, tier, -1 if not weapon else slot)
	var rarity: int = rng.pick_weighted(rarities)
	if item == null:
		return null
	return LootItem.new(item, rarity, entry.archetype)
