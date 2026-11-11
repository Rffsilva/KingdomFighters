extends SceneTree
## Headless tests for the end chest's rolls and the account chest
## (docs/design/loot-drops.md). Run with:
##   godot --headless --path . --script res://tests/test_chest.gd

# The checked-in config has no Armory limit; these tests check the limit mechanism.
var CONFIG: ChestConfig = _limited()
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const EASY := ChestConfig.Difficulty.EASY
const MEDIUM := ChestConfig.Difficulty.MEDIUM
const HARDCORE := ChestConfig.Difficulty.HARDCORE
const SAMPLES := 2000

var _failures: Array[String] = []


func _init() -> void:
	_test_baseline_numbers()
	_test_roll_counts_by_difficulty()
	_test_gold_lump()
	_test_gambler()
	_test_monsters_set_the_tier_and_depth_the_rarity()
	_test_rolls_are_deterministic()
	_test_slot_and_seed_change_the_roll()
	_test_tier_follows_the_dungeon_level()
	_test_tier_odds_match_the_table()
	_test_rarity_odds_and_hardcore_shift()
	_test_weapon_and_armor_split()
	_test_every_armor_slot_drops()
	_test_own_archetype_piece_is_guaranteed()
	_test_unknown_archetype_falls_back_to_anyone()
	_test_usable_gear_is_likelier()
	_test_usable_bias_is_deterministic_and_optional()
	_test_jewel_odds_by_level()
	_test_boss_room_bonus()
	_test_missing_tier_falls_back_to_the_nearest()
	_test_empty_pool_drops_no_gear()
	_test_account_chest_stores_and_stacks()
	_test_overflow_becomes_gold()
	_test_nearly_full_warning()
	if _failures.is_empty():
		print("test_chest: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## The monsters' level each depth is rolled with here: a band whose tier odds are close to what the depth once had.
const MONSTERS: Array[int] = [1, 8, 13, 30]


func _roll(level: int, difficulty := EASY, seed_value := 1, slot := 0, boss := false, archetype := &"barbarian") -> ChestLoot:
	return ChestRoller.roll(CONFIG, POOL, level, MONSTERS[clampi(level, 1, 4) - 1], difficulty, archetype, seed_value, slot, boss)


func _same(a: Array, b: Array) -> bool:
	return a.size() == b.size() and str(a) == str(b)


func _sum(a: Array) -> int:
	var total := 0
	for v in a:
		total += v
	return total


## A pool with two archetypes sharing the barbarian's gear, to tell whose a piece is.
func _two_archetype_pool() -> GearPool:
	var pool := GearPool.new()
	for id in [&"barbarian", &"wizard"]:
		var e := GearPoolEntry.new()
		e.archetype = id
		e.weapons = POOL.entries[0].weapons
		e.armor = POOL.entries[0].armor
		pool.entries.append(e)
	return pool


func _test_baseline_numbers() -> void:
	_check(CONFIG.gear_rolls == 3 and CONFIG.jewel_rolls == 2 , "3 gear, 2 jewel")
	_check(_same(CONFIG.tier_row(1), [75, 25, 0, 0]), "level 1 tier odds")
	_check(_same(CONFIG.tier_row(5), [75, 25, 0, 0]), "monsters of level 1 to 5 share a band")
	_check(_same(CONFIG.tier_row(6), [30, 55, 15, 0]), "level 6 opens the second band")
	_check(_same(CONFIG.tier_row(30), [0, 0, 35, 65]), "level 26 to 30 tier odds")
	_check(_same(CONFIG.tier_row(45), CONFIG.tier_row(30)), "monsters past the table use the last row")
	_check(CONFIG.tier_weights.size() == ChestConfig.TIERS * 6 and CONFIG.max_depth() == 4, "six bands of tiers, four depths")
	var unlimited: ChestConfig = load("res://data/loot/chest_config.tres")
	_check(unlimited.armory_capacity == 0, "the Armory has no limit")
	var endless := AccountChest.new()
	for i in 400:
		endless.pieces.append(LootItem.new())
	_check(endless.free_slots(unlimited) > 0 and not endless.is_nearly_full(unlimited) and unlimited.armory_has_room(endless.pieces.size()),
		"an unlimited Armory always has room")
	for e in POOL.entries:
		for w in e.weapons:
			_check(w.tier >= 1 and w.tier <= 4, "%s has a tier" % w.id)
		for a in e.armor:
			_check(a.tier >= 1 and a.tier <= 4, "%s has a tier" % a.id)


func _test_roll_counts_by_difficulty() -> void:
	var easy := _roll(1, EASY)
	var medium := _roll(1, MEDIUM)
	var hard := _roll(1, HARDCORE)
	_check(easy.gear.size() == 3 and _sum(easy.jewels) == 2, "Easy: 3 gear, 2 jewels")
	_check(medium.gear.size() == 4 and _sum(medium.jewels) == 3, "Medium: +1 gear, +1 jewel")
	_check(hard.gear.size() == 5 and _sum(hard.jewels) == 4, "Hardcore: +2 gear, +2 jewels")
	for level in [1, 2, 3, 4]:
		_check(_roll(level).gear.size() == 3, "level %d still rolls 3 gear" % level)


func _test_gold_lump() -> void:
	# 100 a monster level, times the depth's share (25, 50, 75, 100 percent), times the difficulty.
	_check(CONFIG.gold_for(30, 4, EASY) == 3000 and CONFIG.gold_for(30, 2, EASY) == 1500, "the depth sets the lump's share")
	_check(CONFIG.gold_for(10, 4, EASY) == 1000 and CONFIG.gold_for(1, 4, EASY) == 100, "the monsters' level sets its size")
	_check(_roll(1).gold == 25, "depth 1 among level 1 monsters: 25")
	_check(_roll(3).gold == 975, "depth 3 among level 13 monsters: 975")
	_check(_roll(2, MEDIUM).gold == 600, "Medium gold x1.5")
	_check(_roll(4, HARDCORE).gold == 6000, "Hardcore gold x2")


func _test_rolls_are_deterministic() -> void:
	for seed_value in 20:
		var a := _roll(3, MEDIUM, seed_value, 1)
		var b := _roll(3, MEDIUM, seed_value, 1)
		var same := _same(a.jewels, b.jewels) and a.gold == b.gold and a.gear.size() == b.gear.size()
		for i in a.gear.size():
			same = same and a.gear[i].item == b.gear[i].item and a.gear[i].rarity == b.gear[i].rarity
		_check(same, "seed %d rolls the same twice" % seed_value)


func _test_slot_and_seed_change_the_roll() -> void:
	var different_slots := 0
	var different_seeds := 0
	for seed_value in 50:
		var a := _roll(4, EASY, seed_value, 0)
		var b := _roll(4, EASY, seed_value, 1)
		var c := _roll(4, EASY, seed_value + 1, 0)
		different_slots += 0 if _signature(a) == _signature(b) else 1
		different_seeds += 0 if _signature(a) == _signature(c) else 1
	_check(different_slots > 40, "players in one dungeon roll different chests (%d of 50)" % different_slots)
	_check(different_seeds > 40, "another seed rolls another chest (%d of 50)" % different_seeds)


func _signature(loot: ChestLoot) -> String:
	var parts: Array[String] = []
	for g in loot.gear:
		parts.append("%s:%d" % [g.item.id, g.rarity])
	return ",".join(parts) + str(loot.jewels)


func _test_tier_follows_the_dungeon_level() -> void:
	for seed_value in 300:
		for g in _roll(1, EASY, seed_value).gear:
			_check(g.tier() <= 2, "level 1 never drops tier 3 or 4 (%s)" % g.item.id)
		for g in _roll(2, EASY, seed_value).gear:
			_check(g.tier() <= 3, "level 2 never drops tier 4")
		for g in _roll(4, EASY, seed_value).gear:
			_check(g.tier() >= 2, "level 4 never drops tier 1")


## One loot level for every mode (2026-11-11): the monsters' level alone sets the tier, the depth alone the rarity.
func _test_monsters_set_the_tier_and_depth_the_rarity() -> void:
	for seed_value in 200:
		for depth in [1, 4]:
			for g in ChestRoller.roll(CONFIG, POOL, depth, 3, EASY, &"barbarian", seed_value, 0).gear:
				_check(g.tier() <= 2, "level 3 monsters never drop tier 3 or 4, at any depth (depth %d)" % depth)
			for g in ChestRoller.roll(CONFIG, POOL, depth, 28, EASY, &"barbarian", seed_value, 0).gear:
				_check(g.tier() >= 3, "level 28 monsters drop only tier 3 and 4, at any depth (depth %d)" % depth)
	var rare := [0, 0]
	var total := [0, 0]
	for seed_value in SAMPLES:
		for k in 2:
			for g in ChestRoller.roll(CONFIG, POOL, 4, [3, 28][k], EASY, &"barbarian", seed_value, 0).gear:
				total[k] += 1
				rare[k] += 1 if g.rarity == 2 else 0
	_check(absi(rare[0] * 100 / total[0] - rare[1] * 100 / total[1]) <= 4, "the monsters' level leaves the rarity alone")


## The Gambler (2026-11-11): gold for a piece of your own archetype in the slot you pick.
func _test_gambler() -> void:
	_check(CONFIG.gamble_price(1) == 100 and CONFIG.gamble_price(30) == 3000, "a gamble costs 100 gold a level")
	var G := ChestRoller.Gamble
	for seed_value in 120:
		for slot in [G.MAIN_HAND, G.OFF_HAND, G.HELM, G.GLOVES, G.CHEST, G.PANTS]:
			var low := ChestRoller.gamble(CONFIG, POOL, &"barbarian", slot, 3, seed_value)
			var high := ChestRoller.gamble(CONFIG, POOL, &"barbarian", slot, 28, seed_value)
			_check(low != null and high != null, "every slot pays a piece (slot %d)" % slot)
			if low == null or high == null:
				continue
			_check(low.archetype == &"barbarian" and low.tier() <= 2 and high.tier() >= 3, "your archetype's, in your level's tiers")
			if slot <= G.OFF_HAND:
				_check(low.item is WeaponData and low.item.is_off_hand() == (slot == G.OFF_HAND), "a main hand or an off hand as asked")
			else:
				_check(low.item is ArmorData and low.item.slot == slot - G.HELM, "the armor slot asked for")
	var a := ChestRoller.gamble(CONFIG, POOL, &"wizard", G.HELM, 12, 5)
	var b := ChestRoller.gamble(CONFIG, POOL, &"wizard", G.HELM, 12, 5)
	_check(a.item == b.item and a.rarity == b.rarity and a.gems == b.gems, "the same seed pays the same piece")
	_check(ChestRoller.gamble(CONFIG, POOL, &"nobody", G.HELM, 12, 5) == null, "an unknown archetype gets nothing")
	for entry in POOL.entries:
		for slot in 6:
			_check(ChestRoller.gamble(CONFIG, POOL, entry.archetype, slot, 15, 2) != null, "%s gets a piece in slot %d" % [entry.archetype, slot])
	var hybrid := ChestRoller.gamble(CONFIG, POOL, &"crusader", G.OFF_HAND, 15, 2)
	_check(hybrid != null and hybrid.item.is_off_hand(), "a hybrid's off hand comes from the other archetypes'")


func _tier_share(level: int, tier: int) -> int:
	var hits := 0
	var total := 0
	for seed_value in SAMPLES:
		for g in _roll(level, EASY, seed_value).gear:
			total += 1
			hits += 1 if g.tier() == tier else 0
	return hits * 100 / total


func _test_tier_odds_match_the_table() -> void:
	for pair in [[1, 1, 75], [2, 2, 55], [3, 3, 45], [4, 4, 65]]:
		var share := _tier_share(pair[0], pair[1])
		_check(absi(share - pair[2]) <= 4, "level %d tier %d near %d%% (got %d)" % [pair[0], pair[1], pair[2], share])


func _rarity_share(level: int, difficulty: int, rarity: int) -> int:
	var hits := 0
	var total := 0
	for seed_value in SAMPLES:
		for g in _roll(level, difficulty, seed_value).gear:
			total += 1
			hits += 1 if g.rarity == rarity else 0
	return hits * 100 / total


func _test_rarity_odds_and_hardcore_shift() -> void:
	var rare := _rarity_share(4, EASY, 2)
	_check(absi(rare - 23) <= 4, "level 4 Rare near 23%% (got %d)" % rare)
	_check(_same(CONFIG.rarity_row(4, HARDCORE), [25, 42, 33]), "Hardcore moves 10 weight from Normal to Rare")
	_check(_same(CONFIG.rarity_row(4, MEDIUM), CONFIG.rarity_row(4, EASY)), "Medium doesn't move rarity")
	var hard := _rarity_share(1, HARDCORE, 2)
	var easy := _rarity_share(1, EASY, 2)
	_check(hard > easy + 5, "Hardcore finds more Rares (%d vs %d)" % [hard, easy])


func _test_weapon_and_armor_split() -> void:
	var weapons := 0
	var total := 0
	for seed_value in SAMPLES:
		for g in _roll(3, EASY, seed_value).gear:
			total += 1
			weapons += 1 if g.item is WeaponData else 0
	var share := weapons * 100 / total
	_check(absi(share - 40) <= 4, "weapons near 40%% (got %d)" % share)


func _test_every_armor_slot_drops() -> void:
	var seen := {}
	for seed_value in 200:
		for g in _roll(3, EASY, seed_value).gear:
			if g.item is ArmorData:
				seen[g.item.slot] = true
	_check(seen.size() == 4, "helm, gloves, chest and pants all drop")


func _test_own_archetype_piece_is_guaranteed() -> void:
	var pool := _two_archetype_pool()
	var own_shares := 0
	var total := 0
	for seed_value in SAMPLES:
		var loot := ChestRoller.roll(CONFIG, pool, 2, 8, EASY, &"wizard", seed_value, 0)
		var own := 0
		for g in loot.gear:
			total += 1
			own += 1 if g.archetype == &"wizard" else 0
		own_shares += own
		_check(own >= 1, "seed %d: at least one own piece" % seed_value)
	# 60% own + 40% of the 2 archetypes' draw = 80% before the guarantee.
	var share := own_shares * 100 / total
	_check(share >= 78 and share <= 88, "own archetype share (got %d)" % share)


func _test_unknown_archetype_falls_back_to_anyone() -> void:
	var loot := _roll(2, EASY, 5, 0, false, &"nobody")
	_check(loot.gear.size() == 3, "an archetype with no gear still gets 3 pieces")
	var have := POOL.entries.map(func(e): return e.archetype)
	for g in loot.gear:
		_check(g.archetype in have, "from the archetypes that have gear")


func _fresh(strength: int) -> FighterStats:
	var s := FighterStats.new()
	s.strength = strength
	return s


## Share of level 3 chest pieces (tier 1 to 3 all drop) in each usability class.
func _usable_shares(stats: FighterStats, config: ChestConfig) -> Dictionary:
	var now := 0
	var total := 0
	for seed_value in SAMPLES:
		var loot := ChestRoller.roll(config, POOL, 3, 13, EASY, &"barbarian", seed_value, 0, false, stats)
		for piece in loot.gear:
			total += 1
			if ChestRoller.missing_points(piece.item, stats) == 0:
				now += 1
	return {"now": now, "total": total}


func _test_usable_gear_is_likelier() -> void:
	var biased := _usable_shares(_fresh(6), CONFIG)
	var flat_config: ChestConfig = CONFIG.duplicate()
	flat_config.usable_now_percent = 100
	flat_config.usable_soon_percent = 100
	var flat := _usable_shares(_fresh(6), flat_config)
	_check(biased.now * flat.total > flat.now * biased.total, "usable pieces drop more often with the bias on")
	# A character that meets tier 1 only gets tier 1 pieces more often than a Str 90 one gets them.
	var strong := _usable_shares(_fresh(90), CONFIG)
	_check(float(strong.now) / strong.total > float(biased.now) / biased.total, "a stronger character can use more of the chest")
	_check(CONFIG.usable_percent(0) == 300 and CONFIG.usable_percent(15) == 150 and CONFIG.usable_percent(16) == 100,
		"usable_percent: now, soon, far")
	var sword := POOL.entries[0].weapons[0]
	var short: int = ChestRoller.missing_points(sword, _fresh(0))
	_check(short == maxi(sword.required_stats().size(), 0) * sword.requirement or sword.requirement == 0, "missing points add the stats it needs")


func _test_usable_bias_is_deterministic_and_optional() -> void:
	var a := ChestRoller.roll(CONFIG, POOL, 3, 13, EASY, &"barbarian", 9, 1, false, _fresh(30))
	var b := ChestRoller.roll(CONFIG, POOL, 3, 13, EASY, &"barbarian", 9, 1, false, _fresh(30))
	_check(_same(a.gear.map(func(g): return g.item.id), b.gear.map(func(g): return g.item.id)), "same seed and stats, same chest")
	var c := ChestRoller.roll(CONFIG, POOL, 3, 13, EASY, &"barbarian", 9, 1)
	_check(c.gear.size() == a.gear.size(), "no stats still rolls the same number of pieces")


func _test_jewel_odds_by_level() -> void:
	for seed_value in 200:
		_check(_roll(1, EASY, seed_value).jewels[ChestLoot.Jewel.CHAOS] == 0, "no Chaos at level 1")
		_check(_roll(2, EASY, seed_value).jewels[ChestLoot.Jewel.CHAOS] == 0, "no Chaos at level 2")
	var chaos3 := 0
	var chaos4 := 0
	for seed_value in SAMPLES:
		chaos3 += _roll(3, EASY, seed_value).jewels[ChestLoot.Jewel.CHAOS]
		chaos4 += _roll(4, EASY, seed_value).jewels[ChestLoot.Jewel.CHAOS]
	# Two jewel rolls a chest: 10% and 20% of 2 are 0.2 and 0.4 a chest.
	_check(absi(chaos3 * 100 / SAMPLES - 20) <= 5, "level 3 Chaos about 0.2 a chest (got %d)" % (chaos3 * 100 / SAMPLES))
	_check(absi(chaos4 * 100 / SAMPLES - 40) <= 6, "level 4 Chaos about 0.4 a chest (got %d)" % (chaos4 * 100 / SAMPLES))


func _test_boss_room_bonus() -> void:
	for seed_value in 100:
		var plain := _roll(4, EASY, seed_value)
		var boss := _roll(4, EASY, seed_value, 0, true)
		_check(boss.gear.size() == plain.gear.size() + 2, "the boss room adds 2 gear rolls")
		_check(_sum(boss.jewels) == _sum(plain.jewels) + 1, "and 1 jewel roll")
		for i in range(plain.gear.size(), boss.gear.size()):
			_check(boss.gear[i].rarity >= 1, "the bonus gear is at least Uncommon")


func _test_missing_tier_falls_back_to_the_nearest() -> void:
	var e := GearPoolEntry.new()
	e.archetype = &"barbarian"
	for w in POOL.entries[0].weapons:
		if w.tier in [1, 2]:
			e.weapons.append(w)
	for a in POOL.entries[0].armor:
		if a.tier in [1, 2]:
			e.armor.append(a)
	var pool := GearPool.new()
	pool.entries.append(e)
	for seed_value in 100:
		for g in ChestRoller.roll(CONFIG, pool, 4, 30, EASY, &"barbarian", seed_value, 0).gear:
			_check(g.tier() == 2, "a level 4 chest with only tiers 1 and 2 gives the nearest, tier 2")


func _test_empty_pool_drops_no_gear() -> void:
	var loot := ChestRoller.roll(CONFIG, GearPool.new(), 3, 13, EASY, &"barbarian", 1, 0)
	_check(loot.gear.is_empty() and _sum(loot.jewels) == 2 and loot.gold == 975, "no pool, no gear; the rest still drops")


func _test_account_chest_stores_and_stacks() -> void:
	var chest := AccountChest.new()
	var loot := _roll(3)
	var result := chest.receive(loot, CONFIG)
	_check(chest.pieces.size() == 3 and result["stored"].size() == 3 and result["sold"].is_empty(), "3 pieces stored")
	_check(_same(chest.jewels, loot.jewels), "jewels go in the pouch")
	_check(chest.gold == 975 and result["gold"] == 975, "the lump is the wallet's")
	chest.receive(loot, CONFIG)
	_check(chest.jewels[0] == loot.jewels[0] * 2 and chest.gold == 1950, "jewels and gold stack")


func _test_overflow_becomes_gold() -> void:
	var chest := AccountChest.new()
	for i in CONFIG.armory_capacity - 1:
		chest.pieces.append(LootItem.new(POOL.entries[0].weapons[0], 0, &"barbarian"))
	var loot := ChestLoot.new()
	var tier4: WeaponData = POOL.entries[0].weapons.filter(func(w): return w.tier == 4)[0]
	loot.gear.append(LootItem.new(tier4, 0, &"barbarian"))
	loot.gear.append(LootItem.new(tier4, 2, &"barbarian"))
	loot.gold = 100
	var result := chest.receive(loot, CONFIG)
	_check(chest.pieces.size() == CONFIG.armory_capacity and result["stored"].size() == 1 and result["sold"].size() == 1, "one fits, one is sold")
	_check(result["gold"] == 100 + 25 * 4 * 4, "a tier 4 Rare is sold for 400")
	_check(CONFIG.sale_value(1, 0) == 25 and CONFIG.sale_value(2, 1) == 100 and CONFIG.sale_value(3, 2) == 300, "25 x tier x rarity")
	var again := chest.receive(loot, CONFIG)
	_check(again["stored"].is_empty() and again["sold"].size() == 2, "a full chest sells everything")
	_check(_same(chest.jewels, [0, 0, 0, 0, 0]), "jewels never overflow")


func _test_nearly_full_warning() -> void:
	var chest := AccountChest.new()
	_check(not chest.is_nearly_full(CONFIG), "an empty chest doesn't warn")
	for i in CONFIG.armory_capacity - 2:
		chest.pieces.append(LootItem.new(POOL.entries[0].weapons[0], 0, &"barbarian"))
	_check(chest.free_slots(CONFIG) == 2 and chest.is_nearly_full(CONFIG), "fewer than 3 free warns")


static func _limited() -> ChestConfig:
	var c: ChestConfig = (load("res://data/loot/chest_config.tres") as ChestConfig).duplicate()
	c.armory_capacity = 150
	return c
