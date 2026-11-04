class_name CardNav
extends RefCounted
## Walking a hand of Survivors cards with the keyboard or a pad (2026-11-04):
## left and right (keys, D-pad or the left stick) move the highlight, Interact
## (E, Enter, A) picks it. Presses count only after a short lockout, so a
## player mashing in the fight never picks by accident.

const LOCKOUT_TICKS := 20
const STICK_PAST := 0.5

var index := 0
var _lock := LOCKOUT_TICKS
var _stick := 0


## A new hand is up: highlight the first card and wait out the lockout.
func reset() -> void:
	index = 0
	_lock = LOCKOUT_TICKS
	_stick = 0


## Reads one poll() of `bindings` for a hand of `count` cards. Returns true when
## the highlighted card is picked this tick.
func update(bindings: InputBindings, state: Dictionary, count: int) -> bool:
	if count <= 0:
		return false
	var v := bindings.move_vector(state)
	var held := 0
	if v.x <= -STICK_PAST:
		held = -1
	elif v.x >= STICK_PAST:
		held = 1
	var step := 0
	if state.move_left.pressed:
		step = -1
	elif state.move_right.pressed:
		step = 1
	elif held != 0 and held != _stick:
		step = held
	_stick = held
	if _lock > 0:
		_lock -= 1
		return false
	index = posmod(index + step, count)
	return state.interact.pressed
