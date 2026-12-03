extends RefCounted
## Leftover shim: the Versus mode was removed 2026-12-03. scripts/net/online_match.gd still preloads this file
## for `dress`; the netcode thread deletes this file with it. New code uses fighter_loadout.gd.

const FighterLoadout := preload("res://scripts/game/fighter_loadout.gd")


static func dress(f: FighterStats, p: FighterStats) -> void:
	FighterLoadout.dress(f, p)
