class_name VaultMerge
extends RefCounted
## Brings the characters and chest a device holds together with the ones an
## account holds (docs/design/server.md, characters are the account's). Both
## sides are the dictionaries the game saves (CharacterRoster, AccountStore);
## a character and the chest carry `saved_at`, so the newer copy is known.
## `plan` lists, slot by slot, what is the same, what only one side has and
## what differs (a conflict); `apply` builds the merged documents from the
## player's choices. Pure functions, no files: VaultSync does the files.

const DEVICE := "device"
const ACCOUNT := "account"
## The pick that keeps the pieces of both chests (Proposed, 2026-11-12).
const COMBINE := "combine"
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")


## One character as a string that is the same for the same character, whatever
## its `saved_at` and however it was written.
static func fingerprint(entry: Dictionary) -> String:
	var d := CharacterSheet.from_dict(entry).to_dict()
	d.erase("saved_at")
	return JSON.stringify(d)


static func chest_fingerprint(d: Dictionary) -> String:
	var chest := AccountChest.new()
	AccountStore.from_dict(d, chest)
	var out := AccountStore.to_dict(chest)
	out.erase("saved_at")
	return JSON.stringify(out)


## The `saved_at` a save gets: the one it had if it is the same as what was
## saved before (`old`, as the file held it; `fp` fingerprints it), else now.
static func stamp_for(old: Dictionary, new_fingerprint: String, fp: Callable) -> int:
	if not old.is_empty() and fp.call(old) == new_fingerprint:
		return int(old.get("saved_at", 0))
	return int(Time.get_unix_time_from_system())


## Whether a chest document holds nothing.
static func chest_is_empty(d: Dictionary) -> bool:
	return chest_fingerprint(d) == chest_fingerprint({})


## What to do with each slot and the chest:
## {"slots": [{"slot", "kind", "device", "account", "newer"}, ...],
##  "chest": {"kind", "device", "account", "newer"},
##  "conflicts": ["slot 0", ..., "chest"]}
## `kind` is "empty" (neither has it), "same", "device_only", "account_only"
## or "conflict"; `newer` is "device" or "account" (the account's when the
## times don't tell).
static func plan(device_roster: Dictionary, account_roster: Dictionary, device_chest: Dictionary, account_chest: Dictionary) -> Dictionary:
	var slots := []
	var conflicts := []
	for k in CharacterRoster.SLOTS:
		var d := _entry(device_roster, k)
		var a := _entry(account_roster, k)
		var row := {"slot": k, "kind": "empty", "device": d, "account": a, "newer": ACCOUNT}
		if not d.is_empty() and a.is_empty():
			row.kind = "device_only"
		elif d.is_empty() and not a.is_empty():
			row.kind = "account_only"
		elif not d.is_empty():
			row.kind = "same" if fingerprint(d) == fingerprint(a) else "conflict"
			row.newer = _newer(d, a)
		slots.append(row)
		if row.kind == "conflict":
			conflicts.append("slot %d" % k)
	var chest := {"kind": "empty", "device": device_chest, "account": account_chest, "newer": ACCOUNT}
	var d_empty := chest_is_empty(device_chest)
	var a_empty := chest_is_empty(account_chest)
	if not d_empty and a_empty:
		chest.kind = "device_only"
	elif d_empty and not a_empty:
		chest.kind = "account_only"
	elif not d_empty:
		chest.kind = "same" if chest_fingerprint(device_chest) == chest_fingerprint(account_chest) else "conflict"
		chest.newer = _newer(device_chest, account_chest)
	if chest.kind == "conflict":
		conflicts.append("chest")
	return {"slots": slots, "chest": chest, "conflicts": conflicts}


## The merged roster and chest, and whether each takes anything from the
## device (when not, the account's files stay as they are). `choices` maps a
## slot number, or "chest", to "device" or "account" for the conflicts; a
## conflict not in it takes the newer copy.
static func apply(plan: Dictionary, choices := {}) -> Dictionary:
	var slots := []
	var from_device := false
	for row in plan.slots:
		var from := _side(row, choices.get(row.slot, row.newer))
		slots.append(from if not from.is_empty() else null)
		from_device = from_device or (not from.is_empty() and is_same(from, row.device))
	var chest: Dictionary = plan.chest
	var chest_from := _side(chest, choices.get("chest", chest.newer))
	if chest.kind == "conflict" and choices.get("chest", "") == COMBINE:
		chest_from = combine_chests(chest.device, chest.account).chest
	return {"roster": {"slots": slots}, "chest": chest_from if chest.kind != "empty" else AccountStore.to_dict(AccountChest.new()),
			"roster_from_device": from_device, "chest_from_device": not chest_from.is_empty() and (is_same(chest_from, chest.device) or choices.get("chest", "") == COMBINE)}


## Both chests in one, piece by piece (the third pick on the chest's row). A
## piece is the same piece when its file, rarity, archetype, attributes and
## Upgrade level match, and both chests holding it count it once: a piece
## copied on both sides from before they parted is never doubled, one of
## which there are two stays two. The account's chest comes first; the
## device's other pieces follow into the same place (Armory or Kingdom Bank)
## while there is room, and what does not fit stays on the device. Jewels and
## gold take the larger of the two, and a boss's unique misses the smaller. The
## Kingdom's own things (Renown, the treasury) are the account's.
## Returns {"chest": the merged document, "left_out": pieces that did not fit}.
static func combine_chests(device: Dictionary, account: Dictionary) -> Dictionary:
	var out := account.duplicate(true)
	var held := {}
	for key in ["pieces", "kingdom"]:
		for e in account.get(key, []):
			var f := JSON.stringify(e)
			held[f] = int(held.get(f, 0)) + 1
	var seen := {}
	var left_out := 0
	for key in ["pieces", "kingdom"]:
		var room: int = (CHEST_CONFIG.kingdom_capacity + CastleEffects.vault_slots(KingdomState.from_dict(out.get("realm", {})), KingdomDues.CASTLE) if key == "kingdom"
				else (CHEST_CONFIG.armory_capacity if CHEST_CONFIG.armory_capacity > 0 else 1 << 30))
		var target: Array = out.get(key, [])
		for e in device.get(key, []):
			var f := JSON.stringify(e)
			seen[f] = int(seen.get(f, 0)) + 1
			if seen[f] <= int(held.get(f, 0)):
				continue
			if target.size() >= room:
				left_out += 1
				continue
			target.append(e.duplicate(true))
		out[key] = target
	var jewels: Array = []
	var a_jewels: Array = account.get("jewels", [])
	var d_jewels: Array = device.get("jewels", [])
	for i in maxi(a_jewels.size(), d_jewels.size()):
		jewels.append(maxi(int(a_jewels[i]) if i < a_jewels.size() else 0, int(d_jewels[i]) if i < d_jewels.size() else 0))
	out["jewels"] = jewels
	out["gold"] = maxi(int(account.get("gold", 0)), int(device.get("gold", 0)))
	var misses := {}
	var a_misses: Dictionary = account.get("unique_misses", {})
	var d_misses: Dictionary = device.get("unique_misses", {})
	for boss in a_misses:
		if d_misses.has(boss):
			misses[boss] = mini(int(a_misses[boss]), int(d_misses[boss]))
	if not misses.is_empty():
		out["unique_misses"] = misses
	else:
		out.erase("unique_misses")
	out["saved_at"] = int(Time.get_unix_time_from_system())
	return {"chest": out, "left_out": left_out}


## The side of a row to take: the only one that has it, or the pick.
static func _side(row: Dictionary, pick: String) -> Dictionary:
	match row.kind:
		"device_only":
			return row.device
		"account_only", "same":
			return row.account
		"conflict":
			return row.device if pick == DEVICE else row.account
	return {}


static func _entry(roster: Dictionary, k: int) -> Dictionary:
	var saved: Variant = roster.get("slots", [])
	var entry: Variant = saved[k] if saved is Array and k < saved.size() else null
	return entry if entry is Dictionary and str(entry.get("name", "")).strip_edges() != "" else {}


static func _newer(device: Dictionary, account: Dictionary) -> String:
	return DEVICE if int(device.get("saved_at", 0)) > int(account.get("saved_at", 0)) else ACCOUNT


## One line about a character, for the conflict page.
static func describe(entry: Dictionary) -> String:
	var archetype := str(entry.get("archetype", ""))
	return "%s, level %d%s" % [entry.get("name", "?"), int(entry.get("level", 1)),
			", " + archetype.capitalize() if archetype != "" else ""]


## One line about a chest.
static func describe_chest(d: Dictionary) -> String:
	var chest := AccountChest.new()
	AccountStore.from_dict(d, chest)
	return "%d pieces, %d Kingdom Bank pieces, %d gold" % [chest.pieces.size(), chest.kingdom.size(), chest.gold]


## "Saved 2026-10-25 14:02 UTC", or that the time is not known.
static func when(entry: Dictionary) -> String:
	var t := int(entry.get("saved_at", 0))
	if t <= 0:
		return "saved before times were kept"
	return "saved " + Time.get_datetime_string_from_unix_time(t, true).left(16) + " UTC"
