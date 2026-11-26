class_name PickupState
extends RefCounted
## Something on the floor that is picked up by walking over it: a potion or a
## gold coin. Positions in sim units, like fighters.

enum Kind { HEALTH_POTION, RECALL_POTION, GOLD }

var kind := Kind.GOLD
var pos := Vector2i.ZERO
## Where it came from (the dead fighter's spot): the view throws it from
## there to `pos` during its first `ready` ticks.
var origin := Vector2i.ZERO
## Gold: what the coin is worth.
var value := 0
var age := 0
## It can be taken once age reaches this.
var ready := 0
## It disappears when age reaches this; 0 = never.
var life := 0


func snapshot() -> String:
	return "K%d|%s|%d|%d" % [kind, pos, value, age]
