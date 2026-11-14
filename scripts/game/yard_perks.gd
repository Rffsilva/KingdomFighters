class_name YardPerks
extends RefCounted
## The courtyard buildings' perks that sit in code with no account at hand (docs/design/castle-management.md, section 4):
## the School of arms' weapon mastery and the Library's Skill quest progress. They are the member's Kingdom's, read when the
## device loads its account (AccountStore.load_saved) and when the game server tells an Online member the levels. View-side
## bookkeeping: the combat sim never reads them.

## Percent more weapon mastery points earned (School of arms) and Skill quest progress counted (Library).
static var school_percent := 0
static var library_percent := 0

const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")


## Reads the levels from the Kingdom `account` is in: the game server's last word Online, else its own. Loads the screens'
## scripts when it runs, so AccountStore does not depend on them at compile time.
static func set_from_account(account: AccountChest) -> void:
	var room = load("res://scripts/game/courtyard.gd")
	if str(room.castle_kingdom) != "":
		set_from(load("res://scripts/game/realm_desk.gd").online_yard)
	else:
		set_from(account.realm.yard)


## Reads both from the levels `yard` ({building id: level}).
static func set_from(yard: Dictionary) -> void:
	school_percent = CastleEffects.yard_perk_at(yard, &"school_of_arms", CASTLE) / 10
	library_percent = CastleEffects.yard_perk_at(yard, &"library", CASTLE) / 10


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
