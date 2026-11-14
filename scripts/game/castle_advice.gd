class_name CastleAdvice
extends RefCounted
## The Steward's advice at the castle table (castle management, "Zero configuration, optional depth"): the single best
## next order, the same one-line-and-one-button the realm map has (RealmAdvice). Pure: it reads a KingdomState and the
## configs and changes nothing. The order of preference:
##   1. the Keep (it opens everything else);
##   2. the estate's default outbuildings not yet standing, on the first open plot (Mill, Sawmill, Stonemason, Granary,
##      Stables, Workshop);
##   3. the castle building furthest behind the Keep, producers first;
##   4. a level of an outbuilding already standing, the lowest first;
##   5. a courtyard building's next level (lowest first), once every castle building is level with the Keep.
## Before all of that, the realm map's urgent thing (a raid about to land, chests over half full) when `now` is given:
## `kind` "map", its button opens the map.
## `best` returns {kind, id, plot, line, button}: `kind` is "castle", "estate", "yard", "map", "save" (nothing can be bought now: `line`
## says what is short) or "none"; `plot` is -1 for a castle building.

## The Steward's default estate, in the order he fills it.
const DEFAULT_ESTATE: Array[StringName] = [&"mill", &"sawmill", &"stonemason", &"granary", &"stables", &"workshop"]
const GROWTH: Array[StringName] = [&"farm", &"lumber_camp", &"quarry", &"storehouse", &"barracks", &"walls", &"watchtower"]


static func _result(kind: String, id: StringName, plot: int, line: String, button: String) -> Dictionary:
	return {"kind": kind, "id": str(id), "plot": plot, "line": line, "button": button}


## Every order worth considering, best first: [{kind, id, plot}].
static func candidates(state: KingdomState, castle: CastleConfig) -> Array:
	var out: Array = [{"kind": "castle", "id": CastleConfig.KEEP, "plot": -1}]
	for id in DEFAULT_ESTATE:
		if state.estate_plot_of(id) >= 0:
			continue
		for plot in castle.plots():
			if state.estate_at(plot).is_empty() and state.keep_level() >= castle.plot_needs(plot):
				out.append({"kind": "estate", "id": id, "plot": plot})
				break
	var behind := GROWTH.duplicate()
	behind.sort_custom(func(a, b): return state.building_level(a) < state.building_level(b))
	for id in behind:
		out.append({"kind": "castle", "id": id, "plot": -1})
	var standing := DEFAULT_ESTATE.duplicate()
	standing.sort_custom(func(a, b): return state.estate_level(a) < state.estate_level(b))
	for id in standing:
		var plot := state.estate_plot_of(id)
		if plot >= 0:
			out.append({"kind": "estate", "id": id, "plot": plot})
	if castle_level_with_keep(state):
		var yard := CastleConfig.YARD.duplicate()
		yard.sort_custom(func(a, b): return state.yard_level(a) + state.queued_levels("yard", a, -1) < state.yard_level(b) + state.queued_levels("yard", b, -1))
		for id in yard:
			out.append({"kind": "yard", "id": id, "plot": -1})
	return out


## Whether every castle building that makes or holds things is as high as the Keep allows (queued levels count).
static func castle_level_with_keep(state: KingdomState) -> bool:
	for id in GROWTH:
		if state.building_level(id) + state.queued_levels("castle", id, -1) < state.keep_level():
			return false
	return true


## Why candidate `c` cannot be ordered now ("" when it can).
static func problem(state: KingdomState, castle: CastleConfig, config: KingdomConfig, c: Dictionary) -> String:
	if c.kind == "castle":
		return state.order_problem(StringName(str(c.id)), castle, config)
	if c.kind == "yard":
		return state.yard_problem(StringName(str(c.id)), castle, config)
	return state.estate_problem(int(c.plot), StringName(str(c.id)), castle, config)


## The level and the seconds order `c` would take.
static func describe(state: KingdomState, castle: CastleConfig, c: Dictionary) -> Dictionary:
	var id := StringName(str(c.id))
	var level := 1
	if c.kind == "castle":
		level = state.building_level(id) + state.queued_levels("castle", id, -1) + 1
	elif c.kind == "yard":
		level = state.yard_level(id) + state.queued_levels("yard", id, -1) + 1
	else:
		var here := state.estate_at(int(c.plot))
		level = 1 if here.is_empty() else int(here.level) + state.queued_levels("estate", id, int(c.plot)) + 1
	var name := state.order_name(str(c.kind), id, castle)
	return {"name": name, "level": level, "seconds": state.order_seconds(state.order_base(str(c.kind), level, castle), castle)}


## The realm map's urgent thing (RealmAdvice: a raid that would win, chests over half full) as the Steward's advice at the
## table, or {} when there is none. Its button opens the map.
static func urgent(state: KingdomState, realm_cfg: RealmConfig, now: int) -> Dictionary:
	var stores := {"gold": state.treasury}
	for good in CastleConfig.GOODS:
		stores[str(good)] = state.goods_of(good)
	var map := RealmAdvice.best(state.map, realm_cfg, state.keep_level(), stores, now)
	if map.kind in ["defend", "collect"]:
		return _result("map", &"", -1, str(map.line), "Open map")
	return {}


static func best(state: KingdomState, castle: CastleConfig, config: KingdomConfig, now := -1, realm_cfg: RealmConfig = null) -> Dictionary:
	if now >= 0 and realm_cfg != null:
		var hot := urgent(state, realm_cfg, now)
		if not hot.is_empty():
			return hot
	var blocked: Dictionary = {}
	for c in candidates(state, castle):
		var why := problem(state, castle, config, c)
		if why == "":
			var d := describe(state, castle, c)
			var line := "%s %d" % [d.name, d.level]
			line += ", at once." if int(d.seconds) == 0 else ", %s." % RealmAdvice.time_text(int(d.seconds))
			return _result(str(c.kind), StringName(str(c.id)), int(c.plot), line, "Order")
		if blocked.is_empty() and (why.begins_with("Short") or why == "The queue is full."):
			blocked = {"c": c, "why": why}
	if not blocked.is_empty():
		var d := describe(state, castle, blocked.c)
		return _result("save", StringName(str(blocked.c.id)), int(blocked.c.plot), "%s %d: %s" % [d.name, d.level, blocked.why], "")
	return _result("none", &"", -1, "The castle is in order.", "")
