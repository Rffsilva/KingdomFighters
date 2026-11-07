class_name RaceGod
extends Resource
## The numbers of a race's god fight (docs/design/goblin-lands.md, section 5; open-world.md, "Gods"): five phases,
## each with its own mechanic, rests between, checkpoints. The fight itself is `SkrabbaFight` (the goblins'); every
## number it uses is here. Numbers Proposed.

@export var id: StringName = &"skrabba"
@export var display_name := "Skrabba, the Hoard Mother"
## The unit of the god (data/units/) and the arena region (data/world/regions/).
@export var unit: StringName = &"goblin_skrabba"
## The script of the fight (a GodFight); empty is Skrabba's.
@export var fight_script: Script
## How long the fight should last for a party of 4 and for a solo player, in seconds (the unit's Health is solved
## from it by tools/gen_field_bosses.py, with an assumed damage a second).
## What the scene says: each phase's one line (the first is said as it starts) and the line when the god falls.
@export var phase_lines: Array[String] = [
	"1. The Offering: break the carts' wheels before she eats them.",
	"2. The Pit Opens: stay on the planks, break the larvae.",
	"3. Many Hands: break the hands and their patterns stop.",
	"4. The Hoard: break the glinting plate. Coins make you Shiny.",
	"5. The Heart of the Heap: stay in the ring of light while she sings."]
## The track each phase plays as it starts (empty keeps the arena's music).
@export var phase_music: Array[StringName] = []
## The title the character carries once this god is beaten (empty: none yet).
@export var title := ""
@export var down_line := "Skrabba, the Hoard Mother, is down. The goblins stop cheering. Her chest is open to you."
@export var target_seconds := 720
@export var target_seconds_solo := 900
@export_group("Checkpoints")
## Retries after the whole party falls (the phase starts again with everyone at full Health).
@export var retries := 3
## The rest between phases and after a checkpoint, in ticks. Everyone is healed at its start.
@export var rest_ticks := 900
@export var checkpoint_rest_ticks := 300
## Health percent a phase ends at (phases 1 to 4; the 5th ends when she falls). She cannot drop below it in her phase.
@export var phase_ends: Array[int] = [80, 60, 40, 20]
@export_group("1 The Offering")
@export var carts_to_eat := 5
@export var cart_every := 480
@export var cart_max := 3
## Pixels a tick, the Health a delivered cart heals her (percent of max), how close to her it must come.
@export var cart_speed := 3
@export var cart_heal_percent := 3
@export var cart_mouth_px := 170
@export_group("2 The Pit Opens")
@export var pit_ticks := 9000
@export var geyser_every := 150
@export var geysers := 3
@export var geyser_telegraph := 60
@export var geyser_radius := 90
@export var geyser_percent := 14
## The lanes (planks) along the four directions in which no geyser erupts: their half width in pixels.
@export var lane_half_px := 90
@export var larva_every := 600
@export var larva_fuse := 360
@export var larva_radius := 100
@export var larva_percent := 15
@export var larva_max := 4
@export_group("3 Many Hands")
@export var hands := 6
@export var hand_every := 260
@export var hand_telegraph := 70
@export var hand_radius := 110
@export var hand_percent := 18
@export var hand_ring_px := 620
@export_group("4 The Hoard")
@export var plates := 6
@export var plate_ring_px := 240
@export var coin_every := 150
@export var coins_max := 8
@export var coin_px := 44
@export var shiny_ticks := 600
## Her slam lands on every Shiny player this often, in ticks (the price of the shine).
@export var shiny_hunt_every := 240
@export var shiny_hunt_radius := 100
@export var shiny_hunt_percent := 16
@export_group("5 The Heart of the Heap")
## The safe ring of light and how it moves (a slow orbit round the middle).
@export var ring_px := 300
@export var ring_orbit_px := 420
@export var ring_orbit_ticks := 1800
@export var lullaby_ticks := 720
@export var silence_ticks := 480
## The arena's half width at the start and at the end (it shrinks over `shrink_ticks`).
@export var arena_start_px := 1500
@export var arena_end_px := 950
@export var shrink_ticks := 7200
@export var dream_percent := 8
