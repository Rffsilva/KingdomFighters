class_name AccountVault
extends RefCounted
## What the server keeps for each account besides who they are (docs/design/
## server.md, phase 4): the Characters screen's slots and the account chest, as
## the same dictionaries the game saves on a device (CharacterRoster,
## AccountStore). A device sends them whole; the server cleans them (what
## doesn't load is dropped, levels and stats are bounded) and keeps a revision
## number, so a device that is behind is told and takes the server's copy
## instead of overwriting it. The cleaning is the floor, not the authority:
## which levels and loot a character may earn is the server's to decide once
## dungeons run on it.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The most a roster plus a chest may weigh, as JSON text.
const MAX_BYTES := 600000


static func rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


## An empty vault: no characters, an empty chest, revision 0.
static func empty() -> Dictionary:
	return {"rev": 0, "roster": clean_roster({}), "chest": clean_chest({})}


## A roster as CharacterRoster.save writes it ({"slots": [...]}), every slot
## a loadable character or null.
static func clean_roster(d: Dictionary) -> Dictionary:
	var top: int = rules().max_level
	var saved: Array = d.get("slots", []) if d.get("slots", []) is Array else []
	var out := []
	for k in CharacterRoster.SLOTS:
		var entry: Variant = saved[k] if k < saved.size() else null
		if not entry is Dictionary or str(entry.get("name", "")).strip_edges() == "":
			out.append(null)
			continue
		var sheet := CharacterSheet.from_dict(entry)
		sheet.name = sheet.name.strip_edges().left(24)
		sheet.level = clampi(sheet.level, 1, top)
		for s in sheet.stats.size():
			sheet.stats[s] = clampi(sheet.stats[s], 0, top * 6)
		out.append(sheet.to_dict())
	return {"slots": out}


## A chest as AccountStore.save writes it.
static func clean_chest(d: Dictionary) -> Dictionary:
	var chest := AccountChest.new()
	AccountStore.from_dict(d, chest)
	return AccountStore.to_dict(chest)


## Whether the two documents are small enough to keep.
static func fits(roster: Dictionary, chest: Dictionary) -> bool:
	return JSON.stringify(roster).length() + JSON.stringify(chest).length() <= MAX_BYTES
