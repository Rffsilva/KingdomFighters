extends SceneTree
## The party netcode probe (Combat for online play, step 6): the same Crypt fight played by a party of 4 or 8 bots
## on a fake link, once on today's netcode (PartySession: rollback) and once on OwnerSession (the owner decides:
## no rewinds, no waiting), with what each cost and how well the machines agreed. Replaces nothing.
##
## Run cells (each appends one JSON line to --json):
##   godot --headless --path . --script res://tools/owner_net_probe.gd -- --cells=owner:4:bad,party:4:bad --json=/tmp/probe.jsonl
##   cell = netcode:players:link, netcode owner|party, players 2 to 8, link good|bad|mixed. No --cells = all twelve.
## Write the table from the JSON lines:
##   godot --headless --path . --script res://tools/owner_net_probe.gd -- --merge=/tmp/probe.jsonl --out=report.md
## Step 7a adds whole-floor cells, OwnerSession only (the Crypt's boss floor, level 4, played room by room by bots):
##   godot --headless --path . --script res://tools/owner_net_probe.gd -- --cells=floor:4:bad,floor:8:hostbad --json=/tmp/floor.jsonl
##   cell = floor:players:link (link good | bad | hostbad: the host's links bad both ways, the others' good), or
##   floor0:players:link (the same without announcing ahead, owner_lead_ticks 0), or
##   room:players:link (step 7b: the same floor through the game's OwnerRoomTransport over a pretend room, 4 players at most;
##   the bytes are the room's wire bytes: base64 text plus framing).
## and the floor section is written into the report (the room table above it is left as it is):
##   godot --headless --path . --script res://tools/owner_net_probe.gd -- --floor-merge=/tmp/floor.jsonl --into=docs/design/netcode-probe.md
## Other options: --seconds=60 (the run), --budget=1500 (wall seconds a cell may take before it is cut short).
##
## Links (one way): good 30 ms; bad 150 ms +-30 ms jitter and 10% loss; mixed is good except machine 1, whose links both
## ways are bad. PartySession runs as the game runs it (input delay 3, predict 10, saved every 3, heavy step 6 ms).
## Bots press Combo, Unique, Skills and Supers by auto combat and walk to the nearest monster; a dodge now and then.

const TICKS_PER_SECOND := 60
const GOOD := {"delay": 2, "jitter": 0, "loss": 0}
## 150 ms +-30 ms is 9 ticks +-2: a base of 7 and up to 4 more.
const BAD := {"delay": 7, "jitter": 4, "loss": 10}
## Quiet seconds at the end, bots pressing nothing, before the machines are compared.
const QUIET_SECONDS := 2
## Ticks before the first one counted for the position error (the first snapshots must have arrived).
const SETTLE_TICKS := 120

var _seconds := 60
var _budget := 1500


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	_seconds = int(args.get("seconds", 60))
	_budget = int(args.get("budget", 1500))
	if args.has("floor-merge"):
		_write_floor_section(str(args["floor-merge"]).split(","), str(args.get("into", "netcode-probe.md")))
		quit(0)
		return
	if args.has("merge"):
		_write_table(str(args.merge).split(","), str(args.get("out", "netcode-probe.md")))
		quit(0)
		return
	var cells: Array[String] = []
	if args.has("cells"):
		for c in str(args.cells).split(","):
			cells.append(c)
	else:
		for n in [4, 8]:
			for link in ["good", "bad", "mixed"]:
				for code in ["party", "owner"]:
					cells.append("%s:%d:%s" % [code, n, link])
	var json_path := str(args.get("json", "/tmp/owner_net_probe.jsonl"))
	for c in cells:
		var parts := c.split(":")
		var began := Time.get_ticks_msec()
		var result: Dictionary
		if parts[0].begins_with("floor"):
			result = _run_floor(parts[0] == "floor", int(parts[1]), parts[2])
		elif parts[0] == "room":
			result = _run_floor(true, int(parts[1]), parts[2], true)
		else:
			result = _run_cell(parts[0], int(parts[1]), parts[2])
		result["cell"] = c
		result["wall_s"] = (Time.get_ticks_msec() - began) / 1000.0
		var f := FileAccess.open(json_path, FileAccess.READ_WRITE if FileAccess.file_exists(json_path) else FileAccess.WRITE)
		f.seek_end()
		f.store_line(JSON.stringify(result))
		f.close()
		print("done ", c, " in ", result.wall_s, " s")
	quit(0)


# --- One cell ---

func _net_for(n: int, link: String, seed: int) -> OwnerFakeNet:
	var base: Dictionary = BAD if link == "bad" else GOOD
	var net := OwnerFakeNet.new(n, seed, base.delay, base.jitter, base.loss)
	if link == "mixed":
		net.set_machine(1, BAD.delay, BAD.jitter, BAD.loss)
	return net


func _run_cell(code: String, n: int, link: String) -> Dictionary:
	var seed := 11 + n
	var net := _net_for(n, link, seed)
	var run := OwnerScenario.run(n)
	var owner_sessions: Array[OwnerSession] = []
	var party_sessions: Array[PartySession] = []
	var games: Array[DungeonGame] = []
	var room := -1
	for s in n:
		var g: DungeonGame
		if code == "owner":
			g = OwnerSession.make_game(run, OwnerScenario.presets(n), s)
		else:
			g = DungeonGame.new(run, OwnerScenario.presets(n))
		room = OwnerScenario.enter_room(g, n)
		games.append(g)
		if code == "owner":
			owner_sessions.append(OwnerSession.new(g, s, n, net.endpoint(s)))
		else:
			var ps := PartySession.new(g, s, n, 3, 10, 3)
			ps.heavy_step_ms = 6.0
			party_sessions.append(ps)
	var total := (_seconds + QUIET_SECONDS) * TICKS_PER_SECOND
	var fight_until := _seconds * TICKS_PER_SECOND
	var host := games[0]
	# The room's own monsters (the rest of the dungeon sleeps).
	var monsters: Array = host.runner.rooms[room].monsters.duplicate()

	# What is measured.
	var step_us_sum: Array[int] = []
	var step_us_max: Array[int] = []
	var stalled: Array[int] = []
	var fight_us_sum := 0
	var fight_updates := 0
	var fight_ticks := -1
	var err_sum := 0
	var err_count := 0
	var err_max := 0
	# Pairs of two machines that are not the bad one (machine 1), and the pairs that have it.
	var err_good_sum := 0
	var err_good_count := 0
	var err_bad_sum := 0
	var err_bad_count := 0
	var hp_sum := 0
	var hp_count := 0
	var hp_max := 0
	var host_dead_at := {}
	var dead_at: Array = []
	var hp_at_kill: Array[int] = []
	var seen_serial: Array = []
	var late_party: Array[int] = []
	for s in n:
		step_us_sum.append(0)
		step_us_max.append(0)
		stalled.append(0)
		dead_at.append({})
		seen_serial.append({})
	var bytes_at_fight_end: Array[int] = []
	var began_wall := Time.get_ticks_msec()
	var ran := 0
	for tick in total:
		net.now = tick
		var quiet := tick >= fight_until
		for s in n:
			var t0 := Time.get_ticks_usec()
			if code == "owner":
				var input := SimInput.new() if quiet else OwnerScenario.bot(games[s], s, n, tick)
				owner_sessions[s].update(input)
			else:
				var ps := party_sessions[s]
				for m in net.endpoint(s).poll():
					ps.receive((m.bytes as PackedByteArray).get_string_from_utf8())
				var input := SimInput.new() if quiet else OwnerScenario.bot(games[s], s, n, ps.frame)
				if not ps.update(NetInput.pack(input)):
					stalled[s] += 1
				for packet in ps.outgoing:
					var bytes := packet.to_utf8_buffer()
					for to in n:
						if to != s:
							net.endpoint(s).send(to, bytes, false)
				ps.outgoing.clear()
			var dt := Time.get_ticks_usec() - t0
			step_us_sum[s] += dt
			step_us_max[s] = maxi(step_us_max[s], dt)
			if fight_ticks < 0:
				fight_us_sum += dt
				fight_updates += 1
		ran = tick + 1
		# The room is cleared on the host.
		if fight_ticks < 0 and tick > 5 and OwnerScenario.living_monsters(host, n) == 0:
			fight_ticks = tick
			for s in n:
				bytes_at_fight_end.append(net.bytes_sent[s])
		# Observe.
		if tick >= SETTLE_TICKS:
			for obs in n:
				for p in n:
					if obs == p:
						continue
					var d := games[obs].sim.fighters[p].pos - games[p].sim.fighters[p].pos
					var px := CombatSim.isqrt(d.x * d.x + d.y * d.y) / CombatSim.UNITS_PER_PX
					err_sum += px
					err_count += 1
					err_max = maxi(err_max, px)
					if obs == 1 or p == 1:
						err_bad_sum += px
						err_bad_count += 1
					else:
						err_good_sum += px
						err_good_count += 1
		for i in monsters:
			var hf: FighterState = host.sim.fighters[i]
			if hf.status == FighterState.Status.KO and not host_dead_at.has(i):
				host_dead_at[i] = tick
				for s in range(1, n):
					hp_at_kill.append(games[s].sim.fighters[i].health_milli / 1000)
			for s in n:
				if games[s].sim.fighters[i].status == FighterState.Status.KO and not dead_at[s].has(i):
					dead_at[s][i] = tick
			if not hf.dormant:
				for s in range(1, n):
					var gf: FighterState = games[s].sim.fighters[i]
					if hf.health_milli > 0 or gf.health_milli > 0:
						var diff := absi(hf.health_milli - gf.health_milli) / 1000
						hp_sum += diff
						hp_count += 1
						hp_max = maxi(hp_max, diff)
			if code == "party":
				for s in n:
					var f: FighterState = games[s].sim.fighters[i]
					if f.status == FighterState.Status.ACTION and not seen_serial[s].has(f.action_serial):
						seen_serial[s][f.action_serial] = tick
		if (Time.get_ticks_msec() - began_wall) / 1000 > _budget:
			break
	# Monster attack starts: late by how many ticks on a guest.
	var late: Array[int] = []
	var late_bad: Array[int] = []
	for s in range(1, n):
		var mine: Array[int] = []
		if code == "owner":
			mine.append_array(owner_sessions[s].start_lateness)
		else:
			for serial in seen_serial[s]:
				if seen_serial[0].has(serial):
					mine.append(seen_serial[s][serial] - seen_serial[0][serial])
		late.append_array(mine)
		if s == 1:
			late_bad = mine
	var kill_lag: Array[int] = []
	for i in host_dead_at:
		for s in range(1, n):
			kill_lag.append((dead_at[s][i] - host_dead_at[i]) if dead_at[s].has(i) else 9999)
	var mismatches := 0
	for i in monsters:
		var alive_host: bool = host.sim.fighters[i].status != FighterState.Status.KO
		for s in range(1, n):
			if (games[s].sim.fighters[i].status != FighterState.Status.KO) != alive_host:
				mismatches += 1
	var kills := 0
	for i in monsters:
		if host_dead_at.has(i):
			kills += 1
	var players_down := 0
	for p in n:
		if host.sim.fighters[p].status == FighterState.Status.KO:
			players_down += 1
	var seconds_run := float(ran) / TICKS_PER_SECOND
	var result := {
		"code": code, "players": n, "link": link, "ticks": ran, "fight_ticks": fight_ticks,
		"truncated": ran < total,
		"ms_mean": _avg_of(step_us_sum, ran) / 1000.0,
		"ms_worst": _max_of(step_us_max) / 1000.0,
		"ms_worst_machine_mean": _max_of(step_us_sum) / float(maxi(ran, 1)) / 1000.0,
		"ms_fight_mean": fight_us_sum / float(maxi(fight_updates, 1)) / 1000.0,
		"stalled_mean": _avg_of(stalled, 1),
		"stalled_worst": _max_of(stalled),
		"kills": kills, "monsters": monsters.size(), "players_down": players_down,
		"err_mean_px": err_sum / float(maxi(err_count, 1)), "err_worst_px": err_max,
		"hp_diff_mean": hp_sum / float(maxi(hp_count, 1)), "hp_diff_worst": hp_max,
		"hp_at_kill_mean": _avg_of(hp_at_kill, 1),
		"kill_lag_mean": _avg_of(kill_lag, 1), "kill_lag_worst": _max_of(kill_lag),
		"late_mean": _avg_of(late, 1), "late_worst": _max_of(late), "late_count": late.size(),
		"mismatches": mismatches,
		"err_good_px": err_good_sum / float(maxi(err_good_count, 1)), "err_bad_px": err_bad_sum / float(maxi(err_bad_count, 1)),
		"late_bad_mean": _avg_of(late_bad, 1),
		"stalled_bad": stalled[1],
		"stalled_good_mean": (_sum_of(stalled) - stalled[1]) / float(maxi(n - 1, 1)),
		"ms_bad_mean": step_us_sum[1] / float(maxi(ran, 1)) / 1000.0,
	}
	var sent: Array[int] = net.bytes_sent
	result["bytes_s_mean"] = _avg_of(sent, 1) / seconds_run
	result["bytes_s_host"] = sent[0] / seconds_run
	result["bytes_s_guest_mean"] = (_sum_of(sent) - sent[0]) / float(maxi(n - 1, 1)) / seconds_run
	if not bytes_at_fight_end.is_empty() and fight_ticks > 0:
		result["bytes_s_fight_mean"] = _avg_of(bytes_at_fight_end, 1) / (fight_ticks / float(TICKS_PER_SECOND))
	result["dropped"] = net.dropped
	if code == "party":
		var rolls := 0
		var replayed := 0
		var desync := 0
		var raises := 0
		var behind := 0
		for ps in party_sessions:
			rolls += ps.rollbacks
			replayed += ps.frames_resimulated
			desync += 1 if ps.desync_frame >= 0 else 0
			raises += ps.delay_raises
			behind = maxi(behind, ran - ps.frame)
		result["rollbacks_mean"] = rolls / float(n)
		result["replayed_mean"] = replayed / float(n)
		result["desynced_machines"] = desync
		result["delay_raises"] = raises
		result["frames_behind_worst"] = behind
		var behind_good := 0
		for k in n:
			if k != 1:
				behind_good = maxi(behind_good, ran - party_sessions[k].frame)
		result["frames_behind_good"] = behind_good
		result["frames_behind_bad"] = ran - party_sessions[1].frame
	else:
		var resent := 0
		var sent_events := 0
		var reported := 0
		var applied := 0
		var unknown := 0
		for s in owner_sessions:
			resent += s.events_resent
			sent_events += s.events_sent
			reported += s.hits_reported
			applied += s.hits_applied
			unknown += s.unknown_fighters
		result["events_sent"] = sent_events
		result["events_resent"] = resent
		result["hits_reported"] = reported
		result["hits_applied"] = applied
		result["unknown_fighters"] = unknown
	return result


# --- A whole floor (step 7a) ---

## Ticks a floor may take at most, and the ticks of nobody pressing anything at the end before the machines are compared.
const FLOOR_LIMIT_TICKS := 24000
const FLOOR_LEVEL := 4
const FLOOR_MONSTER_LEVEL := 12


func _run_floor(announce: bool, n: int, link: String, via_room := false) -> Dictionary:
	var base: Dictionary = BAD if link == "bad" else GOOD
	var lead := OwnerSession.DEFAULT_LEAD if announce else 0
	var party := OwnerFloor.party(n, FLOOR_LEVEL, FLOOR_MONSTER_LEVEL, base.delay, base.jitter, base.loss, lead, -1, OwnerFloor.SEED, 11 + n)
	if link == "hostbad":
		party.net.set_machine(0, BAD.delay, BAD.jitter, BAD.loss)
	# Step 7b: the same floor through the game's transport (OwnerRoomTransport over a pretend room: the base64 text and the
	# room's framing are counted as the wire bytes). The party cap is 4 seats today.
	var rooms: Array[OwnerFakeRoom] = []
	if via_room:
		var seat_ids: Array[int] = [-1, -1, -1, -1]
		for k in n:
			seat_ids[k] = k + 1
		for k in n:
			var r := OwnerFakeRoom.new(k + 1)
			var l: Dictionary = BAD if (link == "bad" or (link == "hostbad" and k == 0)) else GOOD
			r.delay = l.delay
			r.jitter = l.jitter
			r.loss = l.loss
			r.rng.seed = 31 * k + 5
			rooms.append(r)
		for k in n:
			for j in n:
				rooms[k].peers[j + 1] = rooms[j]
			party.sessions[k].link = OwnerRoomTransport.new(rooms[k], seat_ids)
	var host: DungeonGame = party.sessions[0].game
	var seats := host.runner.players.size()
	# (a lambda copies plain numbers: the sums live in one dictionary)
	var m := {"err_sum": 0, "err_count": 0, "err_max": 0, "hp_sum": 0, "hp_count": 0, "hp_max": 0, "cleared_at": -1}
	party.on_tick = func(pt: OwnerFloor.Party) -> void:
		for r in rooms:
			r.now = pt.tick
			r.deliver()
		if m.cleared_at < 0 and host.runner.finished:
			m.cleared_at = pt.tick
		if pt.tick < SETTLE_TICKS or pt.tick % 3 != 0:
			return
		for obs in n:
			for p in n:
				if obs != p:
					var d := pt.sessions[obs].game.sim.fighters[p].pos - pt.sessions[p].game.sim.fighters[p].pos
					var px := CombatSim.isqrt(d.x * d.x + d.y * d.y) / CombatSim.UNITS_PER_PX
					m.err_sum += px
					m.err_count += 1
					m.err_max = maxi(m.err_max, px)
		for i in range(seats, host.sim.fighters.size()):
			var hf: FighterState = host.sim.fighters[i]
			if hf.dormant or hf.status == FighterState.Status.KO:
				continue
			for s in range(1, n):
				var g: DungeonGame = pt.sessions[s].game
				if i < g.sim.fighters.size():
					var diff := absi(hf.health_milli - g.sim.fighters[i].health_milli) / 1000
					m.hp_sum += diff
					m.hp_count += 1
					m.hp_max = maxi(m.hp_max, diff)
	var began := Time.get_ticks_msec()
	var k := 0
	while k < FLOOR_LIMIT_TICKS and not OwnerFloor.done(party, 0) and (Time.get_ticks_msec() - began) / 1000 < _budget:
		OwnerFloor.play(party, 60)
		k += 60
	var played := party.tick
	var bytes_run: Array[int] = []
	for s in n:
		bytes_run.append(rooms[s].bytes_sent if via_room else party.net.bytes_sent[s])
	OwnerFloor.play(party, QUIET_SECONDS * TICKS_PER_SECOND, false)
	# Did anything diverge for good?
	var kills_off := 0
	var xp_off := 0
	var rooms_off := 0
	var fighters_off := 0
	var monsters_off := 0
	var a := host.runner
	for s in range(1, n):
		var g: DungeonGame = party.sessions[s].game
		kills_off += 1 if g.runner.kills != a.kills else 0
		xp_off += 1 if g.runner.kill_xp != a.kill_xp else 0
		fighters_off += 1 if g.sim.fighters.size() != host.sim.fighters.size() else 0
		for r in a.rooms.size():
			rooms_off += 1 if g.runner.rooms[r].cleared != a.rooms[r].cleared else 0
		for i in range(seats, mini(g.sim.fighters.size(), host.sim.fighters.size())):
			if (g.sim.fighters[i].status == FighterState.Status.KO) != (host.sim.fighters[i].status == FighterState.Status.KO):
				monsters_off += 1
	var announced: Array[int] = []
	var swings: Array[int] = []
	var late_starts := 0
	var news: Array[int] = []
	var rtx := 0
	var sent_events := 0
	var worlds := 0
	var world_bytes := 0
	for s in range(1, n):
		var r := party.sessions[s].hit_lateness(party.sessions[0])
		announced.append_array(r.announced)
		swings.append_array(r.swings)
		late_starts += party.sessions[s].late_starts
		news.append_array(party.sessions[s].start_lateness)
	for s in n:
		rtx += party.sessions[s].events_resent
		sent_events += party.sessions[s].events_sent
	worlds = party.sessions[0].world_sent
	world_bytes = party.sessions[0].world_bytes
	announced.sort()
	var seconds := float(played) / TICKS_PER_SECOND
	var guest_bytes := 0
	for s in range(1, n):
		guest_bytes += bytes_run[s]
	var ms_sum := 0
	var ms_worst_machine := 0.0
	var ms_worst := 0.0
	for s in n:
		var mean := party.us_sum[s] / float(maxi(party.us_n[s], 1)) / 1000.0
		ms_worst_machine = maxf(ms_worst_machine, mean)
		ms_worst = maxf(ms_worst, party.us_max[s] / 1000.0)
		ms_sum += party.us_sum[s]
	var boss := -1
	for i in range(seats, host.sim.fighters.size()):
		if BossRules.is_boss(host.sim.fighters[i]):
			boss = i
	var boss_down := boss >= 0 and host.sim.fighters[boss].status == FighterState.Status.KO
	var down := 0
	for p in seats:
		if host.sim.fighters[p].status == FighterState.Status.KO:
			down += 1
	var result := {
		"code": "room" if via_room else ("floor" if announce else "floor0"), "players": n, "link": link, "ticks": played,
		"truncated": not host.runner.finished and not host.runner.failed,
		"finished": host.runner.finished, "cleared_at": m.cleared_at, "boss_down": boss_down, "players_down": down,
		"kills": host.runner.kills, "fighters": host.sim.fighters.size(), "reinforcements": host.runner._reinforcements.size(),
		"ms_mean": ms_sum / float(maxi(party.us_n[0] * n, 1)) / 1000.0, "ms_worst_machine_mean": ms_worst_machine, "ms_worst": ms_worst,
		"ms_host": party.us_sum[0] / float(maxi(party.us_n[0], 1)) / 1000.0,
		"stalled": 0,
		"bytes_s_host": bytes_run[0] / seconds, "bytes_s_guest": guest_bytes / float(maxi(n - 1, 1)) / seconds,
		"err_mean_px": m.err_sum / float(maxi(m.err_count, 1)), "err_worst_px": m.err_max,
		"hp_diff_mean": m.hp_sum / float(maxi(m.hp_count, 1)), "hp_diff_worst": m.hp_max,
		"news_late_mean": _avg_of(news, 1),
		"announced_n": announced.size(), "announced_mean": _avg_of(announced, 1),
		"announced_median": announced[announced.size() / 2] if announced.size() > 0 else 0,
		"announced_min": announced[0] if announced.size() > 0 else 0, "announced_max": announced[-1] if announced.size() > 0 else 0,
		"swings_mean": _avg_of(swings, 1), "late_starts": late_starts,
		"hits_applied": party.sessions[0].hits_applied, "hits_dead": party.sessions[0].hits_dropped_dead,
		"events_resent": rtx, "events_sent": sent_events, "world_sent": worlds, "world_bytes": world_bytes,
		"kills_off": kills_off, "xp_off": xp_off, "rooms_off": rooms_off, "fighters_off": fighters_off, "monsters_off": monsters_off,
		"dropped": party.net.dropped + rooms.reduce(func(a, r): return a + r.lost, 0), "took_over": party.sessions[1].took_over,
	}
	return result


func _write_floor_section(paths: PackedStringArray, into: String) -> void:
	var rows := {}
	for path in paths:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line != "":
				var r: Dictionary = JSON.parse_string(line)
				rows[r.cell] = r
	var text := "\n## Step 7a: a whole Crypt floor with its boss (OwnerSession)\n\n"
	text += "Generated by `tools/owner_net_probe.gd --cells=floor:...`. The Crypt's boss floor (dungeon level %d, the Hexmaster, monsters level %d, " % [FLOOR_LEVEL, FLOOR_MONSTER_LEVEL]
	text += "8 rooms, spikes, the boss's soldiers and ward), played room by room by bots with auto combat until the host's floor is cleared, then %d s of quiet and the machines are compared. " % QUIET_SECONDS
	text += "Links one way: good 30 ms; bad 150 ms +-30 ms jitter, 10%% loss; host bad: the host's links both ways bad, every other link good. Announce ahead (owner_lead_ticks %d) is on unless the cell says otherwise. " % OwnerSession.DEFAULT_LEAD
	text += "PartySession is not measured on a whole floor (its bots and rooms are the room table's).\n\n"
	var cols := ["cell", "floor cleared at (s), boss down, players down", "ms/tick mean (worst machine's mean / worst tick)", "stalled ticks", "bytes/s: host / guest", "remote position error px (mean/worst)",
		"monster Health off on a guest, HP (mean/worst)", "announced monster hit begins late on a guest, ticks (mean / median / min..max)", "monster attack start news late, ticks (mean)", "kills, fighters", "diverged after 2 s (kills, XP, rooms, fighters, monsters)"]
	text += "| " + " | ".join(cols) + " |\n|" + "---|".repeat(cols.size()) + "\n"
	var order: Array[String] = []
	for n in [4, 8]:
		for link in ["good", "bad", "hostbad"]:
			order.append("floor:%d:%s" % [n, link])
	order.append("floor0:4:bad")
	order.append("floor0:8:bad")
	for link in ["good", "bad", "hostbad"]:
		order.append("room:4:%s" % link)
	for key in order:
		var parts := key.split(":")
		var label := "%d players, %s%s" % [int(parts[1]), {"good": "good link", "bad": "bad link", "hostbad": "bad host link"}[parts[2]], ", no announce ahead" if parts[0] == "floor0" else (", through the room transport (step 7b)" if parts[0] == "room" else "")]
		if not rows.has(key):
			text += "| %s | not measured |||||||||| \n" % label
			continue
		var r: Dictionary = rows[key]
		var cut := " (cut short at tick %d)" % r.ticks if r.truncated else ""
		text += "| %s%s | %s, %s, %d | %.2f (%.2f / %.1f) | %d | %.0f / %.0f | %.1f / %d | %.0f / %d | %.1f / %d / %d..%d (n %d) | %.1f | %d, %d | %d, %d, %d, %d, %d |\n" % [
			label, cut, ("%.0f" % (r.cleared_at / 60.0)) if r.cleared_at >= 0 else "never", "yes" if r.boss_down else "no", r.players_down,
			r.ms_mean, r.ms_worst_machine_mean, r.ms_worst, r.stalled, r.bytes_s_host, r.bytes_s_guest, r.err_mean_px, r.err_worst_px,
			r.hp_diff_mean, r.hp_diff_worst, r.announced_mean, r.announced_median, r.announced_min, r.announced_max, r.announced_n, r.news_late_mean,
			r.kills, r.fighters, r.kills_off, r.xp_off, r.rooms_off, r.fighters_off, r.monsters_off]
	text += "\n"
	var old := ""
	var rf := FileAccess.open(into, FileAccess.READ)
	if rf != null:
		old = rf.get_as_text()
		rf.close()
	var at := old.find("\n## Step 7a: a whole Crypt floor")
	if at >= 0:
		old = old.substr(0, at)
	var out := FileAccess.open(into, FileAccess.WRITE)
	out.store_string(old.rstrip("\n") + "\n" + text)
	out.close()
	print("wrote ", into)


func _sum_of(values: Array) -> int:
	var t := 0
	for v in values:
		t += v
	return t


func _avg_of(values: Array, divisor: int) -> float:
	if values.is_empty():
		return 0.0
	return _sum_of(values) / float(values.size() * divisor)


func _max_of(values: Array) -> int:
	var m := 0
	for v in values:
		m = maxi(m, v)
	return m


# --- The table ---

func _write_table(paths: PackedStringArray, out_path: String) -> void:
	var rows := {}
	for path in paths:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line != "":
				var r: Dictionary = JSON.parse_string(line)
				rows[r.cell] = r
	var text := "# Netcode probe: PartySession (rollback) and OwnerSession (the owner decides)\n\n"
	text += "Generated by `tools/owner_net_probe.gd`. One Crypt room (dungeon level %d, monsters level %d), bots with auto " % [OwnerScenario.DUNGEON_LEVEL, OwnerScenario.MONSTER_LEVEL]
	text += "combat for %d s plus %d s of quiet, then the machines are compared. Links one way: good 30 ms; bad 150 ms +-30 ms jitter, 10%% loss; " % [_seconds, QUIET_SECONDS]
	text += "mixed: good, except machine 1 on the bad link both ways.\n\n"
	var cols := ["cell", "ms/tick mean (fight)", "ms/tick worst", "stalled ticks (mean/worst machine)", "rollbacks, ticks replayed (per machine)", "bytes/s per player (host / guest)", "remote position error px (mean/worst)",
		"monster attack start late, ticks (mean/worst)", "monster Health off on a guest, HP (mean / worst / shown at the host's kill)", "kill: guest shows it dead after, ticks (mean/worst)", "monsters killed, room cleared at", "left alive/dead differently after 2 s"]
	text += "| " + " | ".join(cols) + " |\n|" + "---|".repeat(cols.size()) + "\n"
	for n in [4, 8]:
		for link in ["good", "bad", "mixed"]:
			for code in ["party", "owner"]:
				var key := "%s:%d:%s" % [code, n, link]
				var label := "%s, %d players, %s link" % ["PartySession" if code == "party" else "OwnerSession", n, link]
				if not rows.has(key):
					text += "| %s | not measured |||||||||| \n" % label
					continue
				text += _row(label, rows[key])
	text += "\nOne bad player among good ones (machine 1 on the bad link both ways; the good machines are the others):\n\n"
	text += "| cell | stalled ticks, good machines (mean) / the bad one | frames behind real time, good (worst) / the bad one | ms/tick, the bad machine | position error px, good pairs / pairs with the bad one | monster attack start late, the bad machine (ticks) |\n|---|---|---|---|---|---|\n"
	for n in [4, 8]:
		for code in ["party", "owner"]:
			var key := "%s:%d:mixed" % [code, n]
			var label := "%s, %d players" % ["PartySession" if code == "party" else "OwnerSession", n]
			if not rows.has(key):
				text += "| %s | not measured ||||\n" % label
				continue
			var r: Dictionary = rows[key]
			var behind := "%d / %d" % [r.frames_behind_good, r.frames_behind_bad] if r.code == "party" else "none (never waits)"
			text += "| %s | %.1f / %d | %s | %.2f | %.1f / %.1f | %.1f |\n" % [label, r.stalled_good_mean, r.stalled_bad, behind, r.ms_bad_mean,
				r.err_good_px, r.err_bad_px, r.late_bad_mean]
	text += "\n"
	var out := FileAccess.open(out_path, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	print("wrote ", out_path)


func _row(label: String, r: Dictionary) -> String:
	var rolls := "none (no rewinds)"
	if r.code == "party":
		rolls = "%.1f, %.0f" % [r.rollbacks_mean, r.replayed_mean]
	var cut := " (cut short at tick %d)" % r.ticks if r.truncated else ""
	var cleared := "%d of %d, " % [r.kills, r.monsters] + ("never" if r.fight_ticks < 0 else "tick %d" % r.fight_ticks)
	var bytes := "%.0f / %.0f" % [r.bytes_s_host, r.bytes_s_guest_mean]
	return "| %s%s | %.2f (%.2f) | %.1f | %.0f / %d | %s | %s | %.1f / %d | %.1f / %d | %.0f / %d / %.0f | %.1f / %s | %s | %d |\n" % [
		label, cut, r.ms_mean, r.ms_fight_mean, r.ms_worst, r.stalled_mean, r.stalled_worst, rolls, bytes,
		r.err_mean_px, r.err_worst_px, r.late_mean, r.late_worst, r.hp_diff_mean, r.hp_diff_worst, r.hp_at_kill_mean,
		r.kill_lag_mean, ("%d" % r.kill_lag_worst) if r.kill_lag_worst < 9999 else "never",
		cleared, r.mismatches]
