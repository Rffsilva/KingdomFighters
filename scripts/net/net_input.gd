class_name NetInput
extends RefCounted
## One tick of a fighter's input as a small integer, so it travels in a few
## characters and compares with ==. Bits 0 to 3: move direction + 1 (0 = none).
## The buttons follow, one bit each.

const BUTTONS := [&"light_attack", &"medium_attack", &"heavy_attack", &"defense", &"defense_held", &"dodge",
	&"weapon_swap", &"special_x", &"special_b", &"special_y", &"super_1", &"super_2", &"ultimate"]
const DIR_BITS := 4
## Bit of defense_held: the only button a prediction keeps.
const HELD_BIT := DIR_BITS + 4


static func pack(input: SimInput) -> int:
	if input == null:
		return 0
	var v := (input.move_dir + 1) & ((1 << DIR_BITS) - 1)
	for i in BUTTONS.size():
		if input.get(BUTTONS[i]):
			v |= 1 << (DIR_BITS + i)
	return v


static func unpack(v: int) -> SimInput:
	var input := SimInput.new()
	input.move_dir = (v & ((1 << DIR_BITS) - 1)) - 1
	for i in BUTTONS.size():
		input.set(BUTTONS[i], (v >> (DIR_BITS + i)) & 1 == 1)
	return input


## What a fighter is probably still doing when its next input hasn't arrived:
## keep walking and holding the guard, but a press happens once.
static func predict(last: int) -> int:
	return last & (((1 << DIR_BITS) - 1) | (1 << HELD_BIT))
