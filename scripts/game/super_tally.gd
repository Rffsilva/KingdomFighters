class_name SuperTally
extends RefCounted
## Counts what a player does in a run for their quests (skill rework 2): with
## their Super, for its locked modifiers (SuperMods, step 2b): times used,
## enemies defeated with it (their last hit from the player was the Super) and
## whether it landed on a boss; and the Skill quests' counters (SkillQuests,
## step 4): hits by weapon type (bare hands for Fists and Neutral Skills),
## hits taken in Hyperarmor, hits on Marked enemies, familiar hits and Health
## healed, Supers used, enemies defeated by race and bosses beaten (a
## kill counts for the whole party). A scene turns it on (`enabled`), ArenaView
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
const FULL_COUNTERS := ["survivor_minutes", "duel_wins"]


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
var _serial := -1
## Target -> the id of the Super whose hit was the player's last on it ("" for another move).
var _last_hit := {}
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
	for e in events:
		match e.type:
			"hit":
				if e.get("target", -1) == me and sim.hyperarmor_of(f) > 0:
					_count("armored_hits", 1)
				if e.get("attacker", -1) != me:
					continue
				var t: int = e.get("target", -1)
				_count_hit(f, skills.get(e.get("action", &""), null))
				if t >= 0 and t < sim.fighters.size() and sim.fighters[t].mark_percent > 0:
					_count("mark_hits", 1)
				var sup: StringName = ids.get(e.get("action", &""), &"")
				_last_hit[t] = sup
				if sup != &"" and t >= 0 and t < sim.fighters.size() and sim.fighters[t].stats.is_boss():
					if int(counts.get(sup, [0, 0, 0])[2]) == 0:
						_add(sup, 2)
			"parry":
				if e.get("target", -1) == me and e.get("perfect", false):
					_count("perfect_parries", 1)
			"heal":
				if e.get("healer", -1) == me or (e.get("target", -1) == me and not e.has("healer")):
					_count("healed", int(e.get("amount", 0)))
			"ko":
				var t: int = e.get("target", -1)
				_count_kill(sim, f, t)
				var sup: StringName = _last_hit.get(t, &"")
				if sup != &"" and t != me:
					_add(sup, 1)
				_last_hit.erase(t)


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
	for c in TYPE_COUNTERS:
		if w.has_type(c):
			_count(TYPE_COUNTERS[c], 1)
			return
	_count("hits_bare", 1)


## An enemy of `f` defeated (by anyone: a kill counts for the whole party):
## its race's counter, and its boss trophy's.
func _count_kill(sim: CombatSim, f: FighterState, t: int) -> void:
	if t < 0 or t >= sim.fighters.size():
		return
	var foe := sim.fighters[t].stats
	if foe.team == f.stats.team:
		return
	if foe.race != null and foe.race.id != &"human":
		_count("kills_%s" % foe.race.id, 1)
	if foe.is_boss() and foe.unit != null:
		_count("boss_%s" % foe.unit.id, 1)


func _count(counter: String, n: int) -> void:
	if n > 0:
		quest_counts[counter] = int(quest_counts.get(counter, 0)) + n


func _add(id: StringName, what: int) -> void:
	var c: Array = counts.get(id, [0, 0, 0])
	c[what] += 1
	counts[id] = c


## Adds the counts to `sheet`'s quest flags (SuperMods.counter keys). True
## when something was counted.
func save_into(sheet: CharacterSheet) -> bool:
	if sheet == null or (counts.is_empty() and quest_counts.is_empty()):
		return false
	for counter in quest_counts:
		SkillQuests.add_share(sheet, counter, int(quest_counts[counter]), share_of(counter))
	quest_counts.clear()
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


## The run's summary line for the Skills learned, "" for none.
func learned_note() -> String:
	if learned.is_empty():
		return ""
	return "Learned: " + ", ".join(learned.map(func(a: ActionData): return a.display_name)) + " (see the Skill book)"
