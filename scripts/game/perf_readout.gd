class_name PerfReadout
extends Label
## A small frame-time readout for lag hunting (F3 shows or hides it): the
## frames a second, and how long the scene's tick took (average and worst of
## the last second, in ms; a tick has 16.7 ms at 60 a second).

const WINDOW_TICKS := 60
const BUDGET_USEC := 16667

var _sum := 0
var _worst := 0
var _count := 0
var _slow := 0


func _init() -> void:
	visible = false
	position = Vector2(8, 120)
	add_theme_font_size_override("font_size", 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func record(usec: int) -> void:
	_sum += usec
	_worst = maxi(_worst, usec)
	_count += 1
	if usec > BUDGET_USEC:
		_slow += 1
	if _count >= WINDOW_TICKS:
		text = "%d fps  tick avg %.1f ms  worst %.1f ms  over budget %d/%d" % [
				Engine.get_frames_per_second(), _sum / 1000.0 / _count, _worst / 1000.0, _slow, _count]
		_sum = 0
		_worst = 0
		_count = 0
		_slow = 0


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F3:
		visible = not visible
