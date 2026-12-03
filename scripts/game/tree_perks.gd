class_name TreePerks
extends RefCounted
## The Great Tree's perks that sit in code with no account at hand (docs/design/castle-management.md, section 5): the
## Drill master's weapon mastery. It is the member's Kingdom's, read when the device loads its account
## (AccountStore.load_saved) and when the game server tells an Online member the ranks. View-side bookkeeping: the combat
## sim never reads it.

## Percent more weapon mastery points earned (Drill master).
static var mastery_percent := 0


## Reads the ranks from the Kingdom `account` is in: the game server's last word Online, else its own. Loads the screens'
## scripts when it runs, so AccountStore does not depend on them at compile time.
static func set_from_account(account: AccountChest) -> void:
	var room = load("res://scripts/game/courtyard.gd")
	if str(room.castle_kingdom) != "":
		set_from(load("res://scripts/game/realm_desk.gd").online_ranks)
	else:
		set_from(account.realm.tree_ranks())


## Reads the perks from the ranks `ranks` ({passive id: rank}).
static func set_from(ranks: Dictionary) -> void:
	mastery_percent = PassiveEffects.mastery_percent(ranks)


## `n` raised by `percent`, the part short of a whole point carried in `flags[key]` (hundredths) for next time.
static func boosted(n: int, percent: int, flags: Dictionary, key: String) -> int:
	if percent <= 0 or n <= 0:
		return n
	var total := int(flags.get(key, 0)) + n * percent
	if total % 100 > 0:
		flags[key] = total % 100
	else:
		flags.erase(key)
	return n + total / 100
