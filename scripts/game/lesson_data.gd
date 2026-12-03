class_name LessonData
extends Resource
## One lesson of the tutorial: the fighters, the opponent's behavior, the
## training options and the steps to complete, in order. Lessons are data
## (data/tutorial/lessons/); TutorialRunner plays them.

enum SuperGauge { EMPTY, FULL, INFINITE }
enum Level { BEGINNER, INTERMEDIATE, ADVANCED }

@export var title: String
@export var chapter: String
## Which third of the tutorial the lesson belongs to.
@export var level: Level = Level.BEGINNER

@export_group("Player")
@export var player: FighterStats
## Replaces the player's Specials (X, B, Y) of weapon set 1 when not empty.
@export var specials: Array[ActionData] = []
@export var player_pos := Vector2i(-120, 0)
@export var player_facing := 0
@export var infinite_dodges := true
@export var infinite_specials := true
## How much of each Special's cooldown is running at the start, in percent of its full cooldown.
@export var start_cooldown_percent := 0
## Mana at the start, in percent of the max.
@export var start_mana_percent := 100
@export var super_gauge: SuperGauge = SuperGauge.EMPTY

@export_group("Opponent")
@export var opponent: FighterStats
@export var opponent_pos := Vector2i(40, 0)
@export var opponent_facing := 4
@export var opponent_rank: FighterStats.Rank = FighterStats.Rank.NORMAL
## A button the opponent presses on a timer (a SimInput field, e.g.
## normal or special_1), turning toward the player. Empty: it stands
## still (or plays its own AI, if it has one).
@export var opponent_action: StringName
## Ticks between presses, and the tick of the first one.
@export var opponent_interval := 120
@export var opponent_first := 90

@export_group("Steps")
@export var steps: Array[LessonStep] = []
