class_name RealmAdvice
extends RefCounted
## The Steward's advice (realm map step 2, spec requirement 7) and the small questions the realm map asks about
## upgrades. Pure: it reads a RealmState, the RealmConfig, the Keep's level and the stores ({gold, food, timber, stone})
## and the clock, and changes nothing. `best` names the single best thing to do now, in this order:
##   1. defend: the raid in the air, when the land would not hold itself against it;
##   2. collect: the chests are over half full;
##   3. fort / garrison: the weakest border land that does not hold itself (the one that buys most defence for its
##      gold; when nothing can be bought now, "save" for it, so the realm is never called in order while a border is open);
##   4. yield: the affordable Yield that pays the most more gold an hour;
##   5. attack: the easiest land that can be attacked, while under the land limit;
##   6. none: "The realm is in order".
## It returns {kind, territory, track, line, button}: `kind` as listed ("fort" or "garrison" or "yield" are upgrades),
## `territory` and `track` ("" for none) say where, `line` is the sentence and `button` its button's text.

const GOODS: Array[String] = ["food", "timber", "stone"]


## The place's name in a sentence: "Hills in Scrapmoor".
static func where(cfg: RealmConfig, id: int) -> String:
	return "%s in %s" % [RealmMapPainter.KIND_NAMES.get(cfg.kind_of(id), cfg.kind_of(id)), cfg.land_of(id).capitalize()]


## "5 h 12 m", "12 m" or "under a minute".
static func time_text(seconds: int) -> String:
	var s := maxi(seconds, 0)
	if s < 60:
		return "under a minute"
	var h := s / 3600
	var m := (s % 3600) / 60
	return "%d h %d m" % [h, m] if h > 0 else "%d m" % m


## True when the raid in the air can still be ridden out to: announced, not begun, not landed.
static func raid_open(raid: Dictionary, now: int) -> bool:
	return not raid.is_empty() and int(raid.get("begun_at", -1)) < 0 and int(raid.get("lands_at", 0)) > now


## True when the territory's own defence meets the strength of a raid on it (its threat), so no raid beats it.
static func holds_itself(realm: RealmState, cfg: RealmConfig, id: int) -> bool:
	return realm.defence_of(id, cfg) >= cfg.strength_of(cfg.threat_of(id))


## "" when the next level of `track` at `id` can be bought now, else why not: not_held, track, max, keep, gold, goods.
static func upgrade_reason(realm: RealmState, cfg: RealmConfig, keep_level: int, stores: Dictionary, id: int, track: String) -> String:
	if not realm.is_held(id):
		return "not_held"
	if track not in RealmState.TRACKS:
		return "track"
	var next := realm.track_level(id, track) + 1
	if next > cfg.max_track_level:
		return "max"
	if next > maxi(keep_level, 1):
		return "keep"
	var cost := cfg.track_cost(track, next)
	if int(cost.get("gold", 0)) > int(stores.get("gold", 0)):
		return "gold"
	for good in GOODS:
		if int(cost.get(good, 0)) > int(stores.get(good, 0)):
			return "goods"
	return ""


## The first good the next level of `track` is short of ("" when none, or only gold).
static func short_good(realm: RealmState, cfg: RealmConfig, stores: Dictionary, id: int, track: String) -> String:
	var cost := cfg.track_cost(track, realm.track_level(id, track) + 1)
	for good in GOODS:
		if int(cost.get(good, 0)) > int(stores.get(good, 0)):
			return good
	return ""


## True when any of the three tracks of `id` can be bought now.
static func any_upgrade(realm: RealmState, cfg: RealmConfig, keep_level: int, stores: Dictionary, id: int) -> bool:
	for track in RealmState.TRACKS:
		if upgrade_reason(realm, cfg, keep_level, stores, id, track) == "":
			return true
	return false


## What the next level of `track` at `id` gives: {gold: more gold an hour, goods: {good: an hour}, defence: points,
## soldiers: more soldiers} (only the keys that apply).
static func gives(realm: RealmState, cfg: RealmConfig, id: int, track: String) -> Dictionary:
	var lv := realm.track_level(id, track)
	var out := {}
	match track:
		"yield":
			var governed := realm.governors.has(id)
			out["gold"] = cfg.pay_with(id, lv + 1, governed) - cfg.pay_with(id, lv, governed)
			var now_goods := cfg.yield_goods(id, lv)
			var goods := {}
			for g in cfg.yield_goods(id, lv + 1):
				var more := int(cfg.yield_goods(id, lv + 1)[g]) - int(now_goods.get(g, 0))
				if more > 0:
					goods[g] = more
			if not goods.is_empty():
				out["goods"] = goods
		"fort":
			out["defence"] = cfg.defence_per_fort
		"garrison":
			out["defence"] = cfg.defence_per_garrison
			out["soldiers"] = cfg.garrison_of(lv + 1) - cfg.garrison_of(lv)
	return out


## Gold waiting in all the chests, and the most they hold.
static func chests(realm: RealmState, cfg: RealmConfig) -> Vector2i:
	var gold := 0
	var cap := 0
	for t in realm.held:
		gold += int(realm.chest_gold.get(int(t), 0))
		cap += cfg.chest_cap(int(t))
	return Vector2i(gold, cap)


static func _price_text(cfg: RealmConfig, track: String, level: int) -> String:
	var cost := cfg.track_cost(track, level)
	var parts: Array[String] = []
	if int(cost.get("gold", 0)) > 0:
		parts.append("%d gold" % int(cost.gold))
	for g in GOODS:
		if int(cost.get(g, 0)) > 0:
			parts.append("%d %s" % [int(cost[g]), g])
	return ", ".join(parts)


static func _result(kind: String, territory: int, track: String, line: String, button: String) -> Dictionary:
	return {"kind": kind, "territory": territory, "track": track, "line": line, "button": button}


## The single best thing to do now.
static func best(realm: RealmState, cfg: RealmConfig, keep_level: int, stores: Dictionary, now: int) -> Dictionary:
	# 1. The raid in the air, when the land would not hold itself.
	var raid := realm.raid
	if raid_open(raid, now) and realm.is_held(int(raid.territory)):
		var t := int(raid.territory)
		if realm.defence_of(t, cfg) < int(raid.get("strength", cfg.strength_of(int(raid.threat)))):
			return _result("defend", t, "", "A raid lands on %s in %s and its walls will not hold." % [where(cfg, t), time_text(int(raid.lands_at) - now)], "Defend")
	# 2. Chests over half full.
	var c := chests(realm, cfg)
	if c.y > 0 and c.x * 2 > c.y:
		return _result("collect", -1, "", "%d gold waits in the chests." % c.x, "Collect")
	# 3. The weakest border land that does not hold itself.
	var weak := -1
	var weak_ratio := 1000000
	for t in realm.held:
		var id := int(t)
		if not realm.is_border(id, cfg) or holds_itself(realm, cfg, id):
			continue
		var ratio := realm.defence_of(id, cfg) * 100 / maxi(cfg.strength_of(cfg.threat_of(id)), 1)
		if ratio < weak_ratio or (ratio == weak_ratio and id < weak):
			weak_ratio = ratio
			weak = id
	var saving := ""
	if weak >= 0:
		var pick := ""
		var pick_score := 0
		for track in ["fort", "garrison"]:
			if upgrade_reason(realm, cfg, keep_level, stores, weak, track) != "":
				continue
			var next := realm.track_level(weak, track) + 1
			var gain := int(gives(realm, cfg, weak, track).defence)
			var gold := maxi(int(cfg.track_cost(track, next).get("gold", 1)), 1)
			var score := gain * 10000 / gold
			if pick == "" or score > pick_score:
				pick = track
				pick_score = score
		if pick != "":
			var level := realm.track_level(weak, pick) + 1
			return _result(pick, weak, pick, "%s cannot hold itself. Raise its %s to %d: %s." % [where(cfg, weak), pick.capitalize(), level, _price_text(cfg, pick, level)], "Raise %s" % pick.capitalize())
		saving = "%s cannot hold itself, and its walls cost more than the Kingdom has or the Keep allows." % where(cfg, weak)
	# 4. The affordable Yield that pays the most more.
	var yield_id := -1
	var yield_gain := 0
	for t in realm.held:
		var id := int(t)
		if upgrade_reason(realm, cfg, keep_level, stores, id, "yield") != "":
			continue
		var gain := int(gives(realm, cfg, id, "yield").gold)
		if gain > yield_gain or (gain == yield_gain and yield_id >= 0 and id < yield_id):
			yield_gain = gain
			yield_id = id
	if yield_id >= 0:
		var level := realm.track_level(yield_id, "yield") + 1
		return _result("yield", yield_id, "yield", "Raise Yield at %s to %d: %d gold more an hour for %s." % [where(cfg, yield_id), level, yield_gain, _price_text(cfg, "yield", level)], "Raise Yield")
	# A border left open that nothing can fix yet.
	if saving != "":
		return _result("save", weak, "", saving, "Open card")
	# 5. The easiest land to take, while under the land limit.
	if realm.held_count() < cfg.land_limit(keep_level):
		var easy := -1
		for id in cfg.territory_count():
			if realm.can_attack(id, keep_level, cfg) != "":
				continue
			if easy < 0 or cfg.threat_of(id) < cfg.threat_of(easy):
				easy = id
		if easy >= 0:
			return _result("attack", easy, "", "Take %s: the easiest land within reach." % where(cfg, easy), "Open card")
	return _result("none", -1, "", "The realm is in order.", "")


## ---- The castle table's advice (formerly RealmAdvice; same lines, same order) ----
## The Steward's advice at the castle table (castle management, "Zero configuration, optional depth"): the single best
## next order, the same one-line-and-one-button the realm map has (`best` above). Pure: it reads a KingdomState and the
## configs and changes nothing. The order of preference:
##   1. the Keep (it opens everything else);
##   2. the estate's default outbuildings not yet standing, on the first open plot (Mill, Sawmill, Stonemason, Granary,
##      Stables, Workshop);
##   3. the castle building furthest behind the Keep, producers first;
##   4. a level of an outbuilding already standing, the lowest first;
##   5. a courtyard building's next level (lowest first), once every castle building is level with the Keep.
## Before all of that, the realm map's urgent thing (a raid about to land, chests over half full) when `now` is given:
## `kind` "map", its button opens the map.
## `best_order` returns {kind, id, plot, line, button}: `kind` is "castle", "estate", "yard", "map", "save" (nothing can be bought now: `line`
## says what is short) or "none"; `plot` is -1 for a castle building.

## The Steward's default estate, in the order he fills it.
const DEFAULT_ESTATE: Array[StringName] = [&"mill", &"sawmill", &"stonemason", &"granary", &"stables", &"workshop"]
const GROWTH: Array[StringName] = [&"farm", &"lumber_camp", &"quarry", &"storehouse", &"barracks", &"walls", &"watchtower"]


static func _order_result(kind: String, id: StringName, plot: int, line: String, button: String) -> Dictionary:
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
		return _order_result("map", &"", -1, str(map.line), "Open map")
	return {}


static func best_order(state: KingdomState, castle: CastleConfig, config: KingdomConfig, now := -1, realm_cfg: RealmConfig = null) -> Dictionary:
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
			return _order_result(str(c.kind), StringName(str(c.id)), int(c.plot), line, "Order")
		if blocked.is_empty() and (why.begins_with("Short") or why == "The queue is full."):
			blocked = {"c": c, "why": why}
	if not blocked.is_empty():
		var d := describe(state, castle, blocked.c)
		return _order_result("save", StringName(str(blocked.c.id)), int(blocked.c.plot), "%s %d: %s" % [d.name, d.level, blocked.why], "")
	return _order_result("none", &"", -1, "The castle is in order.", "")
