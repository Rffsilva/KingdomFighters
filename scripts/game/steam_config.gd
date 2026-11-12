class_name SteamConfig
extends Resource
## The Steam release's IDs (docs/tech.md#steam-release), one data file: `data/steam/steam_config.tres`.
## Everything stays off while `app_id` is 0; Ricardo switches Steam on by writing the App ID and
## the three depot IDs from Steamworks into that file. Read by `SteamService` (the game) and
## `tools/steam/make_vdf.py` (the upload workflow); keep the property names in step with both.

## The game's Steam App ID (Steamworks > App Admin). 0 = not set: the Steam layer is off.
@export var app_id := 0
## Depot IDs, one per operating system (Steamworks > SteamPipe > Depots). 0 = not set.
@export var depot_windows := 0
@export var depot_linux := 0
@export var depot_mac := 0
## The Steam branch a build goes to. Never "default" (the public one): that is set by hand.
@export var default_branch := "beta"

const PATH := "res://data/steam/steam_config.tres"


## True when the App ID is written.
func has_app_id() -> bool:
	return app_id > 0


## True when the three depots are written too (the upload needs them).
func has_depots() -> bool:
	return depot_windows > 0 and depot_linux > 0 and depot_mac > 0


static func load_default() -> SteamConfig:
	var res := load(PATH)
	if res is SteamConfig:
		return res
	return SteamConfig.new()
