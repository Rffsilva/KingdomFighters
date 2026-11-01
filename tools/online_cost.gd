extends SceneTree
## What a party's game costs the machines and the wire as monsters are added, with the
## numbers a rollback party pays: a step, a state save, a state load, the size of a
## checkpoint text (what the server stores) and of a joiner's snapshot.
##   godot --headless --path . --script res://tools/online_cost.gd -- 25 100 200 400

func _init() -> void:
	var counts: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			counts.append(int(a))
	if counts.is_empty():
		counts = [25, 100, 200, 400]
	print("monsters  step ms  save ms  load ms  checkpoint KB")
	for n in counts:
		var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
		config.arena_half_width = 3000
		config.arena_half_height = 3000
		var sim := CombatSim.new(config, 7)
		sim.cache_stats = true
		for p in 4:
			var player: FighterStats = (load("res://data/fighters/player.tres") as FighterStats).duplicate()
			player.team = DungeonRunner.PLAYER_TEAM
			sim.add_fighter(player, Vector2i(p * 40000, 0), 2)
		var race: RaceData = load("res://data/races/goblin.tres")
		for k in n:
			var s := DungeonRunner.soldier_stats(race, &"grunt", 5, k)
			s.team = DungeonRunner.MONSTER_TEAM
			var angle := TAU * k / n
			sim.add_fighter(s, Vector2i(int(cos(angle) * 500), int(sin(angle) * 500)), 0)
		var inputs: Array[SimInput] = []
		for p in 4:
			inputs.append(SimInput.new())
		for t in 120:
			sim.step(inputs)
		var t0 := Time.get_ticks_usec()
		for t in 120:
			sim.step(inputs)
		var step_ms := (Time.get_ticks_usec() - t0) / 120000.0
		t0 = Time.get_ticks_usec()
		var saved: Dictionary = {}
		for t in 20:
			saved = sim.save_state()
		var save_ms := (Time.get_ticks_usec() - t0) / 20000.0
		t0 = Time.get_ticks_usec()
		for t in 20:
			sim.load_state(saved)
		var load_ms := (Time.get_ticks_usec() - t0) / 20000.0
		var text := StateCodec.pack({"sim": saved})
		print("%8d  %7.2f  %7.2f  %7.2f  %8.1f   relay %.0f bytes/tick" % [n, step_ms, save_ms, load_ms, text.length() / 1024.0, relay_bytes(n, 180)])
	quit()


## A game of N monsters and two players for PartySession (see `relay_bytes`).
class HordeGame:
	var sim: CombatSim

	func _init(n: int) -> void:
		var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
		config.arena_half_width = 3000
		config.arena_half_height = 3000
		sim = CombatSim.new(config, 7)
		sim.cache_stats = true
		for p in 2:
			var player: FighterStats = (load("res://data/fighters/player.tres") as FighterStats).duplicate()
			player.team = DungeonRunner.PLAYER_TEAM
			sim.add_fighter(player, Vector2i(p * 40000, 0), 2)
		var race: RaceData = load("res://data/races/goblin.tres")
		for k in n:
			var s := DungeonRunner.soldier_stats(race, &"grunt", 5, k)
			s.team = DungeonRunner.MONSTER_TEAM
			var angle := TAU * k / maxi(n, 1)
			sim.add_fighter(s, Vector2i(int(cos(angle) * 500), int(sin(angle) * 500)), 0)

	func save() -> Variant:
		return sim.save_state()

	func load(state: Variant) -> void:
		sim.load_state(state)

	func step(inputs: Array[SimInput]) -> void:
		sim.step(inputs)

	func checksum() -> int:
		return sim.snapshot().hash()


## Bytes the server relays per tick for a two player party with `n` monsters:
## what the sessions put on the wire, which is inputs and places only.
static func relay_bytes(n: int, ticks: int) -> float:
	var a := PartySession.new(HordeGame.new(n), 0, 2, 3, 10, 3)
	var b := PartySession.new(HordeGame.new(n), 1, 2, 3, 10, 3)
	var bytes := 0
	for t in ticks:
		var press := NetInput.pack(SimInput.new()) if t % 7 else 5
		a.update(press)
		b.update(press)
		for packet in a.outgoing:
			bytes += packet.length()
			b.receive(packet)
		for packet in b.outgoing:
			bytes += packet.length()
			a.receive(packet)
		a.outgoing.clear()
		b.outgoing.clear()
	return bytes / float(ticks)
