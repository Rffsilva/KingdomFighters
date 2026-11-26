class_name DevTools
extends RefCounted
## Dev-only playtest helpers (2026-11-01): set a level, grant gold, jewels and
## gear, open dungeon floors, heal and kill everything, so a playtest can
## sample the game at any level fast. The rules live here (testable headless);
## `DevPanel` is the panel that calls them. Off unless the page has `?dev=1`
## (web build) or the game runs with `--dev`; players on `live` never see it.
## See docs/dev-tools.md.

const ARG := "--dev"
const QUERY := "dev"
const CHEST: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")


## Whether the dev panel is on this run.
static func enabled() -> bool:
	if OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search).get('%s') || '')" % QUERY, true)
		return str(raw) == "1"
	return ARG in OS.get_cmdline_args()


## Sets `sheet` to level `lvl` (1 to the maximum) with no XP toward the next.
## Going up leaves the new levels' stat points waiting at the
## Trainer, as a real level-up does; going down drops the pending ones.
static func set_level(sheet: CharacterSheet, lvl: int, rules: StatRules) -> void:
	lvl = clampi(lvl, 1, rules.max_level)
	sheet.picked_level = mini(sheet.picked(), lvl)
	sheet.level = lvl
	sheet.xp = 0


## Adds `amount` XP the way a dungeon does. Returns the levels gained.
static func add_xp(sheet: CharacterSheet, amount: int, rules: StatRules, config: XpConfig) -> int:
	return sheet.gain_xp(amount, rules, config)


## Puts every tier `tier` weapon and armor piece of the character's archetype
## in the Armory as Rare pieces (2 attributes), as far as it has room. Returns
## how many went in.
static func grant_gear(chest: AccountChest, archetype: StringName, tier: int) -> int:
	var entry := POOL.entry_of(archetype)
	if entry == null:
		return 0
	var added := 0
	for weapon in [true, false]:
		for item in entry.candidates(weapon):
			if item.tier != tier or not CHEST.armory_has_room(chest.pieces.size()):
				continue
			chest.pieces.append(LootItem.new(item, 2, archetype))
			added += 1
	return added


static func grant_gold(chest: AccountChest, amount: int) -> void:
	chest.gold += maxi(amount, 0)


## Gold into the Kingdom's treasury (the device's own), as income with a ledger line: to try hiring at the Marshal.
static func grant_treasury(chest: AccountChest, amount: int, at := 0) -> void:
	chest.realm.earn("Dev gift", maxi(amount, 0), at, KINGDOM)


## `each` jewels of every kind (Power, Chance, Chaos).
static func grant_jewels(chest: AccountChest, each: int) -> void:
	for i in chest.jewels.size():
		chest.jewels[i] += maxi(each, 0)


## Opens dungeon `index` (0 based, DungeonRun.THEMES) to `sheet` with all its
## floors open: every dungeon before it is cleared, and so are the floors
## before its last one.
static func open_dungeon(sheet: CharacterSheet, index: int) -> void:
	index = clampi(index, 0, DungeonRun.THEMES.size() - 1)
	for i in index:
		sheet.record_clear(DungeonRun.THEMES[i].id, DungeonRun.THEMES[i].floor_count())
	var theme: DungeonTheme = DungeonRun.THEMES[index]
	if theme.floor_count() > 1:
		sheet.record_clear(theme.id, theme.floor_count() - 1)


## Opens the Deep to `sheet` at Depth `depth` (1 to the last built one): level 30, every dungeon cleared, the open
## Depth set, so the Gatekeeper offers it. Returns the Depth opened.
static func open_deep(sheet: CharacterSheet, depth: int, rules: StatRules) -> int:
	set_level(sheet, rules.max_level, rules)
	for theme in DungeonRun.THEMES:
		sheet.record_clear(theme.id, theme.floor_count())
	var config: DeepConfig = DeepRules.CONFIG
	sheet.deep_open = clampi(depth, 1, config.last_depth)
	return sheet.deep_open


## Fills fighter `index` with Health and dodge charges.
static func refill(sim: CombatSim, index: int) -> void:
	var f := sim.fighters[index]
	if f.status == FighterState.Status.KO:
		return
	f.health_milli = f.max_health() * 1000
	f.dodge_charges = sim.rules.dodge_charges


## Defeats every fighter that is not on fighter `me`'s team and still stands.
## Returns how many.
static func kill_all(sim: CombatSim, me: int) -> int:
	var count := 0
	var team := sim.fighters[me].stats.team
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if i == me or f.stats.team == team or f.status == FighterState.Status.KO \
				or f.health_milli <= 0 or f.is_tombstone():
			continue
		f.barrier_milli = 0
		sim.hazard_hit(i, f.max_health() + 1)
		count += 1
	return count
