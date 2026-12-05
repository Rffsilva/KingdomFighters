extends SceneTree
## Golden trace of AccountVault for the TypeScript port (migration, game-logic slice).
##   godot --headless --path . --script res://tools/golden/trace_vault.gd -- <out.json>
## Each case holds the plain input documents (a roster with junk slots, a chest, settings) and what AccountVault gave for
## them: clean_roster, clean_chest, tuck_spares (in place), clean_settings, fits, total_xp, refilled, limit_roster and
## limit_chest (with an allowance), keep_trades.

const SERVER_RULES: ServerRules = preload("res://data/server_rules.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")

var rng := RandomNumberGenerator.new()
var archetypes: Array[ArchetypeData] = []


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_vault.json"
	for f in DirAccess.get_files_at("res://data/archetypes"):
		if f.ends_with(".tres") and f != "all.tres":
			archetypes.append(load("res://data/archetypes/" + f))
	archetypes.sort_custom(func(a, b): return str(a.id) < str(b.id))
	var cases: Array = []
	for s in 8:
		cases.append(_case(4000 + s))
	var xp_levels: Array = []
	for l in [1, 2, 10, 29, 30, 31, 99]:
		xp_levels.append({"level": l, "xp": 17, "total": AccountVault.total_xp(l, 17)})
	GoldenCodec.write(out_path, {"pieces": _pieces(), "cases": cases, "total_xp": xp_levels, "empty": AccountVault.empty(), "refill": _refills()})
	quit(0)


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


func _sheet(arch: ArchetypeData, spare_from: ArchetypeData) -> CharacterSheet:
	var sheet := CharacterSheet.new()
	sheet.name = _pick(["  Ana ", "Bo", "A very long family name that goes past twenty four", "Cy"])
	sheet.start_as(arch)
	sheet.start_fixed_kit(arch)
	sheet.gain_xp(rng.randi_range(0, 90000), CharacterSheet._default_rules(), XP_CONFIG)
	var pts := CharacterSheet.points_at(sheet.level, CharacterSheet._default_rules())
	sheet.stats[rng.randi() % 6] += maxi(pts - sheet.spent_points(), 0)
	for item in spare_from.starting_gear():
		if rng.randi() % 2 == 0:
			sheet.owned.append(item)
	return sheet


func _case(seed_value: int) -> Dictionary:
	rng.seed = seed_value
	var slots: Array = []
	for k in 6:
		match rng.randi() % 6:
			0:
				slots.append(null)
			1:
				slots.append({"name": "  ", "level": 3})
			2:
				var junk := _sheet(_pick(archetypes), _pick(archetypes)).to_dict()
				junk["level"] = 999
				junk["stats"] = [99999, -4, 0, 0, 0, 0]
				slots.append(junk)
			3:
				var old := _sheet(_pick(archetypes), _pick(archetypes)).to_dict()
				old["stats_v"] = 1
				slots.append(old)
			_:
				slots.append(_sheet(_pick(archetypes), _pick(archetypes)).to_dict())
	var roster := {"slots": slots}
	var chest_in := _chest()
	var settings_in := {"auto_flags": rng.randi_range(-3, 40), "asked": true, "progress": {"lessons": ["b", "a", "b"], "tour_done": ["x"], "tour_offered": true, "gate": [3, 120]}, "junk": 1}
	var held_settings := {"progress": {"lessons": ["z"], "tips": ["t1"], "gate": [1, 2]}}
	var vault := {"rev": 3, "roster": roster.duplicate(true), "chest": chest_in.duplicate(true)}
	AccountVault.tuck_spares(vault)
	var held := {"slots": [_sheet(archetypes[0], archetypes[1]).to_dict(), null, _sheet(archetypes[2], archetypes[2]).to_dict()]}
	var cleaned := AccountVault.clean_roster(roster)
	var allow := {"xp": rng.randi_range(0, 120000), "gold": rng.randi_range(0, 8000), "at": 1000}
	var allow_a := allow.duplicate()
	var limited := AccountVault.limit_roster(held, cleaned, allow_a)
	var chest_clean := AccountVault.clean_chest(chest_in)
	var chest_held := chest_clean.duplicate(true)
	chest_held["gold"] = int(chest_held.get("gold", 0)) - rng.randi_range(0, 3000)
	var allow_b := allow_a.duplicate()
	var chest_limited := AccountVault.limit_chest(chest_held, chest_clean.duplicate(true), allow_b)
	var trades_checked := AccountVault.keep_trades(chest_held, chest_clean.duplicate(true), true)
	var trades_open := AccountVault.keep_trades(chest_held, chest_clean.duplicate(true), false)
	return {"roster": roster, "chest": chest_in, "settings": settings_in, "held_settings": held_settings, "held_roster": held,
		"allow": allow, "chest_held": chest_held,
		"clean_roster": cleaned, "clean_chest": chest_clean, "tucked": vault,
		"clean_settings": AccountVault.clean_settings(settings_in, held_settings), "clean_settings_nohold": AccountVault.clean_settings(settings_in),
		"fits": AccountVault.fits(cleaned, chest_clean), "fits_big": AccountVault.fits({"x": "y".repeat(700000)}, {}),
		"limit_roster": limited, "allow_after_roster": allow_a, "limit_chest": chest_limited, "allow_after_chest": allow_b,
		"trades_checked": trades_checked, "trades_open": trades_open}


func _chest() -> Dictionary:
	var pieces: Array = []
	for a in archetypes:
		var sheet := CharacterSheet.new()
		sheet.start_as(a)
		for item in sheet.owned:
			if rng.randi() % 3 == 0:
				pieces.append({"path": GearInstance.source_of(item), "rarity": rng.randi_range(0, 3), "archetype": str(a.id),
					"attributes": [rng.randi_range(0, 40)], "level": rng.randi_range(0, 14)})
	return {"pieces": pieces, "kingdom": pieces.slice(0, 2), "jewels": [rng.randi_range(0, 9), 1, 2, 3, 4], "gold": rng.randi_range(0, 99999),
		"trades": {"smith": rng.randi_range(0, 400), "bogus": 5, "cook": rng.randi_range(0, 90)}, "family_color": "#aa33cc", "saved_at": 1700000000}


func _refills() -> Array:
	var out: Array = []
	var cases := [{}, {"xp": 100, "gold": 5, "at": 1000}, {"xp": 89990, "gold": 19990, "at": 1000}, {"xp": 900000, "gold": 90000, "at": 500}]
	for c in cases:
		for now in [1000, 1100, 4000, 90000]:
			out.append({"allow": c, "now": now, "out": AccountVault.refilled(c, SERVER_RULES, now)})
	return out


const BANK_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")


## ServerState._clean_piece and the Armory's room: what the vault keeps of one piece.
func _pieces() -> Dictionary:
	rng.seed = 5000
	var inputs: Array = _chest().pieces.duplicate()
	inputs.append({"path": "res://data/weapons/nope.tres"})
	inputs.append({"path": "res://data/armor/tribesman/tribesman_hood.tres", "rarity": 9, "attributes": [1, 2, 3, 4, 5], "level": 99, "cut": "bogus"})
	inputs.append("junk")
	inputs.append({})
	var out: Array = []
	for p in inputs:
		var loaded: Array[LootItem] = []
		if p is Dictionary:
			AccountStore._pieces_from_array([p], loaded)
		out.append({"input": p, "clean": AccountStore._pieces_to_array(loaded)[0] if not loaded.is_empty() else {}})
	var room: Array = []
	for n in [0, 5, 199, 200, 1000]:
		room.append({"n": n, "room": BANK_CONFIG.armory_has_room(n)})
	return {"cases": out, "room": room, "kingdom_capacity": BANK_CONFIG.kingdom_capacity}
