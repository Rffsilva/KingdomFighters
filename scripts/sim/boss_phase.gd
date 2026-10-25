class_name BossPhase
extends Resource
## One step of a boss fight: once the boss is down to `health_percent` of its
## Health (or lower), it starts `action` as soon as it is free, once (a Rally
## that calls soldiers, a roar that enrages it). See BossRules.

## The Health, in percent of its maximum, the phase starts at (100 = at once).
@export_range(1, 100) var health_percent := 100
## What the boss does: a move of its own with a summon, a self buff...
@export var action: ActionData
