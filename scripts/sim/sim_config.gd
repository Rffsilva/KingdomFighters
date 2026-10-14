class_name SimConfig
extends Resource
## Global combat tunables.

## What levels and stats do. Empty = the StatRules defaults.
@export var stat_rules: StatRules

## How many frames early a button can be pressed and still come out on the
## first frame it's allowed (SF6 style: 4 early = a 5-frame window).
@export var input_buffer_frames_early := 4
## The dodge gets a longer buffer, like dashes and wakeup reversals in SF6.
@export var dodge_buffer_frames_early := 7
## After a successful parry, the parrier is immune for its blockstun plus
## this many frames, so it can counter out of the parry.
@export var parry_immunity_frames := 10
## The weapon of any fighter with no weapon equipped.
@export var default_weapon: WeaponData
## Switching between the 2 weapon sets (RT + LT): an Action like any other.
@export var weapon_swap: ActionData
## Stamina cost of attacks after the first in a gatling chain, in percent.
@export var gatling_stamina_percent := 120
## Damage taken is multiplied by scale / (scale + total defense): with a
## scale of 100, 10 defense takes about 9% off every hit.
@export var defense_scale := 100
## Mana restored by weapon attack damage, in percent of the damage dealt.
## Special damage restores none.
@export var mana_gain_percent := 100
## The Super gauge: bars of this many points each. Damage dealt by weapon
## attacks and Specials fills it (percent of the damage). Supers cost 1 bar,
## the Ultimate 3.
@export var super_bars := 3
@export var super_bar_size := 100
@export var super_gain_percent := 100
## Arena size in pixels, centered on the origin.
@export var arena_half_width := 560
@export var arena_half_height := 400
