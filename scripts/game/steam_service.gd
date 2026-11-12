extends Node
## Autoload `SteamService`: the Steam layer of the desktop release (docs/tech.md#steam-release).
## It is on only when all of these hold: the export carries the feature tag `desktop_release`,
## the GodotSteam extension is loaded (the `Steam` singleton exists) and `data/steam/steam_config.tres`
## has an App ID. Then it starts Steam and pumps its callbacks each frame. In every other case
## (the web build, the dedicated server, the editor, the tests, a desktop build before the App ID
## is written, a machine without the Steam client) it does nothing and `is_on()` is false.
## View side only: nothing in `scripts/sim/` or `scripts/net/` reads it.
## The singleton is reached by name at run time, so the project loads without the extension.

var _steam: Object = null
var _on := false
var _config: SteamConfig
## Tests set this to 1 to act as an export with the feature tag, 0 to act as without it; -1 reads
## the real export.
static var forced_release := -1


func _ready() -> void:
	_config = SteamConfig.load_default()
	if not _wanted():
		set_process(false)
		return
	_steam = Engine.get_singleton("Steam")
	_on = _start()
	set_process(_on)


## Why Steam would be started at all: the release feature, the extension and an App ID.
func _wanted() -> bool:
	if OS.has_feature("web") or OS.has_feature("dedicated_server"):
		return false
	var release := OS.has_feature("desktop_release") if forced_release < 0 else forced_release == 1
	return release and Engine.has_singleton("Steam") and _config.has_app_id()


func _start() -> bool:
	if _steam == null:
		return false
	# Steam also reads the App ID from the environment; set it so a build started outside the
	# Steam client does not need a steam_appid.txt next to it (that file never ships).
	OS.set_environment("SteamAppId", str(_config.app_id))
	OS.set_environment("SteamGameId", str(_config.app_id))
	var result: Variant = null
	if _steam.has_method("steamInitEx"):
		result = _steam.call("steamInitEx", false, _config.app_id, false)
	elif _steam.has_method("steamInit"):
		result = _steam.call("steamInit", false, _config.app_id)
	# steamInitEx answers {status: int, verbal: String}, status 0 is OK; steamInit answers the same shape.
	if result is Dictionary and int(result.get("status", 1)) == 0:
		return true
	push_warning("Steam did not start: %s" % str(result))
	return false


func _process(_delta: float) -> void:
	if _on and _steam.has_method("run_callbacks"):
		_steam.call("run_callbacks")


## True while Steam is running for this game.
func is_on() -> bool:
	return _on


## The player's Steam name, or "" when Steam is off.
func persona_name() -> String:
	if _on and _steam.has_method("getPersonaName"):
		return str(_steam.call("getPersonaName"))
	return ""


## The IDs in use (a copy of the data file's resource), for the title and the tests.
func config() -> SteamConfig:
	return _config
