class_name TourStop
extends Resource
## One stop of the Kingdom tour (data/tutorial/kingdom_tour.tres): a place in
## the castle courtyard the Helper sends the player to, and what it is for.

## A name for the saved progress.
@export var id: StringName
## The courtyard spot to stand at (CourtyardLayout.spots ids), or &"pen" for
## the training pen.
@export var spot: StringName
## A spot to take first while the player is not in the gate hall, when `spot`
## is in the hall (the Dungeon door's stairs lead down to it).
@export var via: StringName
@export var title := ""
## What the place is for, on the card shown on arrival. `{use}` is the Use
## button.
@export_multiline var intro := ""
## Where to go, in the corner while walking.
@export_multiline var instruction := ""
