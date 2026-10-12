class_name ProjectileState
extends RefCounted
## One projectile in flight. Positions in sim units, like fighters.

## Index of the fighter that fired it. It never hits its owner.
var owner := 0
## The action that fired it: its hit properties are used on contact.
var action: ActionData
var pos := Vector2i.ZERO
var facing := 0
## Poise it hits with, fixed when fired (a gatling keeps its first hit's poise).
var poise := 0
## The shooter's stat bonus on its damage (hundredths of a percent), fixed
## when fired.
var scaling_bonus := 0
var ticks_left := 0
var hits_left := 1
## Frames before it can hit again.
var cooldown := 0
## Fighters it already passed through while they were invulnerable.
var evaded_by: Array[int] = []


func snapshot() -> String:
	return "P%d|%s|%s|%d|%d|%d|%d|%d|%d" % [owner, action.id, pos, facing, poise, scaling_bonus, ticks_left,
		hits_left, cooldown]
