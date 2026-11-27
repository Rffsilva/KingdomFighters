extends SceneTree
## Headless tests for trinity step 4b (docs/design/roles-and-stats.md): one weapon slot, the Hammer, Axe, Flail and
## Club families come with a shield attached (Y blocks, threat x2), the retired Shield, Seal, Catalyst and Buckler
## turn into gold once, and LT is a third Special. Run with:
##   godot --headless --path . --script res://tests/test_shield_weapons.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const SPEAR: WeaponData = preload("res://data/weapons/spear/spear.tres")
const BLOCK: ActionData = preload("res://data/weapons/shield_guard/guard.tres")
const LUNGE: ActionData = preload("res://data/specials/lunge.tres")
const SHIELD_FAMILIES := ["war_hammer", "bloodsand_axe", "censer_flail", "thornroot_cudgel"]

var _failures: Array[String] = []


func _init() -> void:
	_test_shield_flag()
	_test_y_blocks_and_threat_doubles()
	_test_no_off_hand_slot()
	_test_retired_gear_is_gold()
	_test_third_special()
	_test_net_input()
	_test_archetype_third_special()
	if _failures.is_empty():
		print("test_shield_weapons: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _sim(weapon: WeaponData, gap := 10) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.team = 1
	p.weapon = weapon
	var m: FighterStats = DUMMY.duplicate()
	m.team = 2
	m.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	sim.add_fighter(m, Vector2i(p.body_radius + m.body_radius + gap, 0), 4)
	return sim


func _test_shield_flag() -> void:
	for family in SHIELD_FAMILIES:
		var w: WeaponData = load("res://data/weapons/%s/%s.tres" % [family, family])
		_check(w != null and w.shield and w.defense != null and not w.two_handed, "%s: a one-handed weapon with a shield" % family)
		_check(w != null and w.shield_look != &"", "%s: has a shield look" % family)
	_check(not SPEAR.shield and SPEAR.defense == null, "a two-hander has no shield")
	for dir in ["round_shield", "sunward_seal", "catalyst", "wasp_buckler"]:
		_check(not DirAccess.dir_exists_absolute("res://data/weapons/%s" % dir), "%s is retired" % dir)


func _test_y_blocks_and_threat_doubles() -> void:
	var sim := _sim(HAMMER)
	var f := sim.fighters[0]
	_check(f.stats.has_shield() and sim.weapon_of(f).defense == BLOCK, "a shield weapon gives the Block")
	var press := SimInput.new()
	press.unique = true
	press.defense = true
	press.defense_held = true
	sim.step([press, SimInput.new()])
	_check(f.action == BLOCK, "Y starts the Block with a shield weapon")
	var bare := _sim(SPEAR)
	var u := SimInput.new()
	u.unique = true
	bare.step([u, SimInput.new()])
	_check(bare.fighters[0].action != BLOCK, "Y is the Unique with a two-hander")
	var m := sim.fighters[1]
	sim.add_threat(m, 0, 1000)
	_check(m.threat[0] == 1000 * CONFIG.shield_threat_percent / 100, "a shield weapon doubles threat (%d)" % m.threat[0])
	var plain := _sim(SPEAR)
	plain.add_threat(plain.fighters[1], 0, 1000)
	_check(plain.fighters[1].threat[0] == 1000, "a two-hander's threat is plain")


func _test_no_off_hand_slot() -> void:
	var s := FighterStats.new()
	_check(not ("off_hand" in s), "FighterStats has no off hand")
	var w := WeaponData.new()
	_check(not ("off_hand_kind" in w), "WeaponData has no off hand kind")
	var c := CharacterSheet.new()
	_check(c.weapons.size() == 1, "a character holds one weapon")
	var back := CharacterSheet.from_dict({"name": "Old", "level": 1,
		"weapons": ["res://data/weapons/war_hammer/war_hammer.tres", "res://data/weapons/round_shield/round_shield.tres"]})
	_check(back.weapons.size() == 1 and back.weapons[0] == HAMMER, "an old two hand save keeps its main hand")


func _test_retired_gear_is_gold() -> void:
	_check(RetiredGear.is_retired("res://data/weapons/round_shield/round_shield.tres"), "the Round Shield is retired")
	_check(not RetiredGear.is_retired("res://data/weapons/war_hammer/war_hammer.tres"), "a hammer is not")
	var gold := RetiredGear.gold_for("res://data/weapons/catalyst/catalyst.tres", 0)
	_check(gold > 0, "a Catalyst sells for gold (%d)" % gold)
	_check(RetiredGear.gold_for("res://data/weapons/catalyst/catalyst.tres", 2) > gold, "a rarer one sells for more")
	var d := {"name": "Old", "level": 1, "owned": [
		{"path": "res://data/weapons/wasp_buckler/wasp_buckler.tres", "rarity": 0},
		"res://data/weapons/war_hammer/war_hammer.tres"]}
	var c := CharacterSheet.from_dict(d)
	_check(c.retired_count == 1 and c.retired_gold == RetiredGear.gold_for("res://data/weapons/wasp_buckler/wasp_buckler.tres", 0),
		"a saved Buckler becomes gold (%d)" % c.retired_gold)
	_check(c.owned.size() == 1 and c.owned[0] == HAMMER, "the rest of the chest stays")
	RetiredGear.note(2, 300)
	var line := RetiredGear.take_notice()
	_check(line.contains("2 retired pieces") and line.contains("300 gold"), "the notice says so (%s)" % line)
	_check(RetiredGear.take_notice() == "", "and only once")


func _test_third_special() -> void:
	var sim := _sim(null, 300)
	var f := sim.fighters[0]
	f.stats.specials = [null, null, LUNGE]
	var input := SimInput.new()
	input.special_3 = true
	input.special_3_held = true
	sim.step([input, SimInput.new()])
	_check(f.action == LUNGE, "LT casts the third Special")
	_check(f.special_cd.size() > 2 and f.special_cd[2] > 0, "and its cooldown runs")
	var before: int = f.special_cd[2]
	for i in 30:
		sim.step([SimInput.new(), SimInput.new()])
	_check(f.special_cd[2] < before, "the cooldown counts down")
	var again := _sim(null, 300)
	again.fighters[0].stats.specials = [null, null, LUNGE]
	again.fighters[0].special_cd = [0, 0, 100]
	again.step([input, SimInput.new()])
	_check(again.fighters[0].action != LUNGE, "no cast while it cools down")


func _test_net_input() -> void:
	var i := SimInput.new()
	i.special_3 = true
	i.special_3_held = true
	i.move_dir = 3
	i.aim_dir = 5
	var back := NetInput.unpack(NetInput.pack(i))
	_check(back.special_3 and back.special_3_held and back.move_dir == 3 and back.aim_dir == 5, "LT survives the wire")
	var plain := SimInput.new()
	plain.special_1 = true
	var b2 := NetInput.unpack(NetInput.pack(plain))
	_check(b2.special_1 and not b2.special_3 and not b2.special_3_held, "and stays off when not pressed")
	_check(NetInput.pack(SimInput.new()) == 0, "an idle input is still zero (old replays load)")


func _test_archetype_third_special() -> void:
	for id in ["barbarian", "wizard", "ranger", "cleric", "gladiator", "crusader", "druid", "assassin", "scholar", "monk"]:
		var a: ArchetypeData = load("res://data/archetypes/%s.tres" % id)
		var kit: Array = a.fixed_kit(a.weapons)
		_check(kit.size() == 4 and kit[0] != null and kit[1] != null and kit[2] != null, "%s: a full kit" % id)
		_check(kit.size() == 4 and kit[3] != null, "%s starts with a third Special" % id)
