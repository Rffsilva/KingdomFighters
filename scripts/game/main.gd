extends Node2D
## Runs the combat prototype: reads the gamepad once per physics tick,
## steps the sim, and hands the result to the view.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
## The armor set F7 puts on the player.
const LEATHER_SET: Array[ArmorData] = [
	preload("res://data/armor/leather/helm.tres"),
	preload("res://data/armor/leather/gloves.tres"),
	preload("res://data/armor/leather/chest.tres"),
	preload("res://data/armor/leather/pants.tres"),
]
## Opponents F6 cycles through.
const OPPONENTS: Array[FighterStats] = [DUMMY, BRIGAND]
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")

var sim: CombatSim
var view: ArenaView
var paused := false
var step_once := false
var dummy_rank := FighterStats.Rank.NORMAL
var opponent_index := 0
var player_armored := false


func _ready() -> void:
	# The sim counts frames in physics ticks.
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	InputSetup.register()
	view = ArenaView.new()
	add_child(view)
	# On-screen controls for testing on a phone, drawn on top of the arena.
	add_child(TouchControls.new())
	_reset()


func _reset() -> void:
	# A new seed each match: the AI plays differently, but the match itself
	# stays deterministic.
	sim = CombatSim.new(CONFIG, randi())
	var player: FighterStats = PLAYER.duplicate()
	if player_armored:
		player.helm = LEATHER_SET[0]
		player.gloves = LEATHER_SET[1]
		player.chest = LEATHER_SET[2]
		player.pants = LEATHER_SET[3]
	sim.add_fighter(player, Vector2i(-120, 0), 0)
	var opponent: FighterStats = OPPONENTS[opponent_index].duplicate()
	opponent.rank = dummy_rank
	sim.add_fighter(opponent, Vector2i(80, 0), 4)
	view.sim = sim
	view.clear_popups()


func _physics_process(_delta: float) -> void:
	if paused and not step_once:
		return
	step_once = false
	var inputs: Array[SimInput] = [_read_player_input()]
	sim.step(inputs)
	view.on_step(sim.events)


func _read_player_input() -> SimInput:
	var input := SimInput.new()
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	input.move_dir = Facing.from_stick(stick, 0.01)
	input.light_attack = Input.is_action_just_pressed("light_attack")
	input.medium_attack = Input.is_action_just_pressed("medium_attack")
	input.heavy_attack = Input.is_action_just_pressed("heavy_attack")
	input.defense = Input.is_action_just_pressed("defense")
	input.dodge = Input.is_action_just_pressed("dodge")
	input.skill_x = Input.is_action_just_pressed("skill_x")
	input.skill_b = Input.is_action_just_pressed("skill_b")
	input.skill_y = Input.is_action_just_pressed("skill_y")
	return input


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_pause"):
		paused = not paused
		view.paused = paused
	elif event.is_action_pressed("debug_step"):
		step_once = true
	elif event.is_action_pressed("debug_hitboxes"):
		view.show_hitboxes = not view.show_hitboxes
	elif event.is_action_pressed("debug_reset"):
		_reset()
	elif event.is_action_pressed("debug_dummy_rank"):
		dummy_rank = ((dummy_rank + 1) % FighterStats.Rank.size()) as FighterStats.Rank
		sim.fighters[1].stats.rank = dummy_rank
	elif event.is_action_pressed("debug_player_armor"):
		player_armored = not player_armored
		_reset()
	elif event.is_action_pressed("debug_opponent"):
		opponent_index = (opponent_index + 1) % OPPONENTS.size()
		_reset()
