class_name Gfx
extends RefCounted
## Cheap neon drawing helpers shared by the arena, enemies, shifts and UI.

static var antialias := true
static var glow_enabled := true


static func glow_circle(canvas: CanvasItem, pos: Vector2, radius: float, color: Color, strength: float = 0.28) -> void:
	if glow_enabled:
		canvas.draw_circle(pos, radius * 2.1, Color(color, strength * 0.45))
		canvas.draw_circle(pos, radius * 1.5, Color(color, strength))
	canvas.draw_circle(pos, radius, color)


static func glow_rect(canvas: CanvasItem, rect: Rect2, color: Color, strength: float = 0.25) -> void:
	if glow_enabled:
		canvas.draw_rect(rect.grow(5.0), Color(color, strength * 0.45))
		canvas.draw_rect(rect.grow(2.5), Color(color, strength))
	canvas.draw_rect(rect, color)


static func polyline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float, glow: bool = true) -> void:
	if points.size() < 2:
		return
	if glow and glow_enabled:
		canvas.draw_polyline(points, Color(color, 0.14), width * 2.0)
		canvas.draw_polyline(points, Color(color, 0.22), width * 1.4)
	canvas.draw_polyline(points, color, width, antialias)


static func ring(canvas: CanvasItem, pos: Vector2, radius: float, color: Color, width: float = 3.0) -> void:
	canvas.draw_arc(pos, radius, 0.0, TAU, 28, color, width, antialias)


static func cell_rect(cell: Vector2, inset: float = 2.0) -> Rect2:
	var origin := Config.cell_to_pos(cell)
	return Rect2(origin + Vector2(inset, inset), Vector2(Config.CELL - inset * 2.0, Config.CELL - inset * 2.0))


static func hue_color(hue: float, saturation: float = 0.85, value: float = 1.0) -> Color:
	return Color.from_hsv(fposmod(hue, 1.0), saturation, value)


## Points of a snake-like body in pixel space, honouring interpolation.
static func body_points(body: SnakeBody, t: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in body.cells.size():
		points.append(Config.cell_center(body.visual_pos(i, t)))
	return points


static func star(canvas: CanvasItem, pos: Vector2, outer: float, inner: float, points: int, rotation: float, color: Color) -> void:
	var poly := PackedVector2Array()
	for i in points * 2:
		var radius := outer if i % 2 == 0 else inner
		poly.append(pos + Vector2.from_angle(rotation + i * PI / points) * radius)
	canvas.draw_colored_polygon(poly, color)
