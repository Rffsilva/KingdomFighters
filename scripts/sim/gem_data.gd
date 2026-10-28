class_name GemData
extends Resource
## One kind of gem (docs/design/equipment-and-loot.md, Gems and Crafting). A
## gem fits any open slot of its face: weapon gems go in weapons, armor gems
## in armor. Its effect has one value per size (small, medium, large). Every
## number is data (data/gems/gem_table.tres, written by tools/gen_gems.py).
## Wording: Add is a flat amount, Increase a percentage, Decrease a percentage cut, Reduce a flat cut.

enum Face { WEAPON, ARMOR }
## What a weapon gem works on: the attacks of the weapon it sits in, or the
## Skills of the weapon set it sits in (never both). BODY: armor gems.
enum Scope { ATTACKS, SKILLS, BODY }
enum Effect {
	LIFESTEAL, ADD_POISE, INCREASE_ATTACK_SPEED, ADD_HITSTUN, DECREASE_STAMINA_COST, ADD_SUPER_GAIN,
	INCREASE_PROJECTILE_SPEED, DECREASE_MANA_COST, DECREASE_SUPER_COST, INCREASE_STATUS_DURATION,
	INCREASE_DEFENSES, ADD_HEALTH, ADD_MANA_REGEN, ADD_STAMINA_REGEN, ADD_SUPER_CAPACITY,
	INCREASE_BUFF_DURATION, INCREASE_MOVE_SPEED,
}

@export var id: StringName
@export var display_name := ""
@export var face: Face = Face.WEAPON
@export var scope: Scope = Scope.ATTACKS
@export var effect: Effect = Effect.LIFESTEAL
## The effect's value for a small, medium and large gem. Percents are whole
## percents; flat Health, poise levels and frames are plain numbers;
## regeneration is in thousandths a second; Super gauge is a percent of a bar.
@export var values: Array[int] = [0, 0, 0]
## What it does, "{v}" standing for the value of the size shown.
@export var description := ""
## Shown value = stored value / this (regeneration is stored in thousandths).
@export var display_divisor := 1


## `description` for a gem of `size` (0 small, 1 medium, 2 large).
func describe(size: int) -> String:
	return description.replace("{v}", value_text(size))


func value_text(size: int) -> String:
	return format_value(values[size])


## `description` with a total of the effect (several gems added up) in place
## of one gem's value.
func describe_total(total: int) -> String:
	return description.replace("{v}", format_value(total))


## "Lifesteal +12%": the gem's name and a total, short for a summary line.
func short_total(total: int) -> String:
	return "%s +%s%s" % [display_name, format_value(total), "%" if description.contains("{v}%") else ""]


func format_value(v: int) -> String:
	if display_divisor <= 1:
		return str(v)
	return "%s" % (float(v) / display_divisor)
