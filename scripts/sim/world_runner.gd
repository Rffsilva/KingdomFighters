class_name WorldRunner
extends RefCounted
## Plays a WorldMap in a CombatSim (docs/design/open-world.md): a camp's soldiers
## come into the world, asleep, when a player walks within `spawn_px` of it and
## are put away again (the camp resets) after `despawn_ticks` with nobody near;
## a player close to a camp's heart wakes it, and so does a hit on any of its
## soldiers. A cleared camp stays cleared and its chest can be opened. The Soak
## Spring heals whoever stands in it. Call `step()` once a tick before
## CombatSim.step. Integer math only, no engine time. The first build is solo
## (the runner already keeps lists per player for the Online party, stage 4).

const PLAYER_TEAM := 1
const MONSTER_TEAM := 2
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const LOOT: LootConfig = preload("res://data/loot_config.tres")
## A camp's state.
enum Camp { ASLEEP, SPAWNED, CLEARED }
## A camp chest's state.
enum Chest { NONE, READY, OPENED, LOST }
## Where a put-away soldier's slot waits, far off the map.
const PARKED_AT := Vector2i(90000, 90000)
## Coins a Champion and an Elite drop (a Fighter's are the loot config's).
const COINS := {&"champion": 1, &"elite": 3, &"boss": 6}
## What a boss's yard brings besides the boss: they count as no kill of their own and give no XP.
const HELPERS: Array[StringName] = [&"piglet", &"ritual_fire", &"offering_cart", &"bomb_larva", &"skrabba_hand", &"gold_plate", &"collector"]
const COIN_VALUE_PER_LEVEL := 2
## How often the camps are looked at, in ticks.
const LOOK_EVERY := 10
## The `patrol` a recipe carries when its soldier is the wandering ambush's Fighter.
const AMBUSH_PATROL := -2

var map: WorldMap
var theme: DungeonTheme
var sim: CombatSim
var players: Array[int] = []
## Per player: whether someone sits in the seat (an online party has four seats, some empty).
var seated: Array[bool] = []
## Per camp: {state: Camp, chest: Chest, slots: Array[int], far: ticks nobody was near}.
var camps: Array[Dictionary] = []
## Fighter slot -> {camp, rank, level, fighter} of the soldier in it.
var recipes := {}
## What happened this tick, for the scene: {type: camp_woke | camp_cleared | chest_opened | kill | fell | spring, ...}.
var events: Array[Dictionary] = []
var tick := 0
var kills := 0
## The camps' chests opened, in order.
var chests_opened: Array[int] = []
var fighters_beaten := 0
## The field bosses beaten (ids), the character's before and this outing's.
var beaten: Array[StringName] = []
## Character XP the kills gave so far.
var xp := 0
## Every player is down.
var failed := false
## Per patrol: {state: Camp, slots: Array[int], far: ticks, at: leader pixel, leg: loop index, hunting: bool}.
var patrols: Array[Dictionary] = []
var patrols_cleared := 0
## Per bounty: claimed or not (WorldBounties); the Mast climbed.
var bounties: Array[Dictionary] = []
var bounties_claimed: Array[bool] = []
var mast_lit := false
## The wandering ambush (map.ambush): {state: Camp, slot, due (tick), far}. Asleep until `due`, then a Race Fighter
## comes at the party; cleared when it falls; a fall of the party or a long way from it puts it away, due again.
var ambush := {"state": Camp.ASLEEP, "slot": -1, "due": 0, "far": 0}
var _free: Array[int] = []
## True while a boss's controller is made again for a game read from text: its helpers are in the saved state already.
var _restoring := false
var _counted := {}
var _base_level := 1


func _init(world: WorldMap, game_sim: CombatSim, player_fighters: Array[int], player_level := 1) -> void:
	map = world
	theme = load("res://data/dungeons/themes/%s.tres" % world.region.theme)
	sim = game_sim
	players = player_fighters.duplicate()
	seated.resize(players.size())
	seated.fill(true)
	_base_level = player_level
	for p in players:
		sim.fighters[p].stats.team = PLAYER_TEAM
	beaten = world.beaten.duplicate()
	for pt in map.patrols:
		patrols.append({"state": Camp.ASLEEP, "slots": [], "far": 0, "at": pt.loop[0], "leg": 1, "hunting": false})
	ambush.due = int(map.ambush.get("after", 0))
	bounties = WorldBounties.roll(map)
	bounties_claimed.resize(bounties.size())
	bounties_claimed.fill(false)
	for c in map.camps:
		var run := {"state": Camp.ASLEEP, "chest": Chest.NONE, "slots": [], "far": 0, "woke": false, "field": null}
		if c.has("boss") and beaten.has(c.boss):
			# A boss beaten before: its yard is quiet and its chest was opened then.
			run.state = Camp.CLEARED
			run.chest = Chest.OPENED
		camps.append(run)


# --- The tick ---

func step() -> void:
	events.clear()
	if failed:
		return
	if _everyone_down():
		var fight := god_fight()
		if fight != null and fight.on_wipe():
			return
		failed = true
		events.append({"type": "fell"})
		return
	_count_kills()
	for run in camps:
		if run.field != null and run.woke and run.state == Camp.SPAWNED:
			run.field.step()
	for k in patrols.size():
		_walk_patrol(k)
	if tick % LOOK_EVERY == 0:
		_look_at_ambush()
		for k in camps.size():
			_look_at(k)
		for k in patrols.size():
			_look_at_patrol(k)
		_spring()
	tick += 1


## A party member's machine (OwnerSession, a guest): the host decides camps, bosses and kills and tells this machine
## when a hazard of theirs hurts its fighter (CombatSim.owner_hazard_sink); the Soak Spring heals whoever stands in it
## on this screen.
func step_victim() -> void:
	if sim.tick % LOOK_EVERY == 0:
		var keep := events.size()
		_spring()
		events.resize(keep)


func _everyone_down() -> bool:
	for p in players:
		if sim.fighters[p].status != FighterState.Status.KO:
			return false
	return true


## The nearest standing player to `at` (pixels): its distance, squared, -1 with none.
func _nearest_sq(at: Vector2i) -> int:
	var best := -1
	for p in players:
		var f := sim.fighters[p]
		if f.status == FighterState.Status.KO:
			continue
		var d := f.pos / CombatSim.UNITS_PER_PX - at
		if absi(d.x) > 6000 or absi(d.y) > 6000:
			continue
		var dd := d.x * d.x + d.y * d.y
		if best < 0 or dd < best:
			best = dd
	return best


func _within(at: Vector2i, px: int) -> bool:
	var d := _nearest_sq(at)
	return d >= 0 and d <= px * px


func _look_at(k: int) -> void:
	var camp: Dictionary = map.camps[k]
	var run: Dictionary = camps[k]
	match run.state:
		Camp.ASLEEP:
			if _within(camp.center, map.region.spawn_px):
				_spawn_camp(k)
		Camp.SPAWNED:
			_look_at_spawned(k, camp, run)


func _look_at_spawned(k: int, camp: Dictionary, run: Dictionary) -> void:
	var woke := -1 if not run.woke else 0
	if not run.woke:
		woke = _awake_member(run)
	if run.woke:
		pass
	elif woke < 0 and _within(camp.center, map.region.wake_px):
		woke = 0
		run.woke = true
		var near := _nearest_player(camp.center)
		for s in run.slots:
			if _alive(s):
				sim.fighters[s].dormant = false
				sim.fighters[s].provoked_by = near
		events.append({"type": "camp_woke", "camp": k})
	elif not run.woke and woke >= 0 and _any_dormant(run):
		run.woke = true
		# A hit soldier woke: its camp-mates get up with it.
		var by: int = sim.fighters[woke].provoked_by
		for s in run.slots:
			if _alive(s) and sim.fighters[s].dormant:
				sim.fighters[s].dormant = false
				sim.fighters[s].provoked_by = by
		events.append({"type": "camp_woke", "camp": k})
	if _within_any_member(run, map.region.despawn_px) or _within(camp.center, map.region.despawn_px):
		run.far = 0
	else:
		run.far += LOOK_EVERY
		if run.far >= map.region.despawn_ticks:
			_put_away(k)


func _awake_member(run: Dictionary) -> int:
	for s in run.slots:
		if _alive(s) and not sim.fighters[s].dormant:
			return s
	return -1


func _any_dormant(run: Dictionary) -> bool:
	for s in run.slots:
		if _alive(s) and sim.fighters[s].dormant:
			return true
	return false


func _within_any_member(run: Dictionary, px: int) -> bool:
	for s in run.slots:
		if _alive(s) and _within(sim.fighters[s].pos / CombatSim.UNITS_PER_PX, px):
			return true
	return false


func _nearest_player(at: Vector2i) -> int:
	var best := players[0]
	var best_d := -1
	for p in players:
		var d := sim.fighters[p].pos / CombatSim.UNITS_PER_PX - at
		var dd := d.x * d.x + d.y * d.y
		if best_d < 0 or dd < best_d:
			best = p
			best_d = dd
	return best


func _alive(slot: int) -> bool:
	if slot >= sim.fighters.size():
		return false
	var f := sim.fighters[slot]
	return f.status != FighterState.Status.KO or f.is_bones()


# --- Camps ---

func _spawn_camp(k: int) -> void:
	var camp: Dictionary = map.camps[k]
	var run: Dictionary = camps[k]
	run.slots = []
	run.far = 0
	run.woke = false
	run.field = null
	for s in camp.spawns:
		var level := mini(_level_of(s.rank) + hard_bonus(k), 30)
		var recipe := {"camp": k, "rank": s.rank, "level": level, "fighter": s.fighter, "tile": s.tile,
			"party": map.party_size, "pos": s.pos, "unit": s.get("unit", &""), "archer": s.get("archer", false)}
		var toward: Vector2i = camp.center - s.pos
		var slot := _place(stats_for(recipe), s.pos, Facing.from_offset(-toward.x, -toward.y))
		sim.fighters[slot].dormant = true
		recipes[slot] = recipe
		_counted.erase(slot)
		run.slots.append(slot)
	run.state = Camp.SPAWNED
	if camp.has("god"):
		# A god is awake from the first tick: the fight begins with its rest.
		run.field = _god_script().new(self, k, run.slots[0])
		run.woke = true
		for slot in run.slots:
			sim.fighters[slot].dormant = false
	elif camp.has("boss"):
		run.field = _boss_script().new(self, k, run.slots[0])
	events.append({"type": "camp_spawned", "camp": k})


## The levels a soldier of camp `k` gets above the monsters' level: a hard camp's bonus, else 0.
func hard_bonus(k: int) -> int:
	return map.region.hard_level_bonus if k >= 0 and map.camps[k].get("hard", false) else 0


## The level of a soldier of `rank`: the monster level moved by the theme's offset for the rank.
func _level_of(rank: StringName) -> int:
	if rank == &"boss":
		return clampi(map.monster_level + map.region.boss_level_offset, 1, 30)
	var offset := int(theme.rank_level_offset.get(rank, 0))
	return clampi(map.monster_level + offset, 1, 30)


## The stats of the soldier `recipe` describes, with the drops a world camp gives.
func stats_for(recipe: Dictionary) -> FighterStats:
	var stats := DungeonRunner.monster_stats(theme, recipe)
	var rank: StringName = recipe.rank
	if rank != &"fighter":
		stats.drop_coins = int(COINS.get(rank, 0))
		stats.coin_value = COIN_VALUE_PER_LEVEL * int(recipe.level)
	return stats


func _place(stats: FighterStats, at: Vector2i, facing: int) -> int:
	if not _free.is_empty():
		var slot: int = _free.pop_back()
		sim.replace_fighter(slot, stats, at, facing)
		return slot
	return sim.add_fighter(stats, at, facing)


## The camp's soldiers go back to sleep out of the world: their slots wait to be used again.
func _put_away(k: int) -> void:
	var run: Dictionary = camps[k]
	for s in run.slots:
		_park(s)
	run.slots = []
	run.state = Camp.ASLEEP
	run.far = 0
	run.woke = false
	run.field = null
	events.append({"type": "camp_reset", "camp": k})


## Slot `slot` (a fallen helper of a yard) is put away for good, its place free for the next.
func park(slot: int) -> void:
	for run in camps:
		run.slots.erase(slot)
	_park(slot)


func _park(slot: int) -> void:
	var f := sim.fighters[slot]
	sim.replace_fighter(slot, f.stats, PARKED_AT, 0)
	var parked := sim.fighters[slot]
	parked.health_milli = 0
	parked.status = FighterState.Status.KO
	parked.dormant = true
	recipes.erase(slot)
	_counted[slot] = true
	_free.append(slot)


## Every soldier that fell since the last tick counts once: a kill, its XP; a camp whose soldiers are all
## down is cleared and its chest is ready.
func _count_kills() -> void:
	for slot in recipes:
		var f := sim.fighters[slot]
		if f.status != FighterState.Status.KO or f.is_bones() or _counted.has(slot):
			continue
		var r: Dictionary = recipes[slot]
		if int(r.camp) >= 0 and _held(int(r.camp), slot):
			# A boss whose fall is not final yet (Gorrek and his twin): counted when the yard says so.
			continue
		_counted[slot] = true
		if HELPERS.has(r.rank) or map.region.helper_units.has(r.rank) or TrollBoss.HELPERS.has(r.rank):
			continue
		kills += 1
		if r.rank == &"fighter":
			fighters_beaten += 1
		var pool := XpRules.kill_pool(XP_CONFIG, r.rank, r.level, false, r.rank == &"fighter")
		xp += XpRules.kill_xp(XP_CONFIG, pool, r.level, _base_level, map.party_size)
		events.append({"type": "kill", "fighter": slot, "rank": r.rank, "camp": r.camp})
		if int(r.camp) >= 0:
			_check_cleared(int(r.camp))
		elif int(r.patrol) == AMBUSH_PATROL:
			_check_ambush_cleared()
		else:
			_check_patrol_cleared(int(r.patrol))


func _check_cleared(k: int) -> void:
	var run: Dictionary = camps[k]
	if run.state != Camp.SPAWNED:
		return
	var camp: Dictionary = map.camps[k]
	if camp.has("boss"):
		# A boss yard is won when the boss falls; whatever it called goes down with it.
		if _alive(run.slots[0]) or (run.field != null and not run.field.yard_won()):
			return
		for s in run.slots:
			if _alive(s):
				_counted[s] = true
				sim.hazard_hit(s, 999999)
		beaten.append(camp.boss)
		events.append({"type": "boss_beaten", "camp": k, "boss": camp.boss})
		if camp.has("god"):
			events.append({"type": "god_beaten", "camp": k, "boss": camp.boss})
	else:
		for s in run.slots:
			if _alive(s):
				return
	run.state = Camp.CLEARED
	if run.chest == Chest.NONE:
		run.chest = Chest.READY
	events.append({"type": "camp_cleared", "camp": k})


# --- Patrols ---

func _look_at_patrol(k: int) -> void:
	var run: Dictionary = patrols[k]
	var pt: Dictionary = map.patrols[k]
	match run.state:
		Camp.ASLEEP:
			if _within(pt.loop[0], map.region.spawn_px):
				_spawn_patrol(k)
		Camp.SPAWNED:
			if not run.hunting:
				var spotted := _spotter(run)
				if spotted >= 0 or _any_awake(run):
					_hunt(k, spotted)
			if _within_any_member(run, map.region.despawn_px):
				run.far = 0
			else:
				run.far += LOOK_EVERY
				if run.far >= map.region.despawn_ticks:
					_put_away_patrol(k)


func _spawn_patrol(k: int) -> void:
	var run: Dictionary = patrols[k]
	var pt: Dictionary = map.patrols[k]
	run.slots = []
	run.far = 0
	run.hunting = false
	run.at = pt.loop[0]
	run.leg = 1
	for s in pt.spawns:
		var recipe := {"camp": -1, "patrol": k, "rank": s.rank, "level": _level_of(s.rank), "fighter": &"",
			"tile": s.tile, "party": map.party_size, "pos": run.at + s.off, "unit": &"", "archer": s.get("archer", false)}
		var slot := _place(stats_for(recipe), run.at + s.off, 2)
		sim.fighters[slot].dormant = true
		recipes[slot] = recipe
		_counted.erase(slot)
		run.slots.append(slot)
	run.state = Camp.SPAWNED
	events.append({"type": "patrol_spawned", "patrol": k})


## A player within sight of the patrol's leader (its first living member), else -1.
func _spotter(run: Dictionary) -> int:
	var sight := map.region.patrol_sight_px
	for p in players:
		if sim.fighters[p].status == FighterState.Status.KO:
			continue
		var d: Vector2i = sim.fighters[p].pos / CombatSim.UNITS_PER_PX - run.at
		if d.x * d.x + d.y * d.y <= sight * sight:
			return p
	return -1


func _any_awake(run: Dictionary) -> bool:
	for s in run.slots:
		if _alive(s) and not sim.fighters[s].dormant:
			return true
	return false


func _hunt(k: int, who: int) -> void:
	var run: Dictionary = patrols[k]
	run.hunting = true
	var by := who if who >= 0 else _nearest_player(run.at)
	for s in run.slots:
		if _alive(s):
			sim.fighters[s].dormant = false
			sim.fighters[s].provoked_by = by
	events.append({"type": "patrol_spotted", "patrol": k})


## A patrol that is not hunting walks its loop there and back, `patrol_speed` pixels a tick.
func _walk_patrol(k: int) -> void:
	var run: Dictionary = patrols[k]
	if run.state != Camp.SPAWNED or run.hunting:
		return
	var pt: Dictionary = map.patrols[k]
	var target: Vector2i = pt.loop[run.leg]
	var d: Vector2i = target - run.at
	var len2 := d.x * d.x + d.y * d.y
	var speed := map.region.patrol_speed
	if len2 <= speed * speed:
		run.at = target
		run.leg = (run.leg + 1) % pt.loop.size()
	else:
		var len := CombatSim.isqrt(len2)
		run.at += Vector2i(d.x * speed / len, d.y * speed / len)
	var facing := Facing.from_offset(d.x, d.y)
	for i in run.slots.size():
		var s: int = run.slots[i]
		if _alive(s):
			sim.fighters[s].pos = (run.at + pt.spawns[i].off) * CombatSim.UNITS_PER_PX
			sim.fighters[s].facing = facing


func _put_away_patrol(k: int) -> void:
	var run: Dictionary = patrols[k]
	for s in run.slots:
		_park(s)
	run.slots = []
	run.state = Camp.ASLEEP
	run.far = 0
	run.hunting = false
	events.append({"type": "patrol_reset", "patrol": k})


func _check_patrol_cleared(k: int) -> void:
	var run: Dictionary = patrols[k]
	if run.state != Camp.SPAWNED:
		return
	for s in run.slots:
		if _alive(s):
			return
	run.state = Camp.CLEARED
	patrols_cleared += 1
	events.append({"type": "patrol_cleared", "patrol": k})


# --- The wandering ambush ---

func _look_at_ambush() -> void:
	if map.ambush.is_empty() or map.arena:
		return
	match ambush.state:
		Camp.ASLEEP:
			if tick >= int(ambush.due) and _party_afield():
				_spawn_ambush()
		Camp.SPAWNED:
			var slot := int(ambush.slot)
			if _within(sim.fighters[slot].pos / CombatSim.UNITS_PER_PX, map.region.despawn_px):
				ambush.far = 0
			else:
				ambush.far = int(ambush.far) + LOOK_EVERY
				if int(ambush.far) >= map.region.despawn_ticks:
					_put_away_ambush()


## Whether every standing player is out of the outpost's ring (the ambush never finds the safe place).
func _party_afield() -> bool:
	var any := false
	for p in players:
		var f := sim.fighters[p]
		if f.status == FighterState.Status.KO:
			continue
		any = true
		var d := f.pos / CombatSim.UNITS_PER_PX - map.outpost
		if d.x * d.x + d.y * d.y <= map.outpost_radius * map.outpost_radius:
			return false
	return any


func _spawn_ambush() -> void:
	var near_p := _nearest_player(map.outpost)
	var around: Vector2i = sim.fighters[near_p].pos / CombatSim.UNITS_PER_PX
	var at := _ambush_spot(around)
	var recipe := {"camp": -1, "patrol": AMBUSH_PATROL, "rank": &"fighter", "level": _level_of(&"fighter"),
		"fighter": map.ambush.fighter, "tile": Vector2i.ZERO, "party": map.party_size, "pos": at, "unit": &"", "archer": false}
	var toward := around - at
	var slot := _place(stats_for(recipe), at, Facing.from_offset(toward.x, toward.y))
	sim.fighters[slot].dormant = false
	sim.fighters[slot].provoked_by = _nearest_player(at)
	recipes[slot] = recipe
	_counted.erase(slot)
	ambush.slot = slot
	ambush.state = Camp.SPAWNED
	ambush.far = 0
	events.append({"type": "ambush", "fighter": map.ambush.fighter})


## Where the ambusher comes from: `ambush_distance_px` from `around`, from the seeded angle, turned on by an eighth
## of a circle until the spot is on open ground and clear of obstacles.
func _ambush_spot(around: Vector2i) -> Vector2i:
	var steps := CombatSim.ORBIT_STEPS
	var dist := map.region.ambush_distance_px
	var start: int = int(map.ambush.angle) * steps / 360
	for i in 8:
		var step := (start + i * steps / 8) % steps
		var spot := around + Vector2i(CombatSim.ORBIT_COS[step] * dist / 1000,
			CombatSim.ORBIT_COS[(step + steps * 3 / 4) % steps] * dist / 1000)
		if map.bounds().grow(-250).has_point(spot) and map.is_open(spot) and _clear_of_walls(spot):
			return spot
	for d in [Vector2i(dist, 0), Vector2i(-dist, 0), Vector2i(0, dist), Vector2i(0, -dist)]:
		if map.bounds().grow(-250).has_point(around + d) and map.is_open(around + d) and _clear_of_walls(around + d):
			return around + d
	return around


func _clear_of_walls(spot: Vector2i) -> bool:
	for o in map.obstacles:
		if o.rect.grow(60).has_point(spot):
			return false
	return true


func _put_away_ambush() -> void:
	if int(ambush.slot) >= 0 and ambush.state == Camp.SPAWNED:
		_park(int(ambush.slot))
	ambush.slot = -1
	ambush.state = Camp.ASLEEP
	ambush.far = 0
	ambush.due = tick + int(map.ambush.after)
	events.append({"type": "ambush_reset"})


func _check_ambush_cleared() -> void:
	if ambush.state == Camp.SPAWNED and not _alive(int(ambush.slot)):
		ambush.state = Camp.CLEARED
		events.append({"type": "ambush_cleared"})


## Whether camp `k` is a hard camp.
func is_hard(k: int) -> bool:
	return bool(map.camps[k].get("hard", false))


## Whether camp `k`'s boss holds the fall of `slot` back (its controller says so).
func _held(k: int, slot: int) -> bool:
	var field = camps[k].field
	return field != null and field.holds(slot)


## Slot `slot`, a fallen boss or helper, gets up again at `percent` of its Health where it lies.
func revive(slot: int, percent: int) -> void:
	var f := sim.fighters[slot]
	var at: Vector2i = f.pos / CombatSim.UNITS_PER_PX
	sim.replace_fighter(slot, stats_for(recipes[slot]), at, f.facing)
	var made := sim.fighters[slot]
	made.dormant = false
	made.health_milli = made.max_health() * 10 * percent
	_counted.erase(slot)


## A helper of camp `k`'s boss (a piglet, a ritual fire) comes into the yard at pixel `at`. Returns its slot. `as_rank`
## sets its level (a twin is as strong as a boss).
func add_minion(k: int, unit_id: StringName, at: Vector2i, as_rank := &"grunt") -> int:
	if _restoring:
		return -1
	var run: Dictionary = camps[k]
	var recipe := {"camp": k, "rank": unit_id, "level": _level_of(as_rank), "fighter": &"", "tile": Vector2i.ZERO,
		"party": map.party_size, "pos": at, "unit": &""}
	var boss_at: Vector2i = sim.fighters[run.slots[0]].pos / CombatSim.UNITS_PER_PX
	var toward := boss_at - at
	var slot := _place(stats_for(recipe), at, Facing.from_offset(toward.x, toward.y))
	sim.fighters[slot].dormant = not run.woke
	if run.woke:
		sim.fighters[slot].provoked_by = _nearest_player(at)
	recipes[slot] = recipe
	_counted.erase(slot)
	run.slots.append(slot)
	return slot


## Slot `slot`, a fallen helper, burns again at `at`.
func relight(k: int, slot: int, unit_id: StringName, at: Vector2i) -> void:
	var recipe := {"camp": k, "rank": unit_id, "level": _level_of(&"grunt"), "fighter": &"", "tile": Vector2i.ZERO,
		"party": map.party_size, "pos": at, "unit": &""}
	sim.replace_fighter(slot, stats_for(recipe), at, 0)
	sim.fighters[slot].dormant = false
	recipes[slot] = recipe
	_counted.erase(slot)


## What the Quartermaster asks for a restock of Health and Specials.
func restock_cost() -> int:
	return map.region.quartermaster_gold_per_level * map.monster_level


## Whether player `p` lacks Health or a ready Special.
func needs_restock(p: int) -> bool:
	var f := sim.fighters[p]
	return (f.health_milli < f.max_health() * 1000 or f.mana_milli < f.max_mana() * 1000
			or f.special_cd.any(func(c): return c > 0))


## Fills player `p` up (the gold is the caller's to take).
func restock(p: int) -> void:
	var f := sim.fighters[p]
	f.health_milli = f.max_health() * 1000
	f.mana_milli = f.max_mana() * 1000
	sim.reset_cooldowns(f)
	f.dodge_charges = sim.rules.dodge_charges
	events.append({"type": "restock", "fighter": p})


## Player `p` asks the Quartermaster in the sim (an online party): when they stand at him, lack something and the
## party's coin pool holds the price, he takes it from the pool and fills them up. Returns whether he did.
func restock_from_pool(p: int) -> bool:
	if map.arena or not near(p, map.quartermaster, 100) or not needs_restock(p):
		return false
	var cost := restock_cost()
	if sim.gold < cost:
		return false
	sim.gold -= cost
	restock(p)
	return true


## Bounty `i` is done and not yet claimed.
func bounty_ready(i: int) -> bool:
	return not bounties_claimed[i] and WorldBounties.done(self, bounties[i])


## The god's fight when this is a god's arena (else null).
func god_fight() -> GodFight:
	for run in camps:
		if run.field is GodFight:
			return run.field
	return null


## The party stands up at the spawn with full Health (a checkpoint of a god's fight): the camps stay as they are.
func stand_party_up() -> void:
	for i in players.size():
		if not seated[i]:
			continue
		var f := sim.fighters[players[i]]
		sim.replace_fighter(players[i], f.stats, map.spawn + Vector2i(60 * i, 0), 6)
	failed = false


## How many of the region's field bosses are down: the braziers lit.
func braziers_lit() -> int:
	var n := 0
	for id in map.region.boss_camps:
		if beaten.has(id):
			n += 1
	return n


## The Hoard Gate stands open once every brazier burns.
func hoard_gate_open() -> bool:
	return braziers_lit() >= map.region.boss_camps.size()


# --- The boss flames ---

## How near a flame or a brazier a player stands to use it (pixels), and how near a player must stand to be carried.
const FLAME_USE_PX := 120
const FLAME_PARTY_PX := 600

## The camp index of the field boss number `b` (in `region.boss_camps` order), -1 for none.
func boss_camp(b: int) -> int:
	if b < 0 or b >= map.region.boss_camps.size():
		return -1
	for k in map.camps.size():
		if map.camps[k].get("boss", &"") == map.region.boss_camps[b] and not map.camps[k].has("god"):
			return k
	return -1


## Whether boss `b`'s flame can be used: it is beaten and no monster of its yard is awake.
func flame_ready(b: int) -> bool:
	if map.arena or b >= map.flames.size() or not beaten.has(map.region.boss_camps[b]):
		return false
	var k := boss_camp(b)
	return k >= 0 and _awake_member(camps[k]) < 0


## What player `p` stands at: the flame of boss `b` (returns b) or its brazier (returns b + 100), -1 for neither.
func flame_spot(p: int) -> int:
	for b in map.flames.size():
		if near(p, map.flames[b], FLAME_USE_PX):
			return b
		if b < map.braziers.size() and near(p, map.braziers[b], FLAME_USE_PX):
			return b + 100
	return -1


## Where a ride from `spot` (see `flame_spot`) lands: beside the brazier at the hub, or beside the boss's flame.
func flame_landing(spot: int) -> Vector2i:
	if spot >= 100:
		var f: Vector2i = map.flames[spot - 100]
		return f + Vector2i(0, -FLAME_USE_PX if f.y > 0 else FLAME_USE_PX)
	return map.braziers[spot] + Vector2i(0, FLAME_USE_PX)


## Player `p` pressed Interact at a flame or a lit brazier: every standing player within FLAME_PARTY_PX of `p` is carried
## to the other end. A boss's flame needs its boss beaten (its brazier burns), and no monster of its yard awake.
## Returns whether the ride happened. A party's other machines are told by the owner session's push notes
## (`owner_push_sink`), a lockstep game moves them all itself.
func ride_flame(p: int) -> bool:
	if map.arena or not _standing(p):
		return false
	var spot := flame_spot(p)
	if spot < 0:
		return false
	var b := spot % 100
	if not flame_ready(b):
		return false
	var origin: Vector2i = sim.fighters[p].pos / CombatSim.UNITS_PER_PX
	var landing := flame_landing(spot)
	var carried: Array[int] = []
	for q in players:
		if _standing(q) and (q == p or (sim.fighters[q].pos / CombatSim.UNITS_PER_PX - origin).length_squared() <= FLAME_PARTY_PX * FLAME_PARTY_PX):
			carried.append(q)
	for i in carried.size():
		var f := sim.fighters[carried[i]]
		var to := landing + Vector2i(70 * ((i % 3) - 1), 50 * (i / 3))
		var from: Vector2i = f.pos / CombatSim.UNITS_PER_PX
		f.pos = to * CombatSim.UNITS_PER_PX
		if sim.owner_push_sink.is_valid():
			sim.owner_push_sink.call(carried[i], to.x - from.x, to.y - from.y)
	events.append({"type": "flame_ride", "fighter": p, "boss": map.region.boss_camps[b], "to": landing, "carried": carried.size(),
		"from": origin})
	return true


func _standing(p: int) -> bool:
	return p in players and sim.fighters[p].status != FighterState.Status.KO and seated[players.find(p)]


# --- Chests, the waypoint and the landmarks ---

## Whether player `p` (a fighter slot) stands within use reach of pixel `at`.
func near(p: int, at: Vector2i, px := 0) -> bool:
	var reach := px if px > 0 else map.region.use_px
	var d := sim.fighters[p].pos / CombatSim.UNITS_PER_PX - at
	return d.x * d.x + d.y * d.y <= reach * reach


## The camp whose ready chest player `p` stands at, else -1.
func chest_at(p: int) -> int:
	for k in camps.size():
		if camps[k].chest == Chest.READY and near(p, map.camps[k].chest):
			return k
	return -1


func open_chest(k: int) -> bool:
	if camps[k].chest != Chest.READY:
		return false
	camps[k].chest = Chest.OPENED
	chests_opened.append(k)
	events.append({"type": "chest_opened", "camp": k})
	return true


## A fall: the chests of cleared camps that nobody opened are lost (Proposed, open-world.md decision 4); the gold
## and XP are kept. The party stands up at the outpost.
func lose_unopened_chests() -> int:
	var lost := 0
	for run in camps:
		if run.chest == Chest.READY:
			run.chest = Chest.LOST
			lost += 1
	return lost


## The party gets up at the outpost with full Health after a fall.
func respawn_party() -> void:
	for i in players.size():
		if not seated[i]:
			continue
		var f := sim.fighters[players[i]]
		sim.replace_fighter(players[i], f.stats, map.spawn + Vector2i(60 * i, 0), 6)
	failed = false
	# Soldiers hunting a fallen player lose them and go back to their camps asleep.
	for k in camps.size():
		if camps[k].state == Camp.SPAWNED:
			_put_away(k)
	for k in patrols.size():
		if patrols[k].state == Camp.SPAWNED:
			_put_away_patrol(k)
	if ambush.state == Camp.SPAWNED:
		_put_away_ambush()


func _spring() -> void:
	for p in players:
		var f := sim.fighters[p]
		if f.status == FighterState.Status.KO or not near(p, map.spring, map.region.spring_radius):
			continue
		var healed := sim.heal(f, f.max_health() * 10 * map.region.spring_heal_percent * LOOK_EVERY / 60 / 1)
		if healed > 0:
			events.append({"type": "spring", "fighter": p})


## The camps cleared so far.
func cleared_count() -> int:
	var n := 0
	for run in camps:
		if run.state == Camp.CLEARED:
			n += 1
	return n


## Soldiers in the world now (asleep or awake).
func alive_count() -> int:
	var n := 0
	for slot in recipes:
		if recipes[slot].camp >= 0 and _alive(slot):
			n += 1
	return n


## Everything the runner keeps that the sim doesn't, for rollback netcode (WorldGame saves it with the sim). The chests
## (`chest`, `chests_opened`) are left out, like a dungeon's: opening one is a menu of its own player's and never
## changes the sim, so a rollback must not undo it.
func save() -> Dictionary:
	var camp_states: Array[Dictionary] = []
	for run in camps:
		var d := {}
		for key in run:
			if key == "chest":
				continue
			elif key == "field":
				d[key] = null if run.field == null else {"obj": run.field, "state": WorldSnap.read(run.field)}
			else:
				d[key] = run[key].duplicate(true) if (run[key] is Array or run[key] is Dictionary) else run[key]
		camp_states.append(d)
	return {"camps": camp_states, "patrols": patrols.duplicate(true),
		"vars": WorldSnap.read(self, ["map", "theme", "sim", "players", "events", "camps", "patrols",
			"chests_opened", "bounties", "bounties_claimed", "mast_lit"])}


func load(state: Dictionary) -> void:
	for k in camps.size():
		var saved: Dictionary = state.camps[k]
		var run: Dictionary = camps[k]
		for key in saved:
			if key == "field":
				if saved.field == null:
					run.field = null
				elif saved.field.has("obj"):
					WorldSnap.write(saved.field.obj, saved.field.state)
					run.field = saved.field.obj
				else:
					# From text (a newcomer's game, or the host's world state on a guest's): the boss's controller is made
					# again once, then set to the saved state (a controller that stands is only written to: a god's fight
					# that began again would heal the party and put its helpers away each time).
					var made: FieldBoss = run.field if run.field != null else _make_field(k, int(saved.slots[0]))
					WorldSnap.write(made, saved.field.state)
					run.field = made
			else:
				run[key] = saved[key].duplicate(true) if (saved[key] is Array or saved[key] is Dictionary) else saved[key]
	patrols.assign(state.patrols.duplicate(true))
	WorldSnap.write(self, state.vars)
	events.clear()


## `save()` as plain values that can travel as text: a boss's controller is its state alone.
static func packable(saved: Dictionary) -> Dictionary:
	var camp_states: Array = []
	for d in saved.camps:
		var one: Dictionary = d.duplicate()
		if one.get("field") != null:
			one.field = {"state": WorldSnap.plain(one.field.state)}
		camp_states.append(one)
	return {"camps": camp_states, "patrols": saved.patrols, "vars": WorldSnap.plain(saved.vars)}


## The controller of camp `k`'s boss (slot `slot`), new.
func _make_field(k: int, slot: int) -> FieldBoss:
	_restoring = true
	var made: FieldBoss = (_god_script() if map.camps[k].has("god") else _boss_script()).new(self, k, slot)
	_restoring = false
	return made


## The script of the region's field bosses, and of its god's fight (the Scrapmoor's goblins when none is set).
func _boss_script() -> Script:
	return map.region.boss_script if map.region.boss_script != null else FieldBoss


func _god_script() -> Script:
	return map.region.god.fight_script if map.region.god.fight_script != null else SkrabbaFight


func checksum() -> int:
	var parts: Array[String] = []
	for run in camps:
		parts.append("%d%s" % [run.state, run.slots])
	for run in camps:
		if run.field != null:
			parts.append(str(run.field.checksum()))
	for run in patrols:
		parts.append("%d%d%s%s" % [run.state, int(run.hunting), run.slots, run.at])
	parts.append("%d%d%d" % [ambush.state, ambush.slot, ambush.due])
	return ("%s|%d|%d|%d|%d|%d|%d" % [parts, kills, xp, tick, 0, beaten.size(), patrols_cleared]).hash()
