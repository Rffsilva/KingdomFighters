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

@export_group("Movement")
## Pixels per second the character travels during SF and AF (e.g. the dodge dash).
@export var move_speed := 0


func total_frames() -> int:
	return startup + active + recovery


func frame_data_text() -> String:
	return "%d / %d / %d" % [startup, active, recovery]
