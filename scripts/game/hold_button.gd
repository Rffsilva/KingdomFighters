class_name HoldButton
extends Button
## A button for something that cannot be undone: it only fires `held` after
## A / Enter / a click or touch is kept down for `HOLD_SECONDS`. A tap shows
## the fill and does nothing. Its text carries the "Hold" cue.

signal held

## How long the press is kept down.
const HOLD_SECONDS := 1.0

var progress := 0.0
var _down := false


func _init() -> void:
	button_down.connect(func(): _down = true)
	button_up.connect(_release)
	focus_exited.connect(_release)


func _process(delta: float) -> void:
	if not _down:
		return
	step(delta)


## Advances the hold by `delta` seconds; emits `held` once when it is full.
func step(delta: float) -> void:
	progress += delta
	queue_redraw()
	if progress >= HOLD_SECONDS:
		_release()
		held.emit()


func _release() -> void:
	_down = false
	progress = 0.0
	queue_redraw()


func _draw() -> void:
	if progress > 0.0:
		var w := size.x * clampf(progress / HOLD_SECONDS, 0.0, 1.0)
		draw_rect(Rect2(0, size.y - 6, w, 6), Color(0.85, 0.25, 0.2))
