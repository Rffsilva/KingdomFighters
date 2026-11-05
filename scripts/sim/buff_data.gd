class_name BuffData
extends Resource
## A temporary state on a fighter, e.g. Enraged from a Super.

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
## (AF stays, so hits and cancel windows keep their length). Supers
## and defense aren't affected.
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

@export_group("Transformation")
## A transformation (skill rework 2, 3-bar Supers): while the buff lasts, the
## moves this holds replace the fighter's Combo chain (light, medium, heavy)
## and Unique; the defense stays the fighter's own. Combo moves hit with the
## main hand's damage, like its own; the Unique is the form's own Skill.
@export var form_moves: WeaponData
## Damage of the form's moves, in percent (120 = 20% more).
@export var form_damage_percent := 100
## Damage taken, in percent (60 = 40% less), and a shell that cracks: once the wearer has taken this percent of its max
## Health in damage the buff ends. Mogrash's Stoneskin.
@export var damage_taken_percent := 100
@export var crack_percent := 0


func is_form() -> bool:
	return form_moves != null
