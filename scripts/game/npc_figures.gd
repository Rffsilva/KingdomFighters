class_name NpcFigures
extends RefCounted
## The courtyard NPCs as low-poly figures (depth pass 2026-11-07, Ricardo:
## "Environments and NPCs still feel very 2D"). Each NPC in
## `data/kingdom/npc_cast.json` is a view-only fighter (a look, armor and a
## weapon) drawn by the fighters' own painter: it has the models' volume and
## light, breathes with the idle, turns to face the character in 8 directions
## when it comes near, and plays a move of its weapon in its act window
## (`NpcMotion.DEFS`). View only: never part of a sim.

const ArenaView := preload("res://scripts/game/arena_view.gd")
const CAST_PATH := "res://data/kingdom/npc_cast.json"
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
## The facing an NPC rests in when the character is away (south, toward the camera).
const REST_FACING := 2
## How far toward the character an NPC turns at once, in 8ths of a turn per tick
## (it turns one step every TURN_TICKS ticks, so it never snaps round).
const TURN_TICKS := 6
const MOVES := {"light": "light_attack", "medium": "medium_attack", "heavy": "heavy_attack", "unique": "unique"}

var _cast := {}
## Work gear by job for the camps' folk (`_jobs` in the cast file): job -> {slot: armor path}.
var _jobs := {}
var _fighters := {}
var _painters := {}
## Walking time each pacing NPC has put in (it stands still, and stops counting, while it is used) and the
## last tick it was stepped, per id: view only.
var _clock := {}
var _last := {}


func _init() -> void:
	var file := FileAccess.open(CAST_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_jobs = parsed.get("_jobs", {})
		for key in parsed:
			if not String(key).begins_with("_"):
				_cast[StringName(key)] = parsed[key]


## How a crowd's figures differ from one another (art review 2026-11-10: every civilian of a race was one
## figure): by variant, a size and a width in percent of the entry's, whether it goes bare headed, and whether it
## wears its god's token (`devout`: the entry's `echo`, a daub at the belt, specs/god-echoes.md step 2; about half
## of a crowd, so some of them read as devout).
const VARIANTS := [
	{"size": 100, "width": 100, "bare": false, "devout": true},
	{"size": 94, "width": 110, "bare": true, "devout": false},
	{"size": 105, "width": 94, "bare": false, "devout": false},
	{"size": 98, "width": 118, "bare": false, "devout": true},
	{"size": 108, "width": 104, "bare": true, "devout": true},
]


## The cast entry for `key`: an id, or "<id>/<job>" for a camp's folk at work (the job's helm and chest over the
## entry), either with "~<variant>" at its end for one of a crowd (`VARIANTS`).
func _entry(key: StringName) -> Dictionary:
	var whole := String(key).split("~")
	var parts := whole[0].split("/")
	var d: Dictionary = _cast[StringName(parts[0])]
	if parts.size() > 1 and _jobs.has(parts[1]):
		d = d.duplicate(true)
		d.armor.merge(_jobs[parts[1]], true)
	if whole.size() > 1:
		var v: Dictionary = VARIANTS[posmod(int(whole[1]), VARIANTS.size())]
		d = d.duplicate(true)
		d.size = int(d.get("size", 100)) * int(v.size) / 100
		d.width = int(d.get("width", 100)) * int(v.width) / 100
		if v.bare:
			d.armor.erase("helm")
		if not v.get("devout", false):
			d.erase("echo")
	else:
		d = d.duplicate(true)
		d.erase("echo")
	return d


func has(id: StringName) -> bool:
	return _cast.has(StringName(String(id).split("~")[0].split("/")[0]))


static func ids_in(path := CAST_PATH) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
	var out := []
	if parsed is Dictionary:
		for key in parsed:
			if not String(key).begins_with("_"):
				out.append(StringName(key))
	return out


## The view-only fighter for `id`, built once.
func fighter(id: StringName) -> FighterState:
	if _fighters.has(id):
		return _fighters[id]
	var d := _entry(id)
	var stats: FighterStats = BASE.duplicate()
	stats.appearance = Appearance.from_dict(d.get("look", {}), RIG.skin_tones.size())
	for slot in ["helm", "gloves", "chest", "pants"]:
		var path: String = d.get("armor", {}).get(slot, "")
		stats.set(slot, load(path) if path != "" else null)
	stats.weapon = load(d.weapon) if d.get("weapon", "") != "" else null
	stats.off_hand = load(d.off_hand) if d.get("off_hand", "") != "" else null
	if d.get("race", "") != "":
		stats.race = load(d.race)
	var f := FighterState.new(stats)
	f.facing = REST_FACING
	_fighters[id] = f
	return f


func _painter(id: StringName) -> CharacterPainter:
	var d := _entry(id)
	var size: int = int(d.get("size", 100))
	var width: int = int(d.get("width", 100))
	var lean: int = int(d.get("lean", 0))
	var head: int = int(d.get("head", 100))
	var echo: String = d.get("echo", "")
	var key := "%d/%d/%d/%d/%s" % [size, width, lean, head, echo]
	if not _painters.has(key):
		var painter := CharacterPainter.new(RIG.scaled(size))
		# The NPC's own build: broad or lean, and a stoop (cast `width` percent, `lean` percent of its height).
		painter.build = Vector2(width / 100.0, 1.0)
		painter.lean = lean / 1000.0
		# A child's head is big for its body (cast `head` percent).
		painter.head_grow = head / 100.0
		# A devout one of a crowd wears its god's token (the cast entry's `echo`, an art/armor folder).
		painter.echo = echo
		_painters[key] = painter
	return _painters[key]


## How tall `id` stands, in screen pixels (for its shadow and highlight).
func height(id: StringName) -> float:
	return _painter(id).head_top()


## Draws `id` standing at `feet` (screen). `toward` is the facing to turn to
## (an index, 0 east turning clockwise) or -1 to rest, `act` 0..1 how far
## through its act window it is (0 outside it), `tick` the view's tick. With
## `walk_ticks` > 0 it walks (facing `toward` at once).
func draw(canvas: CanvasItem, id: StringName, feet: Vector2, toward: int, act: float, tick: int, walk_ticks := 0) -> void:
	var f := fighter(id)
	var goal := REST_FACING if toward < 0 else toward
	if walk_ticks > 0:
		f.facing = goal
	elif f.facing != goal and tick % TURN_TICKS == 0:
		# One step the short way round.
		var diff := posmod(goal - f.facing, 8)
		f.facing = posmod(f.facing + (1 if diff <= 4 else -1), 8)
	_pose(f, String(_entry(id).get("act", "")), 0.0 if walk_ticks > 0 else act)
	_painter(id).draw(canvas, f, feet, ArenaView.Y_SCALE, walk_ticks, tick, Color.WHITE)


## One view step of `id`'s life (Ricardo 2026-11-08: NPCs looked at the character all the time). `origin` is where
## it stands and `target` where the character stands (courtyard pixels), `watching` whether there is a character,
## `lit` whether the character is using it. Returns {"offset": Vector2 courtyard px from `origin` (pacing),
## "toward": the facing, "walk": walking ticks (0 standing), "act": 0..1 through its act}: it faces the character
## while used or standing close by, glances at it now and then when it is near, and otherwise looks about on its
## own rhythm (`NpcMotion.LOOKS`) or walks its beat (`NpcMotion.PACE`).
func live(id: StringName, origin: Vector2, target: Vector2, watching: bool, lit: bool, tick: int) -> Dictionary:
	var last: int = _last.get(id, tick)
	_last[id] = tick
	var clock: float = _clock.get(id, 0.0)
	var used := lit
	if not used:
		clock += float(clampi(tick - last, 0, 3))
	_clock[id] = clock
	var pace := NpcMotion.pace(id, int(clock))
	var offset: Vector2 = pace.offset
	var dist := origin.distance_to(target) if watching else INF
	var out := {"offset": offset, "toward": NpcMotion.idle_facing(id, tick), "walk": 0, "act": 0.0}
	if lit or (watching and NpcMotion.glancing(id, tick, dist)):
		out.toward = NpcMotion.facing_index(origin + offset, target) if dist > 1.0 else REST_FACING
		if lit and offset != Vector2.ZERO:
			# Used mid beat: it stops where it is.
			out.walk = 0
		return out
	if pace.walking:
		out.toward = pace.facing
		out.walk = int(clock) + 1
		return out
	out.act = NpcMotion.act_repeating(id, tick)
	return out


## Draws `id` at `feet` facing `facing` at once (no turning), walking when
## `walk_ticks` > 0: for crowds that share one figure (the Scrapmoor's goblins).
func draw_as(canvas: CanvasItem, id: StringName, feet: Vector2, facing: int, walk_ticks: int, tick: int, job := &"", variant := -1) -> void:
	if job != &"" and _jobs.has(String(job)):
		id = StringName("%s/%s" % [id, job])
	if variant >= 0:
		id = StringName("%s~%d" % [id, variant % VARIANTS.size()])
	var f := fighter(id)
	f.facing = facing
	_pose(f, "", 0.0)
	_painter(id).draw(canvas, f, feet, ArenaView.Y_SCALE, walk_ticks, tick, Color.WHITE)


## Plays the weapon's move through the act window, or stands free.
func _pose(f: FighterState, move: String, act: float) -> void:
	var action: ActionData = null
	if act > 0.0 and MOVES.has(move) and f.stats.weapon:
		action = f.stats.weapon.get(MOVES[move]) as ActionData
	if action == null:
		f.status = FighterState.Status.FREE
		f.action = null
		f.action_tick = 0
		return
	var total := action.startup + action.active + action.recovery
	f.status = FighterState.Status.ACTION
	f.action = action
	f.action_tick = clampi(int(act * total), 0, total - 1)
