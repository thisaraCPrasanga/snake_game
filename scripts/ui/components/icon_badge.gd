class_name IconBadge
extends Control
## Rounded-square badge with a vertical colour gradient and a white icon (the icon tiles of the main menu).

var icon: StringName = &""
var top_color := Color.WHITE
var bottom_color := Color.GRAY
var corner := 22.0


func _init(icon_name: StringName = &"", top: Color = Color.WHITE, bottom: Color = Color.GRAY, badge_size: float = 72.0) -> void:
	icon = icon_name
	top_color = top
	bottom_color = bottom
	corner = badge_size * 0.3
	custom_minimum_size = Vector2(badge_size, badge_size)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Outline of a rounded rectangle as a polygon (clockwise), for gradients that StyleBoxes cannot draw.
static func rounded_points(rect: Rect2, radius: float, steps: int = 7) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var centers: Array[Vector2] = [
		Vector2(rect.end.x - r, rect.position.y + r), Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r), Vector2(rect.position.x + r, rect.position.y + r)]
	for corner_index in 4:
		var start_angle := -PI * 0.5 + corner_index * PI * 0.5
		for i in steps + 1:
			points.append(centers[corner_index] + Vector2.from_angle(start_angle + PI * 0.5 * i / steps) * r)
	return points


## Fills a rounded rectangle with a top-to-bottom colour gradient.
static func draw_gradient_box(canvas: CanvasItem, rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	var points := rounded_points(rect, radius)
	var colors := PackedColorArray()
	for point in points:
		colors.append(top.lerp(bottom, clampf((point.y - rect.position.y) / maxf(1.0, rect.size.y), 0.0, 1.0)))
	canvas.draw_polygon(points, colors)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size - Vector2(0, 5))
	draw_colored_polygon(rounded_points(Rect2(Vector2(0, 5), rect.size), corner), Color(0.2, 0.1, 0.0, 0.25))
	draw_colored_polygon(rounded_points(rect, corner), Color(1, 1, 1, 0.97))
	var inner := rect.grow(-3.5)
	draw_gradient_box(self, inner, corner - 3.0, top_color, bottom_color)
	draw_colored_polygon(rounded_points(Rect2(inner.position + Vector2(6, 4), Vector2(inner.size.x - 12, inner.size.y * 0.36)), corner * 0.7), Color(1, 1, 1, 0.22))
	UIIcons.draw(self, icon, rect.size * 0.5, minf(rect.size.x, rect.size.y) * 0.54, Color(1, 1, 1, 0.98))
