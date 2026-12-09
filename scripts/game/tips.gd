class_name Tips
extends RefCounted
## The one line tips (2026-11-02, docs/design/guidance.md): each is told the first
## time its moment comes, once per device (like the Kingdom tour's finished
## stops), and never when the Hints switch (Settings, Display) is off. This is
## the store and the words; `TipTracker` watches a fight for the moments and the
## courtyard asks for the Trainer one.

const SAVE_PATH := "user://tips.cfg"
const SECTION := "tips"
## The first run button legend shows in this many runs (fights, dungeons, Survivor runs).
const LEGEND_RUNS := 3

## id -> the line. Plain words, no numbers that retuning could make wrong.
const TEXTS := {
	&"tree_point": "A point waits for the Great Tree. It hangs behind the throne, and a leaf on its tapestry shows while a point is unspent.",
	&"no_dodge": "Not enough Stamina to dodge. The green bar fills back by itself, in eight seconds.",
	&"skill_ready": "A Skill is ready: its slot on the bar lights up. Specials cost Mana, and your Combo and Unique hits fill it.",
	&"super_ready": "Your Super is ready. It costs gauge, and you are safe while it starts up.",
	&"level_waiting": "You have levels waiting. Walk to the Trainer to spend them.",
	&"world_camp": "A banner marks a goblin camp. Step close and it wakes; win, and its chest is yours.",
	&"world_chest": "A chest opened with Interact stays yours even if you fall later. Unopened ones are lost when you fall.",
	&"world_patrol": "A patrol has spotted you and hunts you. Break it and the way is clear.",
	&"world_rewind": "Every brazier burns. To fight a boss again, ask the Timeline Manager by the Open World gate to rewind its yard.",
	&"better_piece": "The Armory holds a better piece than one you wear: the green arrow marks it. Open the Armory and press Equip best.",
	&"deep_open": "The Deep is open. Beat the Dragon's Roost and the Gatekeeper offers a climb: one boss floor at a time against a sand clock.",
	&"siege_orders": "A siege has begun. Hold the Order button and push a direction to command your soldiers: up Push, sideways Hold, down Fall back to me. The keys 1, 2 and 3 do it at once.",
	&"throne_door": "The keep's great hall is open. Walk in to see your Kingdom: the throne, the castle table where goods become buildings, and the roll where you swear your fighters in.",
	&"first_order": "Your first timed order. The crew works while you are away, and every chest you open takes minutes off it, the deeper the chest the more.",
	&"first_work": "A work yard. Press Interact to work: when the ring closes on the bright band, press again for a clean stroke that pays more. Walk away to stop.",
	&"first_pond": "The fish pond: your strokes cast and reel. The Food goes into the Kingdom's stores, with or without a Farm.",
	&"first_stall": "The merchant's stall: every deal pays gold into the treasury, more for each market town the Kingdom holds on the map.",
	&"first_forge": "The forge: each steel takes Timber and Stone. The Celestial Blacksmith spends one steel on a free Recut of a piece: a new play style, never more power.",
	&"first_bench": "The armourer's bench: each kit takes Timber and Stone. The next siege uses every kit waiting: a stronger gate and harder-hitting archers, never a stronger fighter.",
	&"first_feast": "A feast waits on the long table. Press Interact there to eat a serving: your next run pays a little more, once. Cooks stir the hearth beside it.",
	&"map_table": "The realm. Pick land that touches yours and attack it: break its gate and it pays the Kingdom gold every hour. Collect opens every chest.",
	&"realm_raid": "A raid is coming: the races want their land back. Open the raided land's card and Defend it, or build its Fort and Garrison until it holds itself. The Steward at the foot of the map says what to do first.",
	&"monster_healer": "A monster turned on your healer. Heals draw attention: a tank can hold it with a taunt, or step in front.",
	&"skill_book": "A Skill quest taught you a Skill. The Skill book (the lectern) shows every quest and what comes next.",
}

## Where the shown set is kept (tests use a file of their own).
static var save_path := SAVE_PATH
static var _shown := {}
static var _loaded := false
## When set, `take` hands out lines in a headless run too (tests turn it on); a
## server or a test run must not write the player's file otherwise.
static var allow_in_headless := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_shown.clear()
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	for key in cfg.get_value(SECTION, "shown", []):
		_shown[StringName(key)] = true


## Forgets the loaded set (tests point `save_path` elsewhere first).
static func load_again() -> void:
	_loaded = false
	_load()


static func is_shown(id: StringName) -> bool:
	_load()
	return _shown.has(id)


static func shown_ids() -> Array[StringName]:
	_load()
	var out: Array[StringName] = []
	for key in _shown:
		out.append(key)
	return out


## The line of tip `id` the first time it is asked for with Hints on, and then ""
## (it is marked shown at once). "" too for an unknown id and in a headless run.
static func take(id: StringName) -> String:
	if not TEXTS.has(id) or not ViewSettings.hints_enabled():
		return ""
	if DisplayServer.get_name() == "headless" and not allow_in_headless:
		return ""
	_load()
	if _shown.has(id):
		return ""
	_shown[id] = true
	_save()
	return TEXTS[id]


## Tips told again from the start (the Display tab's button).
static func reset() -> void:
	_load()
	_shown.clear()
	_save()
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	cfg.set_value(SECTION, "legend_left", LEGEND_RUNS)
	cfg.save(save_path)


static func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	var names: Array = []
	for key in _shown:
		names.append(String(key))
	cfg.set_value(SECTION, "shown", names)
	cfg.save(save_path)


## Whether the button legend shows in the run that starts now: the first
## `LEGEND_RUNS` runs of a device, with Hints on. Counts the run.
static func take_legend_run() -> bool:
	if not ViewSettings.hints_enabled():
		return false
	if DisplayServer.get_name() == "headless" and not allow_in_headless:
		return false
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	var left := int(cfg.get_value(SECTION, "legend_left", LEGEND_RUNS))
	if left <= 0:
		return false
	cfg.set_value(SECTION, "legend_left", left - 1)
	cfg.save(save_path)
	return true
