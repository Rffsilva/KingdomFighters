class_name VersusSetup
extends RefCounted
## The Versus mode's side select and character select, without the UI: which
## controller plays which side, and which preset each side picks. Sides that
## no controller takes are played by the AI, and the main controller (the one
## that started Versus) picks their presets after its own.
##
## Controllers are InputBindings controller ids: KEYBOARD_CONTROLLER (keyboard
## and touch) or a gamepad's device id.

const SIDES := 2
## How many round wins take the match: the choices on side select, and the
## default (first to 2 round wins, a best of 3).
const ROUND_CHOICES: Array[int] = [1, 2, 3, 5]
const DEFAULT_ROUNDS := 2
const NO_SIDE := -1
## controller_on() for a side the AI plays.
const NOBODY := -100

var main_controller: int
## The controllers in display order. The main controller is always one.
var controllers: Array[int] = []
## Controller -> side (NO_SIDE in the middle).
var side_of := {}
var preset_count: int
## Per side: the preset under the cursor, and whether it's picked.
var pick: Array[int] = []
var locked: Array[bool] = []
## Round wins that take the match.
var rounds_to_win := DEFAULT_ROUNDS
## Per side: the weapon set it starts every round with (0 or 1).
## Per side: the gamepad preset its player uses (an InputBindings preset id).
var controls: Array[String] = []


func _init(main: int, presets: int, gamepad_preset := InputBindings.DEFAULT_GAMEPAD_PRESET) -> void:
	main_controller = main
	preset_count = presets
	for side in SIDES:
		pick.append(side % maxi(presets, 1))
		locked.append(false)
		controls.append(gamepad_preset if InputBindings.preset_index(gamepad_preset) >= 0 else InputBindings.DEFAULT_GAMEPAD_PRESET)
	set_controllers([main])
	# The main controller starts on P1, ready to go.
	side_of[main] = 0


## Updates the connected controllers (gamepads come and go). Controllers that
## stay keep their side. If the main controller is gone, the keyboard is.
func set_controllers(list: Array[int]) -> void:
	controllers = list.duplicate()
	if not controllers.has(main_controller):
		main_controller = InputBindings.KEYBOARD_CONTROLLER
		if not controllers.has(main_controller):
			controllers.insert(0, main_controller)
	var sides := {}
	for c in controllers:
		sides[c] = side_of.get(c, NO_SIDE)
	side_of = sides


# --- Side select ---

## Moves a controller one step left (dir -1, toward P1) or right (dir 1,
## toward P2). A side another controller holds stays closed.
func move(controller: int, dir: int) -> void:
	if not side_of.has(controller):
		return
	var side: int = side_of[controller]
	var target := side
	if side == NO_SIDE:
		target = 0 if dir < 0 else 1
	elif (side == 0 and dir > 0) or (side == 1 and dir < 0):
		target = NO_SIDE
	place(controller, target)


## Puts a controller on a side (or NO_SIDE), if that side is free.
func place(controller: int, side: int) -> void:
	if not side_of.has(controller):
		return
	if side != NO_SIDE and controller_on(side) not in [NOBODY, controller]:
		return
	side_of[controller] = side


## The controller on a side, or NOBODY when the AI plays it.
func controller_on(side: int) -> int:
	for c in controllers:
		if side_of[c] == side:
			return c
	return NOBODY


func is_ai(side: int) -> bool:
	return controller_on(side) == NOBODY


## The main controller steps through the round choices (dir -1 or 1).
func cycle_rounds(controller: int, dir: int) -> void:
	if controller != main_controller:
		return
	var i := wrapi(ROUND_CHOICES.find(rounds_to_win) + dir, 0, ROUND_CHOICES.size())
	rounds_to_win = ROUND_CHOICES[i]


# --- Character select ---

## The sides a controller picks for, in order: its own side, then (for the
## main controller) every AI side.
func picks_for(controller: int) -> Array[int]:
	var out: Array[int] = []
	var own: int = side_of.get(controller, NO_SIDE)
	if own != NO_SIDE:
		out.append(own)
	if controller == main_controller:
		for side in SIDES:
			if is_ai(side):
				out.append(side)
	return out


## The side a controller is picking for now: the first of its sides not
## picked yet, or NO_SIDE.
func active_side(controller: int) -> int:
	for side in picks_for(controller):
		if not locked[side]:
			return side
	return NO_SIDE


## Moves a controller's cursor through the presets (dir -1 up, 1 down).
func move_cursor(controller: int, dir: int) -> void:
	var side := active_side(controller)
	if side != NO_SIDE:
		pick[side] = wrapi(pick[side] + dir, 0, preset_count)


## Puts a controller's cursor on preset `index` (the tile grid steps in two
## directions, so the screen finds the next tile and sets it here).
func set_cursor(controller: int, index: int) -> void:
	var side := active_side(controller)
	if side != NO_SIDE and index >= 0 and index < preset_count:
		pick[side] = index


## Switches the gamepad preset of a gamepad's own side (dir -1 or 1), while
## its fighter isn't picked yet. The keyboard has no presets.
func cycle_controls(controller: int, dir: int) -> void:
	var side: int = side_of.get(controller, NO_SIDE)
	if controller < 0 or side == NO_SIDE or locked[side]:
		return
	var count := InputBindings.GAMEPAD_PRESETS.size()
	var i := wrapi(InputBindings.preset_index(controls[side]) + dir, 0, count)
	controls[side] = InputBindings.GAMEPAD_PRESETS[i][0]


## Picks the preset under the cursor for the controller's active side.
func confirm(controller: int) -> void:
	var side := active_side(controller)
	if side != NO_SIDE:
		locked[side] = true


## Picks a preset for a side straight away (clicked or tapped). A side that
## is already picked keeps its pick until it is taken back (Back / Esc).
func choose(side: int, preset: int) -> void:
	if locked[side]:
		return
	pick[side] = preset
	locked[side] = true


## Takes back the controller's last pick. Returns true when there was none to
## take back and it's the main controller: back to side select.
func back(controller: int) -> bool:
	var sides := picks_for(controller)
	for k in range(sides.size() - 1, -1, -1):
		if locked[sides[k]]:
			locked[sides[k]] = false
			return false
	return controller == main_controller


func all_locked() -> bool:
	return not locked.has(false)


func unlock_all() -> void:
	for side in SIDES:
		locked[side] = false
