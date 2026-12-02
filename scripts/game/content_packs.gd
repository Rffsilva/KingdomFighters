class_name ContentPacks
extends Node
## Content packs (2026-12-02, docs/tech.md "Content packs"): the web build ships a small core and fetches the
## rest, art and music by place, as packs the first time they are needed. Autoload `ContentPacksNode` (reached as `ContentPacks.the()`), view side
## only (scripts/sim never reads it). The export is split by `tools/split_web_packs.py`, which writes
## `data/packs/manifest.json` into the core pck: pack id, file (`packs/<id>-<hash>.pck`), bytes, the res://
## prefixes it holds and the packs likely to be wanted next (`after`). Without that manifest (the desktop, the
## editor, the server, headless tests, a web export that was not split) every pack is "present" and none is
## ever fetched: the one pack is the game.
##
## A pack is fetched with the browser's fetch, kept in Cache Storage (disk; a reload fetches nothing, the file
## name carries a content hash), written to the engine's memory file system and mounted with
## `ProjectSettings.load_resource_pack`. `?kf_packs=<url>` moves the fetching to another base URL.
## Needs that are known (a dungeon's floor, its fighters) wait behind the loading bar (`PackLoadingBar`);
## needs that are not (another player's gear, a Training Room pick) never block: the loader asks with
## `exists()` / `request()`, draws without the art and drops its remembered misses on `pack_loaded`.

## The one instance (the autoload `ContentPacksNode`; a headless tool without it gets a plain one with no manifest).
static var _the: ContentPacks


static func the() -> ContentPacks:
	if _the == null:
		_the = ContentPacks.new()
	return _the


signal pack_loaded(id: StringName)
signal pack_failed(id: StringName)

const MANIFEST_PATH := "res://data/packs/manifest.json"
const CACHE_NAME := "kf-packs-v1"
## Packs fetched at the same time (the rest wait their turn).
const PARALLEL := 2
## A prefetch starts only after the game was quiet this long (msec) after the last foreground fetch.
const PREFETCH_QUIET_MSEC := 3000

## id -> {id, file, bytes, prefixes, after}.
var packs := {}
## res:// directory (with its trailing /) or file -> pack id; the deepest one holding a path decides (`pack_of`).
var _rules := {}
## The packs fetched quietly while a menu or the courtyard stands idle, in order (`prefetch_idle`).
var _idle: Array[StringName] = []
var _loaded := {}
## Music file (res:// path) -> pack, for the tracks that are in a pack (`oggs` of the manifest).
var _oggs := {}
var _failed := {}
## id -> {got, total} while a pack is on its way.
var _busy := {}
var _waiting: Array[StringName] = []
var _background: Array[StringName] = []
var _last_foreground := 0
## Tests and tools: act as if packs were missing until `_mount_done` says so (see `simulate`).
var _simulated := false

const SHIM := """
(function () {
	if (window.KFPacks) return;
	const S = {};
	const DIR = '/tmp/kfpacks';
	try { FS.mkdir(DIR); } catch (e) {}
	const key = (file) => new URL('kf-pack/' + file.split('/').pop(), document.baseURI).href;
	async function cacheOf() { try { return await caches.open('%s'); } catch (e) { return null; } }
	async function get(id, url, file, total) {
		const st = S[id] = { st: 'busy', got: 0, total: total, path: '', err: '' };
		try {
			let buf = null;
			const cache = await cacheOf();
			if (cache) {
				try {
					const hit = await cache.match(key(file));
					if (hit) buf = new Uint8Array(await hit.arrayBuffer());
				} catch (e) {}
			}
			let last = null;
			for (let i = 0; i < 3 && !buf; i++) {
				try {
					const r = await fetch(url);
					if (!r.ok) throw new Error('HTTP ' + r.status);
					const reader = r.body.getReader();
					const parts = [];
					let n = 0;
					for (;;) {
						const c = await reader.read();
						if (c.done) break;
						parts.push(c.value);
						n += c.value.length;
						st.got = n;
					}
					buf = new Uint8Array(n);
					let o = 0;
					for (const p of parts) { buf.set(p, o); o += p.length; }
					if (cache) { try { await cache.put(key(file), new Response(buf)); } catch (e) {} }
				} catch (e) {
					last = e;
					buf = null;
					st.got = 0;
					await new Promise((ok) => setTimeout(ok, 700 * (i + 1)));
				}
			}
			if (!buf) throw last || new Error('no data');
			const path = DIR + '/' + file.split('/').pop();
			FS.writeFile(path, buf);
			st.got = buf.length;
			st.path = path;
			st.st = 'done';
		} catch (e) {
			st.st = 'error';
			st.err = String(e);
		}
	}
	async function prune(files) {
		const cache = await cacheOf();
		if (!cache) return;
		const keep = files.map(key);
		for (const r of await cache.keys()) { if (!keep.includes(r.url)) await cache.delete(r); }
	}
	window.KFPacks = { get: get, prune: prune, state: S, poll: () => JSON.stringify(S) };
})();
""" % CACHE_NAME

var _shim_ready := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if not name.begins_with("@") and _the != self and get_parent() == get_tree().root:
		_the = self
	if not OS.has_feature("web") or not FileAccess.file_exists(MANIFEST_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if parsed is Dictionary:
		setup(parsed)
	if enabled():
		JavaScriptBridge.eval(SHIM, false)
		_shim_ready = true
		var files: Array = []
		for id in packs:
			files.append(packs[id].file)
		JavaScriptBridge.eval("KFPacks.prune(%s)" % JSON.stringify(files), true)


## Reads a manifest (the file's dictionary). Called by `_ready`, and by tests with their own.
func setup(manifest: Dictionary) -> void:
	packs.clear()
	_rules.clear()
	_idle.clear()
	_oggs.clear()
	_loaded.clear()
	_failed.clear()
	for p in manifest.get("packs", []):
		var id := StringName(p.id)
		packs[id] = p
		for prefix in p.get("prefixes", []):
			_rules[String(prefix)] = id
		for ogg in p.get("oggs", []):
			_oggs[String(ogg)] = id
	for id in manifest.get("idle", []):
		_idle.append(StringName(id))


## Tests: packs are missing until `mount_simulated` (no browser, nothing fetched).
func simulate(manifest: Dictionary) -> void:
	setup(manifest)
	_simulated = true


## Tests: the pack `id` arrived.
func mount_simulated(id: StringName) -> void:
	_mounted(id)


## Whether packs are in play (a split web build, or a simulation).
func enabled() -> bool:
	return not packs.is_empty() and (_simulated or OS.has_feature("web"))


## The pack holding `path` (a res:// path), &"" for the core and for paths no pack holds.
func pack_of(path: String) -> StringName:
	if _rules.is_empty():
		return &""
	var hit: Variant = _rules.get(path)
	if hit != null:
		return hit
	var dir := path
	while true:
		var cut := dir.rfind("/")
		if cut <= 6:
			return &""
		dir = dir.substr(0, cut)
		hit = _rules.get(dir + "/")
		if hit != null:
			return hit
	return &""


## Whether pack `id` is usable now (the core, a build without packs and a mounted pack are).
func has(id: StringName) -> bool:
	return id == &"" or not enabled() or _loaded.has(id)


func has_path(path: String) -> bool:
	return has(pack_of(path))


## `ResourceLoader.exists(path)` that also asks for the path's pack when that is not mounted yet.
func exists(path: String) -> bool:
	if ResourceLoader.exists(path):
		return true
	if enabled():
		var id := pack_of(path)
		if id != &"" and not has(id):
			request([id])
	return false


## Whether `path` is there, or in a pack that has not come yet (a track a place names: it plays when its pack lands).
## For music and other files the manifest lists (`oggs`); asks for the pack.
func may_exist(path: String) -> bool:
	if ResourceLoader.exists(path):
		return true
	if enabled() and _oggs.has(path) and not has(_oggs[path]):
		request([_oggs[path]])
		return true
	return false


## The ids among `ids` that are not mounted yet.
func missing(ids: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ids:
		var sid := StringName(id)
		if sid != &"" and not has(sid) and not out.has(sid) and packs.has(sid):
			out.append(sid)
	return out


## The packs of these res:// paths that are not mounted.
func missing_for_paths(paths: Array) -> Array[StringName]:
	var ids: Array = []
	for path in paths:
		ids.append(pack_of(String(path)))
	return missing(ids)


## Bytes still to fetch for these packs (the loading bar's number).
func bytes_left(ids: Array) -> int:
	var n := 0
	for id in missing(ids):
		n += int(packs[id].bytes)
		if _busy.has(id):
			n -= int(_busy[id].got)
	return maxi(n, 0)


## 0 to 1: the share of `ids` fetched.
func progress(ids: Array) -> float:
	var total := 0
	var got := 0
	for id in ids:
		var sid := StringName(id)
		if not packs.has(sid):
			continue
		var b := int(packs[sid].bytes)
		total += b
		if has(sid):
			got += b
		elif _busy.has(sid):
			got += mini(int(_busy[sid].got), b)
	return 1.0 if total == 0 else clampf(float(got) / float(total), 0.0, 1.0)


## Asks for packs and returns when they are all mounted (or one failed: the result says). Awaitable.
func ensure(ids: Array) -> bool:
	var todo := missing(ids)
	for id in todo:
		_want(id, true)
	while true:
		var left := missing(ids)
		if left.is_empty():
			return true
		for id in left:
			if _failed.has(id):
				return false
		await get_tree().process_frame
	return true


## Asks for packs and goes on (the thing shows without the art until `pack_loaded`).
func request(ids: Array) -> void:
	for id in missing(ids):
		_want(id, true)


## Background fetch of packs likely to be wanted: they wait until nothing else is on the way (and the scene has
## stood quiet a few seconds).
func prefetch(ids: Array) -> void:
	if _background.is_empty() and _busy.is_empty():
		_last_foreground = Time.get_ticks_msec()
	for id in missing(ids):
		_want(id, false)


## The packs a pack's `after` hints name, plus the packs of the files named: what to fetch quietly next.
func after_of(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if packs.has(id):
		for a in packs[id].get("after", []):
			out.append(StringName(a))
	return out


## Whether a pack failed to arrive (no connection): the bar says so, and `retry` asks again.
func failed(ids: Array) -> bool:
	for id in ids:
		if _failed.has(StringName(id)):
			return true
	return false


func retry(ids: Array) -> void:
	for id in ids:
		_failed.erase(StringName(id))
	request(ids)


func is_busy() -> bool:
	return not _busy.is_empty() or not _waiting.is_empty()


func _want(id: StringName, foreground: bool) -> void:
	if not packs.has(id) or has(id) or _busy.has(id):
		return
	_failed.erase(id)
	if foreground:
		_last_foreground = Time.get_ticks_msec()
		_background.erase(id)
		if not _waiting.has(id):
			_waiting.append(id)
	elif not _waiting.has(id) and not _background.has(id):
		_background.append(id)
	set_process(true)


func _process(_delta: float) -> void:
	_pump()
	if _busy.is_empty() and _waiting.is_empty() and _background.is_empty():
		set_process(false)
		return
	for id in _busy.keys():
		_poll(id)


func _pump() -> void:
	while _busy.size() < PARALLEL:
		var id := &""
		if not _waiting.is_empty():
			id = _waiting.pop_front()
		elif not _background.is_empty() and _busy.is_empty() \
				and Time.get_ticks_msec() - _last_foreground > PREFETCH_QUIET_MSEC:
			id = _background.pop_front()
		else:
			return
		_start(id)


func _start(id: StringName) -> void:
	if _simulated or not _shim_ready:
		# Nothing to fetch with: the pack is mounted by `mount_simulated`, or stays missing.
		_busy[id] = {"got": 0}
		return
	var p: Dictionary = packs[id]
	_busy[id] = {"got": 0}
	JavaScriptBridge.eval("KFPacks.get(%s, %s, %s, %d)" % [JSON.stringify(String(id)),
			JSON.stringify(_url_of(p.file)), JSON.stringify(p.file), int(p.bytes)], true)


func _url_of(file: String) -> String:
	var base := _override_base()
	if base == "":
		return file
	return base.trim_suffix("/") + "/" + file.get_file()


static func _override_base() -> String:
	if not OS.has_feature("web"):
		return ""
	var raw: Variant = JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kf_packs') || '')", true)
	return str(raw) if raw != null else ""


func _poll(id: StringName) -> void:
	if _simulated or not _shim_ready:
		return
	var raw: Variant = JavaScriptBridge.eval("(KFPacks.state[%s] ? JSON.stringify(KFPacks.state[%s]) : '')" % [
			JSON.stringify(String(id)), JSON.stringify(String(id))], true)
	var text := str(raw) if raw != null else ""
	if text == "":
		return
	var st: Variant = JSON.parse_string(text)
	if not st is Dictionary:
		return
	_busy[id].got = int(st.get("got", 0))
	match String(st.get("st", "")):
		"done":
			if ProjectSettings.load_resource_pack(String(st.path)):
				_mounted(id)
			else:
				_fail(id, "can't mount " + String(st.path))
		"error":
			_fail(id, String(st.get("err", "")))


func _mounted(id: StringName) -> void:
	_busy.erase(id)
	_waiting.erase(id)
	_loaded[id] = true
	pack_loaded.emit(id)


func _fail(id: StringName, why: String) -> void:
	push_warning("Pack %s failed: %s" % [id, why])
	_busy.erase(id)
	_failed[id] = why
	pack_failed.emit(id)


## The packs of a fighter's worn gear (armor, weapon) and body: what a scene needs to draw it.
func packs_for_stats(stats: FighterStats) -> Array[StringName]:
	var paths: Array = []
	if stats == null:
		return []
	for a in [stats.helm, stats.gloves, stats.chest, stats.pants]:
		if a != null:
			paths.append("res://art/armor/%s/" % (a as ArmorData).art_folder())
	if stats.weapon != null:
		paths.append("res://art/weapons/%s/" % stats.weapon.id)
	if stats.unit != null:
		paths.append("res://art/human/%s/" % stats.unit.id)
	return missing_for_paths(paths)


## A dungeon's packs: its race's bodies and area music, and the bosses' (`<race>_base`, `<race>_dungeon`).
func packs_for_dungeon(theme: DungeonTheme) -> Array[StringName]:
	return missing(["%s_base" % theme.race, "%s_dungeon" % theme.race])


## An Open World land's packs: its race's, the field bosses' and the god's.
func packs_for_region(region: WorldRegion) -> Array[StringName]:
	var race := region.unit_prefix.trim_suffix("_")
	var ids: Array = ["%s_base" % race, "%s_land" % race]
	if region.god != null:
		ids.append("god_%s" % region.god.id)
	return missing(ids)


## A battle's packs: the Kingdom's army and the race it fights.
func packs_for_battle(race: StringName) -> Array[StringName]:
	var ids: Array = ["kingdom_army"]
	if race != &"":
		ids.append("%s_base" % race)
	return missing(ids)


## While a menu or the courtyard is idle: the likely next packs, quietly (the manifest's `idle` list, then what
## the packs already here name in `after`). Cheap to call again and again.
func prefetch_idle() -> void:
	if not enabled():
		return
	prefetch(_idle)
	for id in _loaded.keys():
		prefetch(after_of(id))
