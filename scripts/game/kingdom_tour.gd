class_name KingdomTour
extends Resource
## The Kingdom tour (data/tutorial/kingdom_tour.tres): the Helper's fourth
## level, played in the castle courtyard instead of the arena. The player walks
## from place to place (shops, Trainer, training pen, Arena, Dungeon) and a
## card on arrival says what each is for. Finished stops are saved with the
## tutorial's progress.

const SAVE_PATH := "user://tutorial.cfg"
const SECTION := "kingdom_tour"
const NAME := "Kingdom"
const BLURB := "What to do in your Kingdom: the Armory, the shops, the Trainer, the pen, the Dungeon, the Open World, Survive and playing with friends."
## The card shown before the first stop (the first run offers it on its own).
const WELCOME_TITLE := "Welcome to your Kingdom"
const WELCOME := "You lead a family of fighters. Each starts at level 1 and grows to level 30. You grow them in a loop:\n\n1. Go down a Dungeon, out into the Open World, or into Survivor mode, and fight.\n2. Fights give XP and loot: gear and jewels.\n3. Back in the castle, wear the gear and spend your levels.\n4. Go deeper, with friends if you like.\n\nThe tour walks you past each place in the castle and says what it is for. It takes a few minutes, and you can leave it any time."
const WELCOME_GO := "Show me around"
const WELCOME_SKIP := "Not now"
## The card shown after the last stop.
const FINISH_TITLE := "Where to start"
const FINISH := "1. Open the Armory and check your gear, and the Skill book for the Skills you carry.\n2. Try them on the dummy in the training pen.\n3. Ask the Gatekeeper for the Crypt, floor 1, and break your chest at the end.\n4. Come back: wear the new gear, then visit the Trainer for your level.\n5. From level 3, take the south gate out to the Open World and clear a camp.\n6. Open the Quests in the menu (Esc): a chain of quests guides you all the way to level 30.\n7. Later, visit the Weapon Master to pick other Combo enders and Uniques for your weapon.\n\nThe Helper repeats this tour, and teaches the fighting, whenever you want."
const FINISH_GO := "Done"
## The line shown when the first-run offer is turned down.
## The panel's heading and the last line of the first steps.
const FIRST_STEPS := "First steps"
const FIRST_STEPS_LAST := "Go when you are ready."
const SKIPPED := "No problem. Talk to the Helper, west of where you arrive, to take the tour whenever you like."

@export var stops: Array[TourStop] = []

## Where progress is read and written (tests use their own file).
static var save_path := SAVE_PATH


## The index of the first stop not finished in `done`, or the first stop when
## all are.
func first_unfinished(done: Dictionary) -> int:
	for k in stops.size():
		if not done.has(stops[k].id):
			return k
	return 0


## The stops of the first steps, in their order (`TourStop.first_step`).
func first_steps() -> Array[TourStop]:
	var out: Array[TourStop] = []
	for s in stops:
		if s.first_step > 0:
			out.append(s)
	out.sort_custom(func(a: TourStop, b: TourStop): return a.first_step < b.first_step)
	return out


## (finished, total) stops in `done`.
func progress(done: Dictionary) -> Vector2i:
	var n := 0
	for s in stops:
		if done.has(s.id):
			n += 1
	return Vector2i(n, stops.size())


## (finished, total) of the first steps in `done`: what the quest "Walk the
## Kingdom" counts, so a new player never needs the full tour.
func first_steps_progress(done: Dictionary) -> Vector2i:
	var n := 0
	var steps := first_steps()
	for s in steps:
		if done.has(s.id):
			n += 1
	return Vector2i(n, steps.size())


## Whether the first-run offer is made at all: never on a headless run
## (tests, the server), unless a test turns it on.
static var offer_in_headless := false


## The first-run offer: made once per device, until it is taken or turned down.
static func should_offer() -> bool:
	if DisplayServer.get_name() == "headless" and not offer_in_headless:
		return false
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	return not cfg.get_value(SECTION, "offered", false) and read_done().is_empty()


## Remembers the offer was made, so it is not made again.
static func mark_offered() -> void:
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	cfg.set_value(SECTION, "offered", true)
	cfg.save(save_path)


## The finished stops' ids saved on this device.
static func read_done() -> Dictionary:
	var out := {}
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return out
	for key in cfg.get_value(SECTION, "done", []):
		out[StringName(key)] = true
	return out


## Saves a stop as finished; the tutorial's own lessons in the same file stay.
static func mark_done(id: StringName) -> void:
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	var done := read_done()
	done[id] = true
	var names: Array = []
	for key in done:
		names.append(String(key))
	cfg.set_value(SECTION, "done", names)
	cfg.save(save_path)
