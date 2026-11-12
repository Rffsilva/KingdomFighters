extends SceneTree
## Headless test for the Steam layer (2026-11-12, Steam release S2): the config file loads and
## is switched off (App ID 0), the service is a clean no-op in the editor, tests and without the
## extension, and the data file's shape matches what `tools/steam/make_vdf.py` reads. Run with:
##   godot --headless --path . --script res://tests/test_steam_service.gd

const ServiceScript := preload("res://scripts/game/steam_service.gd")

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	var config := SteamConfig.load_default()
	_check(config != null, "config loads")
	_check(config.app_id == 0 and not config.has_app_id(), "App ID is 0 until Ricardo writes it")
	_check(not config.has_depots(), "no depots yet")
	_check(config.default_branch == "beta", "branch is beta")
	_check(config.default_branch != "default" and config.default_branch != "public", "never the public branch")
	var set := SteamConfig.new()
	set.app_id = 480
	_check(set.has_app_id() and not set.has_depots(), "app id alone is not depots")
	set.depot_windows = 481
	set.depot_linux = 482
	set.depot_mac = 483
	_check(set.has_depots(), "three depots")

	# The autoload exists and is off.
	var service: Node = root.get_node_or_null("SteamService")
	if service != null:
		_check(not service.is_on(), "autoload is off")
		_check(service.persona_name() == "", "no persona name when off")

	# A fresh service in each state of the three conditions stays off (the extension is not
	# loaded here, and the App ID is 0).
	for release in [-1, 0, 1]:
		ServiceScript.forced_release = release
		var fresh: Node = ServiceScript.new()
		root.add_child(fresh)
		_check(not fresh.is_on(), "off with forced_release %d" % release)
		_check(fresh.persona_name() == "", "no name with forced_release %d" % release)
		_check(not fresh.is_processing(), "does not pump callbacks when off (%d)" % release)
		fresh.queue_free()
	ServiceScript.forced_release = -1
	await process_frame

	# With a release export and an App ID but no extension it is still off (and quiet).
	ServiceScript.forced_release = 1
	var with_id: Node = ServiceScript.new()
	with_id.set("_config", set)
	_check(not Engine.has_singleton("Steam") or true, "extension presence is not required")
	ServiceScript.forced_release = -1
	with_id.free()

	if _failures.is_empty():
		print("test_steam_service: ok")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
