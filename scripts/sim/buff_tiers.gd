class_name BuffTiers
extends Resource
## The tiers of a buff's effects (decided 2026-10-18): every buff gives some
## of 7 effects, each at tier 1, 2 or 3 (shown as 1 to 3 arrows up by its icon
## next to Health and Mana), or at tier -1 to -3 for a drawback (arrows down).
## A buff's numbers (BuffData) are always one of these steps.

enum Effect { POISE, COST, MOVE_SPEED, ACTION_SPEED, HIT_DAMAGE, STAMINA, MANA }

## Poise levels added, per tier.
@export var poise: Array[int] = [1, 2, 3]
## Percent cut from Stamina and Mana costs, per tier.
@export var cost_cut: Array[int] = [20, 35, 50]
## Percent added to movement speed, per tier.
@export var move_speed: Array[int] = [10, 20, 30]
## Percent added to attack and Special speed, per tier.
@export var action_speed: Array[int] = [10, 20, 30]
## Extra damage on every weapon attack or Special hit, per tier.
@export var hit_damage: Array[int] = [2, 3, 4]
## Percent of the bar refilled when the buff starts (Stamina and Mana), per tier.
@export var refill: Array[int] = [33, 66, 100]


## The steps of `effect`, tier 1 to 3.
func steps(effect: Effect) -> Array[int]:
	match effect:
		Effect.POISE: return poise
		Effect.COST: return cost_cut
		Effect.MOVE_SPEED: return move_speed
		Effect.ACTION_SPEED: return action_speed
		Effect.HIT_DAMAGE: return hit_damage
	return refill


## How much of `effect` `b` gives: positive helps, negative is a drawback.
static func amount(b: BuffData, effect: Effect) -> int:
	match effect:
		Effect.POISE: return b.poise_bonus
		Effect.COST: return 100 - b.cost_percent
		Effect.MOVE_SPEED: return b.move_speed_percent - 100
		Effect.ACTION_SPEED: return b.action_speed_percent - 100
		Effect.HIT_DAMAGE: return b.hit_bonus_damage
		Effect.STAMINA: return b.refill_stamina_percent
	return b.refill_mana_percent


## The tier of `effect` on `b`: 1 to 3, -1 to -3 for a drawback, 0 if it
## doesn't give it (or gives an amount that is no tier's).
func tier(b: BuffData, effect: Effect) -> int:
	var a := amount(b, effect)
	var i := steps(effect).find(absi(a))
	return 0 if a == 0 or i < 0 else (i + 1) * signi(a)


## Every effect `b` gives, in Effect order: {effect: tier}.
func tiers(b: BuffData) -> Dictionary:
	var out := {}
	for e in Effect.values():
		var t := tier(b, e)
		if t != 0:
			out[e] = t
	return out
