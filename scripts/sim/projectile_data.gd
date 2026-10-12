class_name ProjectileData
extends Resource
## A projectile an action fires on its first active frame (e.g. a fireball).
## It hits with its action's damage, hitstun, poise, hitstop and push.

## Pixels per second, along the shooter's facing.
@export var speed := 330
## Frames before it fades out.
@export var lifetime := 100
## Pixels. Hits a body it touches.
@export var radius := 10
## Spawns this many pixels in front of the shooter's center.
@export var spawn_distance := 28
