class_name SimConfig
extends Resource
## Global combat tunables.

## How many ticks a button press is remembered while the fighter can't act yet.
@export var input_buffer_ticks := 4
## The weapon of any fighter with no weapon equipped.
@export var default_weapon: WeaponData
## Stamina cost of attacks after the first in a gatling chain, in percent.
@export var gatling_stamina_percent := 120
## Arena size in pixels, centered on the origin.
@export var arena_half_width := 560
@export var arena_half_height := 400
