class_name PackLoadingBar
extends CanvasLayer
## The one loading bar of the content packs (docs/tech.md "Content packs"): a dimmed screen with a gold bar and
## the size of what is coming, nothing else (pictures over text). Every scene change that needs packs goes
## through `PackLoadingBar.enter(tree, scene_path, pack_ids)`, which shows it only when a pack is missing.
## A failed fetch (no connection) shows one plain line and a Retry button. View side only.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const BAR_SIZE := Vector2(520, 18)
## Packs smaller than this arrive too fast to show a bar for (the bar waits this long before it appears).
const SHOW_AFTER_MSEC := 250

var ids: Array = []
var _fill: ColorRect
var _frame: Panel
var _size_label: Label
var _error_label: Label
var _retry: Button
var _cover: ColorRect
var _started := 0


## Loads the packs `ids` behind a bar, then returns true (false: they did not come and the person gave up).
## Returns at once when they are all there (no bar).
static func wait_for(tree: SceneTree, ids: Array) -> bool:
	var packs := ContentPacks.the()
	if packs.missing(ids).is_empty():
		return true
	var bar := PackLoadingBar.new()
	bar.ids = ids
	tree.root.add_child(bar)
	var was_paused := tree.paused
	tree.paused = true
	var ok: bool = await bar.run()
	tree.paused = was_paused
	bar.queue_free()
	return ok


## Changes to `scene_path` once the packs `ids` are mounted (the bar shows when any is missing).
static func enter(tree: SceneTree, scene_path: String, ids: Array) -> void:
	await wait_for(tree, ids)
	if tree.current_scene != null or tree.root != null:
		tree.change_scene_to_file(scene_path)


func run() -> bool:
	_started = Time.get_ticks_msec()
	var packs := ContentPacks.the()
	while true:
		var ok: bool = await packs.ensure(ids)
		if ok:
			return true
		# A pack failed: say so, and wait for Retry.
		_show_error()
		await _retry.pressed
		_hide_error()
		packs.retry(ids)
	return false


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = Color(STYLE.void_color, 0.92)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.visible = false
	add_child(_cover)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	_frame = Panel.new()
	_frame.custom_minimum_size = BAR_SIZE + Vector2(8, 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = STYLE.ink
	sb.border_color = STYLE.grace_dark
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	_frame.add_theme_stylebox_override("panel", sb)
	box.add_child(_frame)
	_fill = ColorRect.new()
	_fill.color = STYLE.grace
	_fill.position = Vector2(4, 4)
	_fill.size = Vector2(0, BAR_SIZE.y)
	_frame.add_child(_fill)
	_size_label = Label.new()
	_size_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_size_label.add_theme_color_override("font_color", STYLE.bone)
	_size_label.add_theme_font_size_override("font_size", 18)
	box.add_child(_size_label)
	_error_label = Label.new()
	_error_label.text = "No connection"
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.add_theme_color_override("font_color", STYLE.grace_pale)
	_error_label.add_theme_font_size_override("font_size", 22)
	_error_label.visible = false
	box.add_child(_error_label)
	_retry = Button.new()
	_retry.text = "Retry"
	_retry.custom_minimum_size = Vector2(160, 40)
	_retry.visible = false
	box.add_child(_retry)


func _process(_delta: float) -> void:
	if _cover == null:
		return
	if not _cover.visible and Time.get_ticks_msec() - _started >= SHOW_AFTER_MSEC:
		_cover.visible = true
	var packs := ContentPacks.the()
	_fill.size.x = BAR_SIZE.x * packs.progress(ids)
	_size_label.text = size_text(packs.bytes_left(ids))


func _show_error() -> void:
	_cover.visible = true
	_error_label.visible = true
	_retry.visible = true
	_retry.grab_focus()


func _hide_error() -> void:
	_error_label.visible = false
	_retry.visible = false


## "12 MB" for a byte count (the size of what is still coming).
static func size_text(bytes: int) -> String:
	if bytes <= 0:
		return ""
	return "%.1f MB" % (float(bytes) / 1048576.0) if bytes < 10 * 1048576 else "%d MB" % roundi(float(bytes) / 1048576.0)
