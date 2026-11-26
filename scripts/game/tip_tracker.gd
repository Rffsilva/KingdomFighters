class_name TipTracker
extends RefCounted
## Watches the fighter the HUD follows and tells the one line tips (`Tips`) at
## their moment: no dodge charge, a Skill that becomes ready, a full Super gauge, a
## first Perfect parry. Also keeps the first runs' button legend. View side:
## it reads the sim and the events, never changes them. A scene turns it on
## with `enabled` (the dungeon, Survivor mode, the courtyard's pen); the
## ArenaView feeds it every tick and draws the toast.

## Ticks a tip stays on screen (6 seconds).
const SHOW_TICKS := 360
## Ticks a state must hold before it counts, so a flicker tells nothing.
const SETTLE_TICKS := 30

var enabled := false
## The line on screen and the ticks it has left.
var text := ""
var ticks := 0
## Whether the button legend shows in this run.
var legend := false

var _low_ticks := 0
var _ready_ticks := {}


## A run starts: decides whether the legend shows.
func start_run() -> void:
	legend = enabled and Tips.take_legend_run()


## One tick of the fight: `me` is the fighter the HUD follows.
func observe(sim: CombatSim, me: int, events: Array[Dictionary]) -> void:
	if not enabled or sim == null or me < 0 or me >= sim.fighters.size():
		return
	if ticks > 0:
		ticks -= 1
		if ticks == 0:
			text = ""
	var f := sim.fighters[me]
	if f.status == FighterState.Status.KO:
		return
	for e in events:
		if e.type == "parry" and e.get("perfect", false) and e.get("target", -1) == me:
			_tell(&"perfect_block")
		elif e.type == "threat_switch" and e.to >= 0 and e.to < sim.fighters.size() \
				and PartyRole.role_of(sim.fighters[e.to].stats) == PartyRole.Role.HEALER:
			_tell(&"monster_healer")
	if f.dodge_charges <= 0:
		_low_ticks += 1
		if _low_ticks >= SETTLE_TICKS:
			_tell(&"no_dodge")
	else:
		_low_ticks = 0
	var slots := SkillSlots.slots(sim, f)
	for slot in slots:
		var id := _ready_id(slot)
		if id == &"":
			continue
		if slot.state == SkillSlots.State.READY:
			_ready_ticks[slot.action] = _ready_ticks.get(slot.action, 0) + 1
			if _ready_ticks[slot.action] >= SETTLE_TICKS:
				_tell(id)
		else:
			_ready_ticks[slot.action] = 0


## The tip a slot's readiness tells ("" for an empty slot).
static func _ready_id(slot: Dictionary) -> StringName:
	if slot.skill == null:
		return &""
	match slot.action:
		"super":
			return &"super_ready"
	return &"skill_ready"


## Tells tip `id` unless another is on screen (it waits: the moment is still there
## next tick, and the tip is only spent when it is shown).
func _tell(id: StringName) -> void:
	if ticks > 0:
		return
	var line := Tips.take(id)
	if line != "":
		show(line)


## Puts a line on screen.
func show(line: String) -> void:
	text = line
	ticks = SHOW_TICKS


## The tip on a dark plate at the bottom middle of `canvas`'s 1280 x 720 screen. A
## long tip wraps onto more lines (up to 3) and the plate grows upward.
func draw(canvas: CanvasItem, font: Font, style: ArtStyle) -> void:
	if text == "":
		return
	var size := 17
	var width := 900.0
	var alpha := clampf(ticks / 30.0, 0.0, 1.0)
	var lines := wrap_rows(font, text, size, width)
	var height := 34.0 + lines.size() * 22.0
	var rect := Rect2(Vector2(640 - width / 2.0 - 14, (584.0 if legend else 616.0) - height), Vector2(width + 28, height))
	canvas.draw_rect(rect, Color(style.ink, 0.88 * alpha))
	canvas.draw_rect(rect, Color(style.grace_dark, alpha), false, 2.0)
	canvas.draw_string(font, rect.position + Vector2(14, 22), "Tip", HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
		Color(style.grace, alpha))
	for k in lines.size():
		canvas.draw_string(font, rect.position + Vector2(14, 44 + k * 22.0), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size,
			Color(style.bone, alpha))


## `line` broken at spaces into rows no wider than `width` pixels; the last row
## keeps whatever is left (at most 3 rows).
static func wrap_rows(font: Font, line: String, size: int, width: float, max_rows := 3) -> Array[String]:
	var rows: Array[String] = []
	var row := ""
	for word in line.split(" ", false):
		var next := word if row == "" else row + " " + word
		if row != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and rows.size() < max_rows - 1:
			rows.append(row)
			row = word
		else:
			row = next
	if row != "":
		rows.append(row)
	return rows
