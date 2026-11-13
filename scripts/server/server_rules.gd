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
## Two kinds (decided 2026-10-25). An access invite lets one person make an
## account; only the server owner makes them. A Kingdom invite code adds an
## account that already exists to a Kingdom; its admins make them. Each lasts
## this many days and works this many times (once, for now).
@export var access_days := 14
@export var access_uses := 1
@export var invite_days := 7
@export var invite_uses := 1
## Open invites one Kingdom may have, and links one account may make a day.
@export var max_open_invites := 20
@export var invites_per_day := 20

@export_group("Feedback")
## The Tutorial's Send feedback notes the server keeps (the oldest go first),
## the longest note and where-line in characters, and notes one account may
## keep at a time (Proposed, 2026-11-12).
@export var feedback_max := 200
@export var feedback_text_max := 400
@export var feedback_where_max := 120
@export var feedback_per_account := 30

@export_group("Sessions")
## A sign-in stays valid this many days from its last use.
@export var session_days := 90

@export_group("Activity slots")
## A Kingdom's live dungeon or Survivors run nobody has been in for this many minutes
## closes by itself, as if someone closed it at the handler (Proposed,
## 2026-10-28). 0 turns the idle close off.
@export var slot_idle_minutes := 30

@export_group("Passwords")
## Shortest password, longest email address, and the HMAC rounds a password is
## stretched by (more rounds slow a thief down and the server's sign-in too).
@export var password_min := 8
@export var email_max := 120
@export var password_rounds := 20000
## Wrong passwords for one email before it is locked, and for how long.
@export var login_tries := 5
@export var login_lock_seconds := 600
## Wrong passwords from one network address (any emails) before the address is
## locked, and for how long.
@export var address_tries := 20
@export var address_lock_seconds := 600
## A reset code mailed to a player works this many minutes; another can be
## asked for after this many seconds.
@export var reset_minutes := 30
@export var reset_resend_seconds := 120
## The address of the game's web page: the confirmation mail's link goes there.
@export var web_url := "https://rffsilva.github.io/KingdomFighters/"
## Hours a confirmation code works.
@export var confirm_hours := 72
## The vault check (AccountVault.limit): the XP and gold a device's save may add
## beyond what the server granted. Each account holds an allowance that starts
## at `start` (room for characters and gold made offline before the account),
## refills `per_minute` up to `cap`, and a save spends it. Proposed numbers.
## Off since 2026-11-01 (Ricardo: trust the client for everything): a save is
## kept as the device sends it, only cleaned. True brings the check back.
@export var vault_check := false
## Whether the server walks a fighter of its own for every player in a lobby
## (`ServerCourtyard`, about 0.2 ms a tick each). Off since 2026-11-13: the
## player's game has been the source of truth since 2026-11-01, so the walk
## decided nothing; the room passes on what each player reports. True brings
## the server's copy back.
@export var courtyard_sim := false
## The biggest solo run in progress an account may keep, in characters (a run is
## a few thousand to a few tens of thousands). Proposed.
@export var run_max_bytes := 400000
@export var allow_xp_start := 600000
@export var allow_xp_cap := 90000
@export var allow_xp_per_minute := 600
@export var allow_gold_start := 100000
@export var allow_gold_cap := 20000
@export var allow_gold_per_minute := 100
