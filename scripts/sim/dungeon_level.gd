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
## An optional door in the chest room leads to a boss room with a random boss
## of the theme's race.
@export var boss_room := false
## Gates on the main path that a lever or a floor plate opens.
@export var gates := 0
