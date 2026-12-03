class_name DungeonRewards
extends RefCounted
## What a dungeon run pays into an account's vault, decided on the server
## (docs/design/server.md, dungeon runs on the server). Works on the vault's
## documents (AccountVault: the roster and the chest as dictionaries), so the
## numbers a client sends later can't make a character stronger than what was
## granted here.

const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")


## The gold each party member keeps from a pool of `pool` when the dungeon is
## cleared: an even split, the remainder lost (nothing when not cleared).
static func gold_share(pool: int, party_size: int, cleared: bool) -> int:
	return pool / maxi(party_size, 1) if cleared else 0


## Adds `xp` and `gold` to the character in `slot` and the chest. Returns the
## levels the XP gave, or -1 when there is no character in the slot.
## `xp_tenths` is the Kingdom's Eager pupil passive (ServerState.xp_tenths), never a device's.
static func grant(vault: Dictionary, slot: int, xp: int, gold: int, xp_tenths := 0, renown_percent := 0) -> int:
	var sheet := _sheet(vault, slot)
	if sheet == null:
		return -1
	var levels := 0
	if xp > 0:
		CharacterSheet.feast_renown = renown_percent
		levels = sheet.gain_xp(xp, AccountVault.rules(), XP_CONFIG, xp_tenths)
	_put_sheet(vault, slot, sheet)
	if gold > 0:
		var chest := AccountChest.new()
		AccountStore.from_dict(vault.chest, chest)
		chest.gold += gold
		_put_chest(vault, chest)
	return levels


## Breaks the end chest for the character in `slot`: rolls its loot from the
## dungeon (`level`, `seed_value`, whether the boss room was cleared)
## and puts the gear in the Armory (sold when it is full). Returns {loot: ChestLoot, result: the
## chest's receive() answer}, or {} when the slot is empty.
static func chest(vault: Dictionary, slot: int, party_slot: int, level: int, gear_level: int, seed_value: int, boss_cleared: bool, fighters := 0, boss_id: StringName = &"", boss_kills: Array = [], survivors := false, deep_depth := 0, deep_first := false, perks: Dictionary = {}) -> Dictionary:
	var sheet := _sheet(vault, slot)
	if sheet == null:
		return {}
	var account := AccountChest.new()
	AccountStore.from_dict(vault.chest, account)
	var misses := int(account.unique_misses.get(boss_id, 0))
	var misses_by := {}
	for b in boss_kills:
		misses_by[str(b)] = int(account.unique_misses.get(StringName(str(b)), 0))
	var loot := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, level, gear_level, sheet.archetype, seed_value, party_slot, boss_cleared, sheet.fighter_stats(), fighters,
		boss_id, misses, boss_kills, misses_by, survivors, deep_depth, deep_first, perks)
	var result := account.receive(loot, CHEST_CONFIG)
	_put_chest(vault, account)
	return {"loot": loot, "result": result, "misses": misses, "misses_by": misses_by}


## Writes down that the character in `slot` cleared the floor that plays dungeon level `level`
## of dungeon `theme_id` (a chest only opens on a clear).
static func record_clear(vault: Dictionary, slot: int, theme_id: StringName, level: int) -> void:
	var sheet := _sheet(vault, slot)
	if sheet == null:
		return
	for theme in DungeonRun.THEMES:
		if theme.id == theme_id and sheet.record_clear(theme_id, theme.floor_of_level(level)):
			_put_sheet(vault, slot, sheet)


## Writes down a clear of the Deep's Depth `depth` for the character in `slot` (in time or late) and says what the chest
## pays: {depth, first}. A Depth the vault's character has not opened pays as a plain boss floor (`depth` 0): what a
## client says about its Depths is never trusted over the vault.
## A clear of this `week`'s Depth (`weekly_ticks` > 0: the clear time, in time, with the week's `seed_value`) is the
## character's best time of the week when it beats the one kept; `weekly` says the time that is on the character now.
static func deep_clear(vault: Dictionary, slot: int, depth: int, in_time: bool, seed_value := 0, week := 0, weekly_ticks := 0) -> Dictionary:
	var sheet := _sheet(vault, slot)
	if sheet == null or depth <= 0 or depth > DeepRules.open_depth(sheet):
		return {"depth": 0, "first": false, "weekly": 0}
	var done := DeepRules.record(sheet, depth, in_time)
	var weekly := 0
	if in_time and weekly_ticks > 0 and DeepRules.CONFIG.is_weekly(depth, seed_value, week):
		DeepRules.record_weekly(sheet, depth, seed_value, week, weekly_ticks)
		weekly = sheet.weekly_best(week)
	_put_sheet(vault, slot, sheet)
	return {"depth": depth, "first": done.first, "weekly": weekly}


## The named race Fighters guarding the chests of dungeon level `level` of
## theme `theme_id` (their chest adds rolls), 0 for an unknown theme.
static func fighters_guarding(theme_id: StringName, level: int) -> int:
	for theme in DungeonRun.THEMES:
		if theme.id == theme_id:
			return theme.fighters_guarding(level)
	return 0


## The level of the character in `slot` (1 when there is none).
static func level_of(vault: Dictionary, slot: int) -> int:
	var sheet := _sheet(vault, slot)
	return sheet.level if sheet != null else 1


static func _sheet(vault: Dictionary, slot: int) -> CharacterSheet:
	var slots: Array = vault.roster.get("slots", [])
	if slot < 0 or slot >= slots.size() or not slots[slot] is Dictionary:
		return null
	return CharacterSheet.from_dict(slots[slot])


static func _put_sheet(vault: Dictionary, slot: int, sheet: CharacterSheet) -> void:
	sheet.saved_at = int(Time.get_unix_time_from_system())
	vault.roster.slots[slot] = sheet.to_dict()


static func _put_chest(vault: Dictionary, chest: AccountChest) -> void:
	chest.saved_at = int(Time.get_unix_time_from_system())
	vault.chest = AccountStore.to_dict(chest)
