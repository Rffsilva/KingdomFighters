class_name RealmState
extends RefCounted
## One Kingdom's realm (docs/specs realm-map-step-1, revision 2026-11-13): the 36 territories, held by the Kingdom or
## by the race of their land. Integer math, time is an `at` seconds argument (like KingdomState). Plain ints, strings,
## arrays and dictionaries, so it saves as is.

const HOUR := 3600

## Territory ids the Kingdom holds, in the order taken.
var held: Array = []
## territory id -> gold waiting in its chest; territory id -> the second its chest was settled to.
var chest_gold: Dictionary = {}
var chest_at: Dictionary = {}
## The territory under attack (-1 for none): one attack at a time, and nobody else may attack it meanwhile.
var attacking := -1
## The second the open attack began (for the timeout).
var attack_at := 0
## Newest last: {kind: "taken" | "collected", territory, gold, at}, capped by RealmConfig.news_lines.
var news: Array = []

# --- Step 2 (docs/specs realm-map-step-2): tracks, Hold, governors, raids. Missing in old saves. ---
const DAY := 86400
const TRACKS: Array[String] = ["yield", "fort", "garrison"]
## territory id -> levels [yield, fort, garrison]. Kept (one level down) when the land is lost.
var tracks: Dictionary = {}
## territory id -> Hold (0 to 100); the second it was settled to; the second the land was taken; the second its goods
## were settled to. -1 (old saves) is filled in at the next settle.
var hold: Dictionary = {}
var hold_at: Dictionary = {}
var taken_at: Dictionary = {}
var goods_at: Dictionary = {}
## territory id -> {member, code}: the sworn fighter governing it.
var governors: Dictionary = {}
## The raid in the air ({} for none): {territory, from, threat, strength, announced_at, lands_at, begun_at (-1 until a
## defence is played)}.
var raid: Dictionary = {}
## The last day (unix second / 86400) a raid was decided for (announced or skipped); the seed makes the days.
var raid_day := -1
var raid_seed := 0
## Goods and Renown made by Yields, waiting for the Kingdom's stores: {food, timber, stone, renown}.
var owed: Dictionary = {}


func is_held(territory: int) -> bool:
	return held.has(territory)


func held_count() -> int:
	return held.size()


## Gold an hour all the held territories pay.
func pay_per_hour(cfg: RealmConfig) -> int:
	var sum := 0
	for t in held:
		sum += pay_at(int(t), cfg)
	return sum


## Gold an hour territory `id` pays with its Yield and governor.
func pay_at(id: int, cfg: RealmConfig) -> int:
	return cfg.pay_with(id, track_level(id, "yield"), governors.has(id))


## Settles the realm to `at`: Hold, raids and Yield goods in order, then the chests (whole gold only, the fraction
## waits, a full chest stops).
func settle(at: int, cfg: RealmConfig) -> void:
	advance(at, cfg)
	_fill(at, cfg)


func _fill(at: int, cfg: RealmConfig) -> void:
	for t in held:
		var id := int(t)
		var last := int(chest_at.get(id, at))
		var pay := pay_at(id, cfg)
		var cap := pay * cfg.chest_hours
		var gold := int(chest_gold.get(id, 0))
		if at <= last or pay <= 0:
			continue
		var whole := pay * (at - last) / HOUR
		if gold + whole >= cap:
			gold = cap
			chest_at[id] = at
		else:
			gold += whole
			chest_at[id] = last + whole * HOUR / pay
		chest_gold[id] = gold


## "" when the Kingdom may attack `territory`, else why not: own (already held), attacking (a fight is on),
## not_adjacent (touches neither the home site nor held land), limit (the land limit is reached).
func can_attack(territory: int, keep_level: int, cfg: RealmConfig) -> String:
	if territory < 0 or territory >= cfg.territory_count():
		return "not_adjacent"
	if is_held(territory):
		return "own"
	if attacking >= 0:
		return "attacking"
	if not _reaches(territory, cfg):
		return "not_adjacent"
	if held.size() >= cfg.land_limit(keep_level):
		return "limit"
	return ""


func _reaches(territory: int, cfg: RealmConfig) -> bool:
	if cfg.home_touches.has(territory):
		return true
	for n in cfg.neighbours_of(territory):
		if is_held(int(n)):
			return true
	return false


## Locks `territory` for an attack. Returns "" or the reason from can_attack.
func begin_attack(territory: int, keep_level: int, cfg: RealmConfig, at := 0) -> String:
	var why := can_attack(territory, keep_level, cfg)
	if why == "":
		attacking = territory
		attack_at = at
	return why


## Ends the attack: a win makes the land the Kingdom's (its chest starts empty at `at`) and logs it; a loss only
## unlocks. Returns the territory fought for, -1 when no attack was on.
func end_attack(won: bool, at: int, cfg: RealmConfig) -> int:
	var t := attacking
	if t < 0:
		return -1
	attacking = -1
	attack_at = 0
	if won and not is_held(t):
		held.append(t)
		chest_gold[t] = 0
		chest_at[t] = at
		hold[t] = cfg.hold_start
		hold_at[t] = at
		taken_at[t] = at
		goods_at[t] = at
		if raid_seed == 0:
			raid_seed = (maxi(at, 0) % 1000003) * 31 + t + 1
		if raid_day < 0 or held.size() == 1:
			raid_day = maxi(raid_day, at / DAY)
		_log("taken", t, 0, at, cfg)
	return t


## An attack left open for cfg.attack_timeout seconds ends as lost. True when it did.
func expire_attack(at: int, cfg: RealmConfig) -> bool:
	if attacking >= 0 and at - attack_at >= cfg.attack_timeout:
		end_attack(false, at, cfg)
		return true
	return false


## Gold waiting in every chest right now (settle first).
func waiting() -> int:
	var sum := 0
	for t in held:
		sum += int(chest_gold.get(int(t), 0))
	return sum


## Opens every chest: returns the gold (the caller puts it in the treasury with a ledger line).
func collect(at: int, cfg: RealmConfig) -> int:
	settle(at, cfg)
	var sum := waiting()
	for t in held:
		chest_gold[int(t)] = 0
	if sum > 0:
		_log("collected", -1, sum, at, cfg)
	return sum


func _log(kind: String, territory: int, gold: int, at: int, cfg: RealmConfig, n := 0, track := "") -> void:
	news.append({"kind": kind, "territory": territory, "gold": gold, "at": at, "n": n, "track": track})
	while news.size() > cfg.news_lines:
		news.pop_front()


func to_dict() -> Dictionary:
	var gold := {}
	var secs := {}
	for t in held:
		gold[str(t)] = int(chest_gold.get(int(t), 0))
		secs[str(t)] = int(chest_at.get(int(t), 0))
	var out := {"held": held.duplicate(), "gold": gold, "at": secs, "attacking": attacking, "attack_at": attack_at, "news": news.duplicate(true)}
	if not tracks.is_empty():
		var tr := {}
		for t in tracks:
			tr[str(t)] = (tracks[t] as Array).duplicate()
		out["tracks"] = tr
	if not held.is_empty():
		var h := {}
		var ha := {}
		var ta := {}
		var ga := {}
		for t in held:
			h[str(t)] = int(hold.get(int(t), -1))
			ha[str(t)] = int(hold_at.get(int(t), -1))
			ta[str(t)] = int(taken_at.get(int(t), -1))
			ga[str(t)] = int(goods_at.get(int(t), -1))
		out["hold"] = h
		out["hold_at"] = ha
		out["taken_at"] = ta
		out["goods_at"] = ga
	if not governors.is_empty():
		var gv := {}
		for t in governors:
			gv[str(t)] = (governors[t] as Dictionary).duplicate()
		out["governors"] = gv
	if not raid.is_empty():
		out["raid"] = raid.duplicate()
	if raid_day >= 0:
		out["raid_day"] = raid_day
	if raid_seed != 0:
		out["raid_seed"] = raid_seed
	if not owed.is_empty():
		out["owed"] = owed.duplicate()
	return out


static func from_dict(d: Dictionary) -> RealmState:
	var s := RealmState.new()
	for t in d.get("held", []):
		s.held.append(int(t))
	var gold: Dictionary = d.get("gold", {})
	var secs: Dictionary = d.get("at", {})
	for t in s.held:
		s.chest_gold[t] = int(gold.get(str(t), 0))
		s.chest_at[t] = int(secs.get(str(t), 0))
	s.attacking = int(d.get("attacking", -1))
	s.attack_at = int(d.get("attack_at", 0))
	for e in d.get("news", []):
		s.news.append({"kind": str(e.get("kind", "")), "territory": int(e.get("territory", -1)),
			"gold": int(e.get("gold", 0)), "at": int(e.get("at", 0)), "n": int(e.get("n", 0)), "track": str(e.get("track", ""))})
	# Saves from before step 2: no tracks, no governors, no raid; Hold and the clocks are filled in at the next settle.
	var tr: Variant = d.get("tracks", {})
	if tr is Dictionary:
		for t in tr:
			var lv: Variant = tr[t]
			if lv is Array and lv.size() >= 3:
				s.tracks[int(t)] = [maxi(int(lv[0]), 0), maxi(int(lv[1]), 0), maxi(int(lv[2]), 0)]
	var maps := {"hold": s.hold, "hold_at": s.hold_at, "taken_at": s.taken_at, "goods_at": s.goods_at}
	for key in maps:
		var src: Variant = d.get(key, {})
		for t in s.held:
			maps[key][t] = int(src.get(str(t), -1)) if src is Dictionary else -1
	var gv: Variant = d.get("governors", {})
	if gv is Dictionary:
		for t in gv:
			if int(t) in s.held and gv[t] is Dictionary:
				s.governors[int(t)] = {"member": str(gv[t].get("member", "")), "code": str(gv[t].get("code", ""))}
	var rd: Variant = d.get("raid", {})
	if rd is Dictionary and not rd.is_empty():
		s.raid = {}
		for key in ["territory", "from", "threat", "strength", "announced_at", "lands_at", "begun_at"]:
			s.raid[key] = int(rd.get(key, -1))
	s.raid_day = int(d.get("raid_day", -1))
	s.raid_seed = int(d.get("raid_seed", 0))
	var ow: Variant = d.get("owed", {})
	if ow is Dictionary:
		for good in ["food", "timber", "stone", "renown"]:
			if int(ow.get(good, 0)) > 0:
				s.owed[good] = int(ow[good])
	return s


# --- Tracks, Hold, governors ---

func track_level(territory: int, track: String) -> int:
	var lv: Variant = tracks.get(territory, null)
	var i := TRACKS.find(track)
	return 0 if lv == null or i < 0 else int((lv as Array)[i])


func set_track(territory: int, track: String, level: int) -> void:
	var i := TRACKS.find(track)
	if i < 0:
		return
	var lv: Array = tracks.get(territory, [0, 0, 0])
	lv[i] = maxi(level, 0)
	tracks[territory] = lv


func hold_of(territory: int) -> int:
	return int(hold.get(territory, 0)) if is_held(territory) else 0


func governor_of(territory: int) -> Dictionary:
	return (governors.get(territory, {}) as Dictionary).duplicate()


## The territory a sworn fighter (by character name) governs, -1 for none.
func governing(member: String, code: String) -> int:
	var name := KingdomState.code_name(code)
	for t in governors:
		var g: Dictionary = governors[t]
		if str(g.member) == member and (str(g.code) == code or (name != "" and KingdomState.code_name(str(g.code)) == name)):
			return int(t)
	return -1


## Defence points of `territory` against a raid.
func defence_of(territory: int, cfg: RealmConfig) -> int:
	return cfg.defence_of(track_level(territory, "fort"), track_level(territory, "garrison"), governors.has(territory))


## True when `territory` is held and touches land the races still hold.
func is_border(territory: int, cfg: RealmConfig) -> bool:
	if not is_held(territory):
		return false
	for n in cfg.neighbours_of(territory):
		if not is_held(int(n)):
			return true
	return false


# --- Settling by the clock ---

func _fill_unset(at: int, cfg: RealmConfig) -> void:
	for t in held:
		var id := int(t)
		if int(hold.get(id, -1)) < 0:
			hold[id] = cfg.hold_start
		for m in [hold_at, taken_at, goods_at]:
			if int(m.get(id, -1)) < 0:
				m[id] = at
	if raid_day < 0:
		raid_day = at / DAY
	if raid_seed == 0 and not held.is_empty():
		raid_seed = int(held[0]) * 7919 + 1


## Brings Hold, raids and Yield goods up to `at`, replaying every missed day in order.
func advance(at: int, cfg: RealmConfig) -> void:
	_fill_unset(at, cfg)
	if held.is_empty():
		raid = {}
		raid_day = maxi(raid_day, at / DAY)
		return
	if raid.is_empty() and at / DAY - raid_day > cfg.replay_days:
		raid_day = at / DAY - cfg.replay_days
	var guard := 0
	while guard < 1000:
		guard += 1
		var due := -1
		var kind := ""
		if not raid.is_empty():
			due = int(raid.lands_at) if int(raid.begun_at) < 0 else int(raid.begun_at) + cfg.defence_timeout
			kind = "resolve"
		else:
			due = (raid_day + 1) * DAY + _mix(raid_seed, raid_day + 1) % (cfg.raid_window_hours * 3600)
			kind = "announce"
		if due > at:
			break
		if kind == "resolve":
			_resolve(due, false, cfg)
		else:
			_announce(raid_day + 1, due, cfg)
	for t in held:
		_hold_to(int(t), at, cfg)
	_accrue(at, cfg)


## A repeatable number from the seed and a day.
static func _mix(seed_value: int, day: int) -> int:
	var x: int = (seed_value * 6364136223846793005 + (day + 1) * 1442695040888963407 + 12345) & 0x7fffffffffffffff
	x = (x ^ (x >> 29)) & 0x7fffffffffffffff
	x = (x * 0x5851F42D4C957F2D) & 0x7fffffffffffffff
	return (x ^ (x >> 32)) & 0x7fffffffffffffff


func _hold_to(territory: int, at: int, cfg: RealmConfig) -> void:
	var days := (at - int(hold_at.get(territory, at))) / DAY
	if days > 0:
		hold[territory] = mini(int(hold.get(territory, cfg.hold_start)) + cfg.hold_per_day * days, cfg.hold_max)
		hold_at[territory] = int(hold_at[territory]) + days * DAY


func _accrue(at: int, cfg: RealmConfig) -> void:
	for t in held:
		var id := int(t)
		var lv := track_level(id, "yield")
		var last := int(goods_at.get(id, at))
		if lv <= 0:
			goods_at[id] = maxi(last, at)
			continue
		var hours := (at - last) / HOUR
		if hours <= 0:
			continue
		goods_at[id] = last + hours * HOUR
		var made := cfg.yield_goods(id, lv)
		for good in made:
			owed[good] = int(owed.get(good, 0)) + int(made[good]) * hours


func _announce(day: int, at: int, cfg: RealmConfig) -> void:
	raid_day = day
	var pool: Array = []
	for t in held:
		if is_border(int(t), cfg) and int(taken_at.get(int(t), 0)) <= at - cfg.raid_grace_hours * 3600:
			pool.append(int(t))
	if pool.is_empty():
		return
	var target: int = pool[(_mix(raid_seed, day + 7919) >> 20) % pool.size()]
	var from := -1
	for n in cfg.neighbours_of(target):
		if not is_held(int(n)) and (from < 0 or cfg.threat_of(int(n)) > cfg.threat_of(from)):
			from = int(n)
	# The raid is as hard as the land itself was to take (not its strongest neighbour: every land touches a capital).
	var threat := cfg.threat_of(target)
	raid = {"territory": target, "from": from, "threat": threat, "strength": cfg.strength_of(threat),
		"announced_at": at, "lands_at": at + cfg.raid_notice_hours * 3600, "begun_at": -1}
	_log("raid", target, 0, at, cfg, threat)


## Settles the raid in the air at second `at`: a played one only ends here when timed out (lost); an unplayed one is
## weighed. Held back until the owner sees it: a raid on land that stopped being border is called off.
func _resolve(at: int, played_won: bool, cfg: RealmConfig, force := false) -> void:
	var t := int(raid.territory)
	var begun := int(raid.begun_at) >= 0
	_accrue(at, cfg)
	if not is_held(t) or (not begun and not is_border(t, cfg)):
		_log("called_off", t, 0, at, cfg)
		raid = {}
		return
	_hold_to(t, at, cfg)
	var beaten := played_won if force else (not begun and defence_of(t, cfg) >= int(raid.strength))
	raid = {}
	if beaten:
		hold[t] = mini(int(hold.get(t, 0)) + cfg.hold_beaten, cfg.hold_max)
		_log("beaten", t, 0, at, cfg, int(hold[t]))
		return
	_fill(at, cfg)
	var gone := int(chest_gold.get(t, 0)) / 2
	chest_gold[t] = int(chest_gold.get(t, 0)) - gone
	hold[t] = maxi(int(hold.get(t, 0)) - cfg.hold_lost, 0)
	_log("lost_raid", t, gone, at, cfg, int(hold[t]))
	if int(hold[t]) <= 0:
		_lose_land(t, at, cfg)


## The land goes back to the race: each track one level down (kept), governor home, chest and clocks cleared.
func _lose_land(t: int, at: int, cfg: RealmConfig) -> void:
	held.erase(t)
	for track in TRACKS:
		set_track(t, track, track_level(t, track) - 1)
	for m in [chest_gold, chest_at, hold, hold_at, taken_at, goods_at, governors]:
		m.erase(t)
	_log("land_lost", t, 0, at, cfg)


## Locks the raid in the air for a played defence at `at`. Returns the defence kit, or {} when none can be played (no
## raid, already begun, or it has landed): {territory, threat, race, level, soldiers, fort, garrison, governor, lands_at}.
func begin_defence(at: int, cfg: RealmConfig) -> Dictionary:
	if raid.is_empty() or int(raid.begun_at) >= 0 or int(raid.lands_at) <= at:
		return {}
	var t := int(raid.territory)
	raid.begun_at = at
	var kit := cfg.raid_kit(int(raid.threat), cfg.race_of(int(raid.from)))
	kit["territory"] = t
	kit["fort"] = track_level(t, "fort")
	kit["garrison"] = cfg.garrison_of(track_level(t, "garrison"))
	kit["governor"] = str(governors.get(t, {}).get("code", ""))
	kit["lands_at"] = int(raid.lands_at)
	return kit


## Ends the played defence: a win beats the raid, a loss is a lost raid. Returns {territory, won, land_lost}, or {}
## when no defence was begun.
func end_defence(won: bool, at: int, cfg: RealmConfig) -> Dictionary:
	if raid.is_empty() or int(raid.begun_at) < 0:
		return {}
	var t := int(raid.territory)
	_resolve(at, won, cfg, true)
	return {"territory": t, "won": won, "land_lost": not is_held(t)}
