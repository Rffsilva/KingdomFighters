class_name AurelionGod
extends RaceGod
## The numbers of Aurelion's fight, the Sky-Father (docs/design/dragonkin-lands.md, section 4): five phases, each with
## a mechanic of its own. The shared numbers (retries, rests, phase ends, the arena) are RaceGod's; the rest is here.
## The fight itself is `AurelionFight`. Numbers Proposed.

@export_group("1 The Dive")
@export var air_ticks := 540
@export var drop_every := 90
@export var shadow_ticks := 80
@export var shadow_lock := 36
@export var shadow_radius := 100
@export var shadow_percent := 14
@export var land_ticks := 100
@export var crash_radius := 240
@export var crash_percent := 24
@export var ground_ticks := 600
@export var dives_needed := 3
@export_group("2 The Storm")
@export var rods := 4
@export var rod_ring_px := 700
@export var arc_every := 240
@export var arc_telegraph := 70
@export var arc_half_px := 55
@export var arc_percent := 16
@export var bolt_every := 150
@export var bolt_radius := 95
@export var bolt_percent := 14
@export_group("3 The Wing")
@export var pinions := 6
@export var pinion_ring_px := 640
@export var pinion_every := 280
@export var pinion_telegraph := 70
@export var pinion_percent := 16
## The wind pushes this many pixels every `wind_every` ticks; the gust is `gust_mult` times as strong for `gust_ticks`
## every `gust_every` ticks, warned `gust_warn` ticks ahead; whoever stands in the rim takes `rim_percent` a second.
@export var wind_px := 1
@export var wind_every := 3
@export var gust_every := 720
@export var gust_ticks := 150
@export var gust_warn := 60
@export var gust_mult := 3
@export var rim_px := 140
@export var rim_percent := 5
@export_group("4 Brood and Beam")
@export var waves := 3
@export var wave_size := 4
@export var beam_deg_per_sec := 20
@export var beam_half_px := 46
@export var beam_percent := 14
@export var beam_gap := 50
@export var beam_flip_every := 900
@export var beam_flip_warn := 60
@export_group("5 The Last Sky")
@export var sky_ticks := 420
@export var last_ground_ticks := 540
@export var meteor_every := 70
@export var meteors := 3
@export var meteor_radius := 100
@export var meteor_percent := 14
@export var sun_ring_px := 280
@export var sun_ring_orbit_px := 400
@export var sun_ring_orbit_ticks := 1500
## Music: the track a phase plays (index 0 = phase 1), empty = the god's track.
@export var phase_music: Array[StringName] = []
