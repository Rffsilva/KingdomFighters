extends SceneTree
## Netcode probe rows for Survivors and the Open World on OwnerSession (step 8a): bots on a fake link, one row a cell.
##   godot --headless --path . --script res://tools/owner_modes_probe.gd -- --cells=surv:4:bad,horde:4:hostbad,outing:4:bad
## cell = mode:players:link. Mode `surv` (the shortest full Survivors run, 900 ticks of one act), `horde` (a hundred and
## twenty monsters at once, 20 s measured after a warm-up), `outing` (the Scrapmoor's first camp). Link `good` (30 ms
## one way), `bad` (150 ms one way, +-30 ms, 10% loss), `hostbad` (the host's own links bad, the others good). Players up
## to 8 (the real cap is 4, a siege's 3: the games have that many seats, so more prints "cannot"). Mode `siege` is the
## shortest full siege (one wave of four grunts and the warlord's band, a full army). `--json=path` appends the rows; the
## table goes to stdout.

const GOOD := {"delay": 2, "jitter": 0, "loss": 0}
const BAD := {"delay": 9, "jitter": 2, "loss": 10}
const SCRAPMOOR: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const MEASURE_TICKS := 1200


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	var rows: Array[String] = []
	for c in str(args.get("cells", "surv:4:bad")).split(","):
		var f := c.split(":")
		var row := _cell(f[0], int(f[1]), f[2])
		print(row)
		rows.append(row)
	if args.has("json"):
		var file := FileAccess.open(str(args.json), FileAccess.READ_WRITE if FileAccess.file_exists(str(args.json)) else FileAccess.WRITE)
		file.seek_end()
		for r in rows:
			file.store_line(r)
	quit(0)


func _party(mode: String, n: int, link: String) -> OwnerModes.Party:
	var l: Dictionary = GOOD if link == "good" or link == "hostbad" else BAD
	var p: OwnerModes.Party
	match mode:
		"surv":
			p = OwnerModes.survivors(n, OwnerModes.short_config(900), l.delay, l.jitter, l.loss)
		"horde":
			p = OwnerModes.survivors(n, OwnerModes.short_config(6000, 120), l.delay, l.jitter, l.loss)
		"siege":
			p = OwnerModes.siege(n, OwnerModes.short_siege(), l.delay, l.jitter, l.loss)
		_:
			p = OwnerModes.outing(n, SCRAPMOOR, 0, l.delay, l.jitter, l.loss)
	if link == "hostbad":
		p.net.set_machine(0, BAD.delay, BAD.jitter, BAD.loss)
	return p


func _cell(mode: String, n: int, link: String) -> String:
	var label := "%s, %d players, %s link" % [{"surv": "Survivors, shortest run", "horde": "Survivors, 120-monster horde", "outing": "Open World, first camp", "siege": "Siege, shortest full run"}[mode], n, link]
	if n > (3 if mode == "siege" else 4):
		return "| %s | cannot: the games have %d seats (the party caps stay as they are) |||||||" % [label, 3 if mode == "siege" else 4]
	var p := _party(mode, n, link)
	var warm := 900 if mode == "horde" else 0
	var ticks := MEASURE_TICKS if mode == "horde" else (4000 if mode != "outing" else 5000)
	if mode == "siege":
		ticks = 9000
	if warm > 0:
		OwnerModes.play(p, warm)
		for s in n:
			p.us_sum[s] = 0
			p.us_n[s] = 0
			p.us_max[s] = 0
			p.net.bytes_sent[s] = 0
	var err_sum := 0.0
	var err_max := 0.0
	var err_n := 0
	var played := 0
	while played < ticks and not (mode != "horde" and OwnerModes.done(p, 0)):
		OwnerModes.play(p, 30)
		played += 30
		# How far the others' pictures of each fighter are from where its own machine has it.
		for owner in n:
			for viewer in n:
				if viewer == owner:
					continue
				var d: Vector2i = (p.games[viewer].sim.fighters[owner].pos - p.games[owner].sim.fighters[owner].pos) / CombatSim.UNITS_PER_PX
				var e := float(d.length())
				err_sum += e
				err_max = maxf(err_max, e)
				err_n += 1
	if mode != "horde":
		OwnerModes.play(p, 300)
		played += 300
	var seconds := float(played) / 60.0
	var guest_us := 0
	var guest_n := 0
	var guest_worst := 0
	var guest_bytes := 0
	for s in range(1, n):
		guest_us += p.us_sum[s]
		guest_n += p.us_n[s]
		guest_worst = maxi(guest_worst, p.us_max[s])
		guest_bytes += p.net.bytes_sent[s]
	var host_ms := float(p.us_sum[0]) / maxi(p.us_n[0], 1) / 1000.0
	var guest_ms := float(guest_us) / maxi(guest_n, 1) / 1000.0
	var same := "-"
	var detail := ""
	if mode == "siege":
		var h: BattleRunner = p.games[0].runner
		same = "yes" if range(n).all(func(s): return p.games[s].runner.result().get("won") == h.result().get("won") and p.games[s].runner.result().get("lost") == h.result().get("lost") and p.games[s].runner.result().get("kills") == h.result().get("kills")) else "NO"
		detail = "%s at tick %d, %d kills, lost %s" % ["won" if h.won else ("lost" if h.lost else "going"), h.tick, h.kills, h.result().get("lost")]
	elif mode == "outing":
		var h: WorldRunner = p.games[0].runner
		same = "yes" if range(n).all(func(s): return p.games[s].runner.kills == h.kills and p.games[s].runner.xp == h.xp and (p.games[s].runner.camps[0].state == h.camps[0].state)) else "NO"
		detail = "camp %s, %d kills" % ["cleared" if h.camps[0].state == WorldRunner.Camp.CLEARED else "open", h.kills]
	else:
		var h = p.games[0].run
		same = "yes" if range(n).all(func(s): return p.games[s].run.kills == h.kills and p.games[s].run.xp == h.xp and p.games[s].run.won == h.won) else ("-" if mode == "horde" else "NO")
		detail = "%s, %d kills, %d alive" % ["won" if h.won else "going", h.kills, OwnerModes.monsters_alive(p.games[0])]
	return "| %s | %.2f / %.1f | %.2f / %.1f | %.1f / %.1f | 0 | %.0f / %.0f | %s: %s |" % [label, host_ms, p.us_max[0] / 1000.0,
		guest_ms, guest_worst / 1000.0, p.net.bytes_sent[0] / seconds / 1024.0, guest_bytes / maxi(n - 1, 1) / seconds / 1024.0,
		err_sum / maxi(err_n, 1), err_max, same, detail]
