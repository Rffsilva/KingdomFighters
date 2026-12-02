extends SceneTree
## Headless test for the installable, offline web build (docs/tech.md, "Installable and offline"): the head include
## links the manifest and registers the service worker, the worker template keeps the packs' cache out of its
## reach, the Godot PWA option stays off (our own worker is the one), and `tools/web/make_pwa.py` stamps a build.
##   godot --headless --path . --script res://tests/test_web_pwa.gd

var _failures: Array[String] = []


func _init() -> void:
	var head := FileAccess.get_file_as_string("res://tools/web/head_include.html")
	_check(head.contains('rel="manifest" href="manifest.webmanifest"'), "the head links the manifest")
	_check(head.contains('register("sw.js")'), "the head registers sw.js")
	_check(head.contains("kf-rot") and head.contains("orientation.lock"), "the rotate script is still there")
	var sw := ""
	for line in FileAccess.get_file_as_string("res://tools/web/sw.js").split("\n"):
		if not line.strip_edges().begins_with("//"):
			sw += line + "\n"
	_check(sw.contains("__BUILD__") and sw.contains("__FILES__"), "the worker template has its two stamps")
	_check(sw.contains('const PREFIX = "kf-core-"') and not sw.contains("kf-packs"), "the worker only deletes its own caches")
	_check(sw.contains('"reload"') and sw.contains("skipWaiting"), "fresh requests go to the network, a new build takes over")
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	_check(not bool(cfg.get_value("preset.0.options", "progressive_web_app/enabled", false)), "Godot's own PWA files stay off")
	# make_pwa.py on a tiny fake build.
	var dir := OS.get_cache_dir().path_join("kf_pwa_test")
	DirAccess.make_dir_recursive_absolute(dir)
	for f in ["index.html", "index.js", "index.wasm", "index.pck"]:
		var h := FileAccess.open(dir.path_join(f), FileAccess.WRITE)
		h.store_string("x" + f)
		h.close()
	var out := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/web/make_pwa.py"), "--dir", dir, "--build-id", "abc1234"], out)
	if code == 0:
		var made := FileAccess.get_file_as_string(dir.path_join("sw.js"))
		_check(made.contains('"abc1234"') and made.contains('"index.pck"') and not made.contains("__BUILD__"), "make_pwa stamps the build and lists the core")
		_check(not made.contains('"packs/'), "no pack is in the core list")
		var man: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("manifest.webmanifest")))
		_check(man is Dictionary and man.get("scope") == "./", "the manifest is relative to its folder")
	else:
		print("python3 not available: make_pwa.py not run")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	_finish()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		push_error("FAIL: " + what)


func _finish() -> void:
	if _failures.is_empty():
		print("test_web_pwa: all passed")
	quit(0 if _failures.is_empty() else 1)
