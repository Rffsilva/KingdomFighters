class_name AttributeData
extends Resource
## One kind of attribute (docs/design/equipment-and-loot.md, Attributes and Crafting). A
## attribute fits any open slot of its face: weapon attributes go in weapons, armor attributes
## in armor. Its effect has one value per size (small, medium, large). Every
## number is data (data/attributes/attribute_table.tres, written by tools/gen_attributes.py).
## Wording: Add and Reduce are flat amounts, Increase and Decrease percentages.

enum Face { WEAPON, ARMOR }
## What a weapon attribute works on: the attacks of the weapon it sits in, or the
## Skills of the weapon set it sits in (never both). BODY: armor attributes.
enum Scope { ATTACKS, SKILLS, BODY }
## New effects are only ever added at the end: the table stores their numbers.
enum Effect {
	LIFESTEAL, ADD_POISE, INCREASE_ATTACK_SPEED, RETIRED_HITSTUN, RETIRED_THRIFT, ADD_SUPER_GAIN,
	INCREASE_PROJECTILE_SPEED, DECREASE_MANA_COST, DECREASE_SUPER_COST, INCREASE_STATUS_DURATION,
	INCREASE_DEFENSES, ADD_HEALTH, ADD_MANA_REGEN, RETIRED_SECOND_WIND, ADD_SUPER_CAPACITY,
	ADD_BUFF_SECONDS, ADD_MOVE_SPEED,
	# Attack attributes.
	BARBS, CHANCE_BLEEDING, CHANCE_POISONED, CHANCE_BURNING, CHANCE_SLOWED, INCREASE_FINISHER_DAMAGE,
	INCREASE_MOMENTUM_SPEED, INCREASE_POISE_DAMAGE, ADD_REACH, INCREASE_RIPOSTE_DAMAGE,
	RETIRED_BASTION,
	# Skill attributes.
	CHANCE_FREE_CAST, DECREASE_SPECIAL_STARTUP, SKILL_LIFESTEAL, ADD_MANA_ON_SKILL_HIT,
	ADD_SUPER_ON_SKILL_HIT, INCREASE_SKILL_AREA, INCREASE_SKILL_HEALING, ADD_BARRIER_ON_CAST,
	# Armor attributes.
	ADD_THORNS, RETIRED_NIMBLE, RETIRED_RESERVOIR, ADD_MAX_MANA, ADD_HEALTH_REGEN, ADD_BARRIER,
	ADD_BARRIER_REFILL, ADD_SUPER_WHEN_HIT, REDUCE_STATUS_TIME, ADD_MAX_POISE, ADD_POTION_HEALING,
	# The twelve (2026-12-04): Power and Wellspring's new Mana refill.
	INCREASE_DAMAGE, INCREASE_MANA_REFILL,
}

@export var id: StringName
@export var display_name := ""
@export var face: Face = Face.WEAPON
@export var scope: Scope = Scope.ATTACKS
@export var effect: Effect = Effect.LIFESTEAL
## The effect's value for a small, medium and large attribute. Percents are whole
## percents; flat Health, poise levels and frames are plain numbers;
## regeneration is in thousandths a second; Super gauge is a percent of a bar.
@export var values: Array[int] = [0, 0, 0]
## What it does, "{v}" standing for the value of the size shown.
@export var description := ""
## Shown value = stored value / this (regeneration is stored in thousandths).
@export var display_divisor := 1
## A retired kind keeps its place in the table (attributes are saved as a kind's index) and counts as
## the kind with this id, so old attributes turn into it: Ward and Quickmend became Bulwark.
@export var retired_into: StringName = &""
## The gear cut lines (GearCuts) a roll leans toward this kind for: a piece whose cut has one of them rolls this
## kind more often (ChestRoller, `attribute_lean_percent`).
@export var lean_lines: Array[StringName] = []


## `description` for a attribute of `size` (0 small, 1 medium, 2 large).
func describe(size: int) -> String:
	return description.replace("{v}", value_text(size))


func value_text(size: int) -> String:
	return format_value(values[size])


## `description` with a total of the effect (several attributes added up) in place
## of one attribute's value.
func describe_total(total: int) -> String:
	return description.replace("{v}", format_value(total))


## "Lifesteal +12%": the attribute's name and a total, short for a summary line.
func short_total(total: int) -> String:
	return "%s +%s%s" % [display_name, format_value(total), "%" if description.contains("{v}%") else ""]


func format_value(v: int) -> String:
	if display_divisor <= 1:
		return str(v)
	return "%s" % (float(v) / display_divisor)
