extends Node2D
## The Training Room: the player against a dummy of their choice. Reads the
## controls once per physics tick, steps the sim and hands the result to the
## view. Esc (or the gamepad's Menu button, or the touch Menu button) opens
## the training menu and pauses.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
## The Training Room's starting loadout: the Barbarian preset.
const DEFAULT_PRESET: FighterStats = preload("res://data/presets/barbarian.tres")
## What the Character tab can put on the player.
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const TrainingMenu := preload("res://scripts/game/training_menu.gd")

## Standing still, attacking on a fixed interval (defense practice), or the
## full AI (the Brigand).
enum DummyType { STANDING, INTERVAL, FULL_AI }
const DUMMY_TYPE_NAMES := ["Standing", "Attacks every 2 s", "Full AI (Brigand)"]
## Ticks between the interval dummy's attacks.
const INTERVAL_TICKS := 120

var sim: CombatSim
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
var menu: TrainingMenu

# Training options, set from the menu.
var dummy_type := DummyType.STANDING
var dummy_rank := FighterStats.Rank.NORMAL
var infinite_stamina := false
var infinite_mana := false
## The Super gauge: empty or full at the start of each round (both
## fighters), or infinite (the player only).
enum SuperMode { EMPTY, FULL, INFINITE }
const SUPER_MODE_NAMES := ["Empty at start", "Full at start", "Infinite"]
var super_mode := SuperMode.FULL
## The player's loadout, chosen in the Character tab or the Presets tab.
## Starts as the default preset; applied at every reset. Empty entries mean
## nothing in that slot (no weapon = Fists; an empty set 2 Skill slot uses set
## 1's Skill).
var loadout_weapon: WeaponData
var loadout_off_hand: WeaponData
## The second weapon set (switched with RT + LT).
var loadout_weapon_2: WeaponData
var loadout_off_hand_2: WeaponData
var loadout_armor: Array[ArmorData] = []
var loadout_specials: Array[ActionData] = []
var loadout_supers: Array[ActionData] = []
var loadout_ultimate: ActionData
## The Skills of weapon set 2.
var loadout_specials_2: Array[ActionData] = []
var loadout_supers_2: Array[ActionData] = []
var loadout_ultimate_2: ActionData
## The 4 combat stats, then the 3 secondary stats, in that order.
const STAT_NAMES := ["Strength", "Intelligence", "Precision", "Spirit", "Dexterity", "Endurance", "Carry Weight"]
const STAT_KEYS := [&"strength", &"intelligence", &"precision", &"spirit", &"dexterity", &"endurance",
	&"carry_weight"]
var loadout_stats: Array[int] = []
var loadout_level := 1
## The preset's learned Skills, kept for the HUD and menu (not equipped).
var loadout_learned: FighterStats
## When on, the game only advances one frame per "Step one frame" press.
var frame_by_frame := false


func _init() -> void:
	load_preset(DEFAULT_PRESET)


func _ready() -> void:
	# The sim counts frames in physics ticks.
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	_fit_screen()
	get_tree().root.size_changed.connect(_fit_screen)
	bindings.load_saved()
	view = ArenaView.new()
	view.bindings = bindings
	add_child(view)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(func(): menu.open())
	add_child(touch)
	menu = TrainingMenu.new()
	menu.room = self
	add_child(menu)
	reset()


func reset() -> void:
	# A new seed each match: the AI plays differently, but the match itself
	# stays deterministic.
	sim = CombatSim.new(CONFIG, randi())
	var player: FighterStats = PLAYER.duplicate()
	apply_loadout(player)
	sim.add_fighter(player, Vector2i(-120, 0), 0)
	var opponent: FighterStats = (BRIGAND if dummy_type == DummyType.FULL_AI else DUMMY).duplicate()
	if dummy_type != DummyType.FULL_AI:
		opponent.ai_attack_interval = INTERVAL_TICKS if dummy_type == DummyType.INTERVAL else 0
	sim.add_fighter(opponent, Vector2i(80, 0), 4)
	apply_options()
	fill_super_gauges()
	view.sim = sim
	touch.sim = sim
	view.clear_popups()


## Landscape screens show the 1280×720 view whole (with bars on the sides if
## needed). Portrait screens grow the view downward: the game stays at the
## top and the touch controls get the space below it.
func _fit_screen() -> void:
	var root := get_tree().root
	var aspect := Window.CONTENT_SCALE_ASPECT_KEEP
	if TouchControls.is_portrait(Vector2(root.size)):
		aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	if root.content_scale_aspect != aspect:
		root.content_scale_aspect = aspect


## Puts the chosen loadout on the player's (duplicated) stats.
func apply_loadout(player: FighterStats) -> void:
	player.weapon = loadout_weapon
	player.off_hand = loadout_off_hand
	player.weapon_2 = loadout_weapon_2
	player.off_hand_2 = loadout_off_hand_2
	player.helm = loadout_armor[ArmorData.Slot.HELM]
	player.gloves = loadout_armor[ArmorData.Slot.GLOVES]
	player.chest = loadout_armor[ArmorData.Slot.CHEST]
	player.pants = loadout_armor[ArmorData.Slot.PANTS]
	player.specials = loadout_specials.duplicate()
	player.supers = loadout_supers.duplicate()
	player.ultimate = loadout_ultimate
	player.specials_2 = loadout_specials_2.duplicate()
	player.supers_2 = loadout_supers_2.duplicate()
	player.ultimate_2 = loadout_ultimate_2
	for k in STAT_KEYS.size():
		player.set(STAT_KEYS[k], loadout_stats[k])
	player.level = loadout_level
	if loadout_learned:
		player.learned_specials = loadout_learned.learned_specials.duplicate()
		player.learned_supers = loadout_learned.learned_supers.duplicate()
		player.learned_ultimates = loadout_learned.learned_ultimates.duplicate()


## Takes a preset's weapons, armor, stats and Skills as the loadout (applied
## at the next reset).
func load_preset(p: FighterStats) -> void:
	loadout_weapon = p.weapon
	loadout_off_hand = p.off_hand
	loadout_weapon_2 = p.weapon_2
	loadout_off_hand_2 = p.off_hand_2
	loadout_armor = [p.helm, p.gloves, p.chest, p.pants]
	loadout_specials = _padded(p.specials, 3)
	loadout_supers = _padded(p.supers, 2)
	loadout_ultimate = p.ultimate
	loadout_specials_2 = _padded(p.specials_2, 3)
	loadout_supers_2 = _padded(p.supers_2, 2)
	loadout_ultimate_2 = p.ultimate_2
	loadout_stats.clear()
	for key in STAT_KEYS:
		loadout_stats.append(int(p.get(key)))
	loadout_level = p.level
	loadout_learned = p


static func _padded(actions: Array[ActionData], size: int) -> Array[ActionData]:
	var out: Array[ActionData] = actions.duplicate()
	out.resize(size)
	return out


## Applies the options that don't need a reset.
func apply_options() -> void:
	var player := sim.fighters[0].stats
	player.infinite_stamina = infinite_stamina
	player.infinite_mana = infinite_mana
	player.infinite_super = super_mode == SuperMode.INFINITE
	sim.fighters[1].stats.rank = dummy_rank
	view.frame_by_frame = frame_by_frame


## Sets both fighters' Super gauge for the chosen mode: full (also for
## Infinite) or empty.
func fill_super_gauges() -> void:
	for f in sim.fighters:
		f.super_milli = 0 if super_mode == SuperMode.EMPTY else sim.super_max_milli(f)


func _physics_process(_delta: float) -> void:
	var state := bindings.poll()
	if state.reset.pressed:
		reset()
		return
	if frame_by_frame and not state.step_frame.pressed:
		return
	var inputs: Array[SimInput] = [_player_input(state)]
	sim.step(inputs)
	view.on_step(sim.events)


func _player_input(state: Dictionary) -> SimInput:
	var input := SimInput.new()
	input.move_dir = Facing.from_stick(bindings.move_vector(state), 0.01)
	input.light_attack = state.light_attack.pressed
	input.medium_attack = state.medium_attack.pressed
	input.heavy_attack = state.heavy_attack.pressed
	input.defense = state.defense.pressed
	input.defense_held = state.defense.held
	input.dodge = state.dodge.pressed
	input.weapon_swap = state.weapon_swap.pressed
	input.special_x = state.special_x.pressed
	input.special_b = state.special_b.pressed
	input.special_y = state.special_y.pressed
	input.super_1 = state.super_1.pressed
	input.super_2 = state.super_2.pressed
	input.ultimate = state.ultimate.pressed
	return input
