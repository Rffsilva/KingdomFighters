class_name SimInput
extends RefCounted
## One fighter's input for one tick. Buttons are true only on the tick they
## were pressed. The kit (docs/design/combat-rework.md): Normal and Unique
## attacks, Block / Parry, Dash, 2 Specials, a Super and an Ultimate.

var move_dir := Facing.NONE
## The Normal attack (the weapon's chain; after a block or parry, the counter).
var normal := false
## The weapon family's Unique attack.
var unique := false
## A monster's second attack. No player button sends it: players reach the
## medium through the Normal's chain, counters and dash attack. Only the AI
## presses it, so a boss keeps its three attacks.
var medium_attack := false
## Block with an off hand, parry without one (the weapon's defense).
var defense := false
## Defense is held this tick (keeps a shield's block up).
var defense_held := false
## The dash, which is also the dodge.
var dodge := false
## Switch weapon set. No button sends it any more (the second weapon is gone,
## docs/design/combat-rework.md); stage 4 removes it with the weapon sets.
var weapon_swap := false
## The two Specials, the Super and the Ultimate.
var special_1 := false
var special_extra := -1 ## AI/boss only: index of a Special beyond the two buttons
var special_2 := false
var super_move := false
var ultimate := false
