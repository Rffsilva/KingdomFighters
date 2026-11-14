extends Node
## How often the game draws (2026-11-13, Ricardo: "the game is heating my Mac"). The sim
## steps 60 times a second, so a frame drawn between two ticks shows nothing new: on a
## 120 Hz screen (a MacBook Pro, an iPad Pro, most new phones) the game drew every picture
## twice. This autoload caps drawing at the sim's rate on screens faster than it, and lets
## the engine rest while nothing on screen changes (a menu standing still is not drawn
## again). View side only: the sim's ticks are never touched. Off in headless runs (tests,
## the server) and while a movie is recorded.

## Frames drawn a second at most: the sim's tick rate.
const MAX_FPS := CombatSim.TICKS_PER_SECOND
## A screen is "faster than the cap" above this many frames a second (a 60 Hz screen
## measures 59 to 61; capping one to its own rate only makes it stutter).
const FAST_SCREEN_FPS := 70.0
## Where the screen's rate is unknown (the browser) it is measured over this many frames,
## again and again, until a fast screen is seen.
const MEASURE_FRAMES := 90

## Tools that measure the raw cost of a frame turn the pace off (`set_enabled(false)`).
static var enabled := true

var _frames := 0
var _since_usec := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not paces_here():
		set_process(false)
		return
	OS.low_processor_usage_mode = true
	_since_usec = Time.get_ticks_usec()
	_apply(DisplayServer.screen_get_refresh_rate())


## Whether this run draws for a person: not a headless run, not a movie being written,
## not a tool run by `--script` (a shot tool draws into a SubViewport and waits for
## `frame_post_draw`: with the engine resting, that frame never comes and the tool hangs).
static func paces_here() -> bool:
	if OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s"):
		return false
	return enabled and DisplayServer.get_name() != "headless" and not OS.has_feature("movie")


## The cap for a screen that refreshes `rate` times a second (0 or less: unknown):
## MAX_FPS on a fast screen, 0 (no cap, vsync paces it) otherwise.
static func cap_for(rate: float) -> int:
	return MAX_FPS if rate > FAST_SCREEN_FPS else 0


## Turns the pace off (or back on) for the rest of the run: no cap, no resting.
static func set_enabled(on: bool) -> void:
	enabled = on
	if DisplayServer.get_name() == "headless":
		return
	OS.low_processor_usage_mode = on
	if not on:
		Engine.max_fps = 0


func _apply(rate: float) -> void:
	if cap_for(rate) > 0:
		Engine.max_fps = cap_for(rate)


## The engine tells a desktop screen's rate; the browser does not, so the frames that
## really pass are counted there. Once capped, nothing more is measured.
func _process(_delta: float) -> void:
	if not enabled or Engine.max_fps > 0:
		return
	_frames += 1
	if _frames < MEASURE_FRAMES:
		return
	var now := Time.get_ticks_usec()
	var known := DisplayServer.screen_get_refresh_rate()
	_apply(known if known > 0.0 else _frames * 1000000.0 / maxf(now - _since_usec, 1.0))
	_frames = 0
	_since_usec = now
