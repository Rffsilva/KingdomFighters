class_name ActionData
extends Resource
## One Action: anything a character does except moving.
## Every Action has startup (SF), active (AF) and recovery (RF) frames.

enum Kind { ATTACK, PARRY, DODGE }

## Poise level of an attack, lowest to highest.
enum Poise { LIGHT, MEDIUM, HEAVY, SUPER, ULTIMATE }

## Place in the gatling chain: light → medium → heavy. NONE = not part of it.
enum GatlingSlot { NONE, LIGHT, MEDIUM, HEAVY }

@export var id: StringName
@export var display_name: String
@export var kind: Kind = Kind.ATTACK

@export_group("Frame Data")
@export var startup := 1
@export var active := 1
@export var recovery := 1

@export_group("Cost")
## Whole cost is paid when the action starts. It can't start without it.
@export var stamina_cost := 0

@export_group("Attack")
@export var damage := 0
@export var hitstun := 0
@export var blockstun := 0
@export var poise: Poise = Poise.LIGHT
## Frames both fighters freeze on contact (hit or parry). Cancels can be
## input during the freeze and come out right after it.
@export var hitstop := 0
## Hitbox length in front of the body edge, in pixels.
@export var reach := 0
## Hitbox half-width, in pixels.
@export var half_width := 0
@export var dodge_cancel_on_hit := true
@export var gatling_slot: GatlingSlot = GatlingSlot.NONE

## Pushes the target along the attacker's facing when the attack makes it
## flinch (never on parry, or on targets whose rank ignores the poise).
## Pixels: positive pushes back, negative pulls in.
@export var push_distance := 0
## Frames the push is spread over, after the hit freeze.
@export var push_frames := 1

@export_group("Movement")
## Pixels the character travels in its facing direction during the action
## (e.g. the dodge dash, a step-in hook). Negative moves backward.
@export var move_distance := 0
## Frame of the action the movement starts on (0 = first SF frame).
@export var move_start := 0
## Frames the movement is spread over.
@export var move_frames := 1


func total_frames() -> int:
	return startup + active + recovery


func frame_data_text() -> String:
	return "%d / %d / %d" % [startup, active, recovery]
