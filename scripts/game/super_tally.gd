class_name SuperTally
extends RefCounted
## Counts what a player does in a run for their quests (skill rework 2): with
## their Super, for its locked modifiers (SuperMods, step 2b): times used,
## enemies defeated with it (their last hit from the player was the Super) and
## whether it landed on a boss; and the Skill quests' counters (SkillQuests,
## step 4): hits by weapon type (bare hands for Fists and Neutral Skills),
## hits taken in Hyperarmor, hits on Marked enemies, familiar hits and Health
## healed, enemies defeated by race and bosses beaten (a kill counts for the
## whole party); and since Skill quests v3 (docs/design/skill-quests.md) what
## the player does: guards, parries and Perfect parries, evades, hits taken,
## comebacks from under 25% Health, Combo chains finished and chain kills,
## poise breaks, multi-hits, far hits, statuses inflicted by id, Specials cast
## and their hits, Supers used, kills (all, Champions or Elites, by race),
## each Skill's hits and casts (`use:<id>`, `cast:<id>`), floors cleared, and
## the best of one run of each (`best:<counter>`, written by save_into). A
## scene turns it on (`enabled`), ArenaView
## feeds it every tick, and the run's end writes it into the character
## (`save_into`). View side: reads the sim's state and events, never changes them.

var enabled := false
## The share (percent) of a Skill quest counter this mode adds: Survivor runs
## set SURVIVOR_SHARE, as their hordes give far more hits, kills and Supers a
## minute than a dungeon (tools/skill_quest_rates.gd). Bosses met and beaten
## always count in full.
var share_percent := 100
const SURVIVOR_SHARE := 25
## Deeds that are the mode itself, always counted in full.
const FULL_COUNTERS := ["survivor_minutes", "duel_wins", "floors", "floors_clean"]
## Skill quests v3 (Proposed): a comeback is falling under LOW_PERCENT of max
## Health and getting back over BACK_PERCENT without falling; a far hit lands
## FAR_PX or more from the target (body edges); a multi-hit is one move hitting
## MULTI_TARGETS or more enemies.
const LOW_PERCENT := 25
const BACK_PERCENT := 50
const FAR_PX := 200
const MULTI_TARGETS := 3
## Counters with no best-of-one-run kept (they are per Skill, race or boss).
const NO_BEST_PREFIXES := ["use:", "cast:", "boss_", "seen_", "kills_", "best:"]


## A counter that grows by one each minute the player is alive in the run
## ("survivor_minutes" in Survivor runs, "" for none).
var minute_counter := ""
var _alive_ticks := 0


## Counts `n` more of a deed (survivor_minutes, duel_wins) for this run.
func count_deed(counter: String, n: int) -> void:
	if enabled:
		_count(counter, n)
## The Super's id -> [uses, kills, boss hits].
var counts := {}
## Skill experience (trinity step 6b): the Skill's data file -> the damage and healing its hits and
## heals did this run, and what the run's end made of it (`save_into`): the Skills that gained
## levels, as [name, level].
var xp_counts := {}
var skill_ups: Array = []
var _serial := -1
## Target -> the id of the Super whose hit was the player's last on it ("" for another move).
var _last_hit := {}
## Super casts started this run, the cast whose hit was the player's last on
## each target, the kills of each cast, and the most one cast defeated
## (`best:super_cast_kills`, a feat).
var _super_cast := 0
var _last_cast := {}
var _cast_kills := {}
var best_cast_kills := 0
## Target -> whether the player's last hit on it was the Combo chain's last hit.
var _last_chain := {}
## What the run counted in all, never cleared by save_into (for the bests).
var run_counts := {}
## Whether the player fell this run (a floor cleared "without falling" needs not).
var fell := false
var _low := false
var _chain_serial := -1
## Fighter index -> whether it was in hitstun when last observed (poise breaks).
var _was_stunned := {}
## A move's key -> the enemies it hit (multi-hits), and the keys already counted.
var _multi := {}
var _multi_done := {}
## The Skill quests' counters (SkillQuests) -> how much they grew this run.
var quest_counts := {}
## How many fighters the sim had when bosses were last looked for, and the
## bosses already met this run (a boss trophy's name shows once met).
var _seen_size := 0
var _seen := {}
## The Skills learned when the counts were last saved (for the run's summary).
var learned: Array[ActionData] = []
const TYPE_COUNTERS := {
	ActionData.WeaponClass.MELEE: "hits_melee", ActionData.WeaponClass.RANGED: "hits_ranged",
	ActionData.WeaponClass.MAGIC: "hits_magic", ActionData.WeaponClass.HOLY: "hits_holy",
}


func observe(sim: CombatSim, me: int, events: Array[Dictionary]) -> void:
	if not enabled or sim == null or me < 0 or me >= sim.fighters.size():
		return
	var f := sim.fighters[me]
	if minute_counter != "" and f.status != FighterState.Status.KO:
		_alive_ticks += 1
		if _alive_ticks >= 3600:
			_alive_ticks = 0
			_count(minute_counter, 1)
	if sim.fighters.size() != _seen_size:
		_seen_size = sim.fighters.size()
		for foe in sim.fighters:
			var st := foe.stats
			if st.team != f.stats.team and st.is_boss() and st.unit != null and not _seen.has(st.unit.id):
				_seen[st.unit.id] = true
				_count("seen_%s" % st.unit.id, 1)
	var skills := {}
	for s in f.specials() + f.supers():
		var stage: ActionData = s
		for n in 6:
			if stage == null:
				break
			skills[stage.id] = s
			if stage.trail_action:
				skills[stage.trail_action.id] = s
			stage = stage.next_action
	var ids := {}
	for s in f.supers():
		if s != null:
			var stage := s
			for n in 6:
				if stage == null:
					break
				ids[stage.id] = s.id
				if stage.trail_action:
					ids[stage.trail_action.id] = s.id
				stage = stage.next_action
	if f.status == FighterState.Status.ACTION and f.action != null and f.action_serial != _serial:
		_serial = f.action_serial
		if f.action.is_gauge_move and ids.get(f.action.id, &"") == f.action.id:
			_add(f.action.id, 0)
			_count("supers_used", 1)
			_super_cast += 1
			_count("cast:%s" % f.action.id, 1)
		elif f.action.is_special and skills.get(f.action.id, null) == f.action:
			_count("specials_cast", 1)
			_count("cast:%s" % f.action.id, 1)
	_watch_health(f)
	var enders := _chain_enders(sim, f)
	var hit_now := {}
	for e in events:
		match e.type:
			"hit":
				var t: int = e.get("target", -1)
				var valid := t >= 0 and t < sim.fighters.size()
				if t == me and e.get("attacker", -1) != me:
					_count("hits_taken", 1)
					if sim.hyperarmor_of(f) > 0:
						_count("armored_hits", 1)
				if e.get("attacker", -1) != me or not valid:
					continue
				var foe := sim.fighters[t]
				if not CombatSim.hostile(f, foe):
					continue
				hit_now[t] = true
				var action: StringName = e.get("action", &"")
				var skill: ActionData = skills.get(action, null)
				_count_hit(f, skill)
				if skill != null:
					_count_xp(skill, int(e.get("damage", 0)))
					_count("use:%s" % skill.id, 1)
					if skill.is_special:
						_count("special_hits", 1)
				if foe.mark_percent > 0:
					_count("mark_hits", 1)
				if sim.gap_px(f, foe) >= FAR_PX:
					_count("far_hits", 1)
				var chain := enders.has(action)
				_last_chain[t] = chain
				if chain and f.action_serial != _chain_serial:
					_chain_serial = f.action_serial
					_count("chains", 1)
				if _broke_poise(foe, t):
					_count("poise_breaks", 1)
				_count_multi(f, action, t, sim.tick)
				var sup: StringName = ids.get(action, &"")
				_last_hit[t] = sup
				if sup != &"":
					_last_cast[t] = _super_cast
				if sup != &"" and foe.stats.is_boss():
					if int(counts.get(sup, [0, 0, 0])[2]) == 0:
						_add(sup, 2)
			"block":
				if e.get("target", -1) == me and e.get("attacker", -1) != me:
					_count("guards", 1)
			"parry":
				if e.get("target", -1) == me and e.get("attacker", -1) != me:
					_count("guards", 1)
					_count("parries", 1)
					if e.get("perfect", false):
						_count("perfect_parries", 1)
			"evade":
				if e.get("target", -1) == me and e.get("attacker", -1) != me:
					_count("evades", 1)
			"status":
				# The sim's status event names no attacker: it follows the hit
				# that put it on, in the same tick.
				if hit_now.has(e.get("target", -1)):
					_count("status_%s" % e.get("status", &""), 1)
			"heal":
				if e.get("healer", -1) == me or (e.get("target", -1) == me and not e.has("healer")):
					_count("healed", int(e.get("amount", 0)))
				if e.get("healer", e.get("caster", -1)) == me and skills.has(e.get("action", &"")):
					_count_xp(skills[e.action], int(e.get("amount", 0)))
			"ko":
				var t: int = e.get("target", -1)
				if t == me:
					fell = true
				_count_kill(sim, f, t)
				var sup: StringName = _last_hit.get(t, &"")
				if sup != &"" and t != me:
					_add(sup, 1)
					_count("super_kills", 1)
					# The most enemies one Super cast defeated (a feat).
					var cast: int = _last_cast.get(t, -1)
					_cast_kills[cast] = int(_cast_kills.get(cast, 0)) + 1
					best_cast_kills = maxi(best_cast_kills, int(_cast_kills[cast]))
					if _cast_kills.size() > 8:
						_cast_kills = {cast: _cast_kills[cast]}
				if _last_chain.get(t, false) and t != me:
					_count("chain_kills", 1)
				_last_hit.erase(t)
				_last_chain.erase(t)
				_last_cast.erase(t)
	for i in sim.fighters.size():
		_was_stunned[i] = sim.fighters[i].status == FighterState.Status.HITSTUN


## The action ids of `f`'s Combo chain's last hit (the heavy, with its stages).
func _chain_enders(sim: CombatSim, f: FighterState) -> Dictionary:
	var out := {}
	var w := sim.weapon_of(f)
	var stage: ActionData = w.heavy_attack if w != null else null
	for n in 6:
		if stage == null:
			break
		out[stage.id] = true
		stage = stage.next_action
	return out


## A comeback: under LOW_PERCENT of max Health, then back over BACK_PERCENT
## without falling. A fall marks the run (`fell`).
func _watch_health(f: FighterState) -> void:
	if f.status == FighterState.Status.KO:
		_low = false
		fell = true
		return
	var max_milli := f.max_health() * 1000
	if f.health_milli * 100 < max_milli * LOW_PERCENT:
		_low = true
	elif _low and f.health_milli * 100 >= max_milli * BACK_PERCENT:
		_low = false
		_count("comebacks", 1)


## Whether the player's hit just broke `foe`'s poise: it flinched out of no
## hitstun. A Grunt flinches at any hit, a boss never: only a Champion, an
## Elite, a Fighter or a player counts.
func _broke_poise(foe: FighterState, t: int) -> bool:
	if foe.status != FighterState.Status.HITSTUN or _was_stunned.get(t, false) or foe.stats.is_boss():
		return false
	var unit := foe.stats.unit
	if unit == null:
		return true
	return unit.category == UnitData.Category.FIGHTER or int(unit.rank) >= 1 or int(foe.stats.rank) >= 1


## One move hitting MULTI_TARGETS or more enemies counts once: a melee swing
## (the player's action) by its serial, a projectile's hits within one tick.
func _count_multi(f: FighterState, action: StringName, t: int, tick: int) -> void:
	var key := ""
	if f.status == FighterState.Status.ACTION and f.action != null and f.action.id == action:
		key = "%s|%d" % [action, f.action_serial]
	else:
		key = "%s@%d" % [action, tick]
	if _multi_done.has(key):
		return
	if _multi.size() > 16:
		_multi.clear()
	var hit: Dictionary = _multi.get(key, {})
	hit[t] = true
	_multi[key] = hit
	if hit.size() >= MULTI_TARGETS:
		_multi.erase(key)
		if _multi_done.size() > 16:
			_multi_done.clear()
		_multi_done[key] = true
		_count("multi_hits", 1)


## A floor cleared: a floor, and a clean one when the player never fell.
func floor_cleared() -> void:
	if enabled:
		_count("floors", 1)
		if not fell:
			_count("floors_clean", 1)


## A hit by `f` with Skill `skill` (null: a weapon attack): its weapon type's
## counter, or bare hands; a familiar's too.
func _count_hit(f: FighterState, skill: ActionData) -> void:
	if skill != null:
		_count(TYPE_COUNTERS.get(skill.required_class, "hits_bare"), 1)
		var stage := skill
		for n in 6:
			if stage == null:
				break
			if stage.projectile != null and stage.projectile.familiar:
				_count("familiar_hits", 1)
				break
			stage = stage.next_action
		return
	var w: WeaponData = f.stats.weapon
	if w == null or w.id == &"fists":
		_count("hits_bare", 1)
		return
	# A two-type weapon (a Flail is Melee and Holy) counts for both its types
	# (Ricardo, 2026-11-04).
	var typed := false
	for c in TYPE_COUNTERS:
		if w.has_type(c):
			_count(TYPE_COUNTERS[c], 1)
			typed = true
	if not typed:
		_count("hits_bare", 1)


## An enemy of `f` defeated (by anyone: a kill counts for the whole party):
## its race's counter, and its boss trophy's.
func _count_kill(sim: CombatSim, f: FighterState, t: int) -> void:
	if t < 0 or t >= sim.fighters.size():
		return
	var foe := sim.fighters[t].stats
	if sim.fighters[t] == f or not CombatSim.hostile(f, sim.fighters[t]):
		return
	_count("kills", 1)
	var elite := int(foe.rank) in [FighterStats.Rank.CHAMPION, FighterStats.Rank.ELITE] \
		or (foe.unit != null and foe.unit.category == UnitData.Category.SOLDIER and int(foe.unit.rank) in [1, 2])
	if elite:
		_count("kills_elite", 1)
	if foe.race != null and foe.race.id != &"human":
		_count("kills_%s" % foe.race.id, 1)
		if elite:
			_count("kills_elite_%s" % foe.race.id, 1)
	if foe.is_boss() and foe.unit != null:
		_count("boss_%s" % foe.unit.id, 1)


## A Skill's hit or heal: its damage or healing is its experience (a Skill levels by use).
func _count_xp(skill: ActionData, amount: int) -> void:
	if amount > 0 and skill != null and SkillUpgrades.has_tree(skill):
		xp_counts[skill.data_path()] = int(xp_counts.get(skill.data_path(), 0)) + amount


func _count(counter: String, n: int) -> void:
	if n > 0:
		quest_counts[counter] = int(quest_counts.get(counter, 0)) + n
		run_counts[counter] = int(run_counts.get(counter, 0)) + n


func _add(id: StringName, what: int) -> void:
	var c: Array = counts.get(id, [0, 0, 0])
	c[what] += 1
	counts[id] = c


## Adds the counts to `sheet`'s quest flags (SuperMods.counter keys). True
## when something was counted.
func save_into(sheet: CharacterSheet) -> bool:
	if sheet == null or (counts.is_empty() and quest_counts.is_empty() and best_cast_kills == 0 and xp_counts.is_empty()):
		return false
	var leveled := false
	for path in xp_counts:
		var gained := sheet.add_skill_xp(str(path), int(xp_counts[path]) * share_percent / 100)
		if gained > 0:
			leveled = true
			var skill := load(str(path)) as ActionData
			skill_ups.append([skill.display_name if skill != null else str(path), sheet.skill_levels().get(path, 1)])
	xp_counts.clear()
	if leveled:
		SoundPlayer.sfx(&"skill_level_up")
	for counter in quest_counts:
		SkillQuests.add_share(sheet, counter, int(quest_counts[counter]), share_of(counter))
	quest_counts.clear()
	# The feats: the best of one run (this run's whole count so far, at its share).
	for counter in run_counts:
		if NO_BEST_PREFIXES.any(func(p): return str(counter).begins_with(p)):
			continue
		var best := int(run_counts[counter]) * share_of(counter) / 100
		var key := SkillQuests.PREFIX + "best:" + str(counter)
		if best > int(sheet.quest_flags.get(key, 0)):
			sheet.quest_flags[key] = best
	# One Super cast is one cast, whatever the mode's share.
	var cast_key := SkillQuests.PREFIX + "best:super_cast_kills"
	if best_cast_kills > int(sheet.quest_flags.get(cast_key, 0)):
		sheet.quest_flags[cast_key] = best_cast_kills
	learned.append_array(SkillQuests.learn_earned(sheet))
	var keys := ["super_use", "super_kill", "super_boss"]
	for id in counts:
		for k in 3:
			var n: int = counts[id][k]
			if n <= 0:
				continue
			var key := "%s:%s" % [keys[k], id]
			sheet.quest_flags[key] = int(sheet.quest_flags.get(key, 0)) + n
	counts.clear()
	return true


## The share of `counter` this run adds: bosses met and beaten count in full.
func share_of(counter: String) -> int:
	if counter.begins_with("boss_") or counter.begins_with("seen_") or counter in FULL_COUNTERS:
		return 100
	return share_percent


## The run's summary line for the Skills learned and the Skills that gained levels, "" for none.
func learned_note() -> String:
	var parts := PackedStringArray()
	if not learned.is_empty():
		parts.append("Learned: " + ", ".join(learned.map(func(a: ActionData): return a.display_name)) + " (see the Skill book)")
	if not skill_ups.is_empty():
		parts.append("Skill levels: " + ", ".join(skill_ups.map(func(u): return "%s %d" % [u[0], u[1]])))
	return "\n".join(parts)
