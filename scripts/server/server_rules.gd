class_name ServerRules
extends Resource
## The limits of the game server's accounts and Kingdoms
## (docs/design/server.md). Baselines, expected to be tuned.

@export_group("Kingdoms")
## Kingdoms one account may own at once.
@export var max_owned_kingdoms := 5
## Players (admins included) in one Kingdom.
@export var max_members := 50
## Longest name of a Kingdom or an account, in characters.
@export var name_max := 24

@export_group("Invites")
## A new invite link lasts this many days and works this many times.
@export var invite_days := 7
@export var invite_uses := 10
## Open invites one Kingdom may have, and links one account may make a day.
@export var max_open_invites := 20
@export var invites_per_day := 20

@export_group("Sessions")
## A sign-in stays valid this many days from its last use.
@export var session_days := 90
