class_name OnlineWorld
extends RefCounted
## Online mode's courtyard sim with the other players in it. Fighter 0 is
## this player's character and fighter 1 the training dummy (as in Kingdom
## mode); every other player is a replica after them (FighterStats.replica)
## that is given the inputs WorldLink received for it and eased onto the
## position the sender reported. This player's own sim is never rewound, so
## walking feels the same as alone.

## The roster changed (someone joined, left or changed their character): the
## view should forget its per-fighter memory.
signal roster_changed

var sim: CombatSim
var link: WorldLink
var _presets: Array[FighterStats]
var _base: FighterStats
## Player id -> that player's fighter in `sim`.
var _fighters := {}


func _init(world_link: WorldLink, game_sim: CombatSim, presets: Array[FighterStats], base: FighterStats) -> void:
	link = world_link
	_presets = presets
	_base = base
	link.joined.connect(_on_joined)
	link.left.connect(_on_left)
	link.updated.connect(_on_updated)
	set_sim(game_sim)


## Puts the other players into `game_sim` (a new sim for the same room, e.g.
## after the chest), where they were.
func set_sim(game_sim: CombatSim) -> void:
	var old := sim
	sim = game_sim
	for id in link.remotes:
		var at: Vector2i = link.remotes[id].pos
		var facing: int = link.remotes[id].facing
		if old and _fighters.has(id) and old.fighters.has(_fighters[id]):
			at = _fighters[id].pos
			facing = _fighters[id].facing
		_fighters.erase(id)
		_spawn(id, at, facing)
	roster_changed.emit()


## The fighter of player `id`, or null.
func fighter_of(id: int) -> FighterState:
	return _fighters.get(id)


func _spawn(id: int, pos: Vector2i, facing: int) -> void:
	var stats := replica_stats(link.remotes[id].sheet, _presets, _base)
	var index := sim.add_fighter(stats, Vector2i.ZERO, facing)
	sim.fighters[index].pos = pos
	_fighters[id] = sim.fighters[index]


## The fighter that stands in for `sheet`'s character on someone else's screen.
static func replica_stats(sheet: CharacterSheet, presets: Array[FighterStats], base: FighterStats) -> FighterStats:
	var stats := sheet.to_preset(presets, base)
	stats.replica = true
	return stats


func _on_joined(id: int) -> void:
	if not _fighters.has(id):
		_spawn(id, link.remotes[id].pos, link.remotes[id].facing)
		roster_changed.emit()


func _on_left(id: int) -> void:
	if _fighters.has(id):
		var index := sim.fighters.find(_fighters[id])
		if index >= 0:
			sim.remove_fighter(index)
		_fighters.erase(id)
		roster_changed.emit()


func _on_updated(id: int) -> void:
	if not _fighters.has(id):
		return
	var old: FighterState = _fighters[id]
	_on_left(id)
	_spawn(id, old.pos, old.facing)
	roster_changed.emit()


## One tick: `mine` is what this player's character is given. The network is
## read, everybody steps, the replicas are eased onto where their players
## are, and this player's tick goes out.
func step(mine: SimInput) -> void:
	link.poll()
	var inputs: Array[SimInput] = []
	inputs.resize(sim.fighters.size())
	inputs[0] = mine
	for id in _fighters:
		inputs[sim.fighters.find(_fighters[id])] = NetInput.unpack(link.pull_input(id))
	sim.step(inputs)
	for id in _fighters:
		var fix: Variant = link.take_correction(id)
		if fix != null:
			ease_onto(_fighters[id], fix)
	var own: Variant = link.take_own_correction()
	if own != null:
		_correct_mine(own)
	link.tick(NetInput.pack(mine), sim.fighters[0].pos, sim.fighters[0].facing)


## The game server says this player stood somewhere else: the character moves
## by the difference between where the server says it was and where it was.
func _correct_mine(fix: Dictionary) -> void:
	var me := sim.fighters[0]
	if fix.was is Vector2i:
		me.pos += fix.pos - fix.was
	else:
		me.pos = fix.pos
	if me.status == FighterState.Status.FREE:
		me.facing = fix.facing


## Moves a replica onto where its player stood: all the way when it's far
## off, half of the way otherwise.
static func ease_onto(f: FighterState, fix: Dictionary) -> void:
	var off: Vector2i = fix.pos - f.pos
	if fix.snap or off.x * off.x + off.y * off.y > WorldLink.SNAP_UNITS * WorldLink.SNAP_UNITS:
		f.pos = fix.pos
	else:
		f.pos += off / 2
	if f.status == FighterState.Status.FREE:
		f.facing = fix.facing
