extends SceneTree
## Screenshots of a Survivor mode run (needs a window, not --headless):
## a sample character plays on its own, and frames are saved at a few
## moments, plus one of the run level cards.
##   godot --path . --script res://tools/survivor_shots.gd -- archetype=wizard level=10 out=/tmp/surv
## With sheet=1 it shoots only a contact sheet of every kind of run-level card
## with its icon (CardIcons) as cards.png, each icon again at 32 px below.
## With touch=1 a finger taps the top of the screen first, so the touch
## controls and touch hints show as they do on a phone.

const Survivors := preload("res://scripts/game/survivors.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")

## The frame the run level cards are raised on (the first pick, with the horde behind).
const CARDS_AT := 1500

var _scene: Node
var _frames := 0
var _out := "user://survivor_shots"
var _shots := {240: "start", 1500: "fight", 3600: "minute"}
var _touch := false


func _init() -> void:
	var archetype := "wizard"
	var level := 10
	var sheet := false
	var touch := false
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"archetype": archetype = kv[1]
				"level": level = int(kv[1])
				"out": _out = kv[1]
				"sheet": sheet = kv[1] == "1"
				"touch": touch = kv[1] == "1"
	_touch = touch
	DirAccess.make_dir_recursive_absolute(_out)
	if sheet:
		_card_sheet(SurvivorCards.sample_character(StringName(archetype), level))
		return
	var path := "user://survivor_shots_roster.json"
	var roster := CharacterRoster.new(path)
	roster.slots[0] = SurvivorCards.sample_character(StringName(archetype), level)
	roster.save()
	Survivors.roster_path = path
	Survivors.account_path = "user://survivor_shots_account.json"
	Screen.courtyard_slot = 0
	_scene = load("res://scenes/survivors.tscn").instantiate()
	root.add_child(_scene)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _touch and _frames in [30, 31]:
		ShotTouch.tap(self, _frames == 30)
	if _frames % 300 == 0:
		print("frame %d tick %d fighting %s cards %s pause %s reveal %s outcome %s" % [_frames, _scene.run.tick,
			_scene._fighting, _scene._cards_root.visible, _scene._pause_root.visible, _scene._reveal.visible, _scene.outcome])
	if _shots.has(_frames):
		_save(_shots[_frames])
	if _frames == CARDS_AT:
		# The cards of a run level, as the sim raises them (the level and the wait).
		_scene.run.run_level += 1
		_scene.run.levels_waiting += 1
	if _frames == CARDS_AT + 20:
		_save("cards")
		quit()


func _save(name_: String) -> void:
	# A window in the background isn't redrawn by itself (macOS).
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, name_])
	print("saved ", name_)


## Every kind of card once (each Empower axis, stat and boon), as the run
## draws its icon, in a grid; the same icons at 32 px in a strip below.
func _card_sheet(character: CharacterSheet) -> void:
	var cards := SurvivorCards.new(character, load("res://data/survivors/survivor_config.tres"), 1)
	var drawn := cards._candidates(0, 50)
	var hand: Array[Dictionary] = []
	var seen := {}
	var skill: ActionData = null
	for c in drawn:
		if c.has("skill") and c.kind == "empower" and str(c.slot) not in [SurvivorCards.COMBO, SurvivorCards.UNIQUE]:
			skill = c.skill
			break
	for e in SurvivorCards.EMPOWER:
		hand.append({"kind": "empower", "axis": e.axis, "skill": skill, "title": "%s: %s" % [skill.display_name, e.name]})
	for c in drawn:
		if c.kind == "empower" and str(c.get("slot", "")) == SurvivorCards.COMBO and not seen.has("combo"):
			seen["combo"] = true
			hand.append(c)
	hand.append({"kind": "upgrade", "skill": skill, "title": "%s: upgrade" % skill.display_name})
	hand.append({"kind": "evolve", "skill": skill, "title": "Evolve %s" % skill.display_name})
	for k in SurvivorCards.TRAINED:
		hand.append({"kind": "stat", "stat": k, "title": "+4 %s" % CharacterSheet.STAT_NAMES[k]})
	for b in SurvivorCards.BOONS:
		hand.append({"kind": "boon", "boon": b.id, "title": b.name})
	hand.append({"kind": "magnet", "title": "Magnet"})
	hand.append({"kind": "heal", "title": "Second Breath"})
	var back := ColorRect.new()
	back.color = Color(0.09, 0.08, 0.11)
	back.size = Vector2(1280, 720)
	root.add_child(back)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.position = Vector2(12, 8)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)
	var strip := HBoxContainer.new()
	strip.position = Vector2(12, 670)
	strip.add_theme_constant_override("separation", 14)
	root.add_child(strip)
	for card in hand:
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 160)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = str(card.title)
		b.add_theme_font_size_override("font_size", 13)
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = false
		b.icon = CardIcons.texture(card)
		grid.add_child(b)
		var small := TextureRect.new()
		small.texture = b.icon
		small.custom_minimum_size = Vector2(32, 32)
		small.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		small.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		strip.add_child(small)
	_shots = {}
	physics_frame.connect(func():
		_frames += 1
		if _frames == 20:
			_save("cards")
			quit())
