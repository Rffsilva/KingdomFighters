class_name ViewFit
extends RefCounted
## A menu panel never outgrows the 1280 x 720 view (2026-11-04, mobile): when its
## contents ask for more room than the view has (a phone's bigger buttons and
## text, a long list), the panel is scaled down about its center until it fits,
## so its Close and Back buttons stay on screen and under a finger. A panel that
## fits is left alone. Touches follow the scale (it is the control's own scale).

const VIEW := Vector2(1280, 720)
## Space left around a shrunk panel, in view pixels.
const MARGIN := 6.0
## Never smaller than this: below it the panel has to scroll instead.
const MIN_SCALE := 0.6


## The scale that fits `size` into the view; 1 when it already fits.
static func scale_for(size: Vector2, view := VIEW) -> float:
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	var room := view - Vector2(MARGIN, MARGIN) * 2.0
	return clampf(minf(1.0, minf(room.x / size.x, room.y / size.y)), MIN_SCALE, 1.0)


## `holder` is what to scale when the panel's parent is a plain full screen Control
## (a margin around the panel). Keeps `panel` inside the view from now on. A container resets the scale of
## its children, so a panel centered by a CenterContainer is fitted by scaling
## that container (full screen, sized up to the panel when the panel is bigger)
## about its center.
static func attach(panel: Control, holder: Control = null) -> void:
	# The lambda holds weak references: a deferred refit can run after the menu was
	# freed (a test, or a quick Close), and a lambda capturing a freed object errors.
	var panel_ref := weakref(panel)
	var holder_ref: WeakRef = weakref(holder) if holder else null
	var refit := func() -> void:
		var live_panel: Control = panel_ref.get_ref() as Control
		var live_holder: Control = holder_ref.get_ref() as Control if holder_ref else null
		if live_panel == null or (holder_ref != null and live_holder == null):
			return
		var target: Control = live_holder if live_holder else live_panel
		if live_holder == null and live_panel.get_parent() is CenterContainer:
			target = live_panel.get_parent()
		var k := scale_for(target.get_combined_minimum_size())
		target.pivot_offset = target.size / 2.0
		target.scale = Vector2(k, k)
		if k < 1.0 and target != live_panel and target.size.x > 0.0:
			target.position = (VIEW - target.size) / 2.0
	(holder if holder else panel).minimum_size_changed.connect(refit, CONNECT_DEFERRED)
	(holder if holder else panel).resized.connect(refit, CONNECT_DEFERRED)
	panel.tree_entered.connect(refit, CONNECT_DEFERRED)
	refit.call_deferred()
