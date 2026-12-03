class_name OwnerFloor
extends RefCounted
## A whole dungeon floor played by a party of bots over OwnerSession and a fake link (step 7a of the party netcode;
## tests/test_owner_descent.gd and tools/owner_net_probe.gd use it, the game does not). Each bot walks the floor room
## by room (a walk over the map's floor tiles), fights what it meets with auto combat, and goes on to the next room
## that is not cleared; the boss room comes last.

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const SEED := 7
## Closer than this (pixels) a bot walks straight at the nearest awake monster; further it follows the floor.
const CHASE_PX := 260


## One machine's walk over the floor: how far each tile is from a room's centre.
class Navigator:
	var map: DungeonMap
	var fields := {}

	func _init(m: DungeonMap) -> void:
		map = m

	func field_of(room: int) -> PackedInt32Array:
		if fields.has(room):
			return fields[room]
		var w := map.size.x
		var dist := PackedInt32Array()
		dist.resize(w * map.size.y)
		dist.fill(-1)
		var start: Vector2i = map.rooms[room].rect.get_center()
		var queue: Array[Vector2i] = [start]
		dist[start.y * w + start.x] = 0
		var head := 0
		while head < queue.size():
			var t := queue[head]
			head += 1
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = t + d
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= map.size.y or not map.is_floor(n) or dist[n.y * w + n.x] >= 0:
					continue
				dist[n.y * w + n.x] = dist[t.y * w + t.x] + 1
				queue.append(n)
		fields[room] = dist
		return dist

	## The way from tile `t` toward the room's centre: the neighbour tile with the smallest distance.
	func step_toward(t: Vector2i, room: int) -> Vector2i:
		var dist := field_of(room)
		var w := map.size.x
		var best := t
		var best_d: int = dist[t.y * w + t.x] if t.x >= 0 and t.y >= 0 and t.x < w and t.y < map.size.y else -1
		if best_d < 0:
			return t
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = t + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= map.size.y:
				continue
			var dn: int = dist[n.y * w + n.x]
			if dn >= 0 and dn < best_d:
				best_d = dn
				best = n
		return best

	func distance(t: Vector2i, room: int) -> int:
		var dist := field_of(room)
		var w := map.size.x
		if t.x < 0 or t.y < 0 or t.x >= w or t.y >= map.size.y:
			return -1
		return dist[t.y * w + t.x]


## A party on a fake link: the machines, their sessions, the net, the tick.
class Party:
	var net: OwnerFakeNet
	var sessions: Array[OwnerSession] = []
	var navs: Array[Navigator] = []
	var gone: Array[bool] = []
	var n := 0
	var tick := 0
	## Wall microseconds each machine spent in `update`, summed and the worst.
	var us_sum: Array[int] = []
	var us_max: Array[int] = []
	var us_n: Array[int] = []
	## Called after every tick with the party (a test or the probe watches the machines' events here).
	var on_tick: Callable


static func run(players: int, level: int, monsters_level: int, seed := SEED, theme: DungeonTheme = THEME) -> DungeonRun:
	var party: Array[Dictionary] = []
	for k in players:
		party.append({"name": "P%d" % k, "level": monsters_level})
	var r := DungeonRun.new(theme, level, seed, party, monsters_level)
	r.seats = DungeonRun.MAX_PARTY if players <= DungeonRun.MAX_PARTY else 0
	return r


## `players` machines (the first `present` of them in the game at the start: the rest come late, in a game with a seat
## for each), on a link of `delay` ticks one way, `jitter` and `loss` percent. `lead`: CombatSim.owner_lead_ticks.
static func party(players: int, level: int, monsters_level: int, delay: int, jitter: int, loss: int, lead := 0,
		present := -1, seed := SEED, net_seed := 1, theme: DungeonTheme = THEME) -> Party:
	var p := Party.new()
	p.n = players
	p.net = OwnerFakeNet.new(players, net_seed, delay, jitter, loss)
	var seat_mode := present >= 0
	var here := players if present < 0 else present
	var all := OwnerScenario.presets(players)
	var initial: Array[FighterStats] = []
	var members: Array = []
	for k in here:
		initial.append(all[k])
		members.append(k)
	var r := run(players, level, monsters_level, seed, theme)
	for s in players:
		var late := s >= here
		var g := OwnerSession.make_game(r, initial, s, seat_mode, lead)
		var sess := OwnerSession.new(g, s, DungeonRun.MAX_PARTY if seat_mode else players, p.net.endpoint(s), members, late, 0)
		sess.roster = func(slot: int) -> FighterStats: return all[slot]
		p.sessions.append(sess)
		p.navs.append(Navigator.new(g.map))
		p.gone.append(late)
		p.us_sum.append(0)
		p.us_max.append(0)
		p.us_n.append(0)
	return p


## Plays `ticks` ticks; `bots` false: nobody presses anything. Machines in `gone` are not played.
static func play(p: Party, ticks: int, bots := true) -> void:
	for k in ticks:
		p.net.now = p.tick
		for s in p.n:
			if p.gone[s] or p.sessions[s].left:
				continue
			var sess := p.sessions[s]
			var input := bot(sess.game, s, p.n, p.navs[s]) if bots and not sess.joining else SimInput.new()
			var t0 := Time.get_ticks_usec()
			sess.update(input)
			var dt := Time.get_ticks_usec() - t0
			p.us_sum[s] += dt
			p.us_n[s] += 1
			p.us_max[s] = maxi(p.us_max[s], dt)
		p.tick += 1
		if p.on_tick.is_valid():
			p.on_tick.call(p)


## A late machine starts playing (it asks the host for the game).
static func arrive(p: Party, s: int) -> void:
	p.gone[s] = false


## What a bot of seat `s` presses: auto combat on; at a monster that is awake and close it walks straight at it;
## else it follows the floor to the nearest room not cleared (the boss room last); a dodge now and then.
static func bot(g: DungeonGame, s: int, players: int, nav: Navigator) -> SimInput:
	var input := SimInput.new()
	input.auto_flags = AutoFlags.ALL
	var sim := g.sim
	var own: int = g.runner.players[s]
	var me := sim.fighters[own]
	# (a test bot never runs dry: the net tests are about the machines agreeing, not about how Mana paces a fight)
	me.mana_milli = me.max_mana() * 1000
	var seated := g.runner.seated.size()
	var best := -1
	var best_gap := 0
	for i in range(seated, sim.fighters.size()):
		var m := sim.fighters[i]
		# A pile of bones (the Graveyard's dead) is a target too: any hit breaks it for good.
		if (m.status == FighterState.Status.KO and not m.is_bones()) or m.dormant:
			continue
		var gap := sim.gap_px(me, m)
		if best == -1 or gap < best_gap:
			best = i
			best_gap = gap
	var mine := g.map.room_at(g.runner._tile_of(me))
	if best < 0 and mine >= 0:
		# Nothing awake: a sleeper of this room that is left (a wounded pack, a monster that did not come).
		for i in range(seated, sim.fighters.size()):
			var m := sim.fighters[i]
			if m.status != FighterState.Status.KO and g.map.room_at(g.runner._tile_of(m)) == mine:
				var gap := sim.gap_px(me, m)
				if best == -1 or gap < best_gap:
					best = i
					best_gap = gap
	var chase := best >= 0 and best_gap > 24 and (best_gap <= 100 or (mine >= 0
		and g.map.room_at(g.runner._tile_of(sim.fighters[best])) == mine))
	if best >= 0 and best_gap <= 24:
		# Auto combat never swings at a pile of bones (it only looks at the standing): the bot presses the blow itself.
		if sim.fighters[best].is_bones():
			var toward := sim.fighters[best].pos - me.pos
			input.move_dir = Facing.from_offset(toward.x, toward.y)
			input.normal = true
			# (with the Combo automated a press of one's own is not read: the bot takes this one blow by hand)
			input.auto_flags = AutoFlags.ALL & ~AutoFlags.COMBO
	elif chase:
		var d := sim.fighters[best].pos - me.pos
		input.move_dir = Facing.from_offset(d.x, d.y)
	else:
		var goal := _next_room(g, nav, me)
		if goal >= 0:
			var here := g.runner._tile_of(me)
			var to := nav.step_toward(here, goal)
			if to != here:
				var px := g.map.tile_to_px(to) * CombatSim.UNITS_PER_PX - me.pos
				# Sticks to the middle of the way: a corner of a doorway would hold a bot that slides along it.
				input.move_dir = Facing.from_offset(signi(px.x) * 10 if absi(px.x) > 400 else 0,
					signi(px.y) * 10 if absi(px.y) > 400 else 0)
	var h: int = ((sim.tick + s * 31) * 2654435761 + s * 40503 + 17) & 0x7fffffff
	input.dodge = h % 97 == 5
	return input


## The nearest room (by the walk) that is not cleared: the boss room only when no other is left; -1 when the floor
## is done.
static func _next_room(g: DungeonGame, nav: Navigator, me: FighterState) -> int:
	var here := g.runner._tile_of(me)
	var best := -1
	var best_d := 0
	for r in g.runner.rooms.size():
		if g.runner.rooms[r].cleared or r == g.map.start_room and not g.runner.rooms[r].monsters.size() > 0:
			continue
		var d := nav.distance(here, r)
		if d < 0:
			continue
		if r == g.map.boss_room:
			d += 100000
		if best == -1 or d < best_d:
			best = r
			best_d = d
	return best


## Whether the run is over on machine `s` (cleared, or every player down).
static func done(p: Party, s: int) -> bool:
	return p.sessions[s].game.runner.finished or p.sessions[s].game.runner.failed


## Monsters not defeated on machine `s`'s game (asleep ones too).
static func monsters_alive(g: DungeonGame) -> int:
	var n := 0
	for i in range(g.runner.players.size(), g.sim.fighters.size()):
		if g.sim.fighters[i].status != FighterState.Status.KO:
			n += 1
	return n
