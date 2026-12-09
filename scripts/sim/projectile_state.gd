class_name ProjectileState
extends RefCounted
## One projectile in flight. Positions in sim units, like fighters.

## Index of the fighter that fired it. It never hits its owner.
var owner := 0
## The action that fired it: its hit properties are used on contact.
var action: ActionData
## The owner's action_serial when it fired: contact counts for that action's
## cancels only while the owner is still in it.
var action_serial := 0
var pos := Vector2i.ZERO
var facing := 0
## Exact flight direction (a Facing.SCALE long vector) when aim assist
## steered it; ZERO = fly along `facing`.
var dir := Vector2i.ZERO
## Poise it hits with, fixed when fired (a gatling keeps its first hit's poise).
var poise := 0
## Percent of the projectile's speed (Increase projectile speed attributes), fixed
## when fired.
var speed_percent := 100
## Damage per hit (×1000, before armor) with the shooter's weapons and stats,
## fixed when fired.
var damage_milli := 0
var ticks_left := 0
## Frames a gear cut's Control line added to a ground zone's life (it lives `lifetime + life_extra` in all).
var life_extra := 0
var hits_left := 1
## Frames before it can hit again.
var cooldown := 0
## Fighters it already passed through while they were invulnerable.
var evaded_by: Array[int] = []
## Fighters the action that fired it already hit with its melee hitbox: it
## passes through them.
var ignored: Array[int] = []
## Fighters this projectile hit, or a beam counted as hit by its action's
## melee hitbox: the beam keeps hitting them, the melee hitbox doesn't.
var struck: Array[int] = []
## ORBIT and SEEK projectiles: the step of ProjectileData.ORBIT_STEPS around
## the owner it sits at.
var angle := 0
## A bomb that was batted back: it flies toward its old owner (ProjectileData.hit_back_speed).
var batted := false
## The fighter (index) a falling mark stays on until its last frames (ProjectileData.rain_follow_ticks); -1: none.
var follows := -1
## Allies this projectile already healed (ActionData.ally_heal_percent), and whether its expiry burst went off.
var healed: Array[int] = []
var burst_done := false
## Bramble Ring (ProjectileData.edge_root): who stood inside last tick, who was already rooted, and whether the first look is done.
var edge_in: Array[int] = []
var edge_done: Array[int] = []
var edge_ready := false
## Wizard capstones: a split-off beam (never splits again), and a zone that already froze its enemies.
var child := false
var freeze_done := false
## Ranger capstones: bounces and wall bounces left (-1: the action's number, not yet set), whether it is a child of a bounce
## or a split (it never bounces or splits again), the slot of a SEEK shot (ProjectileData.hunt_spread).
var bounces_left := -1
var walls_left := -1
var split_done := false
var hunt_slot := 0


func snapshot() -> String:
	return "P%d|%d|%s|%s|%d|%s|%d|%d|%d|%d|%d|%s|%s|%d" % [owner, action_serial, action.id, pos, facing, dir, poise, damage_milli, ticks_left,
		hits_left, cooldown, ignored, struck, angle] + "|%s|%d" % [healed, int(burst_done)] + "|%d|%d" % [int(child), int(freeze_done)]

## How many bombs deep this one is in a Helm of Bombardment's chain (0 = a bomb of
## any other source or the first).
var chain := 0
