class_name TrainingCatalog
extends Resource
## Everything the Training Room's Character tab can put on the player. Each
## content skill adds its new content here (data/training_catalog.tres).

@export var weapons: Array[WeaponData] = []
@export var armor: Array[ArmorData] = []
@export var specials: Array[ActionData] = []
## Every Super, 1 and 2 bars (the old Ultimates are 2-bar Supers since
## 2026-11-03, docs/design/skill-rework.md).
@export var supers: Array[ActionData] = []
## Ready-made characters for the Presets tab: their weapons, armor, stats and
## the Skills of both weapon sets (data/presets/). The first one is the
## Training Room's starting loadout.
@export var presets: Array[FighterStats] = []
