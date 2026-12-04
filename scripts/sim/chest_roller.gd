class_name ChestRoller
extends RefCounted
## Rolls a player's end chest (docs/design/loot-drops.md). Each chest rolls
## alone, from the dungeon seed and the player's slot, with DungeonRng (integer
## math), so every machine agrees and teammates change nothing. The monsters'
## level sets the gear's tier and the chest's depth (`level`, 1 to 4) the rarity,
## the jewels and the gold's share, the same in every kind of run; never the
## character's level. The piece itself leans
## toward what the character can use now or soon (`stats`, like SkillOffers
## does for Skills): its tier weight times ChestConfig.usable_percent.


const DEEP: DeepConfig = preload("res://data/dungeons/deep_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")


## `archetype` is the player's archetype id; `slot` the player's slot (0 to 3). `perks` are the passive tree's pay
## (PassiveEffects.dungeon_perks and the like, in percent): "rare" (the Rare weight), "jewel" (a chance of one more
## jewel per jewel roll), "gold", "cart" and "unique". They change the odds table or the sums and use their own seeded
## roll, so every other roll of the chest is the same with or without them. `bonus` is a mode's own pay on top
## (SurvivorConfig.chest_bonus, BattleConfig.chest_bonus): "gear_rolls", "jewel_rolls" and "gold_percent" (100 when absent).
static func roll(config: ChestConfig, pool: GearPool, level: int, monster_level: int, archetype: StringName,
		dungeon_seed: int, slot: int, boss_room_cleared := false, stats: FighterStats = null,
		fighters_beaten := 0, boss_id: StringName = &"", unique_misses := 0, boss_kills: Array = [], misses_by: Dictionary = {},
		survivors_uniques := false, deep_depth := 0, deep_first_clear := false, perks: Dictionary = {}, bonus: Dictionary = {}) -> ChestLoot:
	var rng := DungeonRng.new(dungeon_seed * 31 + slot * 7919 + 101)
	var loot := ChestLoot.new()
	var tiers := ChestConfig.as_weights(config.tier_row(monster_level))
	var rarities := lean_rare(ChestConfig.as_weights(config.rarity_row(level)), int(perks.get("rare", 0)))
	var base_rolls: int = config.gear_rolls + int(bonus.get("gear_rolls", 0))
	var own := 0
	for i in base_rolls:
		var force_own := config.guaranteed_own_pieces - own >= base_rolls - i
		var piece := _roll_piece(rng, config, pool, tiers, rarities, archetype, force_own, stats)
		if piece:
			loot.gear.append(piece)
			if piece.archetype == archetype:
				own += 1
	if boss_room_cleared:
		for i in config.boss_gear_rolls:
			var piece := _roll_piece(rng, config, pool, tiers, rarities, archetype, false, stats, config.boss_min_rarity)
			if piece:
				loot.gear.append(piece)
	var fighters := clampi(fighters_beaten + DEEP.fighters_beaten(deep_depth), 0, config.fighter_rolls_max)
	for i in config.fighter_gear_rolls * fighters:
		var piece := _roll_piece(rng, config, pool, tiers, rarities, archetype, false, stats)
		if piece:
			loot.gear.append(piece)
	var jewel_rolls: int = config.jewel_rolls + int(bonus.get("jewel_rolls", 0))
	if boss_room_cleared:
		jewel_rolls += config.boss_jewel_rolls
	jewel_rolls += config.fighter_jewel_rolls * fighters
	# The Deep (docs/design/the-deep.md): some Depths roll extra jewels.
	jewel_rolls += DEEP.jewel_rolls(deep_depth)
	jewel_rolls += DEEP.curse_jewel_rolls * DEEP.curse_count(deep_depth)
	var jewels := ChestConfig.as_weights(config.jewel_row(level))
	for i in jewel_rolls:
		loot.jewels[rng.pick_weighted(jewels)] += 1
	# Jewel hunter: each jewel roll has the perk's chance of one more jewel, from its own seed.
	if int(perks.get("jewel", 0)) > 0:
		var extra := DungeonRng.new(dungeon_seed * 43 + slot * 6151 + 13)
		for i in jewel_rolls:
			if extra.chance(int(perks.jewel)):
				loot.jewels[extra.pick_weighted(jewels)] += 1
	# A character's first clear of a Depth pays its jewel on top (not rolled).
	if deep_first_clear and DEEP.first_clear_pays(deep_depth):
		loot.jewels[DEEP.first_clear_jewel] += DEEP.first_clear_jewels
	# Gear cuts: every class armor piece rolls its cut from a seed of its own, so the rest of the chest is the same.
	var cut_rng := DungeonRng.new(dungeon_seed * 53 + slot * 3571 + 5)
	var lean_rng := DungeonRng.new(dungeon_seed * 59 + slot * 2713 + 11)
	for piece in loot.gear:
		piece.cut = roll_cut(cut_rng, config, piece.item, stats)
		# The attributes lean toward the cut the piece came out with: a recut piece rolls them again.
		if piece.cut != &"" and piece.cut != piece.item.cut:
			piece.attributes = _roll_attributes(lean_rng, config, piece.item, piece.rarity, stats, piece.cut)
	loot.gold = config.gold_for(monster_level, level, int(bonus.get("gold_percent", 100)))
	if deep_depth > 0:
		loot.gold = loot.gold * DEEP.gold_percent(deep_depth) / 100
	loot.gold = loot.gold * (100 + int(perks.get("gold", 0))) / 100
	loot.depth = clampi(level, 1, 4)
	loot.cart = scale_cart(CASTLE.cart_for(monster_level, level), int(perks.get("cart", 0)))
	if boss_room_cleared and boss_id != &"":
		_roll_unique(loot, config, boss_id, unique_misses, dungeon_seed, slot, stats, false, DEEP.unique_percent(deep_depth) * (100 + int(perks.get("unique", 0))) / 100)
	# A Survivors run: each act boss that fell rolls its own unique, at a lower chance.
	var by_name := {}
	for k in misses_by:
		by_name[str(k)] = int(misses_by[k])
	for b in boss_kills:
		var id := StringName(str(b))
		if id == &"" or loot.unique_rolls.has(id):
			continue
		_roll_unique(loot, config, id, int(by_name.get(str(id), 0)), dungeon_seed, slot, stats, survivors_uniques)
	return loot


## `weights` (Normal, Uncommon, Rare) with the Rare weight raised by `percent` (the others keep their share: all are
## scaled by 100 first so a small weight loses nothing).
static func lean_rare(weights: Dictionary, percent: int) -> Dictionary:
	if percent <= 0:
		return weights
	var out := {}
	for k in weights:
		out[k] = int(weights[k]) * (100 + (percent if int(k) >= ArmorData.Rarity.RARE else 0))
	return out


## A cart of goods raised by `percent`.
static func scale_cart(cart: Dictionary, percent: int) -> Dictionary:
	if percent <= 0:
		return cart
	var out := {}
	for good in cart:
		out[good] = int(cart[good]) * (100 + percent) / 100
	return out


## The boss's unique (docs/design/boss-uniques.md), if it has one and the roll lands: the chance
## grows with each kill without it. A separate seed, so the rest of the chest is the same with or
## without uniques.
static func _roll_unique(loot: ChestLoot, config: ChestConfig, boss_id: StringName, misses: int,
		dungeon_seed: int, slot: int, stats: FighterStats, act_boss := false, chance_scale_percent := 100) -> void:
	var u := Uniques.TABLE.of_boss(boss_id)
	if u == null:
		return
	var rng := DungeonRng.new(dungeon_seed * 17 + slot * 104729 + 7 + (str(boss_id).hash() & 0xFFFF if act_boss else 0))
	if not act_boss:
		loot.unique_boss = boss_id
	loot.unique_rolls[boss_id] = false
	var percent := Uniques.TABLE.survivors_chance_percent(misses) if act_boss else Uniques.TABLE.chance_percent(misses)
	percent = mini(percent * chance_scale_percent / 100, 100)
	if not rng.chance(percent):
		return
	loot.unique_rolls[boss_id] = true
	var piece := LootItem.new(u.piece, 3, u.archetype)
	piece.attributes = _roll_attributes(rng, config, u.piece, 3, stats, &"", u.archetype)
	loot.gear.append(piece)
	if not act_boss:
		loot.unique_dropped = true


## The cut lines a roll leans toward (GearCuts lines): an armor piece's own cut's two lines, a weapon's the lines of
## the cut `stats` wears most (the class default when it wears none; `archetype` is the weapon's class). A piece of a
## cut-less class, or a weapon with no `archetype`, leans toward nothing.
static func lean_lines(item: Resource, cut: StringName, archetype: StringName, stats: FighterStats) -> Array[StringName]:
	var c: CutData = null
	if item is ArmorData:
		c = GearCuts.TABLE.of(cut if cut != &"" else item.cut)
	elif archetype != &"":
		c = favored_cut(archetype, stats)
	var out: Array[StringName] = []
	if c != null:
		out.append(c.main_line)
		if c.small_line != c.main_line:
			out.append(c.small_line)
	return out


## The cut of class `archetype` that `stats` wears most, or the class's default one when it wears none.
static func favored_cut(archetype: StringName, stats: FighterStats) -> CutData:
	var favored := GearCuts.TABLE.default_of(archetype)
	if stats == null:
		return favored
	var most := 0
	var worn := stats.armor()
	for c in GearCuts.TABLE.of_archetype(archetype):
		var n := GearCuts.count(worn, c.id)
		if n > most:
			most = n
			favored = c
	return favored


## How likely an attribute kind is among the kinds of its face: 100, or the lean percent for a kind that matches one of
## `lines` (its `lean_lines`).
static func _attribute_weight(config: ChestConfig, attribute: AttributeData, lines: Array[StringName]) -> int:
	for line in attribute.lean_lines:
		if lines.has(line):
			return config.attribute_lean_percent
	return 100


## The attributes (codes) a piece of `item` rolls for `rarity`: one per
## attribute it has (Normal 0, Uncommon 1, Rare 2), each a different kind of the
## piece's face, then a size, from the dungeon seed like everything in the chest.
static func _roll_attributes(rng: DungeonRng, config: ChestConfig, item: Resource, rarity: int,
		stats: FighterStats, cut: StringName = &"", archetype: StringName = &"") -> Array[int]:
	var out: Array[int] = []
	var table: AttributeTable = config.attribute_table
	if table == null:
		return out
	var face := AttributeData.Face.WEAPON if item is WeaponData else AttributeData.Face.ARMOR
	var kinds := table.kinds_of_face(face)
	var sizes := ChestConfig.as_weights(config.attribute_weights)
	var lines := lean_lines(item, cut, archetype, stats)
	for n in table.slots(rarity):
		if kinds.is_empty():
			break
		var weights := {}
		for k in kinds.size():
			weights[k] = _attribute_weight(config, table.attributes[kinds[k]], lines)
		var pick: int = rng.pick_weighted(weights)
		var size: int = rng.pick_weighted(sizes)
		out.append(table.code(kinds[pick], size))
		kinds.remove_at(pick)
	return out


static func _roll_piece(rng: DungeonRng, config: ChestConfig, pool: GearPool, tiers: Dictionary,
		rarities: Dictionary, archetype: StringName, force_own: bool, stats: FighterStats, min_rarity := 0) -> LootItem:
	if pool.entries.is_empty():
		return null
	var weapon := rng.chance(config.weapon_percent)
	var slot := rng.range_int(0, 3)
	var own := force_own or rng.chance(config.own_archetype_percent)
	var entry: GearPoolEntry = pool.entry_of(archetype) if own else null
	if entry == null:
		entry = rng.pick(pool.entries)
	var item := _pick_usable(rng, config, entry, weapon, -1 if weapon else slot, tiers, stats)
	if item == null:
		item = _pick_usable(rng, config, entry, not weapon, -1 if not weapon else slot, tiers, stats)
	var rarity: int = rng.pick_weighted(rarities)
	if item == null:
		return null
	rarity = maxi(rarity, min_rarity)
	var piece := LootItem.new(item, rarity, entry.archetype)
	piece.attributes = _roll_attributes(rng, config, item, rarity, stats, &"", entry.archetype)
	return piece


## The cut a dropped `item` rolls (docs/content/gear-cuts-spec.md): one of its class's cuts, the one `stats` wears most
## (the class's default when it wears none of them) at `ChestConfig.cut_lean_percent` against 100 for the others.
## `&""` for a weapon, a piece with no cut or a boss unique (its cut is data).
static func roll_cut(rng: DungeonRng, config: ChestConfig, item: Resource, stats: FighterStats) -> StringName:
	if not item is ArmorData or item.unique_id != &"":
		return &""
	var own := GearCuts.cut_of(item)
	if own == null:
		return &""
	var options := GearCuts.TABLE.of_archetype(own.archetype)
	var favored := favored_cut(own.archetype, stats)
	var weights := {}
	for k in options.size():
		weights[k] = config.cut_lean_percent if options[k] == favored else 100
	return options[rng.pick_weighted(weights)].id


## The slots the Gambler sells (docs/design/loot-drops.md, the Gambler).
enum Gamble { MAIN_HAND, HELM, GLOVES, CHEST, PANTS }


## The Gambler's piece: one of `archetype`'s own in `slot` (a Gamble value), its tier by `level` (the character's)
## as a chest's follows its monsters, its rarity at the Gambler's depth, leaning to what `stats` can use. Null when
## the archetype has nothing for the slot. `seed_value` decides it all.
static func gamble(config: ChestConfig, pool: GearPool, archetype: StringName, slot: int, level: int, seed_value: int,
		stats: FighterStats = null, rare_percent := 0) -> LootItem:
	var entry := pool.entry_of(archetype)
	if entry == null:
		return null
	var rng := DungeonRng.new(seed_value * 61 + slot * 7919 + 29)
	var list: Array = []
	if slot == Gamble.MAIN_HAND:
		for w in entry.weapons:
			list.append(w)
	else:
		list = entry.candidates(false, slot - Gamble.HELM)
	var tiers := ChestConfig.as_weights(config.tier_row(level))
	var item := _pick_from(rng, config, list, tiers, stats)
	if item == null and not list.is_empty():
		# No piece of a tier this level rolls: the lowest tier the slot has.
		list.sort_custom(func(a, b): return a.tier < b.tier)
		item = list[0]
	if item == null:
		return null
	var rarity: int = rng.pick_weighted(lean_rare(ChestConfig.as_weights(config.rarity_row(config.gamble_depth)), rare_percent))
	var piece := LootItem.new(item, rarity, archetype)
	piece.cut = roll_cut(DungeonRng.new(seed_value * 53 + slot * 3571 + 5), config, item, stats)
	piece.attributes = _roll_attributes(rng, config, item, rarity, stats, piece.cut, archetype)
	return piece


## The stat points `stats` is short of what `item` requires, added up (0 when
## it needs nothing or `stats` is null).
static func missing_points(item: Resource, stats: FighterStats) -> int:
	if stats == null:
		return 0
	var missing := 0
	for key in item.required_stats():
		missing += maxi(0, item.requirement - int(stats.get(key)))
	return missing


## One piece of `entry`'s weapons or armor (`slot` limits armor, -1 = any),
## drawn by its tier's weight in `tiers` times how usable it is for `stats`.
## Null when the entry has none, or none of a tier the level can drop.
static func _pick_usable(rng: DungeonRng, config: ChestConfig, entry: GearPoolEntry, weapon: bool, slot: int,
		tiers: Dictionary, stats: FighterStats) -> Resource:
	return _pick_from(rng, config, entry.candidates(weapon, slot), tiers, stats)


## One of `list` by its tier's weight in `tiers` times how usable it is for `stats` (null when none can drop).
static func _pick_from(rng: DungeonRng, config: ChestConfig, list: Array, tiers: Dictionary, stats: FighterStats) -> Resource:
	var weights := {}
	for i in list.size():
		var item: Resource = list[i]
		var w: int = int(tiers.get(clampi(item.tier, 1, ChestConfig.TIERS) - 1, 0))
		weights[i] = w * config.usable_percent(missing_points(item, stats)) if stats else w
	var total := 0
	for k in weights:
		total += weights[k]
	if total <= 0:
		return null
	return list[rng.pick_weighted(weights)]
