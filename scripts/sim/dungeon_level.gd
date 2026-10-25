class_name DungeonLevel
extends Resource
## One difficulty level of a dungeon theme: which soldiers fill its rooms and
## what waits at the end (data/dungeons/themes/<theme>_<level>.tres).
## Ranks are `grunt`, `champion`, `elite` (soldiers), `fighter` and `boss`.

@export var level := 1
@export var name := ""
## The soldiers in ordinary rooms: rank -> weight.
@export var rank_weights := {&"grunt": 100}
## The rank guarding the chest. Its escorts are drawn from rank_weights.
@export var end_rank := &"champion"
@export var end_escorts := 2
## The rank of the mini-boss rooms, empty for none (the level's soldiers
## only, so the end is the first stronger enemy).
@export var mini_boss_rank := &""
@export var mini_bosses := 0
## The end guard is a boss (a random one of the theme's, per seed) who wakes
## when the party enters the chest room, and the chests open once it is dead.
@export var boss_room := false
## Gates on the main path that a lever or a floor plate opens.
@export var gates := 0
