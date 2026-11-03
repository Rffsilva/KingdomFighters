class_name SuperTally
extends RefCounted
## Counts what a player does with their Super in a run, for its locked
## modifiers' quests (SuperMods, skill rework 2 step 2b): times used, enemies
## defeated with it (their last hit from the player was the Super) and
## whether it landed on a boss. A scene turns it on (`enabled`), ArenaView
## feeds it every tick, and the run's end writes it into the character
## (`save_into`). View side: reads the sim's state and events, never changes them.

var enabled := false
## The Super's id -> [uses, kills, boss hits].
var counts := {}
var _serial := -1
## Target -> the id of the Super whose hit was the player's last on it ("" for another move).
var _last_hit := {}


func observe(sim: CombatSim, me: int, events: Array[Dictionary]) -> void:
	if not enabled or sim == null or me < 0 or me >= sim.fighters.size():
		return
	var f := sim.fighters[me]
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
	for e in events:
		match e.type:
			"hit":
				if e.get("attacker", -1) != me:
					continue
				var t: int = e.get("target", -1)
				var sup: StringName = ids.get(e.get("action", &""), &"")
				_last_hit[t] = sup
				if sup != &"" and t >= 0 and t < sim.fighters.size() and sim.fighters[t].stats.is_boss():
					if int(counts.get(sup, [0, 0, 0])[2]) == 0:
						_add(sup, 2)
			"ko":
				var t: int = e.get("target", -1)
				var sup: StringName = _last_hit.get(t, &"")
				if sup != &"" and t != me:
					_add(sup, 1)
				_last_hit.erase(t)


func _add(id: StringName, what: int) -> void:
	var c: Array = counts.get(id, [0, 0, 0])
	c[what] += 1
	counts[id] = c


## Adds the counts to `sheet`'s quest flags (SuperMods.counter keys). True
## when something was counted.
func save_into(sheet: CharacterSheet) -> bool:
	if sheet == null or counts.is_empty():
		return false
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
