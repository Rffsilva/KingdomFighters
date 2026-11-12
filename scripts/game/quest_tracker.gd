class_name QuestTracker
extends RefCounted
## The tracked quest as a two line note at the top of the dungeon and the Arena
## (the courtyard draws its own with the same lines, `QuestBook.tracker_lines`).
## It only reads: the courtyard is where quests finish and pay.

## Ticks between looks at the character's progress (2 seconds).
const REFRESH_TICKS := 120

var title := ""
var lines := ""
var _ticks := 0


## Reads the tracked quest again when it is time (or when `force`).
func update(sheet: CharacterSheet, account: AccountChest, force := false) -> void:
	_ticks -= 1
	if sheet == null or (_ticks > 0 and not force):
		return
	_ticks = REFRESH_TICKS
	var text := QuestBook.tracker_lines(sheet, QuestBook.Context.live(account))
	title = text[0]
	lines = text[1]


## Draws the note on `canvas` with its first line at `at`.
func draw(canvas: CanvasItem, font: Font, style: ArtStyle, at: Vector2, width := 640.0) -> void:
	if title == "":
		return
	# On a phone the note starts past the HUD's grown bars and is drawn at touch size.
	at.x = maxf(at.x, UiTheme.hud_bars_end() + 12.0)
	var big := UiTheme.hud_text(17)
	canvas.draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, width, big, style.grace_pale)
	if lines != "":
		canvas.draw_string(font, at + Vector2(0, big + 5), lines, HORIZONTAL_ALIGNMENT_LEFT, width, UiTheme.hud_text(14),
			Color(style.bone, 0.8))
