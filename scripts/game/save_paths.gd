class_name SavePaths
extends RefCounted
## Where the characters and the account chest are saved. On a device that
## isn't signed in to the game server they are the device's own files
## (`user://characters.json`, `user://account.json`; in the browser build
## user:// lives in the browser's storage). While a player is signed in they
## are the account's vault, mirrored in a folder of its own and kept in step
## with the server by `VaultSync` (docs/design/server.md). A screen that wants
## "the saves in use" passes "" and the savers ask here.

const DEVICE_CHARACTERS := "user://characters.json"
const DEVICE_ACCOUNT := "user://account.json"

## The mirror folder of the signed-in account's vault, or "" for the device's.
static var folder := ""


static func characters() -> String:
	return folder + "/characters.json" if folder != "" else DEVICE_CHARACTERS


static func account() -> String:
	return folder + "/account.json" if folder != "" else DEVICE_ACCOUNT


## `path` when given, else the characters in use.
static func characters_or(path: String) -> String:
	return path if path != "" else characters()


static func account_or(path: String) -> String:
	return path if path != "" else account()


## The account's saves, in the folder for account `id`.
static func use_account(id: int) -> void:
	folder = "user://vault_%d" % id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))


static func use_device() -> void:
	folder = ""
