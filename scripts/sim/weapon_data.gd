class_name WeaponData
extends Resource
## A weapon's moveset: 3 attacks and 1 defense. Every weapon (and shield)
## has all four. Fists are used when no weapon is equipped.

@export var id: StringName
@export var display_name: String
## Two-handed weapons fill both hands: nothing goes in the off hand. One-handed
## ones can go in either hand; when dual wielding, the main hand gives the
## light and heavy, the off hand the medium and the defense.
@export var two_handed := false
## Shields go in the off hand. Their defense can be held into a block. (The
## shield look; every off hand blocks, see off_hand_kind.)
@export var is_shield := false
## Off hands (combat rework): what the item is, if it only goes in the off
## hand. They have no attacks of their own: they give the block (B), and their
## scaling does something for the block instead. A Shield's
## Strength cuts the Stamina each blocked hit costs, a Seal's Spirit the
## Stamina holding the block drains, a Catalyst's Intelligence widens the
## block's area and a Buckler's Dexterity speeds the block up.
enum OffHand { NONE, SHIELD, SEAL, CATALYST, BUCKLER }
@export var off_hand_kind: OffHand = OffHand.NONE

## Base damage. The weapon's own attacks and Melee and Ranged Skills deal a
## percent of it (ActionData.damage_percent); spells ignore it.
@export var damage := 10

## Points needed to wield it in each stat its scaling uses (decided
## 2026-10-14, built 2026-10-16 on the Characters screen; the sim doesn't
## check it). 0 = none.
@export var requirement := 0
## The gear tier (decided 2026-10-25): 1 to 4, each archetype's named
## weapons with their own looks, sharing their family's moves. A higher tier
## needs more of the stat and has a lower base damage and a higher scaling,
## about 10% stronger than the tier below once its requirement is met
## (tools/gen_gear_tiers.py). 0 = not a tiered weapon.
@export var tier := 0
## The weapon family a tiered weapon belongs to: its tier 2 weapon's id (the
## look's hold, the weapon's moves). Empty = its own id.
@export var family: StringName = &""
## Px added to where a projectile this weapon's wielder fires appears (on top of the
## projectile's own `spawn_distance`), so a bolt leaves the drawn hand or weapon tip
## instead of the body: a long weapon is held farther out. Set from the audit by
## tools/gen_projectile_offsets.py. Ground casts (far spawn distances) ignore it.
@export var projectile_offset := 0
## Soldier gear (decided 2026-10-25): the unit type (&"grunt", &"champion",
## &"elite") whose soldiers carry this weapon, so they are easy to tell apart.
## Empty = a normal weapon. Soldier weapons stay out of the training catalog,
## so the gear chest, Presets and level-up pools never offer them.
@export var soldier_unit: StringName = &""
## Archers are off for now (2026-10-25): false keeps a soldier weapon out of
## the dungeons' spawns (the Training Room dummy can still carry it).
@export var spawns_in_dungeons := true
## An archer's bow (2026-11-06): a soldier weapon that only the one archer of a pack carries
## (`DungeonRunner.monster_stats` with `spawn.archer`), and that waits `shot_cooldown_ticks`
## between two shots, at least (`EnemyAi`), however short the AI profile's own wait is.
@export var archer := false
@export var shot_cooldown_ticks := 300
## Gear instance (decided 2026-10-25, see GearInstance): rarity sets the gem
## slots (0 Normal, 1 Uncommon, 2 Rare), `gems` holds gem codes (AttributeTable) and
## `gear_level` is the +level. A piece with any is its own copy of the shared
## data at `source_path`.
@export var rarity := 0
@export var gems: Array[int] = []
@export var gear_level := 0
@export var source_path := ""
## Boss unique (docs/design/boss-uniques.md): the UniqueData id this piece is, empty for a normal piece.
@export var unique_id: StringName = &""

## The stats the weapon needs (`requirement`, `required_stats`): its weights only name them (the trinity
## rework, 2026-11-26: damage no longer grows from per-weapon weights, see `school`). None = no stat needed.
@export var scaling: StatScaling

@export_group("School")
## The school of the weapon's own Combo and Unique (docs/design/roles-and-stats.md): the one stat that grows
## their damage, Strength for Melee, Precision (`dexterity`) for Ranged, Intelligence for Spells and Spirit for
## Incantations. A hybrid weapon does its Combo and Unique in one school. Set by tools/gen_gear_tiers.py.
enum School { MELEE, RANGED, SPELLS, INCANTATIONS }
@export var school: School = School.MELEE
## A caster weapon's Spell power, by tier (tools/gen_gear_tiers.py), times its upgrade level (GearLevels): added
## to the base of the Spells and Incantations (Magic and Holy Skills) of the wielder before the stat grows them.
## 0 on weapons that cast nothing.
@export var spell_power := 0

@export_group("Types")
## Its types: Melee, Ranged, Magic and/or Holy. A Skill of a type needs a
## weapon of that type in hand. Types don't change the scaling.
@export var melee := false
@export var ranged := false
@export var magic := false
@export var holy := false

@export_group("Moves")
## RB
@export var light_attack: ActionData
## LB
@export var medium_attack: ActionData
## RT
@export var heavy_attack: ActionData
## The family's Unique attack on the Unique button (docs/design/combat-rework.md).
## Empty until each family gets its own: the heavy attack stands in for it.
@export var unique: ActionData
## B: a parry. A shield's parry can be held into a block.
@export var defense: ActionData


## Whether the item goes in the off hand only.
func is_off_hand() -> bool:
	return off_hand_kind != OffHand.NONE


## Whether a one-handed weapon may go in the off hand (dual wield): it then
## gives its parry and a share of its damage and scaling. Soldier weapons, the
## Fists and the training dummy's weapon do not.
func can_off_hand() -> bool:
	return (not two_handed and off_hand_kind == OffHand.NONE and soldier_unit == &""
		and light_attack != null and defense != null and id != &"fists" and id != &"training_dummy")


## The attack on the Unique button.
func unique_action() -> ActionData:
	return unique if unique else heavy_attack


func has_type(c: int) -> bool:
	match c:
		ActionData.WeaponClass.MELEE:
			return melee
		ActionData.WeaponClass.RANGED:
			return ranged
		ActionData.WeaponClass.MAGIC:
			return magic
		ActionData.WeaponClass.HOLY:
			return holy
	return false


## The weapon's types, in the order Melee, Ranged, Magic, Holy.
func types() -> Array[int]:
	var out: Array[int] = []
	for c in [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.RANGED,
			ActionData.WeaponClass.MAGIC, ActionData.WeaponClass.HOLY]:
		if has_type(c):
			out.append(c)
	return out


## The type its attacks use when they don't name one: its first type.
func primary_type() -> int:
	var t := types()
	return t[0] if not t.is_empty() else ActionData.WeaponClass.NONE


## The stat key the weapon's school grows its Combo and Unique with.
func school_stat() -> StringName:
	return school_stat_of(school)


static func school_stat_of(s: int) -> StringName:
	match s:
		School.RANGED:
			return &"dexterity"
		School.SPELLS:
			return &"intelligence"
		School.INCANTATIONS:
			return &"spirit"
	return &"strength"


## The Skill type (ActionData.WeaponClass) that goes with a school.
static func class_of_school(s: int) -> int:
	match s:
		School.RANGED:
			return ActionData.WeaponClass.RANGED
		School.SPELLS:
			return ActionData.WeaponClass.MAGIC
		School.INCANTATIONS:
			return ActionData.WeaponClass.HOLY
	return ActionData.WeaponClass.MELEE


## The wielder's points in the stats it names: what sizes an off hand's effect (StatRules.off_hand_effect).
func scaling_points(s: FighterStats) -> int:
	return scaling.points(s) if scaling else 0


## The wielder's spell power from this weapon at its upgrade level (x1000, so a small ladder still grows).
func spell_power_milli_at_level() -> int:
	return spell_power * 1000 * GearLevels.percent(self) / 100


## The base damage (whole points) of attack `a` with this weapon, before
## stats: its percent of the weapon's damage, rounded.
func attack_damage(a: ActionData) -> int:
	return (damage * a.damage_percent + 50) / 100


## The same, ×1000 and not rounded.
func attack_damage_milli(a: ActionData) -> int:
	return damage * a.damage_percent * 10


func types_text() -> String:
	var names := PackedStringArray()
	for c in types():
		names.append(ActionData.weapon_class_name(c))
	return " / ".join(names)


## Whether the weapon gives action `a` (one of its moves, or its guard counter).
func has_move(a: ActionData) -> bool:
	var counter: ActionData = defense.guard_counter if defense else null
	return a != null and a in [light_attack, medium_attack, heavy_attack, unique, defense, counter]


## The stats the requirement is needed in: the main ones of its scaling
## (those with the highest weight, both of a hybrid's; a Wand's small
## Dexterity share needs none).
func required_stats() -> Array[StringName]:
	var out: Array[StringName] = []
	if requirement <= 0 or scaling == null:
		return out
	var top := 0
	for key in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		top = maxi(top, int(scaling.get(key)))
	for key in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		if top > 0 and int(scaling.get(key)) == top:
			out.append(key)
	return out


## The weapon family it belongs to (its own id when it has none).
func family_id() -> StringName:
	return family if family != &"" else id


func requirements_met(s: FighterStats, in_off_hand := false) -> bool:
	var needed := requirement_in(in_off_hand)
	for key in required_stats():
		if int(s.get(key)) < needed:
			return false
	return true


## The points needed in each stat: a one-handed weapon needs all of it in
## either hand (2026-10-31: only the off hands that only block, Shield, Seal,
## Catalyst and Buckler, have a requirement of half a main hand's already).
func requirement_in(_in_off_hand: bool) -> int:
	return requirement


## The requirement as shown in menus, e.g. "Str 10 / Int 10" ("" for none).
func requirement_text(in_off_hand := false) -> String:
	var parts := PackedStringArray()
	var short := {&"strength": "Str", &"intelligence": "Int", &"dexterity": "Prec", &"spirit": "Spirit"}
	for key in required_stats():
		parts.append("%s %d" % [short[key], requirement_in(in_off_hand)])
	return " / ".join(parts)
