class_name AiProfile
extends Resource
## How an AI-controlled fighter behaves. The AI only presses buttons, like a
## player would: every rule of the sim applies to it the same way.
## Distances are gaps between body edges, in pixels. Chances are in percent.

@export_group("Engage")
## The AI ignores fighters farther away than this.
@export var aggro_range := 500
## Gap kept from the target while waiting between attacks.
@export var spacing := 70
## How far the gap can drift from `spacing` before the AI steps in or out.
@export var spacing_tolerance := 15
## The AI steps this far inside an attack's reach before pressing it.
@export var reach_margin := 8

@export_group("Attacks")
## How often each of the weapon's attacks is picked.
@export var light_weight := 50
@export var medium_weight := 30
@export var heavy_weight := 20
## How often each of its Specials is picked (a Boss's own moves), next to the
## weapon's attacks above. 0: it never opens with a Special.
@export var special_weight := 0
## Ticks to wait after an attack before picking the next one.
@export var attack_cooldown_min := 40
@export var attack_cooldown_max := 90
## Chance to gatling into the next attack when one makes contact.
@export var combo_percent := 50
## At most this many teammates attack the same target at once (0: no limit).
## The others wait at `wait_spacing` and circle until one of the attacks ends.
@export var max_attackers := 0
## A teammate counts as attacking this target when it is closer than this (px gap).
@export var slot_radius := 260
## Gap a fighter without a free attack slot keeps from the target.
@export var wait_spacing := 150

## Chance, when picking its next attack, to dash in instead: dodge toward
## the target from just inside the dodge's distance plus the medium's reach,
## then dash attack (the medium at the end of the dodge).
@export var dash_in_percent := 25
## Chance to dash attack at the end of any other dodge (e.g. a sidestep).
@export var dash_attack_percent := 50

@export_group("Reactions")
## Frames the AI needs to see an attack's SF (or a whiff's RF) before it can react.
@export var reaction_frames := 8
## Chances to parry or dodge an attack it sees coming.
@export var parry_percent := 30
@export var dodge_percent := 15
## Ticks ahead the AI sees a projectile coming at it, and may parry or dodge
## it with the chances above (0: it never reacts to projectiles).
@export var projectile_warning_ticks := 0
## Chance to punish an attack that whiffed.
@export var punish_percent := 60

@export_group("Supers")
## Chance to end a combo with a melee Super when a heavy attack lands.
@export var super_combo_percent := 60
## Chance to cancel a heavy that lands into a Special (when no Super came out).
@export var special_combo_percent := 0
## Chance to answer an attack it sees coming with a Super (invulnerable
## during SF): a melee one up close, a projectile one from further away.
@export var super_reversal_percent := 25
## Chance, when picking its next attack, to fire a projectile Super from at
## least this far away (gap in pixels).
@export var super_ranged_percent := 30
@export var super_ranged_min_gap := 120
## Chance, when picking its next attack, to use a big Super (one that
## cancels anything, an old Ultimate) if the target is at most this far away.
@export var big_super_percent := 50
@export var big_super_max_gap := 170
## Chance to follow up with an attack when its own Super ends
## with the target still in hitstun (e.g. a heavy after the grab).
@export var followup_percent := 80

@export_group("Casts and painted attacks")
## Chance, once per cast, to answer an opponent's cast in reach with its own Interrupt Skill when one is ready
## (Grunt 0, Champion 25, Elite 50, Race Fighter and sworn fighter 60).
@export var interrupt_chance_percent := 0
## Chance to step out of a painted zone it stands in (monsters 0; sworn fighters and Race Fighters 70).
@export var avoid_telegraph_percent := 0
## How far down a painted projectile's lane the AI counts as inside it (the view paints at most 360 px).
@export var avoid_lane_max_px := 360

@export_group("Retreat")
## After this many ticks spent in attacks (one attack string), the AI backs off for `retreat_ticks`. 0 = never.
@export var retreat_after_string_ticks := 60
@export var retreat_ticks := 60
