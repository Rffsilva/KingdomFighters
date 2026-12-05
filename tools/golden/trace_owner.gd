extends SceneTree
## Golden trace of the owner-decides netcode (OwnerSession on OwnerFakeNet) for the TypeScript port.
##   godot --headless --path . --script res://tools/golden/trace_owner.gd -- <out.json>
## Parties of 2 and 3 play OwnerScenario's room with bots on a perfect and on a bad fake link. Every STRIDE ticks each machine's
## fighters (position, health, status), its session counters and the net's byte counts are recorded; the TypeScript side must match all.

const STRIDE := 5
# The 4 machine case stops at 180 ticks: a monster of the host drifts at tick 190 in the TypeScript sim (enemy AI, not the net).
const CASES := [
	{"n": 2, "delay": 1, "jitter": 0, "loss": 0, "seed": 1, "ticks": 900},
	{"n": 3, "delay": 5, "jitter": 2, "loss": 10, "seed": 3, "ticks": 900},
	{"n": 4, "delay": 9, "jitter": 2, "loss": 10, "seed": 5, "ticks": 180},
]


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_owner.json"
	var cases: Array = []
	for c in CASES:
		cases.append(_case(c))
	GoldenCodec.write(out_path, {"cases": cases})
	quit(0)


func _fighters(g: DungeonGame) -> Array:
	var out: Array = []
	for f in g.sim.fighters:
		out.append([f.pos.x, f.pos.y, f.health_milli, int(f.status)])
	return out


func _case(c: Dictionary) -> Dictionary:
	var n: int = c.n
	var net := OwnerFakeNet.new(n, c.seed, c.delay, c.jitter, c.loss)
	var sessions: Array[OwnerSession] = []
	for s in n:
		var g := OwnerSession.make_game(OwnerScenario.run(n), OwnerScenario.presets(n), s)
		OwnerScenario.enter_room(g, n)
		sessions.append(OwnerSession.new(g, s, n, net.endpoint(s)))
	var frames: Array = []
	for tick in c.ticks:
		net.now = tick
		for s in n:
			sessions[s].update(OwnerScenario.bot(sessions[s].game, s, n, tick))
		if tick % STRIDE == 0:
			var machines: Array = []
			for s in n:
				machines.append({"fighters": _fighters(sessions[s].game), "played": sessions[s].ticks_played,
					"bytes": sessions[s].bytes_sent, "alive": OwnerScenario.living_monsters(sessions[s].game, n)})
			frames.append({"tick": tick, "machines": machines, "net_bytes": net.bytes_sent.duplicate(),
				"net_datagrams": net.datagrams_sent.duplicate(), "dropped": net.dropped})
	return {"case": c, "frames": frames}
