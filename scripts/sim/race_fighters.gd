class_name RaceFighters
extends RefCounted
## Builds the named Fighters of the races (docs/design/races.md, Race
## Fighters) at a monster level: the stats a player of that level would have in
## the Fighter's archetype, its gear tier, gems and upgrade level, and its
## Skills with their upgrades, all from RaceFighterRules. Deterministic: the
## same Fighter at the same level is the same everywhere.

const RULES: RaceFighterRules = preload("res://data/race_fighters/rules.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const STAT_KEYS := [&"strength", &"intelligence", &"dexterity", &"spirit", &"speed", &"carry_weight", &"vitality"]
const ARMOR_KEYS := [&"helm", &"gloves", &"chest", &"pants"]


static func stat_rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


## The Fighters of `race_id`, in the order of the roster.
static func of_race(race_id: StringName) -> Array[RaceFighterData]:
	var out: Array[RaceFighterData] = []
	for f in RULES.fighters:
		if f.race == race_id:
			out.append(f)
	return out


static func find(id: StringName) -> RaceFighterData:
	for f in RULES.fighters:
		if f.id == id:
			return f
	return null


## The `key`th Fighter of `race_id` (round, so any number works), null when
## the race has none.
static func pick(race_id: StringName, key: int) -> RaceFighterData:
	var list := of_race(race_id)
	return null if list.is_empty() else list[posmod(key, list.size())]


## The name card shown when a Fighter wakes: "Nix Knifewhisper, the Ratcatcher: "Quiet now..."".
static func name_card(id: StringName) -> String:
	var f := find(id)
	if f == null:
		return ""
	return "%s, %s%s" % [f.display_name, f.epithet, ": \"%s\"" % f.intro if f.intro != "" else ""]


static func tier_at(level: int) -> int:
	return maxi(RaceFighterRules.reached(RULES.tier_levels, level), 1)


static func rarity_at(level: int) -> int:
	return RaceFighterRules.reached(RULES.rarity_levels, level)


static func attribute_size_at(level: int) -> int:
	return RaceFighterRules.reached(RULES.attribute_size_levels, level)


## The upgrade level (+0 to +12) of its gear at `level`.
static func gear_level_at(level: int) -> int:
	var top: int = stat_rules().max_level
	if level <= RULES.gear_level_from or top <= RULES.gear_level_from:
		return 0
	return mini((level - RULES.gear_level_from) * RULES.gear_level_max / (top - RULES.gear_level_from), RULES.gear_level_max)


## How many upgrade tiers its Skills have at `level` (0 to 3).
static func upgrade_tiers_at(level: int) -> int:
	return RaceFighterRules.reached(RULES.upgrade_levels, level)


## The stat points of a player at `level`, split by `f`'s weights.
static func stat_points(f: RaceFighterData, level: int) -> Array[int]:
	var total: int = clampi(level, 1, stat_rules().max_level) * stat_rules().stat_points_per_level
	var out: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	var given := 0
	var first := -1
	for k in STAT_KEYS.size():
		var weight: int = f.stat_weights[k] if k < f.stat_weights.size() else 0
		out[k] = total * weight / 100
		given += out[k]
		if first < 0 and weight > 0:
			first = k
	if first >= 0:
		out[first] += total - given
	return out


## The Skills of `list` (learned at `levels`) it has by `level`, in learning order.
static func learned(list: Array[ActionData], levels: Array[int], level: int) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for k in mini(RaceFighterRules.reached(levels, level), list.size()):
		out.append(list[k])
	return out


## The Fighter `f` at monster `level`, a copy of `base` of `race` and `unit`
## (the Fighter unit type) with its own name, stats, gear and Skills.
static func build(f: RaceFighterData, level: int, base: FighterStats, race: RaceData, unit: UnitData) -> FighterStats:
	var s := base.with_race(race, unit)
	s.display_name = f.display_name
	s.race_fighter = f.id
	s.level = clampi(level, 1, stat_rules().max_level)
	var points := stat_points(f, s.level)
	for k in STAT_KEYS.size():
		s.set(STAT_KEYS[k], points[k])
	_wear(f, s)
	_learn(f, s)
	return s


static func _wear(f: RaceFighterData, s: FighterStats) -> void:
	var entry := POOL.entry_of(f.archetype)
	if entry == null:
		return
	var tier := tier_at(s.level)
	var rarity := rarity_at(s.level)
	var gear_level := gear_level_at(s.level)
	var size := attribute_size_at(s.level)
	var main := _weapon(entry, f.main_family, tier)
	var off := _weapon(entry, f.off_family, tier) if f.off_family != &"" else null
	if main:
		s.weapon = WeaponPicks.baked(GearInstance.make(main, rarity, _gems(f.weapon_attributes, rarity, size), gear_level), f.ender_pick, f.unique_pick)
	if main and main.two_handed:
		off = null
	s.off_hand = GearInstance.make(off, 0, [], gear_level) if off else null
	var pieces: Array = []
	for slot in 4:
		var piece := _armor(entry, tier, slot)
		pieces.append(GearInstance.make(piece, rarity, _gems(f.armor_attributes, rarity, size), gear_level) if piece else null)
	var fitted := CharacterSheet.fit_armor(pieces, stat_rules().carry_capacity(s))
	for slot in 4:
		s.set(ARMOR_KEYS[slot], fitted[slot])


## The weapon of `family` at the tier nearest `tier` (the lower one when two are
## as near).
static func _weapon(entry: GearPoolEntry, family: StringName, tier: int) -> WeaponData:
	var best: WeaponData = null
	for w in entry.weapons:
		if w.family_id() != family:
			continue
		if best == null or absi(w.tier - tier) < absi(best.tier - tier) \
				or (absi(w.tier - tier) == absi(best.tier - tier) and w.tier < best.tier):
			best = w
	return best


static func _armor(entry: GearPoolEntry, tier: int, slot: int) -> ArmorData:
	var best: ArmorData = null
	for a in entry.armor:
		if a.slot != slot:
			continue
		if best == null or absi(a.tier - tier) < absi(best.tier - tier) \
				or (absi(a.tier - tier) == absi(best.tier - tier) and a.tier < best.tier):
			best = a
	return best


## The gem codes for a piece with `rarity`: one gem per slot, `ids` in turn, at `size`.
static func _gems(ids: Array[StringName], rarity: int, size: int) -> Array[int]:
	var out: Array[int] = []
	if ids.is_empty():
		return out
	var table := GearAttributes.TABLE
	for slot in table.slots(rarity):
		var id := ids[slot % ids.size()]
		for kind in table.gems.size():
			if table.gems[kind].id == id:
				out.append(table.canonical(table.code(kind, size)))
	return out


static func _learn(f: RaceFighterData, s: FighterStats) -> void:
	var sp := learned(f.specials, RULES.special_levels, s.level)
	var su := learned(f.supers, RULES.super_levels, s.level)
	var ul := learned(f.ultimates, RULES.ultimate_levels, s.level)
	s.learned_specials = sp.duplicate()
	s.learned_supers = su.duplicate()
	# Its old Ultimates are 2-bar Supers now: learned, not equipped.
	s.learned_supers.append_array(ul)
	# It fights with the newest of each.
	s.specials = sp.slice(maxi(sp.size() - FighterStats.SPECIAL_SLOTS, 0))
	s.supers = su.slice(maxi(su.size() - FighterStats.SUPER_SLOTS, 0))
	var kit: Array[ActionData] = []
	kit.append_array(s.specials)
	kit.append_array(s.supers)
	s.free_skills = kit.duplicate()
	var picks := path_of(f.upgrade_path, upgrade_tiers_at(s.level))
	var upgrades := {}
	for skill in kit:
		if picks.is_empty():
			break
		if SkillUpgrades.valid(skill, picks):
			upgrades[skill.data_path()] = picks.duplicate()
	s.upgrades = upgrades
	SkillUpgrades.bake_kit(s, upgrades)


## The first `tiers` nodes of the upgrade path "a1m": ["a", "a1", "a1m"].
static func path_of(path: String, tiers: int) -> Array:
	var out := []
	for k in mini(tiers, path.length()):
		out.append(path.substr(0, k + 1))
	return out
