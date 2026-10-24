extends "res://scripts/game/courtyard.gd"
## Online mode's courtyard: Kingdom mode's courtyard with the other players
## of the room in it (OnlineWorld). The character, the doors, the gear chest
## and the training pen work as alone; the others are seen walking about
## (and swinging in the pen, at a dummy of their own screen). Nothing pauses:
## the room goes on while the chest's menu is open. Esc leaves the room.
## Needs `link` (a WorldLink that is open) before it is added to the tree.

const ONLINE := "res://scenes/online.tscn"
const NAME_HEIGHT := 112.0

var link: WorldLink
var world: OnlineWorld
## The server's code, shown to everyone in it (set by the lobby).
var room_code := ""
var _invite_button: Button
var _copied_ticks := 0


func _ready() -> void:
	place = "Online courtyard"
	super._ready()
	if sim == null:
		return
	link.ended.connect(_on_ended)
	link.spawn = LAYOUT.spawn * CombatSim.UNITS_PER_PX
	_build_invite_ui()


func start(at := &"") -> void:
	super.start(at)
	if world == null:
		world = OnlineWorld.new(link, sim, CATALOG.presets, BASE)
		world.roster_changed.connect(func(): view.clear_popups())
	else:
		world.set_sim(sim)


func step_world(mine: SimInput) -> void:
	# The room goes on behind the chest's menu: the character just stands.
	world.step(SimInput.new() if chest.visible else mine)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _invite_button:
		_invite_button.position.y = 14 + TouchControls.top_margin(get_viewport_rect().size)
		_copied_ticks = maxi(_copied_ticks - 1, 0)
		_invite_button.text = "Invite link copied" if _copied_ticks > 0 else "Copy invite link"


## The chest opens without pausing the room.
func use_spot(id: StringName) -> void:
	if id == &"chest":
		touch.release_all()
		touch.visible = false
		chest.open(roster, CharactersScreen.courtyard_slot)
		return
	super.use_spot(id)


func _on_chest_closed() -> void:
	super._on_chest_closed()
	link.update_sheet(character)


func _build_invite_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.build(STYLE)
	layer.add_child(root)
	_invite_button = Button.new()
	_invite_button.text = "Copy invite link"
	_invite_button.position = Vector2(590, 14)
	_invite_button.custom_minimum_size = Vector2(230, 40)
	_invite_button.focus_mode = Control.FOCUS_NONE
	_invite_button.pressed.connect(_copy_invite)
	root.add_child(_invite_button)


func _copy_invite() -> void:
	DisplayServer.clipboard_set(link.transport.invite_link(room_code))
	_copied_ticks = 120


func _on_ended(reason: String) -> void:
	get_tree().paused = false
	OnlineMode.notice = reason
	get_tree().change_scene_to_file(ONLINE)


func _leave() -> void:
	link.close()
	OnlineMode.notice = ""
	get_tree().change_scene_to_file(ONLINE)


func _exit_tree() -> void:
	if link:
		link.close()


## The base overlay, then each player's name over their head and the
## server's code and players at the right.
func _draw_overlay() -> void:
	super._draw_overlay()
	if sim == null or world == null:
		return
	_name_tag(sim.fighters[0], character.name, STYLE.grace)
	for id in link.remotes:
		var f := world.fighter_of(id)
		if f:
			_name_tag(f, link.remotes[id].sheet.name, STYLE.bone)
	var y := 150.0
	_overlay.draw_string(_title_font, Vector2(1010, y), "Server %s" % room_code, HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
		STYLE.grace)
	_overlay.draw_string(_font, Vector2(1010, y + 22), "%d of %d players" % [link.count(), WorldLink.MAX_PLAYERS],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STYLE.bone, 0.8))
	var line := y + 46.0
	for entry in _player_names():
		_overlay.draw_string(_font, Vector2(1010, line), entry, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STYLE.bone)
		line += 20.0


## Everybody's name and level, this player first.
func _player_names() -> Array[String]:
	var out: Array[String] = ["%s (you)  Lv %d" % [character.name, character.level]]
	for id in link.remotes:
		var s: CharacterSheet = link.remotes[id].sheet
		out.append("%s  Lv %d" % [s.name, s.level])
	return out


func _name_tag(f: FighterState, text: String, color: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at := view.to_screen(f.pos) - Vector2(width / 2.0, NAME_HEIGHT)
	_overlay.draw_string(_font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(STYLE.ink, 0.9))
	_overlay.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
