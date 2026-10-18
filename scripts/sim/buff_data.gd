class_name BuffData
extends Resource
## A temporary state on a fighter, e.g. Enraged from the Ultimate.

@export var id: StringName
@export var display_name: String
## Frames it lasts (paused during hitstop, like every timer).
@export var duration := 1200
## Poise levels added to the fighter's rank when attacked: 1 means light
## attacks no longer make a Normal-rank fighter flinch.
@export var poise_bonus := 0
## Stamina and Mana costs are multiplied by this percent (25 = 75% cheaper).
@export var cost_percent := 100
## Movement speed, in percent of the fighter's own (130 = 30% faster).
@export var move_speed_percent := 100
## Attack and Special speed, in percent: their SF and RF play this much faster
## (AF stays, so hits and cancel windows keep their length). Supers,
## Ultimates and defense aren't affected.
@export var action_speed_percent := 100
## Extra damage on every hit of a weapon attack or Special (a small lightning
## strike on the target). Goes through armor like any damage.
@export var hit_bonus_damage := 0

@export_group("Status effect (put on whoever an attack hits)")
## Can't walk (attacks, Skills and dodges still work, with their own movement).
@export var rooted := false
## Damage over time: this much damage every dot_interval frames, after armor,
## with no hitstun and no Super gauge. 0 = none.
@export var dot_damage := 0
@export var dot_interval := 30

@export_group("When applied")
## Percent of the Stamina and Mana bars refilled when the buff starts (a
## BuffTiers refill step).
@export var refill_stamina_percent := 0
@export var refill_mana_percent := 0
