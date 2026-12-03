class_name OwnerModes
extends RefCounted
## Survivors and Open World parties played by bots over OwnerSession and a fake link (step 8a of the party netcode;
## tests/test_owner_survivors.gd, tests/test_owner_outing.gd and tools/owner_net_probe.gd use it, the game does not).
## The same shape as OwnerFloor: `party()` builds the machines, `play()` steps them, the bots press what a player would.

const RUN_CONFIG: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const REGION: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
## The most a bot's walk to the nearest monster looks for (pixels).
const SEED := 11
## The party's characters and the world's monster level.
const PLAYER_LEVEL := 6
const KINDS: Array[StringName] = [&"barbarian", &"ranger", &"cleric", &"wizard", &"assassin", &"monk", &"crusader", &"druid"]


## A party on a fake link: the machines, their sessions, the net, the tick.
class Party:
	var net: OwnerFakeNet
	var sessions: Array[OwnerSession] = []
	var games: Array = []
	var gone: Array[bool] = []
	var sheets: Array = []
	var n := 0
	var tick := 0
	var kind := &"survivors"
	var us_sum: Array[int] = []
	var us_max: Array[int] = []
	var us_n: Array[int] = []
	var on_tick: Callable


static func sheet(k: int) -> CharacterSheet:
	return SurvivorCards.sample_character(KINDS[k % KINDS.size()], PLAYER_LEVEL)


## A run short enough for a test: one act of `ticks` ticks (its boss is the last, and the win), `alive` monsters at once
## (0: the config's).
static func short_config(ticks := 900, alive := 0) -> SurvivorConfig:
	var c: SurvivorConfig = RUN_CONFIG.duplicate()
	c.run_ticks = ticks
	var acts: Array[StringName] = [&"crypt"]
	c.acts = acts
	# (the act's boss is the last, and the bots must be able to bring it down)
	var health: Dictionary = c.health_percent.duplicate()
	health[&"boss"] = 6
	c.health_percent = health
	if alive > 0:
		c.alive_start = alive
		c.alive_end = alive
		c.party_alive_percent = 0
	return c


## A Survivors party of `players` machines (the first `present` in the run, the rest come late) on a link of `delay`
## ticks one way, `jitter` and `loss` percent.
static func survivors(players: int, config: SurvivorConfig, delay: int, jitter: int, loss: int, present := -1,
		seed := SEED, net_seed := 1) -> Party:
	var p := Party.new()
	p.kind = &"survivors"
	p.n = players
	p.net = OwnerFakeNet.new(players, net_seed, delay, jitter, loss)
	var here := players if present < 0 else present
	var all: Array = []
	var members: Array = []
	for k in players:
		all.append(sheet(k))
	for k in here:
		members.append(k)
	p.sheets = all
	for s in players:
		var late := s >= here
		var g := SurvivorGame.new([] if late else all.slice(0, here), seed, s, config)
		g.sim.owner_net = true
		g.sim.owner_lead_ticks = OwnerSession.DEFAULT_LEAD
		g.sim.owner_far_px = OnlineSurvivors.FAR_PX
		g.run.log_party = true
		g.sim.scripted_monsters = s != 0
		var sess := OwnerSession.new(g, s, SurvivorGame.SEATS, p.net.endpoint(s), members, late, 0)
		sess.roster = func(slot: int) -> CharacterSheet: return all[slot]
		sess.snapshot_budget = OnlineSurvivors.SNAPSHOT_BUDGET
		sess.relevance_px = OnlineSurvivors.RELEVANCE_PX
		sess.world_every = OnlineSurvivors.WORLD_EVERY
		sess.full_every = OnlineSurvivors.FULL_EVERY
		_add(p, sess, g, late)
	return p


## An Open World party in region `region` at its camp `camp` (everybody stands south of its heart).
static func outing(players: int, region: WorldRegion, camp: int, delay: int, jitter: int, loss: int, present := -1,
		seed := 11, net_seed := 1) -> Party:
	var p := Party.new()
	p.kind = &"outing"
	p.n = players
	p.net = OwnerFakeNet.new(players, net_seed, delay, jitter, loss)
	var here := players if present < 0 else present
	var all: Array = []
	var members: Array = []
	for k in players:
		all.append(sheet(k))
	for k in here:
		members.append(k)
	var stats: Array = all.map(func(sh): return WorldGame.stats_of(sh))
	p.sheets = all
	for s in players:
		var late := s >= here
		var run := WorldRun.new(region, seed, maxi(5, region.levels.x))
		var g := WorldGame.new(run, [] if late else all.slice(0, here), players if late else 0, s)
		g.sim.owner_net = true
		g.sim.owner_lead_ticks = OwnerSession.DEFAULT_LEAD
		g.sim.scripted_monsters = s != 0
		if not late:
			var at: Vector2i = g.map.camps[camp].center
			for k in here:
				g.sim.fighters[k].pos = (at + Vector2i(60 * k, 380)) * CombatSim.UNITS_PER_PX
		var sess := OwnerSession.new(g, s, WorldGame.SEATS, p.net.endpoint(s), members, late, 0)
		sess.roster = func(slot: int) -> FighterStats: return stats[slot] if slot < stats.size() else null
		sess.world_every = OnlineOuting.WORLD_EVERY
		_add(p, sess, g, late)
	return p


static func _add(p: Party, sess: OwnerSession, g, late: bool) -> void:
	p.sessions.append(sess)
	p.games.append(g)
	p.gone.append(late)
	p.us_sum.append(0)
	p.us_max.append(0)
	p.us_n.append(0)


## Plays `ticks` ticks; `bots` false: nobody presses anything. Machines in `gone` are not played.
static func play(p: Party, ticks: int, bots := true) -> void:
	for k in ticks:
		p.net.now = p.tick
		for s in p.n:
			if p.gone[s] or p.sessions[s].left:
				continue
			var sess := p.sessions[s]
			var input := SimInput.new()
			if bots and not sess.joining:
				input = bot(p.games[s], s)
			var t0 := Time.get_ticks_usec()
			sess.update(input)
			var dt := Time.get_ticks_usec() - t0
			p.us_sum[s] += dt
			p.us_n[s] += 1
			p.us_max[s] = maxi(p.us_max[s], dt)
		p.tick += 1
		if p.on_tick.is_valid():
			p.on_tick.call(p)


static func arrive(p: Party, s: int) -> void:
	p.gone[s] = false


## What a bot of seat `s` presses: auto combat on, walk at the nearest monster that is awake (else the nearest asleep
## one in sight), a dodge now and then; a hand of cards: the first.
static func bot(g, s: int) -> SimInput:
	var input := SimInput.new()
	input.auto_flags = AutoFlags.ALL
	var sim: CombatSim = g.sim
	var own: int = g.runner.players[s]
	var me := sim.fighters[own]
	var seats: int = g.runner.players.size()
	var best := -1
	var best_gap := 0
	for i in range(seats, sim.fighters.size()):
		var m := sim.fighters[i]
		if m.status == FighterState.Status.KO or (m.dormant and best >= 0):
			continue
		var gap := sim.gap_px(me, m)
		if m.pos.x > 60000 * 100:
			continue
		if best == -1 or gap < best_gap:
			best = i
			best_gap = gap
	if g is SurvivorGame and g.runner.last_boss > 0 and g.runner.last_boss < sim.fighters.size():
		# (the run is won by the last boss: once it is out the bots go for it)
		if sim.fighters[g.runner.last_boss].status != FighterState.Status.KO:
			best = g.runner.last_boss
			best_gap = sim.gap_px(me, sim.fighters[best])
	if best >= 0 and best_gap > 24:
		var d := sim.fighters[best].pos - me.pos
		input.move_dir = Facing.from_offset(d.x, d.y)
	if g is SurvivorGame and not g.hands[s].is_empty():
		input.pick = 1
	var h: int = ((sim.tick + s * 31) * 2654435761 + s * 40503 + 17) & 0x7fffffff
	input.dodge = h % 97 == 5
	return input


## Whether the run is over on machine `s`.
static func done(p: Party, s: int) -> bool:
	if p.kind == &"survivors":
		return p.games[s].run.won or p.games[s].run.fell
	return p.games[s].runner.camps[0].state == WorldRunner.Camp.CLEARED or p.games[s].runner.failed


## Monsters of the horde or the yard that are not defeated on machine `s`'s game.
static func monsters_alive(g) -> int:
	var n := 0
	for i in range(g.runner.players.size(), g.sim.fighters.size()):
		var f: FighterState = g.sim.fighters[i]
		if f.status != FighterState.Status.KO and f.pos.x < 60000 * CombatSim.UNITS_PER_PX:
			n += 1
	return n
