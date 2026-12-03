class_name TourStop
extends Resource
## One stop of the Kingdom tour (data/tutorial/kingdom_tour.tres): a place in
## the castle courtyard the Helper sends the player to, and what it is for.

## A name for the saved progress.
@export var id: StringName
## The courtyard spot to stand at (CourtyardLayout.spots ids), or &"pen" for
## the training pen.
@export var spot: StringName
@export var title := ""
## What the place is for, on the card shown on arrival. `{use}` is the Use
## button.
@export_multiline var intro := ""
## Where to go, in the corner while walking.
@export_multiline var instruction := ""
## One short line for the Online courtyard's side panel (`TourHint`), which
## shows no card.
@export var hint := ""
## Where this stop comes in the first steps (the short walk a new player is
## given on first arrival: Helper, Armory, Trainer, Gatekeeper), 1 to 4; 0 when
## it is not one of them. The short line shown is `hint`.
@export var first_step := 0
