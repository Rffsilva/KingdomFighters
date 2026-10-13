class_name SimInput
extends RefCounted
## One fighter's input for one tick. Buttons are true only on the tick they
## were pressed.

var move_dir := Facing.NONE
var light_attack := false
var medium_attack := false
var heavy_attack := false
var defense := false
## Defense is held this tick (keeps a shield's block up).
var defense_held := false
var dodge := false
## Switch weapon set.
var weapon_swap := false
## Specials on X, B and Y.
var special_x := false
var special_b := false
var special_y := false
## Supers and the Ultimate. Read by nothing yet: Supers aren't built.
var super_1 := false
var super_2 := false
var ultimate := false
