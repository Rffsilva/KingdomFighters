class_name SimConfig
extends Resource
## Global combat tunables.

## How many frames early a button can be pressed and still come out on the
## first frame it's allowed (SF6 style: 4 early = a 5-frame window).
@export var input_buffer_frames_early := 4
## The dodge gets a longer buffer, like dashes and wakeup reversals in SF6.
@export var dodge_buffer_frames_early := 7
## The weapon of any fighter with no weapon equipped.
@export var default_weapon: WeaponData
## Stamina cost of attacks after the first in a gatling chain, in percent.
@export var gatling_stamina_percent := 120
## Arena size in pixels, centered on the origin.
@export var arena_half_width := 560
@export var arena_half_height := 400
