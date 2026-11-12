class_name OrderWheel
extends RefCounted
## The three-way wheel of a battle's orders (Battles step 1, docs/design/battles.md; view side, the orders travel in
## SimInput.order): hold the Order button (R, or the right stick's click), push the move direction at one of the
## three (up Push, left or right Hold, down Fall back to me) and let go to give it; a tap with no direction passes to
## the next order. The keys 1, 2 and 3 give an order at once. Touch has its own three buttons (TouchControls). While
## the wheel is open the scene lets the fighter stand still. Never touches the sim.

## How far the move direction must go to pick a wedge.
const PICK_DEADZONE := 0.5
const KEYS := {KEY_1: BattleConfig.ORDER_PUSH, KEY_2: BattleConfig.ORDER_HOLD, KEY_3: BattleConfig.ORDER_FALL_BACK}

var open := false
## The wedge the direction points at now (BattleConfig.ORDER_*), 0 for none.
var highlight := 0
var _keys_was := {}


## The order a move vector points at: up Push, down Fall back to me, sideways Hold, 0 inside the dead zone.
static func order_of(move: Vector2) -> int:
	if move.length() < PICK_DEADZONE:
		return 0
	if absf(move.y) >= absf(move.x):
		return BattleConfig.ORDER_PUSH if move.y < 0.0 else BattleConfig.ORDER_FALL_BACK
	return BattleConfig.ORDER_HOLD


## The order after `current` in the cycle Push, Hold, Fall back.
static func next_order(current: int) -> int:
	return BattleConfig.ORDER_PUSH + current % BattleConfig.ORDER_FALL_BACK


## One tick: `state` is InputBindings.poll(), `move` the move vector, `current` the order in force, `keys_down` the
## held keys of KEYS (read from the keyboard when empty). Returns the order given this tick, 0 for none.
func update(state: Dictionary, move: Vector2, current: int, keys_down := {}) -> int:
	var given := 0
	for key in KEYS:
		var down: bool = keys_down.get(key, false) if not keys_down.is_empty() else Input.is_physical_key_pressed(key as Key)
		if down and not _keys_was.get(key, false):
			given = KEYS[key]
		_keys_was[key] = down
	var order: Dictionary = state.get("order", {})
	if order.get("pressed", false):
		open = true
		highlight = 0
	if open:
		if order.get("held", false):
			highlight = order_of(move)
		else:
			open = false
			if given == 0:
				given = highlight if highlight != 0 else next_order(current)
			highlight = 0
	return given
