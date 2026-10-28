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
const BLURB := "Walk the castle: the Armory, the Gemsmith, the Blacksmith, the Bank, the Trainer, the training pen, the Arena and the Dungeon."
const FINISH := "That is the whole castle. Next: pick a dungeon with the Gatekeeper, or try the Arena. The Trainer is where your levels are picked."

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


## (finished, total) stops in `done`.
func progress(done: Dictionary) -> Vector2i:
	var n := 0
	for s in stops:
		if done.has(s.id):
			n += 1
	return Vector2i(n, stops.size())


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
