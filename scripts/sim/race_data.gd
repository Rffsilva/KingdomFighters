class_name RaceData
extends Resource
## A race (docs/design/races.md): multipliers on top of the humans, who are
## 100% on every stat and the frame of reference. Each stat is a percent of
## what a human of the same level, stats and gear has. Unit types
## (UnitData) stack on top of it. Which races are in budget is checked by
## RaceBudget (data/races/budget.tres), listed in docs/content/race-charts.md.

## The 8 stats of the race star chart, in chart order. Each has a
## `<key>_percent` variable below.
const STATS: Array[StringName] = [&"health", &"recharge", &"dodge", &"spirit", &"damage", &"speed",
	&"size", &"carry_weight"]
const STAT_NAMES: Array[String] = ["Health", "Recharge", "Dodge", "Spirit", "Damage", "Speed", "Size",
	"Carry Weight"]

@export var id: StringName
@export var display_name: String
@export_multiline var description := ""

@export_group("Star chart (percent of a human)")
## The amount of Health.
@export var health_percent := 100
## How fast Specials come back (their cooldown divides by this percent).
@export var recharge_percent := 100
## How fast the dodge's charges come back (percent: 120 = a charge in 1/1.2 of the time).
@export var dodge_percent := 100
## The Super gauge's capacity and how fast it fills.
@export var spirit_percent := 100
## Everything the race deals: attacks, Skills and projectiles.
@export var damage_percent := 100
## A multiplier on movement speed and action speed (on top of Speed).
@export var speed_percent := 100
## Body size: the hitbox, the drawn body and the reach of attacks and Skills.
@export var size_percent := 100
## A multiplier on carry capacity: how heavy an armor the race can carry.
@export var carry_weight_percent := 100

@export_group("Soldier gear")
## The weapons the race's soldiers carry. Each names the unit type that
## carries it (WeaponData.soldier_unit); a unit type with several (the Grunt's
## cleaver and bow) takes them by variant (FighterStats.equipped_as_soldier).
@export var soldier_weapons: Array[WeaponData] = []
## The armor the race's soldiers wear in place of the unit type's shared pieces (ArmorData.soldier_unit names the
## unit type, ArmorData.slot the piece). Empty: the unit type's own.
@export var soldier_armor: Array[ArmorData] = []

@export_group("Passive")
## The race's one unique ability. Flavor, outside the budget (decided
## 2026-10-24); the numbers it uses are below.
@export var passive_name := ""
@export_multiline var passive_text := ""
## The dodge's distance, in percent (goblins' dash is 20% faster: 120).
@export var dodge_distance_percent := 100
## Ticks a defeated fighter of the race lies as a pile of bones before it gets
## up again (skeletons: 5 seconds, 300), unless the bones are hit first. 0: the
## race stays down.
@export var revive_ticks := 0
## The Health, in percent of its maximum, it gets up with.
@export var revive_health_percent := 50
## Bloodrage (orcs): the percent of damage the race deals while its Health is
## under `rage_below_health_percent` of its maximum. 100: no rage.
@export var rage_damage_percent := 100
@export var rage_below_health_percent := 50
## Regeneration (trolls): Health regained every second, in percent of the maximum.
@export var regen_percent_per_second := 0
## Searing Touch (demons): a status every hit of the race puts on its target when the
## attack has no status of its own, and the target has none running.
@export var touch_status: BuffData
## Dragon Scales: the percent of the damage taken (after armor) the race keeps. 100: all.
@export var damage_taken_percent := 100


## The soldier weapons of unit type `unit_id`, in order.
## `dungeon_only` leaves out the weapons that don't spawn in dungeons.
func soldier_weapons_for(unit_id: StringName, dungeon_only := false) -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for w in soldier_weapons:
		if w.soldier_unit == unit_id and (w.spawns_in_dungeons or not dungeon_only):
			out.append(w)
	return out


## The race's archer weapon for unit type `unit_id` (the one with `archer` set), or null.
func archer_weapon_for(unit_id: StringName) -> WeaponData:
	for w in soldier_weapons:
		if w.soldier_unit == unit_id and w.archer:
			return w
	return null


## The race's armor pieces for unit type `unit_id`, in no order (each has its slot).
func soldier_armor_for(unit_id: StringName) -> Array[ArmorData]:
	var out: Array[ArmorData] = []
	for a in soldier_armor:
		if a.soldier_unit == unit_id:
			out.append(a)
	return out


## The percent of stat `key` (one of STATS).
func percent_of(key: StringName) -> int:
	return int(get(String(key) + "_percent"))
