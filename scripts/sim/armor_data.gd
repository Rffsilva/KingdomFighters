class_name ArmorData
extends Resource
## One piece of armor. Each fighter has 4 armor slots: helm, gloves, chest
## and pants. Stats are a first pass and will change.

enum Slot { HELM, GLOVES, CHEST, PANTS }
## Loot rarity: Normal items have no enchant slots.
enum Rarity { NORMAL, UNCOMMON, RARE, LEGENDARY }
## Armor types (see docs/design/soft-classes/defenses.md). Each requires its
## stat (a hybrid both of its stats). NONE: untyped pieces from before the
## armor types (leather), no requirement. The pure types: PLATE (Strength)
## gives defense, ARCANE (Intelligence) Barrier, DUELIST (Dexterity) Glancing
## Blows, VESTMENTS (Spirit) Health. The 6 hybrids give
## the defenses of both their stats.
enum ArmorType { NONE, PLATE, ARCANE, DUELIST, VESTMENTS, BRIGANDINE, TEMPLAR_MAIL,
	BARKHIDE, SHADOWWEAVE, RUNECLOTH, PILGRIM_WRAPS }

## The stats each armor type requires, in ArmorType order.
const TYPE_STATS := [[], [&"strength"], [&"intelligence"], [&"dexterity"], [&"spirit"],
	[&"strength", &"dexterity"], [&"strength", &"spirit"], [&"strength", &"intelligence"],
	[&"intelligence", &"dexterity"], [&"intelligence", &"spirit"], [&"dexterity", &"spirit"]]
const TYPE_NAMES := ["Untyped", "Plate", "Arcane", "Duelist", "Vestments", "Brigandine",
	"Templar Mail", "Barkhide", "Shadowweave", "Runecloth", "Pilgrim Wraps"]
const STAT_ABBREVIATIONS := {&"strength": "Str", &"intelligence": "Int", &"dexterity": "Dex", &"spirit": "Spirit"}

## Also names the item's art folder (art/armor/<id>/) unless art_id is set.
@export var id: StringName
## The art folder to draw instead of the id's (pieces sharing a look, like the
## armor tiers). Empty = the id.
@export var art_id: StringName
@export var display_name: String
@export var slot: Slot = Slot.CHEST
@export var rarity: Rarity = Rarity.NORMAL
@export var armor_type: ArmorType = ArmorType.NONE
## Points needed in the armor type's stat (in each of a hybrid's two stats).
## Below it the piece gives nothing (it's a gate only: more of the stat doesn't
## make it stronger).
@export var requirement := 0
## The gear tier (decided 2026-10-25): 1 to 4, each archetype's named sets
## with their own looks, a higher tier needing more of the stat and giving
## more (docs/design/equipment-and-loot.md, Gear tiers). 0 = not a tiered
## piece (the generic Light to Fortified pieces, soldier gear).
@export var tier := 0
## Soldier gear (decided 2026-10-25): worn by one unit type (UnitData's armor
## pieces) so soldiers are easy to tell apart. Kept out of the training
## catalog, so the gear chest, Presets and level-up pools never offer it.
@export var soldier_gear := false
## The unit type (Grunt, Champion, Elite) of a race's own soldier armor, see RaceData.soldier_armor; empty for the
## shared pieces.
@export var soldier_unit: StringName = &""
## Gear instance (see GearInstance and WeaponData): the attribute codes in its
## slots (`rarity` sets how many), the +level and the data file it is a copy of.
@export var attributes: Array[int] = []
@export var gear_level := 0
@export var source_path := ""
## Boss unique (docs/design/boss-uniques.md): the UniqueData id this piece is, empty for a normal piece.
@export var unique_id: StringName = &""
## The piece's cut (docs/content/gear-cuts-spec.md): a class play style (a CutData id) that adds two lines and, with
## more pieces of it, a set bonus. In a data file it is the class's default cut; an owned copy may carry another of
## the class's three. Empty = none (generic and soldier pieces, uniques not set yet).
@export var cut: StringName = &""

@export_group("Stats")
## Adds to the wearer's total defense, which reduces the damage they take
## (see SimConfig.defense_scale).
@export var defense := 0
## Max Barrier it adds: a shield over Health that soaks damage and refills
## after a while without taking any (see StatRules, Barrier).
@export var barrier := 0
## Delayed damage: percent of the Health damage from hits that becomes
## Delayed damage instead, taken a share at a time and reduced by dealing
## damage (see StatRules, Delayed damage).
@export var glancing_percent := 0
## Percent Health it gives (decided 2026-10-31: no armor gives flat Health, the
## Vestments types give a share of the wearer's max Health instead).
@export var health_percent := 0
## Retired flat Health: no longer counted anywhere. Kept only so old saved pieces
## still load; the data files use `health_percent`.
@export var health := 0
## Counts toward equip weight, limited by carry capacity.
@export var weight := 0
## How its values grow with the wearer's stat (the gear tiers, 2026-10-25):
## hundredths of a percent per effective point
## in the armor type's stat, a hybrid's two stats averaged. 25 = +0.25% a
## point, about +21% at 90. 0 = its values stay flat.
@export var scaling := 0


## `value` (one of the piece's stats) grown by its scaling for wearer `s`,
## counted by `rules` (the default StatRules without one).
func scaled(value: int, s: FighterStats, rules: StatRules = null) -> int:
	return (scaled_hundredths(value, s, rules) + 50) / 100


## `scaled`, in hundredths: the totals add pieces up in hundredths before
## rounding to the nearest, so an Increase defenses attribute isn't lost to rounding on the
## small values (Delayed damage is a few percent a piece).
func scaled_hundredths(value: int, s: FighterStats, rules: StatRules = null) -> int:
	var growth := 10000
	var stats := required_stats()
	if scaling != 0 and value != 0 and not stats.is_empty():
		var r := rules if rules else StatRules.new()
		var milli := 0
		for stat in stats:
			milli += r.effective_milli(int(s.get(stat)))
		milli /= stats.size()
		growth += milli * scaling / 1000
	var level := GearLevels.percent(self)
	# Increase defenses attributes (Bulwark): a multiplier on top of every value the
	# piece gives, scaling included; then the upgrade level, on top of everything.
	# Without a attribute the value is cut to whole numbers at each step as it always
	# was; with one it keeps its fractions.
	var attribute := GearAttributes.sum(self, AttributeData.Effect.INCREASE_DEFENSES)
	if attribute == 0:
		return value * growth / 10000 * level / 100 * 100
	return value * growth * (100 + attribute) * level / 1000000


## The stats the armor type requires (none for untyped pieces).
func required_stats() -> Array:
	return TYPE_STATS[armor_type]


static func type_name(t: ArmorType) -> String:
	return TYPE_NAMES[t]


## The requirement as shown in menus, e.g. "Int 30 / Prec 30" ("" for none).
func requirement_text() -> String:
	var parts: PackedStringArray = []
	for stat in required_stats():
		parts.append("%s %d" % [STAT_ABBREVIATIONS[stat], requirement])
	return " / ".join(parts)


## The folder its art is in (art/armor/<this>/).
func art_folder() -> StringName:
	return art_id if art_id != &"" else id
