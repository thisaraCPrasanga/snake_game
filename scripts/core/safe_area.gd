class_name SafeArea
extends RefCounted
## Display cutout / system bar insets in canvas units (zero on desktop), plus a few layout helpers.
##
## On Android the insets come from the window itself (DisplayServer.get_display_safe_area), so they follow the real
## status bar, display cut-out and navigation bar of the device: gesture or three-button navigation, any height.
## Nothing here hard-codes a bar size. Only a small minimum is kept at the bottom (MIN_BOTTOM) for the gesture area.

const MAX_CONTENT_WIDTH := 720.0
## Never place a control closer than this to the bottom edge, even when the system reports no bar (immersive mode):
## the system back/home gesture works in that strip.
const MIN_BOTTOM := 20.0
## Group that screens, the HUD and the touch controls join; Main calls on_safe_area_changed() on all of them when the
## window or the insets change (rotation, split screen, navigation mode, a cut-out appearing...).
const GROUP := &"safe_area"
const OVERLAY_GROUP := &"safe_overlay"

## Tests (tools/layout_audit.gd) set this to simulate a device: (left, top, right, bottom) in canvas units.
static var test_insets: Variant = null


## Returns (left, top, right, bottom).
static func insets(canvas: CanvasItem) -> Vector4:
	if test_insets != null:
		return test_insets
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var window := Vector2(DisplayServer.window_get_size())
	if window.x <= 0.0 or window.y <= 0.0:
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var visible := canvas.get_viewport().get_visible_rect().size
	var scale_x := visible.x / window.x
	var scale_y := visible.y / window.y
	return Vector4(
		maxf(0.0, safe.position.x * scale_x),
		maxf(0.0, safe.position.y * scale_y),
		maxf(0.0, (window.x - safe.end.x) * scale_x),
		maxf(0.0, (window.y - safe.end.y) * scale_y))


## The bottom inset to use for placing controls: the real inset, but never less than MIN_BOTTOM.
static func bottom(canvas: CanvasItem) -> float:
	return maxf(insets(canvas).w, MIN_BOTTOM)


## Horizontal margin that keeps content inside MAX_CONTENT_WIDTH on wide windows.
static func side_margin(total_width: float, minimum: float) -> float:
	return maxf(minimum, (total_width - MAX_CONTENT_WIDTH) * 0.5 + minimum)


## Pads a full-screen overlay's content (a CenterContainer or ScrollContainer) so it stays inside the safe area: below the
## status bar / cut-out, above the navigation area and above the banner ad. Returns the size of the padded area.
## The node is remembered, so Main can re-fit it when the window or the insets change.
static func fit_overlay(node: Control) -> Vector2:
	var inset := insets(node)
	var reserved_bottom := bottom(node) + Ads.banner_space(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.offset_left = inset.x
	node.offset_top = inset.y
	node.offset_right = -inset.z
	node.offset_bottom = -reserved_bottom
	if not node.is_in_group(OVERLAY_GROUP):
		node.add_to_group(OVERLAY_GROUP)
	var parent := node.get_parent() as Control
	var parent_size := parent.size if parent != null else Vector2.ZERO
	return Vector2(parent_size.x - inset.x - inset.z, parent_size.y - inset.y - reserved_bottom)


static func refit_overlays(tree: SceneTree) -> void:
	for node in tree.get_nodes_in_group(OVERLAY_GROUP):
		if node is Control and node.is_inside_tree():
			fit_overlay(node as Control)


## Canvas size the project's stretch settings (canvas_items, expand, 720 x 1280) give a window of `window` pixels.
static func canvas_size_for(window: Vector2) -> Vector2:
	var base := Vector2(720.0, 1280.0)
	if window.x / window.y > base.x / base.y:
		return Vector2(base.y * window.x / window.y, base.y)
	return Vector2(base.x, base.x * window.y / window.x)
