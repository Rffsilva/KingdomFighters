extends SceneTree
## Headless tests for the gems (docs/design/equipment-and-loot.md, Gems and
## Crafting): the table, gear copies with gems, every gem's effect in the sim,
## the Gemsmith's crafting and the chest's gem drops. Run with:
##   godot --headless --path . --script res://tests/test_gems.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const TABLE: GemTable = preload("res://data/gems/gem_table.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const MAUL: WeaponData = preload("res://data/weapons/greatmaul/greatmaul.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const BOW: WeaponData = preload("res://data/weapons/hunting_bow/hunting_bow.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const HELM: ArmorData = preload("res://data/armor/leather/helm.tres")
const CHESTPLATE: ArmorData = preload("res://data/armor/leather/chest.tres")
const E := GemData.Effect
const GemSmith := preload("res://scripts/game/gem_smith.gd")
const TEST_ROSTER := "user://test_gems_roster.json"
const TEST_ACCOUNT := "user://test_gems_account.json"

var _failures: Array[String] = []


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	_test_table()
	_test_gear_copies()
	_test_two_handed_gems()
	_test_attack_gem_costs_and_speed()
	_test_skill_gems()
	_test_armor_gems()
	_test_bulwark()
	_test_lifesteal()
	_test_hit_gems()
	_test_projectile_speed()
	_test_super_gain_gem()
	_test_workshop()
	_test_chest_gems()
	_test_saving()
	_test_gem_summary()
	_test_gemsmith_menu.call_deferred()


func _finish() -> void:
	if _failures.is_empty():
		print("test_gems: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## The code of the gem kind `id` at `size` (0 small, 1 medium, 2 large).
func _code(id: StringName, size: int) -> int:
	for k in TABLE.gems.size():
		if TABLE.gems[k].id == id:
			return TABLE.code(k, size)
	return -1


## A copy of `item` as a Rare piece (3 slots) holding gems made of `ids_sizes`.
func _gemmed(item: Resource, ids_sizes: Array) -> Resource:
	var gems: Array[int] = []
	for pair in ids_sizes:
		gems.append(_code(pair[0], pair[1]))
	return GearInstance.make(item, 2, gems)


## A sim with the player (weapons `main` and `off`) at 0 and a standing dummy 50 px east.
func _sim(main: WeaponData, off: WeaponData = null, armor: Array = []) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	for piece in armor:
		player.set("helm" if piece.slot == ArmorData.Slot.HELM else "chest", piece)
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.refill_on_ko = false
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(50, 0), 4)
	return sim


func _press(sim: CombatSim, light := false, x := false) -> void:
	var input := SimInput.new()
	input.normal = light
	input.special_1 = x
	sim.step([input, SimInput.new()])


## Presses the Unique (Y): the bow's arrow (the Combo is melee).
func _press_unique(sim: CombatSim) -> void:
	var input := SimInput.new()
	input.unique = true
	sim.step([input, SimInput.new()])


func _idle(sim: CombatSim, ticks: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _i in ticks:
		sim.step([SimInput.new(), SimInput.new()])
		events.append_array(sim.events)
	return events


func _test_table() -> void:
	_check(TABLE.gems.size() == 47, "47 gem kinds")
	_check(TABLE.kinds_of_face(GemData.Face.WEAPON).size() == 28 and TABLE.kinds_of_face(GemData.Face.ARMOR).size() == 15,
		"28 weapon and 16 armor gems (Ward, Quickmend and Stoic retired into Bulwark, Siphon Soul into Lifesteal)")
	var seen := {}
	for g in TABLE.gems:
		_check(not seen.has(g.effect), "%s has its own effect" % g.id)
		seen[g.effect] = true
		_check(g.values[0] < g.values[1] and g.values[1] < g.values[2], "%s grows with size" % g.id)
		_check((g.face == GemData.Face.ARMOR) == (g.scope == GemData.Scope.BODY), "%s: armor gems are BODY scope" % g.id)
	_check(TABLE.slots(0) == 1 and TABLE.slots(1) == 2 and TABLE.slots(2) == 3, "slots by rarity 1 / 2 / 3")
	_check(TABLE.code(3, 2) == 11 and TABLE.kind_of(11) == 3 and TABLE.size_of(11) == 2, "gem codes")
	_check(TABLE.text_of(_code(&"wellspring", 1)).contains("1.0"), "regeneration shows in whole units a second")
	# Weapon gems work on attacks or Skills, never both.
	for g in TABLE.gems:
		if g.face == GemData.Face.WEAPON:
			_check(g.scope != GemData.Scope.BODY, "%s works on attacks or Skills" % g.id)


func _test_gear_copies() -> void:
	_check(GearInstance.make(HAMMER, 0) == HAMMER, "a plain piece stays the shared data")
	var piece: WeaponData = GearInstance.make(HAMMER, 2, [_code(&"lifesteal", 0)], 0)
	_check(piece != HAMMER and piece.source_path == HAMMER.resource_path, "a piece with gems is its own copy")
	_check(HAMMER.gems.is_empty() and HAMMER.rarity == 0, "the shared data keeps no gems")
	_check(GearInstance.base_of(piece) == HAMMER, "a copy knows its data")
	_check(GearGems.slots_of(piece) == 3 and GearGems.open_slots(piece) == 2, "a Rare has 3 slots, 1 used")
	var entry = GearInstance.to_entry(piece)
	var back: WeaponData = GearInstance.from_entry(entry, CharacterSheet._load)
	_check(back.gems == piece.gems and back.rarity == 2 and back.source_path == piece.source_path, "a copy saves and loads")
	_check(GearInstance.to_entry(HAMMER) == HAMMER.resource_path, "a plain piece saves as its path")
	# Bad saved gems are dropped: wrong face, too many, unknown code.
	var bad: WeaponData = GearInstance.from_entry({"path": HAMMER.resource_path, "rarity": 1,
		"gems": [_code(&"bulwark", 0), 9999, _code(&"focus", 2), _code(&"poise", 0)], "level": 99}, CharacterSheet._load)
	_check(bad.gems == [_code(&"focus", 2), _code(&"poise", 0)], "a loaded Uncommon keeps its two valid gems of its face")
	_check(bad.gear_level == 12, "upgrade level is clamped")


func _test_two_handed_gems() -> void:
	var maul: WeaponData = _gemmed(MAUL, [[&"swiftness", 2], [&"poise", 2]])
	_check(GearGems.sum(maul, E.INCREASE_ATTACK_SPEED) == 14, "a two-handed weapon's gems are x1.2 (12 -> 14)")
	_check(GearGems.sum(maul, E.ADD_POISE) == 5, "x1.2 rounds to the nearest (4 -> 5)")
	var hammer: WeaponData = _gemmed(HAMMER, [[&"swiftness", 2], [&"swiftness", 1]])
	_check(GearGems.sum(hammer, E.INCREASE_ATTACK_SPEED) == 18, "a one-handed weapon's gems add up (12 + 6)")
	_check(GearGems.sum(hammer, E.ADD_POISE) == 0, "other effects are zero")


func _test_attack_gem_costs_and_speed() -> void:
	var plain := _sim(HAMMER)
	var gemmed := _sim(_gemmed(HAMMER, [[&"thrift", 2]]))
	var light: ActionData = HAMMER.light_attack
	var base: int = plain.stamina_cost_milli(plain.fighters[0], light)
	var cut: int = gemmed.stamina_cost_milli(gemmed.fighters[0], light)
	_check(base > 0 and cut == base * 80 / 100, "a large Thrift cuts attack Stamina by 20%% (%d -> %d)" % [base, cut])
	# It cuts attacks, not Specials.
	_check(gemmed.stamina_cost_milli(gemmed.fighters[0], FIREBALL) == plain.stamina_cost_milli(plain.fighters[0], FIREBALL),
		"Thrift leaves Specials alone")
	# Swiftness plays an attack faster.
	var slow := _sim(HAMMER)
	var fast := _sim(_gemmed(HAMMER, [[&"swiftness", 2], [&"swiftness", 2], [&"swiftness", 2]]))
	_press(slow, true)
	_press(fast, true)
	_idle(slow, 20)
	_idle(fast, 20)
	_check(fast.fighters[0].action_tick > slow.fighters[0].action_tick, "Swiftness plays an attack faster (%d vs %d)" % [
		fast.fighters[0].action_tick, slow.fighters[0].action_tick])


func _test_skill_gems() -> void:
	# The Skill gems of both hands of the set add up.
	var hammer: WeaponData = _gemmed(HAMMER, [[&"focus", 1], [&"reserve", 1]])
	var shield: WeaponData = _gemmed(SHIELD, [[&"focus", 0], [&"lingering", 2]])
	var plain := _sim(HAMMER, SHIELD)
	var sim := _sim(hammer, shield)
	var f := sim.fighters[0]
	_check(f.stats.set_gem(E.DECREASE_MANA_COST) == 15, "Focus adds up over both hands (10 + 5)")
	var base := plain.mana_cost_milli(plain.fighters[0], FIREBALL)
	_check(sim.mana_cost_milli(f, FIREBALL) == base * 85 / 100, "Focus cuts a Special's Mana cost by 15%")
	var super_skill: ActionData = PLAYER.supers[0]
	var super_base := plain.super_cost_milli(super_skill, plain.fighters[0])
	_check(sim.super_cost_milli(super_skill, f) == super_base * 94 / 100, "Reserve (6%) cuts a Super's gauge cost")
	_check(sim.super_cost_milli(super_skill) == super_base, "without a fighter the cost is the base cost")
	# Attack gems don't touch Skills.
	var thrifty := _sim(_gemmed(HAMMER, [[&"thrift", 2]]))
	_check(thrifty.mana_cost_milli(thrifty.fighters[0], FIREBALL) == base, "Thrift leaves a Special's Mana alone")
	# Lingering lengthens a status of a Skill.
	var burning: BuffData = preload("res://data/statuses/burning.tres")
	var target := sim.fighters[1]
	sim.apply_status(target, burning)
	var normal_ticks := target.status_ticks
	sim.apply_status(target, burning, 40)
	_check(target.status_ticks == normal_ticks * 140 / 100, "Lingering (40%) lengthens a status")


## Bulwark Increases every value the piece gives (Armor, Barrier, Glancing
## Blows and Health), scaling and upgrade level included.
func _test_bulwark() -> void:
	var raw := ArmorData.new()
	raw.id = &"test_bulwark_chest"
	raw.slot = ArmorData.Slot.CHEST
	raw.armor_type = ArmorData.ArmorType.PLATE
	raw.scaling = 25
	raw.defense = 20
	raw.barrier = 40
	raw.glancing_percent = 4
	raw.health = 50
	var wearer: FighterStats = PLAYER.duplicate()
	wearer.strength = 60
	wearer.chest = raw
	var plain_total := [wearer.total_defense(), wearer.max_barrier(), wearer.glancing_percent(), wearer.armor_health()]
	for size in 3:
		var pct: int = TABLE.gem_of(_code(&"bulwark", size)).values[size]
		var gemmed: ArmorData = _gemmed(raw, [[&"bulwark", size]])
		var w: FighterStats = wearer.duplicate()
		w.chest = gemmed
		var got := [w.total_defense(), w.max_barrier(), w.glancing_percent(), w.armor_health()]
		for i in 4:
			var wanted: float = plain_total[i] * (100 + pct) / 100.0
			_check(absf(got[i] - wanted) <= 1.5 and got[i] >= plain_total[i],
				"Bulwark size %d Increases value %d by %d%% (%d from %d)" % [size, i, pct, got[i], plain_total[i]])
	var large: ArmorData = _gemmed(raw, [[&"bulwark", 2]])
	var w2: FighterStats = wearer.duplicate()
	w2.chest = large
	_check(w2.glancing_percent() > wearer.glancing_percent(), "a large Bulwark Increases Delayed damage even on a small value")
	# The pieces are added up before rounding down, so small gems still count.
	var small: ArmorData = _gemmed(raw, [[&"bulwark", 0], [&"bulwark", 0], [&"bulwark", 0]])
	var w3: FighterStats = wearer.duplicate()
	w3.chest = small
	w3.helm = _gemmed(raw, [[&"bulwark", 0]])
	_check(w3.total_defense() > wearer.total_defense(), "stacked small Bulwarks Increase the total")
	# The upgrade level multiplies on top of the Bulwark.
	var leveled: ArmorData = _gemmed(raw, [[&"bulwark", 2]])
	leveled.gear_level = 5
	var w4: FighterStats = wearer.duplicate()
	w4.chest = leveled
	_check(w4.max_barrier() > w2.max_barrier(), "the upgrade level stacks on top of a Bulwark")


func _test_armor_gems() -> void:
	var plain: ArmorData = CHESTPLATE
	var worn: ArmorData = _gemmed(CHESTPLATE, [[&"bulwark", 2], [&"vitality", 1], [&"soul_vessel", 2], [&"fleetfoot", 2]])
	var base := _sim(HAMMER, null, [plain])
	var sim := _sim(HAMMER, null, [worn])
	var f := sim.fighters[0]
	var b := base.fighters[0]
	_check(f.stats.total_defense(sim.rules) == (plain.defense * 120 + 50) / 100, "a large Bulwark: +20% of the piece's defense")
	_check(f.max_health() == b.max_health() + 20 + (plain.health * 20 / 100), "Vitality adds Health (and Bulwark grows the piece's own)")
	_check(sim.super_max_milli(f) == base.super_max_milli(b) + 20 * CONFIG.super_bar_size * 10, "Soul Vessel adds Super gauge")
	_check(sim.move_speed_of(f) > sim.move_speed_of(b) + 11, "Fleetfoot (Add 12) speeds walking")
	# Regeneration gems.
	var spring: ArmorData = _gemmed(HELM, [[&"wellspring", 2], [&"second_wind", 2]])
	var regen_sim := _sim(HAMMER, null, [spring])
	var rf := regen_sim.fighters[0]
	rf.mana_milli = 0
	rf.stamina_milli = 0
	var plain_sim := _sim(HAMMER, null, [HELM])
	plain_sim.fighters[0].mana_milli = 0
	plain_sim.fighters[0].stamina_milli = 0
	_idle(regen_sim, 60)
	_idle(plain_sim, 60)
	_check(rf.mana_milli - plain_sim.fighters[0].mana_milli >= 1900, "Wellspring adds 2 Mana a second (%d)" % (
		rf.mana_milli - plain_sim.fighters[0].mana_milli))
	_check(rf.stamina_milli - plain_sim.fighters[0].stamina_milli >= 1900, "Second Wind adds 2 Stamina a second")
	# Enduring lengthens buffs.
	var enduring: ArmorData = _gemmed(HELM, [[&"enduring", 2]])
	var buff_sim := _sim(HAMMER, null, [enduring])
	var buff: BuffData = load("res://data/supers/war_cry_buff.tres")
	buff_sim.apply_buff(buff_sim.fighters[0], buff)
	_check(buff_sim.fighters[0].buff_ticks == buff.duration + 4 * 60, "Enduring (Add 4 seconds) lengthens a buff")


func _test_lifesteal() -> void:
	var sim := _sim(_gemmed(HAMMER, [[&"lifesteal", 2]]))
	var plain := _sim(HAMMER)
	for s in [sim, plain]:
		s.fighters[0].health_milli = 50000
		_press(s, true)
	var dealt := 0
	for e in _idle(sim, 60):
		if e.type == "hit":
			dealt += e.damage
	_idle(plain, 60)
	_check(dealt > 0, "the hammer hit")
	var healed: int = sim.fighters[0].health_milli - plain.fighters[0].health_milli
	_check(healed > 0 and absi(healed - dealt * 8 * 10) <= 1000, "a large Lifesteal heals 8%% of the damage (%d healed, %d dealt)" % [
		healed / 1000, dealt])


func _test_hit_gems() -> void:
	var plain := _sim(HAMMER)
	var gemmed := _sim(_gemmed(HAMMER, [[&"concussion", 2], [&"poise", 2]]))
	for s in [plain, gemmed]:
		_press(s, true)
	var stun_plain := -1
	var stun_gemmed := -1
	for t in 40:
		_idle(plain, 1)
		_idle(gemmed, 1)
		if stun_plain < 0 and plain.fighters[1].status == FighterState.Status.HITSTUN:
			stun_plain = plain.fighters[1].stun_ticks
			stun_gemmed = gemmed.fighters[1].stun_ticks
	_check(stun_plain > 0 and stun_gemmed == stun_plain + 4, "a large Concussion adds 4 frames of hitstun (%d vs %d)" % [
		stun_gemmed, stun_plain])
	gemmed.fighters[0].action = HAMMER.light_attack
	gemmed.fighters[0].status = FighterState.Status.ACTION
	plain.fighters[0].action = HAMMER.light_attack
	plain.fighters[0].status = FighterState.Status.ACTION
	plain.fighters[0].chain_poise = -1
	gemmed.fighters[0].chain_poise = -1
	_check(gemmed.attack_poise(gemmed.fighters[0]) == mini(plain.attack_poise(plain.fighters[0]) + 4, ActionData.Poise.ULTIMATE),
		"a large Poise adds 4 poise levels, up to the top")


func _test_projectile_speed() -> void:
	var plain := _sim(BOW)
	var fast := _sim(_gemmed(BOW, [[&"fleetshot", 2]]))
	for s in [plain, fast]:
		s.fighters[1].pos = Vector2i(600 * CombatSim.UNITS_PER_PX, 0)
		_press_unique(s)
	_idle(plain, 30)
	_idle(fast, 30)
	_check(not plain.projectiles.is_empty() and not fast.projectiles.is_empty(), "the bow fires")
	if not plain.projectiles.is_empty() and not fast.projectiles.is_empty():
		_check(fast.projectiles[0].speed_percent == 148, "a large Fleetshot in a two-handed bow: arrows 48% faster")
		_check(fast.projectiles[0].pos.x > plain.projectiles[0].pos.x, "and they get further")


func _test_super_gain_gem() -> void:
	var plain := _sim(HAMMER)
	var sim := _sim(_gemmed(HAMMER, [[&"surge", 2]]))
	for s in [plain, sim]:
		_press(s, true)
		_idle(s, 40)
	var diff: int = sim.fighters[0].super_milli - plain.fighters[0].super_milli
	_check(diff == 8 * CONFIG.super_bar_size * 10, "a large Surge adds 8%% of a bar per hit (%d)" % diff)


func _test_workshop() -> void:
	var chest := AccountChest.new()
	var shop := GemWorkshop.new(TABLE, chest)
	var piece := LootItem.new(HAMMER, 2, &"barbarian")
	var ls := _code(&"lifesteal", 0)
	var bulwark := _code(&"bulwark", 0)
	_check(shop.enchant(piece, ls) == GemWorkshop.Result.NO_GEM, "no gem in the pouch")
	chest.add_gem(ls, 4)
	chest.add_gem(bulwark, 1)
	_check(shop.enchant(piece, ls) == GemWorkshop.Result.NO_GOLD, "no gold")
	chest.gold = 1000
	_check(shop.enchant(piece, bulwark) == GemWorkshop.Result.WRONG_FACE, "an armor gem doesn't fit a weapon")
	_check(shop.enchant(piece, ls) == GemWorkshop.Result.OK and piece.gems == [ls], "Enchant puts the gem in")
	var price := TABLE.enchant_price(piece.tier(), 0)
	_check(chest.gold == 1000 - price and chest.gem_count(ls) == 3, "it cost gold and a gem from the pouch")
	shop.enchant(piece, ls)
	shop.enchant(piece, ls)
	_check(shop.enchant(piece, ls) == GemWorkshop.Result.NO_SLOT and piece.gems.size() == 3, "a Rare holds 3 gems")
	var normal := LootItem.new(HAMMER, 0, &"barbarian")
	chest.add_gem(ls, 1)
	_check(shop.enchant(normal, ls) == GemWorkshop.Result.OK, "a Normal piece has one slot")
	_check(shop.enchant(normal, ls) == GemWorkshop.Result.NO_SLOT, "and only one")
	# Prime destroys all the gems.
	var gold := chest.gold
	_check(shop.prime(piece) == GemWorkshop.Result.OK and piece.gems.is_empty(), "Prime opens the slots")
	_check(chest.gold == gold - TABLE.prime_price(piece.tier(), 3) and chest.gem_count(ls) == 1, "Prime costs gold and gives no gems back")
	_check(shop.prime(piece) == GemWorkshop.Result.NOTHING_TO_DO, "nothing to Prime")
	# Salvage returns the gems.
	chest.add_gem(ls, 1)
	shop.enchant(piece, ls)
	shop.enchant(piece, ls)
	_check(shop.salvage(piece) == GemWorkshop.Result.OK and chest.gem_count(ls) == 2 and piece.gems.is_empty(),
		"Salvage returns the gems")
	# From +10 Enchant and Prime refuse; Salvage still works.
	chest.add_gem(ls, 1)
	shop.enchant(piece, ls)
	piece.gear_level = 10
	chest.add_gem(ls, 1)
	_check(shop.enchant(piece, ls) == GemWorkshop.Result.LOCKED, "Enchant is locked at +10")
	_check(shop.prime(piece) == GemWorkshop.Result.LOCKED, "Prime is locked at +10")
	_check(shop.salvage(piece) == GemWorkshop.Result.OK and chest.gem_count(ls) >= 1, "Salvage still works at +10")
	# Combining.
	var c := AccountChest.new()
	var shop2 := GemWorkshop.new(TABLE, c)
	c.add_gem(ls, 7)
	_check(shop2.combine(ls) == GemWorkshop.Result.OK and c.gem_count(ls) == 4 and c.gem_count(ls + 1) == 1,
		"3 small make 1 medium")
	shop2.combine(ls)
	_check(shop2.combine(ls) == GemWorkshop.Result.NOTHING_TO_DO, "fewer than 3 left")
	c.add_gem(ls + 1, 2)
	_check(shop2.combine(ls + 1) == GemWorkshop.Result.OK and c.gem_count(ls + 2) == 1, "3 medium make 1 large")
	_check(shop2.combine(ls + 2) == GemWorkshop.Result.NOTHING_TO_DO, "a large gem doesn't combine")
	# Prices grow with tier.
	_check(TABLE.enchant_price(4, 1) > TABLE.enchant_price(1, 1) and TABLE.enchant_price(1, 2) > TABLE.enchant_price(1, 0),
		"prices grow with tier and size")


func _test_chest_gems() -> void:
	var kinds := {}
	var faces := {}
	for seed_value in 400:
		var loot := ChestRoller.roll(CHEST_CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, &"barbarian", seed_value, 0)
		var total := 0
		for code in loot.gems.size():
			if loot.gems[code] > 0:
				total += loot.gems[code]
				kinds[TABLE.kind_of(code)] = true
				faces[TABLE.gem_of(code).face] = true
		_check(total == 2, "a chest drops two gems")
	_check(kinds.size() >= 40, "nearly every kind drops (%d of 47)" % kinds.size())
	_check(faces.size() == 2, "weapon and armor gems both drop")
	var chest := AccountChest.new()
	var loot := ChestRoller.roll(CHEST_CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, &"barbarian", 3, 0)
	chest.receive(loot, CHEST_CONFIG)
	var held := 0
	for n in chest.gems:
		held += n
	_check(held == 2, "the pouch takes the chest's gems")


func _test_saving() -> void:
	var sheet := CharacterSheet.new()
	sheet.start_as(preload("res://data/archetypes/barbarian.tres"))
	var maul: WeaponData = _gemmed(MAUL, [[&"swiftness", 1]])
	var cap: ArmorData = _gemmed(HELM, [[&"vitality", 0]])
	sheet.owned.append(maul)
	sheet.owned.append(cap)
	sheet.weapons[0] = maul
	sheet.armor[ArmorData.Slot.HELM] = cap
	var back := CharacterSheet.from_dict(JSON.parse_string(JSON.stringify(sheet.to_dict())))
	_check(back.weapons[0] != null and back.weapons[0].gems == maul.gems and back.weapons[0] in back.owned,
		"worn gemmed weapon is saved and is the owned piece")
	_check(back.armor[ArmorData.Slot.HELM] != null and back.armor[ArmorData.Slot.HELM].gems == cap.gems, "worn gemmed armor saved")
	var sent := CharacterSheet.from_code(sheet.to_code(), CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new())
	_check(sent.weapons[0] != null and sent.weapons[0].gems == maul.gems, "a character sent as text keeps its worn gems")
	# Replace a piece everywhere.
	var swapped: WeaponData = _gemmed(MAUL, [[&"poise", 0]])
	sheet.replace_item(maul, swapped)
	_check(sheet.weapons[0] == swapped and swapped in sheet.owned and maul not in sheet.owned, "replace_item swaps owned and worn")
	# The account.
	var chest := AccountChest.new()
	chest.gold = 321
	chest.add_gem(_code(&"surge", 2), 3)
	var piece := LootItem.new(HAMMER, 2, &"barbarian")
	piece.gems = [_code(&"lifesteal", 1)]
	piece.gear_level = 4
	chest.pieces.append(piece)
	var again := AccountChest.new()
	AccountStore.from_dict(JSON.parse_string(JSON.stringify(AccountStore.to_dict(chest))), again)
	_check(again.gold == 321 and again.gem_count(_code(&"surge", 2)) == 3, "gold and gems saved")
	_check(again.pieces.size() == 1 and again.pieces[0].gems == piece.gems and again.pieces[0].gear_level == 4
		and again.pieces[0].item == HAMMER and again.pieces[0].rarity == 2, "chest pieces saved with gems")


## The Gemsmith's menu: taking a piece, setting gems, Prime and
## Salvage with their warnings, combining, storing.
## What the gems on worn gear add up to, by where they work.
const TrainingMenuScript := preload("res://scripts/game/training_menu.gd")


func _test_gem_summary() -> void:
	var lifesteal := -1
	for k in TABLE.code_count():
		if TABLE.effect_of(k) == GemData.Effect.LIFESTEAL and TABLE.size_of(k) == 0:
			lifesteal = k
	var weapon: WeaponData = load("res://data/weapons/club/club.tres")
	var two: Array[int] = [lifesteal, lifesteal]
	var single: Array[int] = [lifesteal]
	var a := GearInstance.make(weapon, 2, two, 0)
	var b := GearInstance.make(weapon, 2, single, 0)
	var one := GearGems.summary([a])
	var both := GearGems.summary([a, b])
	_check(one.size() == 1 and both.size() == 1, "gems of one effect make one line")
	_check(one[0] != both[0], "and the line shows the total (%s, then %s)" % [one[0], both[0]])
	_check(GearGems.summary([weapon]).is_empty() and GearGems.summary([null]).is_empty(), "a piece without gems adds no line")
	var p: FighterStats = load("res://data/fighters/player.tres").duplicate()
	_check(GearGems.worn_summary(p).is_empty(), "a fighter without gems shows none")
	p.weapon = a
	var lines := GearGems.worn_summary(p)
	_check(lines.size() == 1 and lines[0].begins_with("Weapons: "), "a weapon's gems show under Weapons: %s" % ", ".join(lines))
	_check(TrainingMenuScript.gems_text(p) != "None" and TrainingMenuScript.gems_text(load("res://data/fighters/player.tres")) == "None", "the Character tab's Gems line")


func _test_gemsmith_worn_starting_piece() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var smith: GemSmith = GemSmith.new()
	smith.account_path = TEST_ACCOUNT
	root.add_child(smith)
	smith.open(roster, 0)
	var worn: ArmorData = c.armor.filter(func(a): return a != null)[0]
	var slot := c.armor.find(worn)
	var code: int = TABLE.code(TABLE.kinds_of_face(GemWorkshop.face_of(worn))[0], 1)
	smith.account.add_gem(code, 1)
	smith.account.gold = 5000
	smith.shop.roll_override = 99
	_check(smith.enchant(worn, code) == GemWorkshop.Result.OK, "Enchant a worn starting piece")
	var now: ArmorData = c.armor[slot]
	_check(GearInstance.is_instance(now) and now.gems == [code], "the worn slot holds the gemmed copy")
	_check(now in c.owned and not (worn in c.owned), "and so does owned")
	_check(worn.gems.is_empty(), "the shared data keeps no gems")
	smith.queue_free()


func _test_gemsmith_menu() -> void:
	_test_gemsmith_worn_starting_piece()
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var smith: GemSmith = GemSmith.new()
	smith.account_path = TEST_ACCOUNT
	root.add_child(smith)
	smith.open(roster, 0)
	_check(smith.visible and smith.shop != null, "the Gemsmith opens")
	smith.account.gold = 5000
	# Rolled chests fill the account until a piece with slots turns up.
	var tries := 0
	while smith.account.pieces.filter(func(p): return p.rarity > 0).is_empty() and tries < 60:
		_fill_chest(smith, 1)
		tries += 1
	var piece: LootItem = smith.account.pieces.filter(func(p): return p.rarity > 0)[0]
	_check(smith.pieces().has(piece), "a piece with slots is listed")
	smith.show_tab(GemSmith.Tab.GEMS)
	smith.show_tab(GemSmith.Tab.GEAR)
	_check(smith.list_tiles().size() > 0, "the Gear tab lists pieces")
	# Enchant a piece of the Armory, then give it to the character (the Armory
	# menu does that when it is worn).
	var face: int = GemWorkshop.face_of(piece)
	var code: int = TABLE.code(TABLE.kinds_of_face(face)[0], 1)
	smith.account.add_gem(code, 4)
	smith.shop.roll_override = 99
	_check(smith.enchant(piece, code) == GemWorkshop.Result.OK and piece.gems == [code], "Enchant in the Armory")
	var mine: Resource = piece.to_instance()
	smith.account.pieces.erase(piece)
	smith.sheet.owned.append(mine)
	_check(GearInstance.is_instance(mine) and mine.gems == [code], "the character's piece keeps its gem")
	# Set another gem, then Prime and Salvage (the second press confirms).
	smith.account.add_gem(code, 1)
	if GearGems.open_slots(mine) > 0:
		_check(smith.enchant(mine, code) == GemWorkshop.Result.OK and mine.gems.size() == 2, "Enchant on the character's piece")
	smith.selected = mine
	smith._press_confirm("prime")
	_check(smith.pending == "prime" and not mine.gems.is_empty(), "Prime waits for a second press")
	smith._press_confirm("prime")
	_check(mine.gems.is_empty() and smith.pending == "", "the second press Primes")
	smith.account.add_gem(code, 1)
	smith.enchant(mine, code)
	mine.gear_level = 10
	smith.show_tab(GemSmith.Tab.GEAR)
	smith.selected = mine
	smith._refresh(false)
	var warned := false
	var hold: HoldButton
	for child in smith._detail.get_children():
		if child is HoldButton and child.text.contains("Destroys a +10"):
			warned = true
			hold = child
	_check(warned, "Salvage at +10 warns that it destroys the piece")
	hold.step(HoldButton.HOLD_SECONDS * 0.5)
	_check(mine in smith.sheet.owned, "half a hold does not Salvage")
	hold.step(HoldButton.HOLD_SECONDS)
	_check(mine not in smith.sheet.owned and smith.account.gem_count(code) >= 1, "Salvage breaks it and returns the gem")
	# Combine, and store a piece back.
	smith.account.add_gem(code - TABLE.size_of(code), 3)
	var small := code - TABLE.size_of(code)
	_check(smith.combine(small) == GemWorkshop.Result.OK, "3 small gems combine")
	# Sorting and filtering the long lists keep the same pieces.
	var all: Array = smith.sheet.owned + smith.account.pieces
	smith.sort_by = GemSmith.Sort.TIER
	var by_tier: Array = smith.ordered(all)
	_check(by_tier.size() == all.size(), "sorting keeps every piece")
	var tiers: Array = by_tier.map(func(p): return smith.piece_tier(p))
	var sorted_down := true
	for k in range(1, tiers.size()):
		sorted_down = sorted_down and tiers[k - 1] >= tiers[k]
	_check(sorted_down, "Tier puts the highest first")
	smith.sort_by = GemSmith.Sort.NAME
	var names: Array = smith.ordered(all).map(func(p): return smith.piece_name(p))
	var sorted_up := true
	for k in range(1, names.size()):
		sorted_up = sorted_up and names[k - 1] <= names[k]
	_check(sorted_up, "Name goes A to Z")
	smith.sort_by = GemSmith.Sort.DEFAULT
	smith.filter_by = GemSmith.Filter.WEAPONS
	var weapons: Array = smith.ordered(all)
	_check(not weapons.is_empty() and weapons.all(func(p): return (p.item if p is LootItem else p) is WeaponData), "Weapons shows only weapons")
	smith.filter_by = GemSmith.Filter.ARMOR
	_check(smith.ordered(all).all(func(p): return (p.item if p is LootItem else p) is ArmorData), "Armor shows only armor")
	smith.filter_by = GemSmith.Filter.WORN
	_check(smith.ordered(all).all(func(p): return smith.place_of(p) == GemSmith.Place.CHARACTER and smith.is_worn(p)), "Worn shows what is worn")
	smith.filter_by = GemSmith.Filter.ALL
	smith._cycle_bar(&"sort")
	_check(smith.sort_by == GemSmith.Sort.TIER, "the sort button goes to the next order")
	smith.sort_by = GemSmith.Sort.DEFAULT
	# A press that rebuilds the right column keeps the pad's cursor.
	smith.show_tab(GemSmith.Tab.GEAR)
	var tries2 := 0
	while smith.account.pieces.filter(func(p): return p.rarity > 0).is_empty() and tries2 < 60:
		_fill_chest(smith, 1)
		tries2 += 1
	var keep: LootItem = smith.account.pieces.filter(func(p): return p.rarity > 0)[0]
	smith.account.add_gem(code, 3)
	smith.selected = keep
	smith._refresh(false)
	smith._focus_detail()
	var pressed: Button = smith.get_viewport().gui_get_focus_owner() as Button
	if pressed:
		pressed.pressed.emit()
		_check(smith.get_viewport().gui_get_focus_owner() != null, "the cursor stays after a press in the Gemsmith")
	smith._save()
	# Everything was saved.
	var saved := AccountStore.load_saved(TEST_ACCOUNT)
	_check(saved.gold == smith.account.gold, "the account is saved")
	var closed := []
	smith.closed.connect(func(): closed.append(true))
	smith.close()
	_check(not smith.visible and closed.size() == 1, "closing the Gemsmith")
	smith.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ROSTER))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	_finish()


var _fill_seed := 0


## Rolls end chests into the Gemsmith's account chest.
func _fill_chest(smith: GemSmith, count: int) -> void:
	for i in count:
		_fill_seed += 1
		var loot := ChestRoller.roll(CHEST_CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, smith.sheet.archetype, _fill_seed, 0)
		smith.account.receive(loot, CHEST_CONFIG)
