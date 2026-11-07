class_name ZulGod
extends RaceGod
## The numbers of the demons' god fight (docs/design/ember-marches.md, section 3): Zul'Vahar, the Ember Crown. Five
## clauses, each a rule set with a job to do, rests between, checkpoints (the shared part is `RaceGod`). The fight
## itself is `ZulVaharFight`. Numbers Proposed.

@export_group("Penalties")
## A breach of a clause costs this share of the player's Health (once a dodge, once a reading).
@export var breach_percent := 12
@export_group("1 No Dodging")
@export var phase_1_ticks := 9000
@export var lanes_every := 210
@export var lanes_per_wave := 3
@export var lane_telegraph := 70
@export var lane_half := 70
@export var lane_percent := 18
@export_group("2 The Burning Floor")
@export var phase_2_ticks := 9000
@export var clock_hands := 2
## Ticks the first turn of the clock takes, and how much faster it turns by the end (percent more).
@export var turn_ticks := 720
@export var turn_speedup_percent := 60
@export var hand_len_px := 1300
@export var hand_half_px := 60
@export var burn_percent := 10
@export var hand_rehit := 60
## The hands are cold (a harmless line) for this long at the start.
@export var hand_grace := 150
@export_group("3 The Debt")
@export var phase_3_ticks := 9000
@export var collector_every := 720
@export var collector_max := 3
@export var collector_speed := 2
@export var collector_grab_px := 60
@export var collector_percent := 20
@export var collector_heal_percent := 2
@export_group("4 The Pylons")
@export var phase_4_ticks := 9000
@export var pylons := 4
@export var pylon_ring_px := 520
@export var pylon_cut_px := 150
## Ticks a player stands in a pylon's ring to cut it, and how long it stays cut.
@export var pylon_hold := 120
@export var pylon_cut_ticks := 900
## What each pylon that feeds him mends, in millionths of his Health a second.
@export var pylon_heal_ppm := 300
@export_group("5 The Final Judgement")
@export var rule_every := 900
@export var rule_warn := 90
@export var rule_hold := 480
@export var rule_hold_short := 180
## The clock keeps turning, this many hands, and collectors come back.
@export var final_hands := 1
@export var final_collector_max := 2
