class_name TutorialRunner
extends RefCounted
## Plays one tutorial lesson (LessonData): builds the sim with the lesson's
## fighters, presses the opponent's buttons on its timer, steps the sim and
## watches its events and state to tell when the current step's goal is met.
## It only reads the sim, like the view: the rules are the same as anywhere
## else. Headless, so tests can play every lesson's demo.
##
## The player is fighters[0], the opponent fighters[1].

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## Pixels from a wall that count as "next to the wall" (near_wall), past the
## opponent's body.
const WALL_PX := 40
## How close to a marker counts as on it (REACH), in pixels.
const MARKER_PX := 30
## The seed of every lesson's sim: the same inputs give the same lesson.
const SEED := 1

const BUTTONS := {
	"normal": "normal", "light": "normal", "medium": "normal", "unique": "unique", "heavy": "unique",
	"parry": "defense", "block": "defense", "dodge": "dodge", "dash": "dodge",
	"sp1": "special_1", "sp2": "special_2", "super": "super_move",
}

var lesson: LessonData
var sim: CombatSim
## The current step (index into lesson.steps) and its progress.
var step_index := 0
var progress := 0
## Whether the last tick counted toward the goal (for the view to cheer).
var counted := false

var _roles := {}
var _last_from := {}
var _prev_parry_counter := false
var _last_serial := -1
var _prev_status := FighterState.Status.FREE
var _prev_action: ActionData
## The tick the current step started on: the opponent's timer counts from it.
var _step_tick := 0


func _init(l: LessonData, start_step := 0) -> void:
	lesson = l
	step_index = start_step
	sim = CombatSim.new(CONFIG, SEED)
	var player: FighterStats = l.player.duplicate()
	if not l.specials.is_empty():
		player.specials = l.specials.duplicate()
	player.infinite_stamina = l.infinite_stamina
	player.infinite_specials = l.infinite_specials
	player.infinite_super = l.super_gauge == LessonData.SuperGauge.INFINITE
	player.refill_on_ko = true
	player.ai = null
	player.ai_attack_interval = 0
	sim.add_fighter(player, l.player_pos, l.player_facing)
	var opponent: FighterStats = l.opponent.duplicate()
	opponent.ai_attack_interval = 0
	opponent.rank = l.opponent_rank
	opponent.refill_on_ko = true
	if opponent.ai == null:
		opponent.infinite_stamina = true
		opponent.infinite_specials = true
	sim.add_fighter(opponent, l.opponent_pos, l.opponent_facing)
	var p := sim.fighters[0]
	var first := step_data()
	var cooldown_percent := l.start_cooldown_percent
	if first and first.start_cooldown_percent >= 0:
		cooldown_percent = first.start_cooldown_percent
	var specials := p.specials()
	for k in specials.size():
		p.special_cd.append(sim.cooldown_ticks_of(p, specials[k]) * cooldown_percent / 100 if specials[k] else 0)
	if first and first.start_stamina_percent >= 0:
		p.stamina_milli = p.max_stamina() * 1000 * first.start_stamina_percent / 100
	if l.super_gauge != LessonData.SuperGauge.EMPTY:
		p.super_milli = sim.super_max_milli(p)
	_build_roles(p)
	# The opponent's moves too, to tell its projectiles apart (PARRY).
	var o := sim.fighters[1].stats
	for list in [o.specials, o.supers]:
		for action in list:
			if action:
				_actions[action.id] = action


func step_data() -> LessonStep:
	return lesson.steps[step_index] if step_index < lesson.steps.size() else null


func is_done() -> bool:
	return step_index >= lesson.steps.size()


## Advances one tick with the player's input. Returns true when this tick
## completed the current step.
func step(player_input: SimInput) -> bool:
	# Played by hand whatever the Combat options say, unless the step teaches them.
	var current := step_data()
	player_input.auto_flags = (current.auto_flags & AutoFlags.ALL) if current and current.auto_flags >= 0 else 0
	var inputs: Array[SimInput] = [player_input, opponent_input()]
	var p := sim.fighters[0]
	_prev_status = p.status
	_prev_parry_counter = sim.in_parry_counter(p)
	_prev_action = p.action if p.status == FighterState.Status.ACTION else null
	_last_serial = p.action_serial
	sim.step(inputs)
	counted = false
	if is_done():
		return false
	_track_starts()
	var s := step_data()
	progress += _count(s)
	if progress >= _needed(s):
		step_index += 1
		progress = 0
		_step_tick = sim.tick
		return true
	return false


## How many things the current step needs (its count, or its markers).
func needed() -> int:
	var s := step_data()
	return _needed(s) if s else 0


func _needed(s: LessonStep) -> int:
	return s.markers.size() if s.goal == LessonStep.Goal.REACH else maxi(1, s.count)


## The opponent's input: its button on its timer, turned toward the player.
func opponent_input() -> SimInput:
	var input := SimInput.new()
	if lesson.opponent_action == &"" or sim.fighters[1].stats.ai:
		return input
	var t := sim.tick - _step_tick - lesson.opponent_first
	if t < 0 or t % maxi(1, lesson.opponent_interval) != 0:
		return input
	var d := sim.fighters[0].pos - sim.fighters[1].pos
	input.move_dir = Facing.from_offset(d.x, d.y)
	input.set(lesson.opponent_action, true)
	return input


## The current REACH marker, or null.
func marker() -> Variant:
	var s := step_data()
	if s and s.goal == LessonStep.Goal.REACH and progress < s.markers.size():
		return s.markers[progress]
	return null


# --- Goals ---

func _count(s: LessonStep) -> int:
	var p := sim.fighters[0]
	var n := 0
	match s.goal:
		LessonStep.Goal.REACH:
			var m: Variant = marker()
			if m != null:
				var d: Vector2i = p.pos / CombatSim.UNITS_PER_PX - m
				if d.length_squared() <= MARKER_PX * MARKER_PX:
					n = 1
		LessonStep.Goal.STAMINA_BELOW:
			if p.stamina() * 100 < p.max_stamina() * s.amount:
				n = 1
		LessonStep.Goal.STAMINA_FULL:
			if p.stamina() >= p.max_stamina():
				n = 1
		LessonStep.Goal.SPECIAL_READY:
			if p.special_cd.size() > 0 and p.special_cd[0] <= 0:
				n = 1
		LessonStep.Goal.START:
			if _started and _matches(roles_of(p.action), s.roles) and _matches(_started_from, s.from_roles):
				if s.self_status == &"" or (p.status_effect and p.status_effect.id == s.self_status):
					n = 1
	for e in sim.events:
		match e.type:
			"hit":
				if e.attacker == 0 and _hit_counts(s, e):
					n += 1
				elif e.target == 0 and s.goal == LessonStep.Goal.HURT and (not s.barrier or e.get("barrier", 0) > 0):
					n += 1
			"parry":
				if e.target == 0 and s.goal == LessonStep.Goal.PARRY:
					if (not s.projectile or _is_projectile(e)) and (not s.perfect or e.get("perfect", false)):
						n += 1
			"block":
				if e.target == 0 and s.goal == LessonStep.Goal.BLOCK:
					n += 1
			"evade":
				if e.target == 0 and s.goal == LessonStep.Goal.EVADE:
					var current: Array = roles_of(p.action) if p.status == FighterState.Status.ACTION else []
					if _matches(current, s.roles):
						n += 1
			"status":
				if e.target == 1 and s.goal == LessonStep.Goal.STATUS and s.statuses.has(e.status):
					n += 1
			"ko":
				if e.target == 1 and s.goal == LessonStep.Goal.KO:
					n += 1
	counted = n > 0
	return n


func _hit_counts(s: LessonStep, e: Dictionary) -> bool:
	if s.goal != LessonStep.Goal.HIT:
		return false
	var p := sim.fighters[0]
	var t := sim.fighters[1]
	if not _matches(_roles.get(e.action, []), s.roles):
		return false
	if not _matches(_last_from.get(e.action, []), s.from_roles):
		return false
	if t.combo_hits < s.min_combo:
		return false
	# The counter must have started in the parry counter window (the parry's
	# immunity only covers its startup, so it is over by the time it hits).
	if s.after_parry and not _last_from.get(e.action, []).has(&"parry_counter"):
		return false
	if s.near_wall and not is_near_wall(t):
		return false
	return true


func is_near_wall(f: FighterState) -> bool:
	var pos := f.pos / CombatSim.UNITS_PER_PX
	var r := f.stats.body_radius + WALL_PX
	return (absi(pos.x) >= CONFIG.arena_half_width - r
		or absi(pos.y) >= CONFIG.arena_half_height - r)


func _is_projectile(e: Dictionary) -> bool:
	var a: ActionData = _actions.get(e.action)
	return a != null and a.projectile != null


static func _matches(have: Array, wanted: Array[StringName]) -> bool:
	if wanted.is_empty():
		return true
	for r in wanted:
		if have.has(r):
			return true
	return false


# --- What the player started ---

var _started := false
var _started_from: Array = []
var _actions := {}


## Notes the action the player started this tick (if any) and what it was
## canceled out of: the previous action's roles, or free, blockstun, hitstun.
func _track_starts() -> void:
	var p := sim.fighters[0]
	_started = p.status == FighterState.Status.ACTION and p.action_serial != _last_serial
	if not _started:
		return
	var from: Array = []
	match _prev_status:
		FighterState.Status.ACTION:
			from = roles_of(_prev_action)
		FighterState.Status.BLOCKSTUN:
			from = [&"blockstun", &"parry_counter"] if _prev_parry_counter else [&"blockstun"]
		FighterState.Status.HITSTUN:
			from = [&"hitstun"]
		_:
			from = [&"free"]
	_started_from = from
	_last_from[p.action.id] = from
	# A projectile, follow-up or buff carries the roles of the action that
	# made it; record those under the same start.
	var a := p.action.next_action
	while a:
		_last_from[a.id] = from
		a = a.next_action


## The roles of an action of the player's: what the goals filter on.
func roles_of(a: ActionData) -> Array:
	if a == null:
		return []
	return _roles.get(a.id, [])


func _build_roles(p: FighterState) -> void:
	var s := p.stats
	for w in [s.weapon, s.off_hand, CONFIG.default_weapon]:
		if w == null:
			continue
		for pair in [[w.light_attack, &"light"], [w.medium_attack, &"medium"],
				[w.heavy_attack, &"heavy"]]:
			_add_role(pair[0], [pair[1]])
		if w.unique:
			_add_role(w.unique, [&"heavy"])
		if w.defense:
			_add_role(w.defense, [&"block" if w.defense.kind == ActionData.Kind.BLOCK else &"parry"])
			if w.defense.guard_counter:
				_add_role(w.defense.guard_counter, [&"guard_counter", &"medium"])
	_add_role(s.dodge, [&"dodge"])
	var slots := [&"special_1", &"special_2"]
	for list in [s.specials]:
		for k in mini(list.size(), FighterStats.SPECIAL_SLOTS):
			_add_role(list[k], [&"special", slots[k]])
	for list in [s.supers]:
		for k in mini(list.size(), FighterStats.SUPER_SLOTS):
			_add_role(list[k], [&"super"])


func _add_role(a: ActionData, roles: Array) -> void:
	# Follow-ups (a barrage's finisher) count as the action that chains them.
	while a:
		var list: Array = _roles.get(a.id, [])
		for r in roles:
			if not list.has(r):
				list.append(r)
		_roles[a.id] = list
		_actions[a.id] = a
		a = a.next_action


# --- Demo tracks ---

## Parses a demo track into tick -> SimInput. Each entry is "TICK tokens" or
## "FROM-TO tokens" (both inclusive). Tokens: a direction (E, SE, S, SW, W,
## NW, N, NE) held over the range; "block" holds the defense over the range;
## any other button (light, medium, heavy, parry, dodge, swap, sp1, sp2,
## sp3, super1, super2, ult) is pressed on the range's first tick.
static func parse_track(lines: Array[String]) -> Dictionary:
	var track := {}
	for line: String in lines:
		var parts := line.strip_edges().split(" ", false)
		if parts.is_empty():
			continue
		var span := parts[0].split("-")
		var from := int(span[0])
		var to := int(span[1]) if span.size() > 1 else from
		for t in range(from, to + 1):
			var input: SimInput = track.get(t, SimInput.new())
			track[t] = input
			for k in range(1, parts.size()):
				var token := parts[k]
				var dir := Facing.NAMES.find(token)
				if dir != -1:
					input.move_dir = dir
				elif token == "block":
					input.defense_held = true
					if t == from:
						input.defense = true
				elif BUTTONS.has(token):
					if t == from:
						input.set(BUTTONS[token], true)
					if token == "parry":
						input.defense_held = true
				else:
					push_error("Unknown demo token: %s" % token)
	return track


## The last tick of a track.
static func track_length(track: Dictionary) -> int:
	var last := 0
	for t in track:
		last = maxi(last, t)
	return last
