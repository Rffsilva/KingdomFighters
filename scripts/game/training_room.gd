extends Node2D
## The Training Room: the player against a dummy of their choice. Reads the
## controls once per physics tick, steps the sim and hands the result to the
## view. Esc (or the gamepad's Menu button, or the touch Menu button) opens
## the training menu and pauses.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
## The Training Room's starting weapon sets: the Spear, then the sword and
## shield on RT + LT.
const START_WEAPON: WeaponData = preload("res://data/weapons/spear/spear.tres")
const START_WEAPON_2: WeaponData = preload("res://data/weapons/arming_sword/arming_sword.tres")
const START_OFF_HAND_2: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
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
## The Special gauge: empty or full at the start of each round (both
## fighters), or infinite (the player only).
enum SpecialMode { EMPTY, FULL, INFINITE }
const SPECIAL_MODE_NAMES := ["Empty at start", "Full at start", "Infinite"]
var special_mode := SpecialMode.FULL
## The player's loadout, chosen in the Character tab. Starts as the player's
## defaults (data/fighters/player.tres), with the starting weapon sets above;
## applied at every reset. Empty
## entries mean nothing in that slot (no weapon = Fists).
var loadout_weapon: WeaponData = START_WEAPON
var loadout_off_hand: WeaponData = null
## The second weapon set (switched with RT + LT).
var loadout_weapon_2: WeaponData = START_WEAPON_2
var loadout_off_hand_2: WeaponData = START_OFF_HAND_2
var loadout_armor: Array[ArmorData] = [PLAYER.helm, PLAYER.gloves, PLAYER.chest, PLAYER.pants]
var loadout_skills: Array[ActionData] = _padded(PLAYER.skills, 3)
var loadout_supers: Array[ActionData] = _padded(PLAYER.supers, 2)
var loadout_ultimate: ActionData = PLAYER.ultimate
## Strength, Dexterity, Endurance, Intelligence and Precision, in that order.
const STAT_NAMES := ["Strength", "Dexterity", "Endurance", "Intelligence", "Precision"]
var loadout_stats: Array[int] = [PLAYER.strength, PLAYER.dexterity, PLAYER.endurance, PLAYER.intelligence,
	PLAYER.precision]
## When on, the game only advances one frame per "Step one frame" press.
var frame_by_frame := false


func _ready() -> void:
	# The sim counts frames in physics ticks.
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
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
	fill_special_gauges()
	view.sim = sim
	view.clear_popups()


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
	player.skills = loadout_skills.duplicate()
	player.supers = loadout_supers.duplicate()
	player.ultimate = loadout_ultimate
	player.strength = loadout_stats[0]
	player.dexterity = loadout_stats[1]
	player.endurance = loadout_stats[2]
	player.intelligence = loadout_stats[3]
	player.precision = loadout_stats[4]


static func _padded(actions: Array[ActionData], size: int) -> Array[ActionData]:
	var out: Array[ActionData] = actions.duplicate()
	out.resize(size)
	return out


## Applies the options that don't need a reset.
func apply_options() -> void:
	var player := sim.fighters[0].stats
	player.infinite_stamina = infinite_stamina
	player.infinite_mana = infinite_mana
	player.infinite_special = special_mode == SpecialMode.INFINITE
	sim.fighters[1].stats.rank = dummy_rank
	view.frame_by_frame = frame_by_frame


## Sets both fighters' Special gauge for the chosen mode: full (also for
## Infinite) or empty.
func fill_special_gauges() -> void:
	for f in sim.fighters:
		f.special_milli = 0 if special_mode == SpecialMode.EMPTY else sim.special_max_milli()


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
	input.skill_x = state.skill_x.pressed
	input.skill_b = state.skill_b.pressed
	input.skill_y = state.skill_y.pressed
	input.super_1 = state.super_1.pressed
	input.super_2 = state.super_2.pressed
	input.ultimate = state.ultimate.pressed
	return input
