class_name SimInput
extends RefCounted
## One fighter's input for one tick. Buttons are true only on the tick they
## were pressed.

var move_dir := Facing.NONE
var light_attack := false
var medium_attack := false
var heavy_attack := false
var defense := false
var dodge := false
