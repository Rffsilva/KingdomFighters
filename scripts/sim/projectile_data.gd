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
## Hits before it's gone. More than 1 makes a beam that keeps hitting.
@export var max_hits := 1
## Frames between two hits of a multi-hit projectile.
@export var hit_interval := 0
## A multi-hit projectile that hits every target it touches in each hit (a
## wave sweeping a crowd), not just the first one; max_hits then counts those
## hits, not the targets.
@export var pierce := false
## A bomb: above 0 the projectile hits nobody on the way and bursts when its
## lifetime ends (the fuse), hitting everyone hostile within this many pixels
## of where it lies, once. It flies at its speed until then (0: planted where
## it spawns).
@export var burst_radius := 0
