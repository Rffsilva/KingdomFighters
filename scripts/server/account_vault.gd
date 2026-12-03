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
const XP: XpConfig = preload("res://data/xp_config.tres")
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
		if not entry is Dictionary or str(entry.get("name", "")).strip_edges() == "" \
				or not CharacterSheet.is_current(entry):
			out.append(null)
			continue
		var sheet := CharacterSheet.from_dict(entry)
		sheet.name = sheet.name.strip_edges().left(24)
		sheet.level = clampi(sheet.level, 1, top)
		for s in sheet.stats.size():
			sheet.stats[s] = clampi(sheet.stats[s], 0, top * 6)
		out.append(sheet.to_dict())
	return {"slots": out}


## The stats rework's reset (2026-11-01): empties every slot holding a
## character from before it. Changes `vault` in place.
static func reset_old_characters(vault: Dictionary) -> void:
	var slots = vault.roster.get("slots", [])
	if not slots is Array:
		return
	for k in slots.size():
		if slots[k] is Dictionary and not CharacterSheet.is_current(slots[k]):
			slots[k] = null


## A chest as AccountStore.save writes it.
static func clean_chest(d: Dictionary) -> Dictionary:
	var chest := AccountChest.new()
	AccountStore.from_dict(d, chest)
	return AccountStore.to_dict(chest)


## The Armory migration (2026-10-25): a vault from before it kept a chest per
## character beside the account chest. Moves every piece a character owns but
## doesn't wear into the chest (the Armory), which keeps them all even past
## its capacity. Changes `vault` in place; nothing to do for a vault already
## migrated.
static func tuck_spares(vault: Dictionary) -> void:
	var slots: Array = vault.roster.get("slots", [])
	var chest := AccountChest.new()
	AccountStore.from_dict(vault.chest, chest)
	var moved := 0
	for k in slots.size():
		if not slots[k] is Dictionary:
			continue
		var sheet := CharacterSheet.from_dict(slots[k])
		var n := chest.tuck_spares(sheet)
		# Retired pieces (RetiredGear) a character held become gold in the account, once.
		if sheet.retired_count > 0:
			chest.gold += sheet.retired_gold
			n += sheet.retired_count
		if n > 0:
			slots[k] = sheet.to_dict()
			moved += n
	if chest.retired_count > 0:
		moved += chest.retired_count
	if moved > 0:
		vault.chest = AccountStore.to_dict(chest)


## Whether the two documents are small enough to keep.
## The account's settings the vault carries (the Combat options, `combat.cfg`,
## and what the player was already taught, `ProgressSync`): only known keys,
## bounded numbers, booleans and short names, nothing else. `held` is what the
## vault holds now: a device that sends no progress (an older build) keeps it,
## and names once learned are never taken away.
static func clean_settings(d: Variant, held: Dictionary = {}) -> Dictionary:
	var out := {}
	if not d is Dictionary:
		return out
	if d.get("auto_flags") is int or d.get("auto_flags") is float:
		out["auto_flags"] = clampi(int(d.auto_flags), 0, AutoFlags.ALL)
	if d.get("asked") is bool:
		out["asked"] = d.asked
	var progress := _clean_progress(d.get("progress"), held.get("progress"))
	if not progress.is_empty():
		out["progress"] = progress
	return out


const PROGRESS_LISTS := ["lessons", "tour_done", "tips"]
const MAX_NAMES := 300
const MAX_NAME_LENGTH := 64


static func _clean_progress(d: Variant, held: Variant) -> Dictionary:
	var out := {}
	var was: Dictionary = held if held is Dictionary else {}
	var now: Dictionary = d if d is Dictionary else {}
	for key in PROGRESS_LISTS:
		var names := []
		for list in [was.get(key), now.get(key)]:
			if not list is Array:
				continue
			for n in list:
				if n is String and n.length() <= MAX_NAME_LENGTH and not names.has(n) and names.size() < MAX_NAMES:
					names.append(n)
		if not names.is_empty():
			names.sort()
			out[key] = names
	if (now.get("tour_offered") is bool and now.tour_offered) or was.get("tour_offered", false):
		out["tour_offered"] = true
	var gate: Variant = now.get("gate", was.get("gate"))
	if gate is Array and gate.size() == 2 and (gate[0] is int or gate[0] is float) and (gate[1] is int or gate[1] is float):
		out["gate"] = [clampi(int(gate[0]), 0, 99), clampi(int(gate[1]), 0, 99)]
	return out


static func fits(roster: Dictionary, chest: Dictionary) -> bool:
	return JSON.stringify(roster).length() + JSON.stringify(chest).length() <= MAX_BYTES


## All the XP a character has earned: the levels before this one, and what it
## holds toward the next.
static func total_xp(level: int, xp: int) -> int:
	var top: int = rules().max_level
	var total := xp
	for l in range(1, clampi(level, 1, top)):
		total += XpRules.xp_to_next(XP, l, top)
	return total


## The allowance as it stands at `now`: a vault's first one starts full, and
## it refills with time up to its cap (a start above the cap is only spent).
static func refilled(allow: Dictionary, server_rules: ServerRules, now: int) -> Dictionary:
	if allow.is_empty():
		return {"xp": server_rules.allow_xp_start, "gold": server_rules.allow_gold_start, "at": now}
	var minutes := maxi(now - int(allow.get("at", now)), 0) / 60
	var xp := int(allow.get("xp", 0))
	var gold := int(allow.get("gold", 0))
	if xp < server_rules.allow_xp_cap:
		xp = mini(server_rules.allow_xp_cap, xp + minutes * server_rules.allow_xp_per_minute)
	if gold < server_rules.allow_gold_cap:
		gold = mini(server_rules.allow_gold_cap, gold + minutes * server_rules.allow_gold_per_minute)
	return {"xp": xp, "gold": gold, "at": int(allow.get("at", now)) + minutes * 60}


## What the server keeps of a cleaned roster: a character may hold only the XP
## it had in the held vault plus what the allowance pays for (spent from
## `allow`, which this changes). A character past it is cut back to the XP the
## allowance reaches, its stat points to the levels handled, so a device can't
## make itself a level 30 in one save. The XP the server itself granted is in
## the held vault already; a character of another archetype in the slot starts
## from nothing. Skills and gear are not checked here.
static func limit_roster(held: Dictionary, roster: Dictionary, allow: Dictionary) -> Dictionary:
	var held_slots: Array = held.get("slots", [])
	var top: int = rules().max_level
	var out := []
	for k in roster.slots.size():
		var entry: Variant = roster.slots[k]
		if not entry is Dictionary:
			out.append(entry)
			continue
		var sheet := CharacterSheet.from_dict(entry)
		var base_level := 1
		var base_xp := 0
		if k < held_slots.size() and held_slots[k] is Dictionary:
			var before := CharacterSheet.from_dict(held_slots[k])
			if before.archetype == sheet.archetype:
				base_level = before.level
				base_xp = before.xp
		var gained := total_xp(sheet.level, sheet.xp) - total_xp(base_level, base_xp)
		if gained <= 0:
			out.append(entry)
		elif gained <= allow.xp:
			allow.xp -= gained
			out.append(entry)
		else:
			var reached := XpRules.add_xp(XP, base_level, base_xp, allow.xp, top)
			allow.xp = 0
			sheet.level = reached[0]
			sheet.xp = reached[1]
			sheet.picked_level = mini(sheet.picked(), sheet.level)
			var spare := sheet.spent_points() - CharacterSheet.points_at(sheet.picked(), rules())
			var s := sheet.stats.size() - 1
			while spare > 0 and s >= 0:
				var cut := mini(sheet.stats[s], spare)
				sheet.stats[s] -= cut
				spare -= cut
				s -= 1
			out.append(sheet.to_dict())
	return {"slots": out}


## The chest's gold may rise only by what the allowance pays for.
static func limit_chest(held: Dictionary, chest: Dictionary, allow: Dictionary) -> Dictionary:
	var rise := int(chest.get("gold", 0)) - int(held.get("gold", 0))
	if rise <= 0:
		return chest
	if rise <= allow.gold:
		allow.gold -= rise
		return chest
	chest["gold"] = int(held.get("gold", 0)) + allow.gold
	allow.gold = 0
	return chest


## The family's trade XP after a device's save: the server alone raises it (`checked`), else the higher of the two stands.
static func keep_trades(held: Dictionary, chest: Dictionary, checked: bool) -> Dictionary:
	var before: Dictionary = AccountStore.clean_trades(held.get("trades", {}))
	var now: Dictionary = AccountStore.clean_trades(chest.get("trades", {}))
	var out := {}
	for trade in TradeConfig.TRADES:
		var xp := int(before.get(str(trade), 0)) if checked else maxi(int(before.get(str(trade), 0)), int(now.get(str(trade), 0)))
		if xp > 0:
			out[str(trade)] = xp
	if out.is_empty():
		chest.erase("trades")
	else:
		chest["trades"] = out
	return chest
