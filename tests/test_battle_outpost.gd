extends SceneTree
## Headless tests for the defence of a territory (docs/design/battles.md, Defending a territory): the castle's siege driven
## by an outpost kit {territory, threat, race, level, soldiers, fort, garrison, governor}. The Fort level sets the gate's
## strength, the wall and its archers; the garrison and the governor fight; the raid is the threat's waves of the kit's race,
## level and count; it is winnable and losable; the castle's defence and the attack are exactly what they were; a party of
## two plays it online from a JSON kit. Run with:
##   godot --headless --path . --script res://tests/test_battle_outpost.gd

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
	_test_castle_and_attack_unchanged()
	_test_kit()
	_test_fort_sets_the_gate()
	_test_garrison()
	_test_governor()
	_test_raid_size()
	_test_winnable()
	_test_losable()
	_test_party_of_two()
	await _test_scene()
	if _failures.is_empty():
		print("test_battle_outpost: all passed")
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


func _kit(extra := {}) -> Dictionary:
	var kit := {"territory": 3, "threat": 2, "race": "orc", "level": 9, "soldiers": 12, "fort": 2, "garrison": 0, "governor": ""}
	kit.merge(extra, true)
	return kit


## A runner for an outpost kit (null: the castle's defence) with a leader of `level` and the army.
func _make(level: int, army: Dictionary, kit: Variant, seed_value := 7, castle := {}, config: BattleConfig = null) -> Game:
	var c: BattleConfig = config if config != null else B
	var g := Game.new()
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"barbarian", level), load("res://data/survivors/survivor_config.tres"), seed_value)
	var sc := BattleRunner.sim_config(SIM, c)
	sc.free_attack_stamina = true
	g.sim = CombatSim.new(sc, seed_value)
	g.sim.cache_stats = true
	var slot := g.sim.add_fighter(cards.stats(), Vector2i.ZERO, 0)
	if kit == null:
		g.run = BattleRunner.new(c, g.sim, seed_value, 1, army, [slot] as Array[int], &"goblin", castle)
	else:
		var o := BattleGame.outpost_of({"outpost": kit})
		g.run = BattleRunner.new(c, g.sim, seed_value, int(kit.threat), army, [slot] as Array[int], &"", castle,
			BattleRunner.MODE_DEFEND, {}, o)
	g.input.auto_flags = AutoFlags.SURVIVOR
	g.inputs = [g.input]
	return g


## One tick; the leader walks at the nearest raider and fights it. `idle`: the leader stands still.
func _tick(g: Game, idle := false) -> void:
	var me := g.sim.fighters[g.run.players[0]]
	var prey := -1
	for i in g.run.recipes:
		var f := g.sim.fighters[i]
		if f.status == FighterState.Status.KO:
			continue
		if prey < 0 or g.sim.gap_px(me, f) < g.sim.gap_px(me, g.sim.fighters[prey]):
			prey = i
	if idle or prey < 0:
		g.input.move_dir = Facing.NONE
	else:
		var d := g.sim.fighters[prey].pos - me.pos
		g.input.move_dir = Facing.NONE if g.sim.gap_px(me, g.sim.fighters[prey]) <= 60 else Facing.from_offset(d.x, d.y)
	g.run.step(g.inputs)
	g.sim.step(g.inputs)


func _play(g: Game, ticks: int, idle := false) -> void:
	while not g.run.is_over() and g.run.tick < ticks:
		_tick(g, idle)


func _army() -> Dictionary:
	return {"grunt": 14, "archer": 3, "champion": 5, "elite": 2}


# --- The tests ---

## The castle's defence and an attack play as they did before outposts existed.
func _test_castle_and_attack_unchanged() -> void:
	var g := _make(10, {"grunt": 8, "archer": 2, "champion": 2, "elite": 1}, null)
	for t in 600:
		g.run.step(g.inputs)
		g.sim.step(g.inputs)
	_check(not g.run.is_outpost(), "a runner built the old way is no outpost")
	_check(not g.run.result().has("territory"), "a castle defence result names no territory")
	_check(g.run.checksum() == DEFENCE_CHECKSUM, "the defence checksum at tick 600 is unchanged (%d)" % g.run.checksum())
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"barbarian", 10), load("res://data/survivors/survivor_config.tres"), 7)
	var sc := BattleRunner.sim_config(SIM, B)
	sc.free_attack_stamina = true
	var sim := CombatSim.new(sc, 7)
	sim.cache_stats = true
	var slot := sim.add_fighter(cards.stats(), Vector2i.ZERO, 0)
	var run := BattleRunner.new(B, sim, 7, 2, {"grunt": 10, "champion": 3}, [slot] as Array[int], &"", {}, BattleRunner.MODE_ATTACK,
		{"race": "orc", "threat": 2, "level": 9, "soldiers": {"grunt": 6, "archer": 2}, "walls": 2, "watchtower": 2})
	var input := SimInput.new()
	input.auto_flags = AutoFlags.SURVIVOR
	var inputs: Array[SimInput] = [input]
	for t in 600:
		run.step(inputs)
		sim.step(inputs)
	_check(run.checksum() == ATTACK_CHECKSUM, "the attack checksum at tick 600 is unchanged (%d)" % run.checksum())


func _test_kit() -> void:
	var g := _make(10, _army(), _kit())
	_check(g.run.is_outpost() and g.run.mode == BattleRunner.MODE_DEFEND, "an outpost kit is a defence with an outpost")
	_check(g.run.race_id == &"orc", "the raiders' race is the kit's")
	_check(g.run.enemy_level == 9, "the raiders' level is the kit's")
	_check(g.run.threat == 2, "the threat is the kit's")
	_check(g.sim.fighters[g.run.gate].stats.team == BattleRunner.PLAYER_TEAM, "the gate is the Kingdom's")
	_check(int(g.run.result().territory) == 3, "the result names the territory")
	var plain := _make(10, _army(), null)
	_check(plain.run.enemy_level == B.enemy_level(10, 1), "a castle defence keeps the leaders' level + threat")


func _test_fort_sets_the_gate() -> void:
	var last := 0
	var archers := 0
	for fort in 6:
		var g := _make(10, _army(), _kit({"fort": fort}))
		_check(g.run.gate_max > last, "Fort %d's gate is stronger than the one below (%d > %d)" % [fort, g.run.gate_max, last])
		_check(g.run.wall.size() >= archers, "Fort %d keeps at least the archers of the one below" % fort)
		last = g.run.gate_max
		archers = g.run.wall.size()
	var bare := _make(10, _army(), _kit({"fort": 0}))
	var full := _make(10, _army(), _kit({"fort": 5}))
	_check(bare.run.gate_max * 4 < full.run.gate_max * 2, "a bare palisade is a fraction of the full wall's gate (%d, %d)" % [bare.run.gate_max, full.run.gate_max])
	_check(bare.run.wall.is_empty() and full.run.wall.size() > 0, "Fort 0 has no archers, Fort 5 has")
	_check(full.run.gate_max > B.gate_strength(9, 2), "the full wall is stronger than the base gate")
	_check(B.fort_walls_level_of(0) == 1 and CastleArt.stage_of(B.fort_walls_level_of(5)) == 3, "Fort 0 draws as a palisade and Fort 5 as the full wall")
	_check(B.fort_walls_level_of(2) >= 4 and CastleArt.stage_of(B.fort_walls_level_of(2)) == 2, "Fort 2 draws as stone")
	# The same raid takes the bare gate down sooner than the full wall's.
	var weak := _make(1, {}, _kit({"fort": 0, "threat": 5, "soldiers": 32, "level": 30}), 5)
	var strong := _make(1, {}, _kit({"fort": 5, "threat": 5, "soldiers": 32, "level": 30}), 5)
	_play(weak, 4500, true)
	_play(strong, 4500, true)
	var weak_share := float(weak.run.gate_milli) / (weak.run.gate_max * 1000.0)
	var strong_share := float(strong.run.gate_milli) / (strong.run.gate_max * 1000.0)
	_check(weak_share < 0.9 and weak_share < strong_share - 0.1,
		"the same raid takes a bigger share off the bare gate than off the full wall's (%.2f, %.2f)" % [weak_share, strong_share])


func _test_garrison() -> void:
	var g := _make(10, {"grunt": 6}, _kit({"garrison": 10}))
	var garrison: Array[int] = []
	for slot in g.run.allies:
		if g.run.allies[slot].get("garrison", false):
			garrison.append(slot)
	_check(garrison.size() == 10, "the garrison's soldiers stand with the army from the start (%d)" % garrison.size())
	_check(g.run.allies.size() == 16, "the army is still there too (%d)" % g.run.allies.size())
	var kinds := {}
	for slot in garrison:
		kinds[g.run.allies[slot].kind] = int(kinds.get(g.run.allies[slot].kind, 0)) + 1
		_check(g.sim.fighters[slot].stats.team == BattleRunner.PLAYER_TEAM, "the garrison fights for the Kingdom")
	_check(int(kinds.get(&"champion", 0)) == 1 and int(kinds.get(&"archer", 0)) == 2 and int(kinds.get(&"grunt", 0)) == 7,
		"the garrison's kinds follow the config's split (%s)" % [kinds])
	_check(B.garrison_kinds(0).is_empty() and B.garrison_kinds(5).size() == 5, "the split deals exactly the count")
	_check(_make(10, {}, _kit({"garrison": 500})).run.allies.size() == B.outpost_garrison_cap, "a garrison is at most the cap")
	# They fight with no leader's help, and are never counted as the army's dead.
	var h := _make(10, {}, _kit({"garrison": 12, "soldiers": 10, "fort": 3}), 11)
	_play(h, 4000, true)
	_check(h.run.kills > 0, "the garrison kills raiders on its own (%d)" % h.run.kills)
	for slot in h.run.allies:
		h.sim.fighters[slot].health_milli = 0
		h.sim.fighters[slot].status = FighterState.Status.KO
	_check(h.run.result().lost.is_empty(), "the garrison's dead are not the army's: nothing is lost")
	var k := _make(10, {"grunt": 6}, _kit({"garrison": 4}))
	for slot in k.run.allies:
		k.sim.fighters[slot].status = FighterState.Status.KO
	_check(int(k.run.result().lost.get("grunt", 0)) == 6 and k.run.result().lost.size() == 1, "only the army's dead are lost")
	# Orders move the army, not the garrison.
	var m := _make(10, {"grunt": 4}, _kit({"garrison": 4}))
	m.run.orders[0] = BattleConfig.ORDER_PUSH
	m.run.step(m.inputs)
	for slot in m.run.allies:
		var holds: bool = m.sim.fighters[slot].ai_goal_leash >= 0
		if m.run.allies[slot].get("garrison", false):
			_check(holds, "a garrison soldier keeps its place whatever the order")
		else:
			_check(not holds, "an army soldier marches on Push")


func _test_governor() -> void:
	var sheet := SurvivorCards.sample_character(&"barbarian", 20)
	sheet.name = "Warden"
	var code := sheet.to_code()
	var o := BattleGame.outpost_of({"outpost": _kit({"governor": code})})
	_check(o.governor_stats.size() == 1 and o.governor_name == "Warden", "the governor is built from the sworn fighter's code")
	_check(BattleGame.outpost_of({"outpost": _kit({"governor": "nonsense"})}).governor_stats.is_empty(), "a bad code is no governor")
	var g := _make(10, {}, _kit({"governor": code, "soldiers": 30, "threat": 3}))
	_check(g.run.sworn.size() == 1, "the governor leads a lane")
	var slot: int = g.run.sworn.keys()[0]
	_check(g.sim.fighters[slot].stats.team == BattleRunner.PLAYER_TEAM, "the governor fights for the Kingdom")
	_check(g.run.sworn[slot] != g.run.player_lane[0], "the governor leads a lane no player leads")
	var acted := false
	var start := g.sim.fighters[slot].health_milli
	for t in 9000:
		if g.run.is_over():
			break
		_tick(g, true)
		acted = acted or g.sim.fighters[slot].action != null
	_check(acted, "the governor attacks")
	_check(g.run.kills > 0, "the governor's lane kills raiders (%d)" % g.run.kills)
	_check(start > 0, "the governor started whole")
	var none := _make(10, {"grunt": 6}, _kit())
	_check(none.run.sworn.is_empty(), "no governor, no sworn fighter")


## The raid is the threat's waves, of the kit's race, level and count.
func _test_raid_size() -> void:
	for soldiers in [8, 18, 32, 60]:
		var g := _make(10, _army(), _kit({"soldiers": soldiers}))
		var n := 0
		var wars := 0
		for e in g.run._queue:
			if e.rank == &"warlord":
				wars += 1
			else:
				n += 1
		_check(n == soldiers, "a raid of %d soldiers queues %d (%d)" % [soldiers, soldiers, n])
		_check(wars == 1, "the warlord still comes")
	var std := _make(10, _army(), _kit({"soldiers": 0}))
	var castle := _make(10, _army(), null)
	var waves := {}
	for e in std.run._queue:
		waves[e.wave] = true
	_check(waves.size() == B.waves_of(2) + 1, "the waves are the threat's: %d + the warlord's (%d)" % [B.waves_of(2), waves.size()])
	_check(castle.run._queue.size() > 0, "a castle defence has its queue")
	# Raiders are the kit's race and level.
	var g := _make(10, _army(), _kit({"race": "troll", "level": 20, "threat": 4}))
	for t in 1500:
		_tick(g)
	var seen := 0
	for slot in g.run.recipes:
		seen += 1
		_check(g.run.recipes[slot].level == 20, "a raider is the kit's level")
		_check(g.sim.fighters[slot].stats.race != null and g.sim.fighters[slot].stats.race.id == &"troll", "a raider is the kit's race")
		break
	_check(seen > 0, "raiders come")


func _test_winnable() -> void:
	var g := _make(20, _army(), _kit({"threat": 1, "soldiers": 8, "level": 5, "fort": 3, "garrison": 8}))
	_play(g, 30000)
	var r := g.run.result()
	_check(r.won and g.run.won and not g.run.lost, "a held outpost beats a small raid (ticks %d, reason %s)" % [g.run.tick, g.run.lost_reason])
	_check(int(r.spoils) == B.spoils_of(1), "a win pays the spoils")


func _test_losable() -> void:
	var g := _make(1, {}, _kit({"threat": 5, "soldiers": 32, "level": 40, "fort": 0, "garrison": 0}))
	_play(g, 40000, true)
	_check(g.run.lost and not g.run.won, "a bare outpost falls to a strong raid (tick %d)" % g.run.tick)
	_check(g.run.lost_reason in ["gate", "fallen"], "a lost defence names why (%s)" % g.run.lost_reason)
	_check(int(g.run.result().spoils) == 0, "a loss pays no spoils")


## A party of two online: the kit travels as JSON with the outpost in it; both games agree, a save replays, an old kit is
## still the castle's defence.
func _test_party_of_two() -> void:
	var governor := SurvivorCards.sample_character(&"cleric", 12)
	governor.name = "Warden"
	var kit := {"army": {"grunt": 10, "champion": 3}, "gate": 100, "bonus": 0, "archers": 0, "sworn": [],
		"outpost": _kit({"governor": governor.to_code(), "garrison": 6, "fort": 4})}
	var wire: Variant = JSON.parse_string(JSON.stringify(kit))
	var sheets := [SurvivorCards.sample_character(&"barbarian", 10), SurvivorCards.sample_character(&"ranger", 10)]
	var a := BattleGame.new(5, 1, &"", sheets, wire)
	var b := BattleGame.new(5, 1, &"", sheets, wire)
	_check(a.mode == BattleRunner.MODE_DEFEND and a.runner.is_outpost() and not a.outpost.is_empty(), "the kit's outpost reaches the runner")
	_check(a.runner.race_id == &"orc" and a.runner.enemy_level == 9 and a.threat == 2, "the raid's race, level and threat reach the game")
	_check(a.runner.players.size() == 2 and a.runner.player_lane[0] != a.runner.player_lane[1], "two seats lead two lanes")
	_check(a.runner.sworn.size() == 1, "the governor leads the third lane")
	var garrison := 0
	for slot in a.runner.allies:
		garrison += 1 if a.runner.allies[slot].get("garrison", false) else 0
	_check(garrison == 6 and a.runner.allies.size() == 6 + 13, "the garrison stands with the army")
	_check(a.runner.gate_max == B.gate_strength(9, 2) * B.fort_gate_percent_of(4) / 100, "the Fort sets the gate")
	var old := BattleGame.new(5, 2, &"goblin", sheets, {"army": {"grunt": 3}})
	_check(not old.runner.is_outpost() and old.outpost.is_empty(), "a kit with no outpost is the castle's defence")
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
	_check(a.checksum() == b.checksum(), "two games of the same defence agree")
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
	_check(a.checksum() == after, "a defence loaded from a save and replayed agrees with the original")


const Battle := preload("res://scripts/game/battle.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ROSTER := "user://test_battle_outpost.json"
const ACCOUNT := "user://test_battle_outpost_account.json"


## The scene: Battle.start_defence_of plays the defence, the outpost is drawn by the Fort, a beaten raid and a lost one end
## with their words and call on_done once, the Kingdom's army and treasury untouched.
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
		var kit := _kit({"territory": 8, "fort": 0 if round == 0 else 5, "garrison": 5})
		Battle.start_defence_of(kit, func(won: bool, lost: Dictionary, spoils: int): results.append([won, lost, spoils]), self)
		await process_frame
		await process_frame
		var scene: Node = current_scene
		_check(scene != null and scene.get("outpost") == true and scene.get("attack") == false, "start_defence_of opens the siege scene as an outpost's defence")
		if scene == null or scene.get("run") == null:
			return
		_check(scene.run.is_outpost() and scene.run.race_id == &"orc" and scene.run.enemy_level == 9, "the kit reaches the runner")
		_check(scene.run.allies.size() == 17, "the army and the garrison stand at the gate (%d)" % scene.run.allies.size())
		_check(scene.painter.fort() == (0 if round == 0 else 5) and scene.painter.is_outpost(), "the painter draws the outpost by its Fort")
		_check(scene.painter.wall_stage() == (1 if round == 0 else 3), "Fort 0 is a palisade, Fort 5 the full wall")
		for n in 90:
			scene._physics_process(0.0)
		scene._overlay.queue_redraw()
		await process_frame
		_check(scene._fighting, "the defence is being played")
		if round == 0:
			scene.run.won = true
			scene._physics_process(0.0)
			_check(scene.outcome == "won" and not scene._fighting, "the raid beaten ends the defence as won")
			_check(scene.summary_note().contains("raid is beaten"), "the summary says the raid is beaten")
			scene._physics_process(0.0)
			scene._physics_process(0.0)
			_check(results.size() == 1 and results[0][0] == true and results[0][2] == B.spoils_of(2), "on_done is called once with the win and the spoils")
		else:
			scene.run.gate_milli = 0
			scene._physics_process(0.0)
			_check(scene.outcome == "fell" and scene.summary_note().contains("broke through"), "a fallen gate is a raid that broke through")
			_check(results.size() == 2 and results[1][0] == false and results[1][2] == 0, "on_done gets the loss and no spoils")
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
const ATTACK_CHECKSUM := 3827492722
