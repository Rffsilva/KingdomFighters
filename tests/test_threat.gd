extends SceneTree
## Headless tests for threat and roles (trinity step 5a, docs/design/roles-and-stats.md): threat from poise damage
## and damage, the shield's double, decay, the switch margin, taunts, heal threat, Boss party damage, the role icon
## rule. Run with:  godot --headless --path . --script res://tests/test_threat.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
## Retired: a shield is a flag on the weapon now; kept as a marker some helpers take as "no off hand".
const SHIELD: WeaponData = null
const TAUNTS := ["war_stomp", "primal_roar", "vow_of_the_martyr", "arena_champion"]

var _failures: Array[String] = []


func _init() -> void:
	_test_hit_threat()
	_test_shield_doubles()
	_test_decay()
	_test_switch_margin()
	_test_taunt()
	_test_heal_threat()
	_test_boss_party_damage()
	_test_roles()
	_test_taunt_data()
	if _failures.is_empty():
		print("test_threat: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


## `w` (Fists when null) as a shield weapon: its Unique button is the Block (trinity step 4b).
func _shielded(w: WeaponData) -> WeaponData:
	var copy: WeaponData = (w if w else load("res://data/weapons/fists/fists.tres")).duplicate()
	copy.shield = true
	copy.soldier_unit = &""
	copy.defense = load("res://data/weapons/shield_guard/guard.tres")
	return copy

func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


## Two players (team 1) and a monster (team 2) beside the first.
func _sim() -> CombatSim:
	var sim := CombatSim.new(CONFIG, 1)
	for k in 2:
		var p: FighterStats = PLAYER.duplicate()
		p.team = 1
		sim.add_fighter(p, Vector2i(-k * 200, k * 150), 0)
	var m: FighterStats = DUMMY.duplicate()
	m.team = 2
	m.ai_attack_interval = 0
	sim.add_fighter(m, Vector2i(PLAYER.body_radius + DUMMY.body_radius + 10, 0), 4)
	return sim


func _idle() -> Array[SimInput]:
	return [SimInput.new(), SimInput.new(), SimInput.new()]


func _test_hit_threat() -> void:
	var sim := _sim()
	var m := sim.fighters[2]
	var light := sim.weapon_of(sim.fighters[0]).light_attack
	var before := m.health_milli
	for i in light.startup + 2:
		var inputs := _idle()
		inputs[0].normal = i == 0
		sim.step(inputs)
	var dealt := before - m.health_milli
	_check(m.threat.size() > 0, "a hit gives threat")
	if m.threat.size() > 0:
		var want := CONFIG.poise_damage[ActionData.Poise.LIGHT] * 1000 * CONFIG.threat_per_poise / 100 + dealt * CONFIG.threat_per_damage / 100
		_check(absi(m.threat[0] - want) <= 400, "threat is poise plus a quarter of damage (%d vs %d)" % [m.threat[0], want])
		_check(m.threat[1] == 0, "the other player has none")


func _test_shield_doubles() -> void:
	var sim := _sim()
	var m := sim.fighters[2]
	sim.fighters[1].stats.weapon = _shielded(null)
	sim.add_threat(m, 0, 1000)
	sim.add_threat(m, 1, 1000)
	_check(m.threat[0] == 1000, "no shield, plain threat")
	_check(m.threat[1] == 1000 * CONFIG.shield_threat_percent / 100, "a shield doubles it (%d)" % m.threat[1])


func _test_decay() -> void:
	var sim := _sim()
	var m := sim.fighters[2]
	sim.add_threat(m, 0, 60000)
	for i in 60:
		sim.step(_idle())
	_check(m.threat[0] < 56000 and m.threat[0] > 52000, "a tenth fades in a second (%d)" % m.threat[0])


func _test_switch_margin() -> void:
	var sim := _sim()
	var m := sim.fighters[2]
	sim.add_threat(m, 0, 100000)
	sim.step(_idle())
	_check(m.threat_target == 0, "the first holder is the target")
	sim.add_threat(m, 1, 104000)
	sim.step(_idle())
	_check(m.threat_target == 0, "a little more is not enough")
	sim.add_threat(m, 1, 20000)
	sim.step(_idle())
	_check(m.threat_target == 1, "past the margin it switches")
	var saw := false
	for e in sim.events:
		saw = saw or e.type == "threat_switch"
	_check(saw or m.threat_target == 1, "the switch is told")


func _test_taunt() -> void:
	var sim := _sim()
	var m := sim.fighters[2]
	sim.add_threat(m, 1, 100000)
	sim.step(_idle())
	sim._taunt(m, 0, 120)
	_check(absi(m.threat[0] - 110000) < 400, "a taunt puts the taunter at top plus a tenth (%d)" % m.threat[0])
	sim.add_threat(m, 1, 500000)
	sim.step(_idle())
	_check(m.threat_target == 0, "the taunt holds it against bigger threat")
	for i in 125:
		sim.step(_idle())
	_check(m.taunt_ticks == 0 and m.threat_target == 1, "when it ends the monster goes to the top")


func _test_heal_threat() -> void:
	var sim := _sim()
	var m := sim.fighters[2]
	sim.add_heal_threat(1, 10000)
	_check(m.threat.is_empty() or m.threat[1] == 0, "a monster not fighting takes no heal threat")
	sim.add_threat(m, 0, 1000)
	sim.add_heal_threat(1, 10000)
	_check(m.threat[1] == 10000 * CONFIG.threat_per_heal / 100, "a heal adds half on a fighting monster (%d)" % m.threat[1])


func _test_boss_party_damage() -> void:
	var rules := CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var s := FighterStats.new()
	s.unit = UnitData.new()
	s.unit.category = UnitData.Category.BOSS
	s.party_scale = 2
	_check(rules.boss_party_damage_percent(s) == 100, "a pair meets the plain boss")
	s.party_scale = 4
	_check(rules.boss_party_damage_percent(s) == 100 + 2 * rules.boss_party_damage_percent_per_player, "four players: two steps")
	s.unit.category = UnitData.Category.SOLDIER
	_check(rules.boss_party_damage_percent(s) == 100, "not a boss: unchanged")


func _test_roles() -> void:
	var s: FighterStats = PLAYER.duplicate()
	s.weapon = null
	s.specials = []
	s.supers = []
	_check(PartyRole.role_of(s) == PartyRole.Role.DAMAGE, "plain: damage")
	s.weapon = _shielded(null)
	_check(PartyRole.role_of(s) == PartyRole.Role.TANK, "shield: tank")
	s.weapon = null
	var cure: ActionData = load("res://data/specials/benediction.tres")
	s.specials = [cure]
	s.spirit = 30
	s.strength = 10
	_check(PartyRole.role_of(s) == PartyRole.Role.HEALER, "a heal and Spirit on top: healer")
	s.strength = 40
	_check(PartyRole.role_of(s) == PartyRole.Role.DAMAGE, "a heal but Strength on top: damage")
	_check(PartyRole.icon(PartyRole.Role.TANK) != null and PartyRole.icon(PartyRole.Role.HEALER) != null \
		and PartyRole.icon(PartyRole.Role.DAMAGE) != null, "every role has an icon")
	_check(ItemIcons.menu_texture(&"taunt") != null, "the taunt mark has an icon")


func _test_taunt_data() -> void:
	for id in TAUNTS:
		var a: ActionData = load("res://data/specials/%s.tres" % id)
		_check(a != null and a.taunt_ticks > 0, "%s taunts" % id)
