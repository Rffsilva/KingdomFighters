extends SceneTree
## Headless tests for attack sieges (docs/design/battles.md, Attack sieges): the Kingdom's army and leaders march on the
## defender's gate. The attack is winnable and losable, the gate falling is the win, the defender's leaders fight, the
## walls and the watchtower change the gate and the wall archers, and the defence is exactly what it was. Run with:
##   godot --headless --path . --script res://tests/test_battle_attack.gd

const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const SIM: SimConfig = preload("res://data/sim_config.tres")
const SWORN_AI: AiProfile = preload("res://data/ai/versus.tres")

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_test_defence_unchanged()
	_test_kit()
	_test_winnable()
	_test_losable()
	_test_gate_falls_is_won()
	_test_defender_leaders_fight()
	_test_walls_and_tower()
	_test_battle_game()
	_test_sounds()
	await _test_scene()
	if _failures.is_empty():
		print("test_battle_attack: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


class Game:
	var sim: CombatSim
	var run: BattleRunner
	var input := SimInput.new()
	var inputs: Array[SimInput] = []


func _make(level: int, army: Dictionary, kit: Dictionary, attack := true, seed_value := 7, config: BattleConfig = null) -> Game:
	var c: BattleConfig = config if config != null else B
	var g := Game.new()
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"barbarian", level), load("res://data/survivors/survivor_config.tres"), seed_value)
	var sc := BattleRunner.sim_config(SIM, c)
	sc.free_attack_stamina = true
	g.sim = CombatSim.new(sc, seed_value)
	g.sim.cache_stats = true
	var slot := g.sim.add_fighter(cards.stats(), Vector2i.ZERO, 0)
	if attack:
		g.run = BattleRunner.new(c, g.sim, seed_value, int(kit.get("threat", 1)), army, [slot] as Array[int], &"", {}, BattleRunner.MODE_ATTACK, kit)
	else:
		g.run = BattleRunner.new(c, g.sim, seed_value, 1, army, [slot] as Array[int], &"goblin")
	g.input.auto_flags = AutoFlags.SURVIVOR
	g.inputs = [g.input]
	return g


## One tick; the leader walks at the nearest defender (or the gate) and the order is Push.
func _tick(g: Game, order := BattleConfig.ORDER_NONE) -> void:
	g.input.order = order
	var me := g.sim.fighters[g.run.players[0]]
	var prey := -1
	for i in g.run.recipes:
		var f := g.sim.fighters[i]
		if f.status == FighterState.Status.KO:
			continue
		if prey < 0 or g.sim.gap_px(me, f) < g.sim.gap_px(me, g.sim.fighters[prey]):
			prey = i
	if prey < 0:
		prey = g.run.gate
	var d := g.sim.fighters[prey].pos - me.pos
	g.input.move_dir = Facing.NONE if g.sim.gap_px(me, g.sim.fighters[prey]) <= 60 else Facing.from_offset(d.x, d.y)
	g.run.step(g.inputs)
	g.sim.step(g.inputs)


func _play(g: Game, ticks: int) -> void:
	while not g.run.is_over() and g.run.tick < ticks:
		_tick(g)


func _army(n: int) -> Dictionary:
	return {"grunt": n}


# --- The tests ---

## A defence plays as it did before attack existed: the same checksum at a fixed tick, no mode in its result.
func _test_defence_unchanged() -> void:
	var g := _make(10, {"grunt": 8, "archer": 2, "champion": 2, "elite": 1}, {}, false)
	for t in 600:
		g.run.step(g.inputs)
		g.sim.step(g.inputs)
	_check(g.run.mode == BattleRunner.MODE_DEFEND, "a runner built the old way is a defence")
	_check(not g.run.result().has("mode"), "a defence result has no mode key")
	_check(g.run.checksum() == DEFENCE_CHECKSUM, "the defence checksum at tick 600 is unchanged (%d)" % g.run.checksum())
	_check(g.sim.fighters[g.run.gate].stats.team == BattleRunner.PLAYER_TEAM, "the defence's gate is the Kingdom's")


func _test_kit() -> void:
	var g := _make(10, _army(6), {"race": "orc", "threat": 3, "level": 14}, true)
	_check(g.run.is_attack(), "attack mode")
	_check(g.run.race_id == &"orc", "the defender's race is the kit's")
	_check(g.run.enemy_level == 14, "the soldiers' level is the kit's")
	_check(g.run.threat == 3, "the threat is the kit's")
	_check(g.sim.fighters[g.run.gate].stats.team == BattleRunner.MONSTER_TEAM, "the gate is the defender's")
	var mix := B.garrison_of(3)
	var n := 0
	for k in mix:
		n += int(mix[k])
	_check(g.run.recipes.size() == n, "the standard garrison of the threat stands at the gate (%d of %d)" % [g.run.recipes.size(), n])
	for slot in g.run.recipes:
		_check(g.sim.fighters[slot].stats.team == BattleRunner.MONSTER_TEAM, "defenders are the monsters' team")
		_check(g.sim.fighters[slot].pos.y < 0, "defenders stand by the gate, north of the middle")
	for slot in g.run.allies:
		_check(g.sim.fighters[slot].pos.y > 0, "the army starts at the far end")
	var named := _make(10, _army(3), {"race": "goblin", "threat": 1, "level": 5, "soldiers": {"grunt": 2}}, true)
	_check(named.run.recipes.size() == 2, "named soldiers replace the standard garrison")


func _test_winnable() -> void:
	var g := _make(15, {"grunt": 14, "archer": 3, "champion": 5, "elite": 2}, {"race": "goblin", "threat": 1, "level": 6, "soldiers": {"grunt": 4}})
	_play(g, 20000)
	var r := g.run.result()
	_check(r.won and g.run.won and not g.run.lost, "a strong attack takes a weak gate (ticks %d, reason %s)" % [g.run.tick, g.run.lost_reason])
	_check(r.mode == BattleRunner.MODE_ATTACK, "the result names the mode")
	_check(int(r.spoils) == B.spoils_of(1), "a win pays the spoils")
	_check(r.gate_left <= 0, "the gate fell")


func _test_losable() -> void:
	var g := _make(1, _army(2), {"race": "troll", "threat": 5, "level": 40}, true)
	_play(g, 40000)
	_check(g.run.lost and not g.run.won, "a tiny attack on a strong castle is lost (tick %d)" % g.run.tick)
	_check(g.run.lost_reason in ["fallen", "spent", "clock"], "a lost attack names why (%s)" % g.run.lost_reason)
	_check(int(g.run.result().spoils) == 0, "a loss pays no spoils")
	# The clock.
	var c: BattleConfig = B.duplicate()
	c.attack_clock_ticks = 300
	var h := _make(30, _army(6), {"race": "goblin", "threat": 1, "level": 6}, true, 7, c)
	_play(h, 1000)
	_check(h.run.lost and h.run.lost_reason == "clock", "an attack that outlasts the clock is lost (%s)" % h.run.lost_reason)


func _test_gate_falls_is_won() -> void:
	var g := _make(10, _army(4), {"race": "goblin", "threat": 1, "level": 5}, true)
	for t in 10:
		_tick(g)
	_check(not g.run.is_over(), "not over at the start")
	g.run.gate_milli = 0
	_tick(g)
	_check(g.run.won and not g.run.lost, "the gate falling is the win")
	var seen := false
	for e in g.run.events:
		seen = seen or e.type == "won"
	_check(seen, "a won event")


func _test_defender_leaders_fight() -> void:
	var rules: StatRules = SIM.stat_rules if SIM.stat_rules else StatRules.new()
	var sheet := SurvivorCards.sample_character(&"barbarian", 20)
	sheet.name = "Warden"
	var stats := WorldGame.stats_of(sheet)
	stats.ai = SWORN_AI
	var kit := {"race": "goblin", "threat": 1, "level": 5, "soldiers": {}, "leader_stats": [stats]}
	var g := _make(10, _army(8), kit, true)
	_check(g.run.sworn.size() == 1, "the defender's leader stands in a lane")
	var slot: int = g.run.sworn.keys()[0]
	_check(g.sim.fighters[slot].stats.team == BattleRunner.MONSTER_TEAM, "the leader fights for the defence")
	var acted := false
	var hurt := false
	var start_health := 0
	for a in g.run.allies:
		start_health += g.sim.fighters[a].health_milli
	g.run.orders[0] = BattleConfig.ORDER_PUSH
	for t in 2400:
		if g.run.is_over():
			break
		_tick(g)
		acted = acted or g.sim.fighters[slot].action != null
	var health := 0
	for a in g.run.allies:
		health += g.sim.fighters[a].health_milli
	hurt = health < start_health
	_check(acted, "the defender's leader attacks")
	_check(hurt, "the defender's leader hurts the attackers")


func _test_walls_and_tower() -> void:
	var plain := _make(10, _army(3), {"race": "goblin", "threat": 2, "level": 10}, true)
	var walled := _make(10, _army(3), {"race": "goblin", "threat": 2, "level": 10, "walls": 3, "watchtower": 3}, true)
	_check(walled.run.gate_max > plain.run.gate_max, "walls make the gate stronger (%d > %d)" % [walled.run.gate_max, plain.run.gate_max])
	_check(walled.run.wall.size() > plain.run.wall.size(), "a watchtower puts archers on the wall (%d)" % walled.run.wall.size())
	_check(plain.run.wall.is_empty(), "no watchtower, no wall archers")


## An attack as the online game plays it: the kit travels as JSON (mode and defender added to the army and castle), the
## game is deterministic, saves and loads, and a kit with no mode is still a defence.
func _test_battle_game() -> void:
	var leader := SurvivorCards.sample_character(&"cleric", 12)
	leader.name = "Warden"
	var kit := {"army": {"grunt": 10, "champion": 3}, "gate": 100, "bonus": 0, "archers": 0, "sworn": [], "mode": "attack",
		"defender": {"race": "orc", "threat": 2, "level": 9, "soldiers": {"grunt": 6, "archer": 2}, "leaders": [leader.to_code()],
		"walls": 2, "watchtower": 2}}
	var wire: Variant = JSON.parse_string(JSON.stringify(kit))
	var sheets := [SurvivorCards.sample_character(&"barbarian", 10), SurvivorCards.sample_character(&"ranger", 10)]
	var a := BattleGame.new(5, 2, &"", sheets, wire)
	var b := BattleGame.new(5, 2, &"", sheets, wire)
	_check(a.mode == BattleRunner.MODE_ATTACK and a.runner.is_attack(), "the kit's mode reaches the runner")
	_check(a.runner.race_id == &"orc" and a.runner.enemy_level == 9, "the defender's race and level reach the runner")
	_check(a.runner.sworn.size() == 1, "the defender's leader is built from its code")
	_check(a.runner.wall.size() > 0, "the watchtower's archers stand on the wall")
	var old := BattleGame.new(5, 2, &"goblin", sheets, {"army": {"grunt": 3}})
	_check(old.mode == BattleRunner.MODE_DEFEND and not old.runner.is_attack(), "a kit with no mode is a defence")
	var saved := {}
	for t in 240:
		var inputs: Array[SimInput] = []
		for seat in 2:
			var i := SimInput.new()
			i.move_dir = (t / 20 + seat) % 9 - 1
			i.normal = t % 11 == 0
			inputs.append(i)
		a.step(inputs)
		b.step(inputs)
		if t == 100:
			saved = a.save()
	_check(a.checksum() == b.checksum(), "two games of the same attack agree")
	var after := a.checksum()
	a.load(saved)
	for t in 139:
		var inputs: Array[SimInput] = []
		for seat in 2:
			var i := SimInput.new()
			i.move_dir = ((t + 101) / 20 + seat) % 9 - 1
			i.normal = (t + 101) % 11 == 0
			inputs.append(i)
		a.step(inputs)
	_check(a.checksum() == after, "an attack loaded from a save and replayed agrees with the original")


const Battle := preload("res://scripts/game/battle.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ROSTER := "user://test_battle_attack.json"
const ACCOUNT := "user://test_battle_attack_account.json"


## The scene: Battle.start_attack plays an attack, the HUD draws, a fallen gate ends it as the land taken and calls
## on_done once with the result, the Kingdom's army and treasury untouched; a given-up attack is lost.
## The attack has its own sounds (view side, in the scene): they are in the bank, the scene plays them for an attack
## only, and the ram is rate limited more than a defence's gate.
func _test_sounds() -> void:
	var bank := SoundBank.load_file()
	var text := FileAccess.get_file_as_string("res://scripts/game/battle.gd")
	for n in [&"attack_march", &"attack_ram", &"attack_taken", &"attack_repelled"]:
		_check(bank != null and bank.has(n), "the bank has %s" % n)
		_check(text.contains("&\"%s\"" % n), "the siege scene plays %s" % n)
	_check(text.contains("&\"attack_march\" if attack else &\"siege_horn\""), "an attack opens with its own march, a defence with the horn")
	_check(text.contains("&\"attack_repelled\" if attack else &\"siege_lost\""), "a failed attack ends with its own sting")
	_check(Battle.ATTACK_RAM_GAP > Battle.GATE_HIT_GAP, "the ram is rate limited by a variable, slower than a blade on the gate")
	for n in [&"attack_taken", &"attack_repelled"]:
		_check(bank.length_seconds(n) < 3.0, "%s is a sting under 3 s" % n)
	for n in [&"attack_march", &"attack_ram"]:
		_check(bank.length_seconds(n) < 1.2, "%s is under 1.2 s" % n)


func _test_scene() -> void:
	var results := []
	for round in 2:
		var roster := CharacterRoster.new(ROSTER)
		var hero := SurvivorCards.sample_character(&"barbarian", 10)
		hero.name = "Dice"
		roster.slots[0] = hero
		roster.save()
		var account := AccountChest.new()
		account.realm.treasury = 300
		account.realm.army = {"grunt": 12}
		AccountStore.save(account, ACCOUNT)
		Battle.roster_path = ROSTER
		Battle.account_path = ACCOUNT
		Screen.courtyard_slot = 0
		var kit := {"race": "orc", "threat": 2, "level": 8, "soldiers": {"grunt": 5}, "leaders": [], "walls": 1, "watchtower": 1}
		Battle.start_attack(kit, func(won: bool, lost: Dictionary, spoils: int): results.append([won, lost, spoils]), self)
		await process_frame
		await process_frame
		var scene: Node = current_scene
		_check(scene != null and scene.get("attack") == true, "start_attack opens the siege scene as an attack")
		if scene == null or scene.get("run") == null:
			return
		_check(scene.run.is_attack() and scene.run.race_id == &"orc" and scene.run.enemy_level == 8, "the kit reaches the runner")
		_check(scene.run.allies.size() == 12, "the Kingdom's army leads the attack")
		for n in 90:
			scene._physics_process(0.0)
		scene._overlay.queue_redraw()
		await process_frame
		_check(scene._fighting, "the attack is being played")
		if round == 0:
			_check(scene.painter.ram_origin < 0 and scene.ram_strikes == 0, "the ram is not up while the army is far from the gate")
			for i in scene.run.allies:
				scene.sim.fighters[i].pos = Vector2i(0, scene.run.config.gate_y_px + scene.run.config.gate_front_px) * CombatSim.UNITS_PER_PX
			scene._ram_tick()
			_check(scene.painter.ram_origin >= 0, "the ram comes up once the soldiers reach the gate")
			scene.run.gate_milli = scene.run.gate_max * 1000
			var struck := [0]
			scene.ram_struck.connect(func(): struck[0] += 1)
			for n in scene.ram_beat_ticks * 3:
				scene.run.gate_milli -= 100
				scene._physics_process(0.0)
			_check(scene.ram_strikes >= 2 and struck[0] == scene.ram_strikes, "each landing of the swing that cost the gate strength is a ram_struck (%d)" % scene.ram_strikes)
			var origin: int = scene.painter.ram_origin
			var t0: int = scene.sim.tick
			for n in scene.ram_beat_ticks:
				scene.sim.tick = origin + scene.ram_beat_ticks * 10 + n
				scene._ram_tick()
			var before: int = scene.ram_strikes
			for n in scene.ram_beat_ticks * 2:
				scene.sim.tick = origin + scene.ram_beat_ticks * 11 + n
				scene._ram_tick()
			scene.sim.tick = t0
			_check(scene.ram_strikes == before, "a swing that leaves the gate whole is no strike")
			scene.sim.fighters[scene.run.allies.keys()[0]].status = FighterState.Status.KO
			scene.run.gate_milli = 0
			scene._physics_process(0.0)
			_check(scene.outcome == "won" and not scene._fighting, "the gate falling ends the attack as won")
			_check(scene.summary_note().contains("taken"), "the summary says the land was taken")
			scene._physics_process(0.0)
			scene._physics_process(0.0)
			_check(results.size() == 1 and results[0][0] == true, "on_done is called once with the win")
			_check(results[0][1] == {"grunt": 1} and results[0][2] == B.spoils_of(2), "on_done gets the soldiers lost and the spoils")
		else:
			scene.finish(true)
			_check(scene.outcome == "left" and results.size() == 2 and results[1][0] == false and results[1][2] == 0, "giving up is a lost attack")
		var kept := AccountStore.load_saved(ACCOUNT)
		_check(kept.realm.army_count(&"grunt") == 12 and kept.realm.treasury == 300, "the scene leaves the army and the treasury to the caller")
		scene.queue_free()
		await process_frame
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ROSTER))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
		Battle.roster_path = ""
		Battle.account_path = ""
		Screen.courtyard_slot = -1
		BattleSetup.reset()
		RunLoot.pending.clear()


const DEFENCE_CHECKSUM := 3904517226
