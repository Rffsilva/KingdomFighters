class_name LootConfig
extends Resource
## What drops on the floor during a mission and how it behaves
## (docs/design/loot-drops.md): potions and gold coins. Baselines, expected to
## be tuned. How often a unit drops a potion is on its UnitData; what a
## mini-boss drops is on its FighterStats.

@export_group("Potions")
## Of the potions that drop, this percent are Health potions, the rest Mana potions.
@export var health_potion_percent := 65
## What a potion restores on pickup, in percent of the maximum.
@export var health_restore_percent := 25
## What a Mana potion restores, in percent of the maximum Mana.
@export var mana_restore_percent := 40
## Ticks before a potion disappears, and how many of the last ones it blinks.
@export var potion_life_ticks := 1200
@export var potion_blink_ticks := 300
## Most potions on the floor at once: the oldest goes first.
@export var max_floor_potions := 6
## Ticks after dropping before it can be picked up.
@export var potion_ready_ticks := 20
## A potion lands at most this far from the fighter, in pixels.
@export var potion_scatter_px := 40

@export_group("Gold")
## Coins never disappear. They land at most this far from the fighter.
@export var coin_scatter_px := 90
@export var coin_ready_ticks := 25

@export_group("Race Fighters")
## What a named race Fighter drops when it falls, besides the potion its unit
## type may drop (Proposed, 2026-10-28): coins worth `coin_value_per_level`
## times its level each, and potions that always drop.
@export var fighter_coins := 3
@export var fighter_coin_value_per_level := 3
@export var fighter_potions := 2

@export_group("Pickup")
## A fighter takes a pickup when it is this close to it (plus its own body
## radius), in pixels.
@export var pickup_radius_px := 28
