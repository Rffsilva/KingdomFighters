extends SceneTree
## Headless tests for the Jewels of Upgrade and Shuffle (docs/design/equipment-and-loot.md,
## Attributes). Run with:
##   godot --headless --path . --script res://tests/test_gear_craft.gd

const TABLE: AttributeTable = preload("res://data/attributes/attribute_table.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const UP := ChestLoot.Jewel.UPGRADE
const SHUF := ChestLoot.Jewel.SHUFFLE

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	var chest := AccountChest.new()
	var craft := GearCraft.new(chest)
	var piece := LootItem.new(HAMMER, 0, &"barbarian")
	_check(craft.can_upgrade(piece) == GearCraft.Result.NO_JEWEL, "no Jewel of Upgrade, no upgrade")
	chest.jewels[UP] = 3
	chest.jewels[SHUF] = 2
	_check(craft.upgrade(piece, 1) == GearCraft.Result.OK and piece.rarity == 1 and piece.attributes.size() == 1, "Upgrade: Normal to Uncommon with 1 attribute")
	_check(TABLE.attribute_of(piece.attributes[0]).face == AttributeData.Face.WEAPON, "a weapon rolls a weapon attribute")
	_check(craft.upgrade(piece, 2) == GearCraft.Result.OK and piece.rarity == 2 and piece.attributes.size() == 2, "Upgrade: Uncommon to Rare with 2")
	_check(TABLE.kind_of(piece.attributes[0]) != TABLE.kind_of(piece.attributes[1]), "never the same kind twice")
	_check(craft.can_upgrade(piece) == GearCraft.Result.MAXED and craft.upgrade(piece, 3) == GearCraft.Result.MAXED, "a Rare piece can't take it")
	_check(chest.jewels[UP] == 1, "a jewel is spent only when it works")
	# Shuffle.
	var before: Array[int] = piece.attributes.duplicate()
	_check(craft.can_shuffle(piece, 5) == GearCraft.Result.BAD_INDEX, "no such attribute")
	_check(craft.shuffle(piece, 1, 7) == GearCraft.Result.OK, "Shuffle works")
	_check(piece.attributes[0] == before[0] and TABLE.kind_of(piece.attributes[1]) != TABLE.kind_of(before[1]), "only the chosen attribute changes, into a new kind")
	_check(TABLE.kind_of(piece.attributes[1]) != TABLE.kind_of(piece.attributes[0]), "and not into one the piece has")
	_check(chest.jewels[SHUF] == 1, "Shuffle spends a jewel")
	chest.jewels[SHUF] = 0
	_check(craft.shuffle(piece, 0, 1) == GearCraft.Result.NO_JEWEL, "no Jewel of Shuffle, no shuffle")
	# An armor piece rolls armor attributes; the same seed rolls the same attribute.
	var cap: ArmorData = load("res://data/armor/leather/helm.tres")
	var a := LootItem.new(cap, 0, &"barbarian")
	var b := LootItem.new(cap, 0, &"barbarian")
	chest.jewels[UP] = 2
	craft.upgrade(a, 99)
	craft.upgrade(b, 99)
	_check(a.attributes == b.attributes and TABLE.attribute_of(a.attributes[0]).face == AttributeData.Face.ARMOR, "armor rolls armor attributes, the seed decides")
	# An owned copy works the same.
	var mine: WeaponData = GearInstance.own(HAMMER)
	chest.jewels[UP] = 1
	_check(craft.upgrade(mine, 5) == GearCraft.Result.OK and mine.rarity == 1 and HAMMER.rarity == 0 and HAMMER.attributes.is_empty(),
		"an owned copy changes, the shared data does not")
	# A boss unique: Shuffle rerolls its attribute, Upgrade never raises it.
	var uniques: UniqueTable = Uniques.TABLE
	_check(not uniques.uniques.is_empty(), "there are uniques to test")
	for u in uniques.uniques:
		var unique_piece := LootItem.new(u.piece, 3, u.archetype)
		var rolled: Array[int] = ChestRoller._roll_attributes(DungeonRng.new(11), preload("res://data/loot/chest_config.tres"), u.piece, 3, null)
		unique_piece.attributes = rolled.duplicate()
		chest.jewels[UP] = 1
		chest.jewels[SHUF] = 1
		_check(craft.can_upgrade(unique_piece) == GearCraft.Result.MAXED, "%s: a unique can't be raised by the Jewel of Upgrade" % u.id)
		if rolled.is_empty():
			_failures.append("%s rolls no attribute to shuffle" % u.id)
			continue
		_check(craft.shuffle(unique_piece, 0, 3) == GearCraft.Result.OK, "%s: Shuffle rerolls a unique's attribute" % u.id)
		_check(TABLE.kind_of(unique_piece.attributes[0]) != TABLE.kind_of(rolled[0]) and unique_piece.attributes.size() == rolled.size(),
			"%s: into another kind, the count unchanged" % u.id)
		_check(unique_piece.rarity == 3 and unique_piece.item == u.piece, "%s: it stays the unique it was" % u.id)
	# The jewels drop and save.
	var found := false
	for seed_value in 600:
		var loot := ChestRoller.roll(preload("res://data/loot/chest_config.tres"), preload("res://data/loot/gear_pool.tres"), 4, 30,
			ChestConfig.Difficulty.EASY, &"barbarian", seed_value, 0, true)
		found = found or loot.jewels[UP] > 0 or loot.jewels[SHUF] > 0
	_check(found, "the new jewels drop from the deeper chests")
	var again := AccountChest.new()
	chest.jewels[SHUF] = 4
	AccountStore.from_dict(JSON.parse_string(JSON.stringify(AccountStore.to_dict(chest))), again)
	_check(again.jewels == chest.jewels, "the jewels are saved")
	if _failures.is_empty():
		print("test_gear_craft: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
