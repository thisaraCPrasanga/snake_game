class_name SafeArea
extends RefCounted
## Display cutout / system bar insets in canvas units (zero on desktop).

const MAX_CONTENT_WIDTH := 720.0


## Returns (left, top, right, bottom).
static func insets(canvas: CanvasItem) -> Vector4:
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


## Horizontal margin that keeps content inside MAX_CONTENT_WIDTH on wide windows.
static func side_margin(total_width: float, minimum: float) -> float:
	return maxf(minimum, (total_width - MAX_CONTENT_WIDTH) * 0.5 + minimum)
