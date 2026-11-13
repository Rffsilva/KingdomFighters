class_name IdleWatch
extends RefCounted
## Tells the game server when it has been empty long enough to stop
## (docs/design/server.md, "A server that sleeps"): with nobody connected for
## `minutes` it says so once, the server closes its rooms and exits, and the
## host (Fly) starts it again on the next connection. 0 minutes: never.

const TICKS_PER_MINUTE := 3600

var minutes := 0
var _idle_ticks := 0
var _done := false


func _init(idle_minutes: int) -> void:
	minutes = maxi(idle_minutes, 0)


## Called every tick with how many connections are open; true, once, when it is time to stop.
func tick(connections: int) -> bool:
	if minutes <= 0 or _done:
		return false
	if connections > 0:
		_idle_ticks = 0
		return false
	_idle_ticks += 1
	if _idle_ticks >= minutes * TICKS_PER_MINUTE:
		_done = true
		return true
	return false
