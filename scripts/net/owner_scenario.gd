class_name OwnerScenario
extends RefCounted
## The fight the party netcode probe and its test play: a party of N standing in the first Crypt room that has
## monsters, each player a bot that walks to the nearest monster and lets auto combat swing and cast. Nothing here is
## used by the game.

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const DUNGEON_LEVEL := 4
const PLAYER_LEVEL := 6
const SEED := 7
## The monsters' level: high enough that the room is a fight of tens of seconds, not five.
const MONSTER_LEVEL := 30


static func run(players: int, seed := SEED) -> DungeonRun:
	var party: Array[Dictionary] = []
	for k in players:
		party.append({"name": "P%d" % k, "level": PLAYER_LEVEL})
	return DungeonRun.new(THEME, DUNGEON_LEVEL, seed, party, MONSTER_LEVEL)


static func presets(players: int) -> Array[FighterStats]:
	var out: Array[FighterStats] = []
	for k in players:
		out.append(CATALOG.presets[k % CATALOG.presets.size()].duplicate())
	return out


## Stands the party in the room with the most monsters (the same spots on every machine); returns the room.
static func enter_room(g: DungeonGame, players: int) -> int:
	var room := -1
	var most := 0
	for r in g.runner.rooms.size():
		var count: int = g.runner.rooms[r].monsters.size()
		if count > most:
			most = count
			room = r
	var at := g.map.tile_to_px(g.map.rooms[room].rect.get_center())
	for k in players:
		g.sim.fighters[k].pos = (at + Vector2i((k % 4) * 40, (k / 4) * 40)) * CombatSim.UNITS_PER_PX
	return room


## What a bot of fighter `own` presses: auto combat on, walk toward the nearest monster it can see awake, a dodge
## now and then (from the tick and the fighter, so the same run always does the same).
static func bot(g: DungeonGame, own: int, players: int, tick: int) -> SimInput:
	var input := SimInput.new()
	input.auto_flags = AutoFlags.ALL
	var sim := g.sim
	var me := sim.fighters[own]
	var best := -1
	var best_gap := 0
	for i in range(players, sim.fighters.size()):
		var m := sim.fighters[i]
		if m.status == FighterState.Status.KO or m.dormant:
			continue
		var gap := sim.gap_px(me, m)
		if best == -1 or gap < best_gap:
			best = i
			best_gap = gap
	if best >= 0 and best_gap > 24:
		var d := sim.fighters[best].pos - me.pos
		input.move_dir = Facing.from_offset(d.x, d.y)
	var h: int = ((tick + own * 31) * 2654435761 + own * 40503 + 17) & 0x7fffffff
	input.dodge = h % 97 == 5
	return input


## Monsters (fighters past the players) that are not defeated.
static func living_monsters(g: DungeonGame, players: int) -> int:
	var n := 0
	for i in range(players, g.sim.fighters.size()):
		if g.sim.fighters[i].status != FighterState.Status.KO and not g.sim.fighters[i].dormant:
			n += 1
	return n
