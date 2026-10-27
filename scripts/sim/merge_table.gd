class_name MergeTable
extends Resource
## The Celestial Blacksmith's Merge (docs/design/equipment-and-loot.md, Merge,
## decided 2026-10-28): this many pieces of one base and one rarity make
## 1 piece of that base one rarity up. Numbers are Proposed; every one is here
## (data/loot/merge_table.tres).

## How many equal pieces one Merge takes.
@export var pieces_needed := 3
## The highest rarity a Merge makes (2 is Rare; Legendary has its own design).
@export var max_result_rarity := 2
