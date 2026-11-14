class_name BattleSetup
extends RefCounted
## What the Marshal hands the siege scene (battle.gd), and what a test may set instead: the threat, the attackers' race
## ("" draws it), the seed (-1 draws it), the code of the Online Kingdom whose server keeps the army ("" for the
## device's own) with where its requests go, the army to fight with (empty: the device's own) and a siege config of
## its own. A plain holder so the courtyard and the scene do not load each other.

static var threat := 1
static var race: StringName = &""
static var seed_value := -1
static var kingdom := ""
static var request := Callable()
static var army := {}
static var config: BattleConfig = null
## The Kingdom's castle for this siege (an Online Kingdom's, from the server); null: the device's own.
static var castle_state: KingdomState = null
## An attack (docs/design/battles.md, Attack sieges): the mode ("defend" or "attack"), the defender's kit ({race, threat,
## level, soldiers, leaders: [sworn codes], walls, watchtower}, and optionally `army` to fight with), what is called when
## the siege is over (`on_done(won, lost, spoils)`) and the scene to go back to ("" the courtyard's Marshal).
static var mode: StringName = &"defend"
static var defender := {}
## The defence of a territory (docs/design/battles.md, Defending a territory): its outpost kit ({territory, threat, race,
## level, soldiers, fort, garrison, governor}, and optionally `army`); empty for the castle's defence.
static var outpost := {}
static var on_done := Callable()
static var return_scene := ""


## Back to what a normal visit hands over.
static func reset() -> void:
	threat = 1
	race = &""
	seed_value = -1
	kingdom = ""
	request = Callable()
	army = {}
	config = null
	castle_state = null
	mode = &"defend"
	defender = {}
	outpost = {}
	on_done = Callable()
	return_scene = ""
