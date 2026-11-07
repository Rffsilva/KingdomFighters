class_name UlgrimGod
extends RaceGod
## The numbers of Ulgrim's fight (docs/design/troll-lands.md, section 5; the fight is `UlgrimFight`): the arena is his
## body. Everything the five phases use is here, in ticks and pixels. Numbers Proposed.

@export_group("Rubble and slabs (phases 1 and 5)")
## The 3 x 3 slabs of the floor: a slab's half width and the gap between their middles.
@export var slab_half := 190
@export var slab_gap := 400
## A line of slabs is marked this long, then heaves for `rise_ticks` (hurting whoever stands on it).
@export var heave_every := 360
@export var heave_warn := 80
@export var rise_ticks := 360
@export var heave_percent := 16
## His rubble spray: a blow on each player, marked first; a risen slab between him and the blow stops it.
@export var spray_every := 420
@export var spray_warn := 70
@export var spray_radius := 90
@export var spray_percent := 18
@export_group("2 The Walls Close")
@export var phase_ticks_max := 9000
@export var wall_cycle := 900
@export var wall_close_at := 300
@export var wall_close_ticks := 240
@export var wall_hold_ticks := 180
@export var wall_min_px := 600
@export var crush_percent := 12
@export var crush_px := 70
@export var quake_every := 240
@export var quake_warn := 60
@export var quake_radius := 80
@export var quake_percent := 16
@export_group("3 The Slope")
@export var slope_every := 600
@export var slope_warn := 120
@export var drift_px := 1
@export var gutter_px := 160
@export var gutter_percent := 10
@export var roll_every := 240
@export var roll_warn := 90
@export var roll_speed := 7
@export var roll_radius := 70
@export var roll_percent := 20
@export_group("4 The Four Quarters")
@export var quarter_every := 420
@export var quarter_warn := 90
@export var sunk_percent := 6
@export var safe_px := 200
@export var fall_every := 150
@export var fall_radius := 90
@export var fall_percent := 14
@export var fall_warn := 60
@export_group("5 The Mountain Stands")
@export var breath_cycle := 1500
@export var armored_ticks := 900
@export var breath_min_px := 950
