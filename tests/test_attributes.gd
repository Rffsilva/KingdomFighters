extends SceneTree
## Headless tests for the attributes (docs/design/equipment-and-loot.md, Attributes and
## Crafting): the table, gear copies with attributes, every attribute's effect in the sim,
##  the chest's attribute drops. Run with:
##   godot --headless --path . --script res://tests/test_attributes.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const TABLE: AttributeTable = preload("res://data/attributes/attribute_table.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const MAUL: WeaponData = preload("res://data/weapons/greatmaul/greatmaul.tres")
const BOW: WeaponData = preload("res://data/weapons/galewing_recurve/poacher_shortbow.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const HELM: ArmorData = preload("res://data/armor/leather/helm.tres")
const CHESTPLATE: ArmorData = preload("res://data/armor/leather/chest.tres")
const E := AttributeData.Effect
const TEST_ROSTER := "user://test_gems_roster.json"
const TEST_ACCOUNT := "user://test_gems_account.json"

var _failures: Array[String] = []


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	_test_table()
	_test_gear_copies()
	_test_two_handed_attributes()
	_test_attack_attributes_costs_and_speed()
	_test_skill_attributes()
	_test_armor_attributes()
	_test_bulwark()
	_test_lifesteal()
	_test_hit_attributes()
	_test_retired_concussion()
	_test_projectile_speed()
	_test_super_gain_attributes()
	_test_chest_attributes()
	_test_saving()
	_test_attributes_summary()
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("test_attributes: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## The code of the attribute kind `id` at `size` (0 small, 1 medium, 2 large).
func _code(id: StringName, size: int) -> int:
	for k in TABLE.attributes.size():
		if TABLE.attributes[k].id == id:
			return TABLE.code(k, size)
	return -1


## A copy of `item` as a Rare piece (3 slots) holding attributes made of `ids_sizes`.
func _with_attributes(item: Resource, ids_sizes: Array) -> Resource:
	var attributes: Array[int] = []
	for pair in ids_sizes:
		attributes.append(_code(pair[0], pair[1]))
	return GearInstance.make(item, 2, attributes)


## A sim with the player (weapons `main` and `off`) at 0 and a standing dummy 50 px east.
func _sim(main: WeaponData, off: WeaponData = null, armor: Array = []) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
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
	_check(TABLE.attributes.size() == 47, "47 attribute kinds")
	_check(TABLE.kinds_of_face(AttributeData.Face.WEAPON).size() == 24 and TABLE.kinds_of_face(AttributeData.Face.ARMOR).size() == 11,
		"24 weapon and 11 armor attributes (Concussion with hitstun, Thrift, Bastion, Second Wind, Nimble and Stamina Reservoir retired with Stamina; Ward, Quickmend and Stoic retired into Bulwark, Siphon Soul into Lifesteal, Soul Tap into Surge, Wellspring into Regrowth)")
	var seen := {}
	for g in TABLE.attributes:
		_check(not seen.has(g.effect), "%s has its own effect" % g.id)
		seen[g.effect] = true
		_check(g.values[0] < g.values[1] and g.values[1] < g.values[2], "%s grows with size" % g.id)
		_check((g.face == AttributeData.Face.ARMOR) == (g.scope == AttributeData.Scope.BODY), "%s: armor attributes are BODY scope" % g.id)
	_check(TABLE.slots(0) == 0 and TABLE.slots(1) == 1 and TABLE.slots(2) == 2, "attributes by rarity 0 / 1 / 2")
	_check(TABLE.code(3, 2) == 11 and TABLE.kind_of(11) == 3 and TABLE.size_of(11) == 2, "attribute codes")
	_check(TABLE.text_of(_code(&"wellspring", 1)).contains("1.0"), "regeneration shows in whole units a second")
	# Weapon attributes work on attacks or Skills, never both.
	for g in TABLE.attributes:
		if g.face == AttributeData.Face.WEAPON:
			_check(g.scope != AttributeData.Scope.BODY, "%s works on attacks or Skills" % g.id)


func _test_gear_copies() -> void:
	_check(GearInstance.make(HAMMER, 0) == HAMMER, "a plain piece stays the shared data")
	var piece: WeaponData = GearInstance.make(HAMMER, 2, [_code(&"lifesteal", 0)], 0)
	_check(piece != HAMMER and piece.source_path == HAMMER.resource_path, "a piece with attributes is its own copy")
	_check(HAMMER.attributes.is_empty() and HAMMER.rarity == 0, "the shared data keeps no attributes")
	_check(GearInstance.base_of(piece) == HAMMER, "a copy knows its data")
	_check(GearAttributes.slots_of(piece) == 2, "a Rare has 2 attributes")
	var entry = GearInstance.to_entry(piece)
	var back: WeaponData = GearInstance.from_entry(entry, CharacterSheet._load)
	_check(back.attributes == piece.attributes and back.rarity == 2 and back.source_path == piece.source_path, "a copy saves and loads")
	_check(GearInstance.to_entry(HAMMER) == HAMMER.resource_path, "a plain piece saves as its path")
	# Bad saved attributes are dropped: wrong face, too many, unknown code.
	var bad: WeaponData = GearInstance.from_entry({"path": HAMMER.resource_path, "rarity": 1,
		"attributes": [_code(&"bulwark", 0), 9999, _code(&"focus", 2), _code(&"poise", 0)], "level": 99}, CharacterSheet._load)
	_check(bad.attributes == [_code(&"focus", 2)], "a loaded Uncommon keeps one valid attribute of its face")
	_check(bad.gear_level == 12, "upgrade level is clamped")
	# An item saved before the rename keeps its attributes under the old key `gems`.
	var old: WeaponData = GearInstance.from_entry({"path": HAMMER.resource_path, "rarity": 2, "gems": piece.attributes.duplicate(), "level": 0}, CharacterSheet._load)
	_check(old != null and old.attributes == piece.attributes, "an old-format item (key gems) still loads its attributes")
	_check(entry.has("attributes") and not entry.has("gems"), "new saves write the attributes key")


func _test_two_handed_attributes() -> void:
	var maul: WeaponData = _with_attributes(MAUL, [[&"swiftness", 2], [&"poise", 2]])
	_check(GearAttributes.sum(maul, E.INCREASE_ATTACK_SPEED) == 14, "a two-handed weapon's attributes are x1.2 (12 -> 14)")
	_check(GearAttributes.sum(maul, E.ADD_POISE) == 5, "x1.2 rounds to the nearest (4 -> 5)")
	var hammer: WeaponData = _with_attributes(HAMMER, [[&"swiftness", 2], [&"swiftness", 1]])
	_check(GearAttributes.sum(hammer, E.INCREASE_ATTACK_SPEED) == 18, "a one-handed weapon's attributes add up (12 + 6)")
	_check(GearAttributes.sum(hammer, E.ADD_POISE) == 0, "other effects are zero")


func _test_attack_attributes_costs_and_speed() -> void:
	# Swiftness plays an attack faster.
	var slow := _sim(HAMMER)
	var fast := _sim(_with_attributes(HAMMER, [[&"swiftness", 2], [&"swiftness", 2], [&"swiftness", 2]]))
	_press(slow, true)
	_press(fast, true)
	_idle(slow, 20)
	_idle(fast, 20)
	_check(fast.fighters[0].status != FighterState.Status.ACTION and slow.fighters[0].status == FighterState.Status.ACTION, "Swiftness plays an attack faster: it is over first (%d vs %d)" % [
		fast.fighters[0].action_tick, slow.fighters[0].action_tick])


func _test_skill_attributes() -> void:
	# The Skill attributes of the weapon add up.
	var hammer: WeaponData = _with_attributes(HAMMER, [[&"focus", 1], [&"focus", 0], [&"reserve", 1], [&"lingering", 2]])
	var plain := _sim(HAMMER)
	var sim := _sim(hammer)
	var f := sim.fighters[0]
	_check(f.stats.worn_attribute(E.DECREASE_MANA_COST) == 15, "Focus adds up (10 + 5)")
	var base := plain.mana_cost_milli(plain.fighters[0], FIREBALL)
	_check(sim.mana_cost_milli(f, FIREBALL) == base * 85 / 100, "Focus cuts a Special's Mana cost by 15%")
	var super_skill: ActionData = PLAYER.supers[0]
	var super_base := plain.super_cost_milli(super_skill, plain.fighters[0])
	_check(sim.super_cost_milli(super_skill, f) == super_base * 94 / 100, "Reserve (6%) cuts a Super's gauge cost")
	_check(sim.super_cost_milli(super_skill) == super_base, "without a fighter the cost is the base cost")
	# Attack attributes don't touch Skills.
	var thrifty := _sim(_with_attributes(HAMMER, [[&"thrift", 2]]))
	_check(thrifty.mana_cost_milli(thrifty.fighters[0], FIREBALL) == base, "Thrift leaves a Special's Mana cost alone")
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
	raw.health_percent = 20
	var wearer: FighterStats = PLAYER.duplicate()
	wearer.strength = 60
	wearer.chest = raw
	var plain_total := [wearer.total_defense(), wearer.max_barrier(), wearer.glancing_percent(), wearer.armor_health_percent()]
	for size in 3:
		var pct: int = TABLE.attribute_of(_code(&"bulwark", size)).values[size]
		var attributed: ArmorData = _with_attributes(raw, [[&"bulwark", size]])
		var w: FighterStats = wearer.duplicate()
		w.chest = attributed
		var got := [w.total_defense(), w.max_barrier(), w.glancing_percent(), w.armor_health_percent()]
		for i in 4:
			var wanted: float = plain_total[i] * (100 + pct) / 100.0
			_check(absf(got[i] - wanted) <= 1.5 and got[i] >= plain_total[i],
				"Bulwark size %d Increases value %d by %d%% (%d from %d)" % [size, i, pct, got[i], plain_total[i]])
	var large: ArmorData = _with_attributes(raw, [[&"bulwark", 2]])
	var w2: FighterStats = wearer.duplicate()
	w2.chest = large
	_check(w2.glancing_percent() > wearer.glancing_percent(), "a large Bulwark Increases Delayed damage even on a small value")
	# The pieces are added up before rounding down, so small attributes still count.
	var small: ArmorData = _with_attributes(raw, [[&"bulwark", 0], [&"bulwark", 0], [&"bulwark", 0]])
	var w3: FighterStats = wearer.duplicate()
	w3.chest = small
	w3.helm = _with_attributes(raw, [[&"bulwark", 0]])
	_check(w3.total_defense() > wearer.total_defense(), "stacked small Bulwarks Increase the total")
	# The upgrade level multiplies on top of the Bulwark.
	var leveled: ArmorData = _with_attributes(raw, [[&"bulwark", 2]])
	leveled.gear_level = 5
	var w4: FighterStats = wearer.duplicate()
	w4.chest = leveled
	_check(w4.max_barrier() > w2.max_barrier(), "the upgrade level stacks on top of a Bulwark")


func _test_armor_attributes() -> void:
	var plain: ArmorData = CHESTPLATE
	var worn: ArmorData = _with_attributes(CHESTPLATE, [[&"bulwark", 2], [&"vitality", 1], [&"soul_vessel", 2], [&"fleetfoot", 2]])
	var base := _sim(HAMMER, null, [plain])
	var sim := _sim(HAMMER, null, [worn])
	var f := sim.fighters[0]
	var b := base.fighters[0]
	_check(f.stats.total_defense(sim.rules) == (plain.defense * 120 + 50) / 100, "a large Bulwark: +20% of the piece's defense")
	_check(f.max_health() == b.max_health() + 20, "Vitality adds Health")
	_check(sim.super_max_milli(f) == base.super_max_milli(b) + 20 * CONFIG.super_bar_size * 10, "Soul Vessel adds Super gauge")
	_check(sim.move_speed_of(f) > sim.move_speed_of(b) + 11, "Fleetfoot (Add 12) speeds walking")
	# Regeneration attributes.
	# Enduring lengthens buffs.
	var enduring: ArmorData = _with_attributes(HELM, [[&"enduring", 2]])
	var buff_sim := _sim(HAMMER, null, [enduring])
	var buff: BuffData = load("res://data/supers/war_cry_buff.tres")
	buff_sim.apply_buff(buff_sim.fighters[0], buff)
	_check(buff_sim.fighters[0].buff_ticks == buff.duration + 4 * 60, "Enduring (Add 4 seconds) lengthens a buff")


func _test_lifesteal() -> void:
	var sim := _sim(_with_attributes(HAMMER, [[&"lifesteal", 2]]))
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


## Concussion (a hitstun attribute) was retired 2026-12-03: never rolled, but a saved piece that holds it
## still loads, keeps the code, and the attribute does nothing.
func _test_retired_concussion() -> void:
	var concussion := _code(&"concussion", 2)
	var kind := TABLE.kind_of(concussion)
	_check(TABLE.attributes[kind].effect == AttributeData.Effect.RETIRED_HITSTUN, "Concussion is the retired hitstun effect")
	for face in [AttributeData.Face.WEAPON, AttributeData.Face.ARMOR]:
		_check(not TABLE.kinds_of_face(face).has(kind), "Concussion is never rolled")
	var piece := _with_attributes(HAMMER, [[&"concussion", 2], [&"poise", 1]])
	var loaded := GearInstance.from_entry(GearInstance.to_entry(piece), func(_path): return HAMMER)
	_check(loaded != null and loaded.attributes.has(concussion), "an old piece holding Concussion still loads it")
	_check(TABLE.canonical(concussion) == concussion, "its code keeps its meaning")
	var plain := _sim(HAMMER)
	var old := _sim(_with_attributes(HAMMER, [[&"concussion", 2]]))
	_check(old.weapon_of(old.fighters[0]).light_attack.damage_percent == plain.weapon_of(plain.fighters[0]).light_attack.damage_percent, "the move is unchanged")


func _test_hit_attributes() -> void:
	var plain := _sim(HAMMER)
	var attributed := _sim(_with_attributes(HAMMER, [[&"concussion", 2], [&"poise", 2]]))
	for s in [plain, attributed]:
		_press(s, true)
	var stun_plain := -1
	var stun_gemmed := -1
	for t in 40:
		_idle(plain, 1)
		_idle(attributed, 1)
		if stun_plain < 0 and plain.fighters[1].status == FighterState.Status.HITSTUN:
			stun_plain = plain.fighters[1].stun_ticks
			stun_gemmed = attributed.fighters[1].stun_ticks
	_check(stun_plain > 0 and stun_gemmed == stun_plain, "Concussion no longer lengthens anything: hits never cause hitstun, only a stun (%d vs %d)" % [
		stun_gemmed, stun_plain])
	attributed.fighters[0].action = HAMMER.light_attack
	attributed.fighters[0].status = FighterState.Status.ACTION
	plain.fighters[0].action = HAMMER.light_attack
	plain.fighters[0].status = FighterState.Status.ACTION
	plain.fighters[0].chain_poise = -1
	attributed.fighters[0].chain_poise = -1
	_check(attributed.attack_poise(attributed.fighters[0]) == mini(plain.attack_poise(plain.fighters[0]) + 4, ActionData.Poise.ULTIMATE),
		"a large Poise adds 4 poise levels, up to the top")


func _test_projectile_speed() -> void:
	var plain := _sim(BOW)
	var fast := _sim(_with_attributes(BOW, [[&"fleetshot", 2]]))
	for s in [plain, fast]:
		s.fighters[1].pos = Vector2i(600 * CombatSim.UNITS_PER_PX, 0)
		_press_unique(s)
	_idle(plain, 30)
	_idle(fast, 30)
	_check(not plain.projectiles.is_empty() and not fast.projectiles.is_empty(), "the bow fires")
	if not plain.projectiles.is_empty() and not fast.projectiles.is_empty():
		_check(fast.projectiles[0].speed_percent == 148, "a large Fleetshot in a two-handed bow: arrows 48% faster")
		_check(fast.projectiles[0].pos.x > plain.projectiles[0].pos.x, "and they get further")


func _test_super_gain_attributes() -> void:
	var plain := _sim(HAMMER)
	var sim := _sim(_with_attributes(HAMMER, [[&"surge", 2]]))
	for s in [plain, sim]:
		_press(s, true)
		_idle(s, 40)
	var diff: int = sim.fighters[0].super_milli - plain.fighters[0].super_milli
	_check(diff == 8 * CONFIG.super_bar_size * 10, "a large Surge adds 8%% of a bar per hit (%d)" % diff)


func _test_chest_attributes() -> void:
	var kinds := {}
	var faces := {}
	var rarities := {}
	for seed_value in 400:
		var loot := ChestRoller.roll(CHEST_CONFIG, POOL, 1, 1, &"barbarian", seed_value, 0)
		for piece in loot.gear:
			rarities[piece.rarity] = true
			_check(piece.attributes.size() == TABLE.slots(piece.rarity), "a dropped piece rolls one attribute per rarity step")
			var seen := {}
			for code in piece.attributes:
				_check(not seen.has(TABLE.kind_of(code)), "a piece never rolls one kind twice")
				seen[TABLE.kind_of(code)] = true
				kinds[TABLE.kind_of(code)] = true
				faces[TABLE.attribute_of(code).face] = true
				_check(TABLE.attribute_of(code).face == GearAttributes.face_of(piece.item), "a piece rolls the attributes of its face")
	_check(rarities.size() == 3, "Normal, Uncommon and Rare all drop")
	_check(kinds.size() >= 30, "most kinds drop (%d of 47)" % kinds.size())
	_check(faces.size() == 2, "weapon and armor attributes both drop")
	var again := ChestRoller.roll(CHEST_CONFIG, POOL, 1, 1, &"barbarian", 3, 0)
	var twice := ChestRoller.roll(CHEST_CONFIG, POOL, 1, 1, &"barbarian", 3, 0)
	var same := again.gear.size() == twice.gear.size()
	for k in again.gear.size():
		same = same and again.gear[k].attributes == twice.gear[k].attributes and again.gear[k].rarity == twice.gear[k].rarity
	_check(same, "the same seed rolls the same attributes")
	# The boss room's gear is at least Uncommon, so it has an attribute.
	var boss := ChestRoller.roll(CHEST_CONFIG, POOL, 4, 30, &"barbarian", 5, 0, true)
	_check(boss.gear.slice(boss.gear.size() - CHEST_CONFIG.boss_gear_rolls).all(func(p): return p.rarity >= 1 and p.attributes.size() >= 1),
		"the boss room's pieces come with attributes")


func _test_saving() -> void:
	var sheet := CharacterSheet.new()
	sheet.start_as(preload("res://data/archetypes/barbarian.tres"))
	var maul: WeaponData = _with_attributes(MAUL, [[&"swiftness", 1]])
	var cap: ArmorData = _with_attributes(HELM, [[&"vitality", 0]])
	sheet.owned.append(maul)
	sheet.owned.append(cap)
	sheet.weapons[0] = maul
	sheet.armor[ArmorData.Slot.HELM] = cap
	var back := CharacterSheet.from_dict(JSON.parse_string(JSON.stringify(sheet.to_dict())))
	_check(back.weapons[0] != null and back.weapons[0].attributes == maul.attributes and back.weapons[0] in back.owned,
		"worn attributed weapon is saved and is the owned piece")
	_check(back.armor[ArmorData.Slot.HELM] != null and back.armor[ArmorData.Slot.HELM].attributes == cap.attributes, "worn attributed armor saved")
	var sent := CharacterSheet.from_code(sheet.to_code(), CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new())
	_check(sent.weapons[0] != null and sent.weapons[0].attributes == maul.attributes, "a character sent as text keeps its worn attributes")
	# Replace a piece everywhere.
	var swapped: WeaponData = _with_attributes(MAUL, [[&"poise", 0]])
	sheet.replace_item(maul, swapped)
	_check(sheet.weapons[0] == swapped and swapped in sheet.owned and maul not in sheet.owned, "replace_item swaps owned and worn")
	# The account.
	var chest := AccountChest.new()
	chest.gold = 321
	var piece := LootItem.new(HAMMER, 2, &"barbarian")
	piece.attributes = [_code(&"lifesteal", 1)]
	piece.gear_level = 4
	chest.pieces.append(piece)
	var again := AccountChest.new()
	AccountStore.from_dict(JSON.parse_string(JSON.stringify(AccountStore.to_dict(chest))), again)
	_check(again.gold == 321, "gold saved")
	_check(again.pieces.size() == 1 and again.pieces[0].attributes == piece.attributes and again.pieces[0].gear_level == 4
		and again.pieces[0].item == HAMMER and again.pieces[0].rarity == 2, "chest pieces saved with attributes")


## What the attributes on worn gear add up to, by where they work.
const TrainingMenuScript := preload("res://scripts/game/training_menu.gd")


func _test_attributes_summary() -> void:
	var lifesteal := -1
	for k in TABLE.code_count():
		if TABLE.effect_of(k) == AttributeData.Effect.LIFESTEAL and TABLE.size_of(k) == 0:
			lifesteal = k
	var weapon: WeaponData = load("res://data/weapons/thornroot_cudgel/crooked_branch.tres")
	var two: Array[int] = [lifesteal, lifesteal]
	var single: Array[int] = [lifesteal]
	var a := GearInstance.make(weapon, 2, two, 0)
	var b := GearInstance.make(weapon, 2, single, 0)
	var one := GearAttributes.summary([a])
	var both := GearAttributes.summary([a, b])
	_check(one.size() == 1 and both.size() == 1, "attributes of one effect make one line")
	_check(one[0] != both[0], "and the line shows the total (%s, then %s)" % [one[0], both[0]])
	_check(GearAttributes.summary([weapon]).is_empty() and GearAttributes.summary([null]).is_empty(), "a piece without attributes adds no line")
	var p: FighterStats = load("res://data/fighters/player.tres").duplicate()
	_check(GearAttributes.worn_summary(p).is_empty(), "a fighter without attributes shows none")
	p.weapon = a
	var lines := GearAttributes.worn_summary(p)
	_check(lines.size() == 1 and lines[0].begins_with("Weapons: "), "a weapon's attributes show under Weapons: %s" % ", ".join(lines))
	_check(TrainingMenuScript.attributes_text(p) != "None" and TrainingMenuScript.attributes_text(load("res://data/fighters/player.tres")) == "None", "the Character tab's Attributes line")
