extends SceneTree
## Headless test for the game server's idle stop (`IdleWatch`, docs/design/server.md,
## "A server that sleeps") and the account client waiting for a server that is
## starting. Run with: godot --headless --path . --script res://tests/test_idle_watch.gd

var _failures: Array[String] = []


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _initialize() -> void:
	var never := IdleWatch.new(0)
	var stopped := false
	for k in IdleWatch.TICKS_PER_MINUTE * 3:
		stopped = stopped or never.tick(0)
	_check(not stopped, "0 minutes never stops the server")

	var watch := IdleWatch.new(2)
	var limit := 2 * IdleWatch.TICKS_PER_MINUTE
	for k in limit - 1:
		stopped = stopped or watch.tick(0)
	_check(not stopped, "an empty server waits its minutes out")
	_check(not watch.tick(1), "a connection starts the wait again")
	for k in limit - 1:
		stopped = stopped or watch.tick(0)
	_check(not stopped, "the wait is counted from the last connection")
	_check(watch.tick(0), "then it says to stop")
	_check(not watch.tick(0), "once")

	# A server that is not up yet: the client tries again instead of giving up, then gives up.
	AccountClient.wake_msec = 5000
	var client := AccountClient.new("ws://127.0.0.1:59981")
	var answers: Array = []
	var started := Time.get_ticks_msec()
	client.request({"op": "ping"}, func(a: Dictionary): answers.append(a))
	while answers.is_empty() and Time.get_ticks_msec() - started < 20000:
		client.poll()
		OS.delay_msec(20)
	var took := Time.get_ticks_msec() - started
	_check(answers.size() == 1 and answers[0].get("error", "") == "unreachable", "a server that never comes up is unreachable in the end: %s" % [answers])
	_check(took >= 2500, "after trying again for a while (%d ms)" % took)
	AccountClient.wake_msec = 0
	answers.clear()
	started = Time.get_ticks_msec()
	client.request({"op": "ping"}, func(a: Dictionary): answers.append(a))
	while answers.is_empty() and Time.get_ticks_msec() - started < 20000:
		client.poll()
		OS.delay_msec(20)
	_check(answers.size() == 1 and Time.get_ticks_msec() - started < 2500, "with no waiting a dead server is reported at once")

	if _failures.is_empty():
		print("test_idle_watch: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
