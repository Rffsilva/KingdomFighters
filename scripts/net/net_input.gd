class_name NetInput
extends RefCounted
## One tick of a fighter's input as a small integer, so it travels in a few
## characters and compares with ==. Bits 0 to 3: move direction + 1 (0 = none).
## The buttons follow, one bit each.

const BUTTONS := [&"normal", &"unique", &"medium_attack", &"defense", &"defense_held", &"dodge",
	&"special_1", &"special_2", &"super_move"]
const DIR_BITS := 4
## Two more bits after the buttons: a Survivors card picked (1 to 3), a press.
const PICK_BITS := 2
## Four more after them: the Combat options mask (AutoFlags).
const AUTO_BITS := 4
## One more after them: the Quartermaster's restock (Open World), a press like the buttons.
const RESTOCK_BIT := DIR_BITS + 9 + PICK_BITS + AUTO_BITS
## Two more after the restock: a Battles leader's order for their lane (SimInput.order, 0 to 3), a press like the
## buttons. A packed input without these bits (an older game) reads as no order.
const ORDER_SHIFT := RESTOCK_BIT + 1
const ORDER_BITS := 2
const ORDER_MASK := ((1 << ORDER_BITS) - 1) << ORDER_SHIFT
## Three more after the order: the Skill buttons held (cast on release, SimInput.special_1_held ...), then
## the aim direction + 1 (AIM_BITS, a touch drag on a Skill button aims apart from the stick). A packed input without
## these bits (an older game or replay) reads as no hold and no aim.
const SKILL_HELD_SHIFT := ORDER_SHIFT + ORDER_BITS
const SKILL_HELD := [&"special_1_held", &"special_2_held", &"super_held"]
const AIM_SHIFT := SKILL_HELD_SHIFT + 3
const AIM_BITS := 4
## Two more bits at the very end (trinity step 4b): the third Special on LT, its press and its hold. A packed input
## without them (an older game or replay) reads as no third Special.
const SPECIAL_3_SHIFT := AIM_SHIFT + AIM_BITS
## One more after the third Special's two bits: the Open World's flame ride (SimInput.flame), a press. Older games read none.
const FLAME_BIT := SPECIAL_3_SHIFT + 2
## Bit of defense_held: the only button a prediction keeps.
const HELD_BIT := DIR_BITS + 4


static func pack(input: SimInput) -> int:
	if input == null:
		return 0
	var v := (input.move_dir + 1) & ((1 << DIR_BITS) - 1)
	for i in BUTTONS.size():
		if input.get(BUTTONS[i]):
			v |= 1 << (DIR_BITS + i)
	v |= (clampi(input.pick, 0, 3)) << (DIR_BITS + BUTTONS.size())
	v |= (input.auto_flags & AutoFlags.ALL) << (DIR_BITS + BUTTONS.size() + PICK_BITS)
	if input.restock:
		v |= 1 << RESTOCK_BIT
	v |= clampi(input.order, 0, (1 << ORDER_BITS) - 1) << ORDER_SHIFT
	for i in SKILL_HELD.size():
		if input.get(SKILL_HELD[i]):
			v |= 1 << (SKILL_HELD_SHIFT + i)
	v |= ((input.aim_dir + 1) & ((1 << AIM_BITS) - 1)) << AIM_SHIFT
	if input.special_3:
		v |= 1 << SPECIAL_3_SHIFT
	if input.special_3_held:
		v |= 1 << (SPECIAL_3_SHIFT + 1)
	if input.flame:
		v |= 1 << FLAME_BIT
	return v


static func unpack(v: int) -> SimInput:
	var input := SimInput.new()
	input.move_dir = (v & ((1 << DIR_BITS) - 1)) - 1
	for i in BUTTONS.size():
		input.set(BUTTONS[i], (v >> (DIR_BITS + i)) & 1 == 1)
	input.pick = (v >> (DIR_BITS + BUTTONS.size())) & 3
	input.auto_flags = (v >> (DIR_BITS + BUTTONS.size() + PICK_BITS)) & AutoFlags.ALL
	input.restock = (v >> RESTOCK_BIT) & 1 == 1
	input.order = (v >> ORDER_SHIFT) & ((1 << ORDER_BITS) - 1)
	for i in SKILL_HELD.size():
		input.set(SKILL_HELD[i], (v >> (SKILL_HELD_SHIFT + i)) & 1 == 1)
	input.aim_dir = ((v >> AIM_SHIFT) & ((1 << AIM_BITS) - 1)) - 1
	input.special_3 = (v >> SPECIAL_3_SHIFT) & 1 == 1
	input.special_3_held = (v >> (SPECIAL_3_SHIFT + 1)) & 1 == 1
	input.flame = (v >> FLAME_BIT) & 1 == 1
	return input


## What a fighter is probably still doing when its next input hasn't arrived:
## keep walking and holding the guard, but a press happens once.
static func predict(last: int) -> int:
	return last & (((1 << DIR_BITS) - 1) | (1 << HELD_BIT) | (AutoFlags.ALL << (DIR_BITS + BUTTONS.size() + PICK_BITS))
		| (7 << SKILL_HELD_SHIFT) | (((1 << AIM_BITS) - 1) << AIM_SHIFT) | (2 << SPECIAL_3_SHIFT))
