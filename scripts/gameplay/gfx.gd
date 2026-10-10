class_name Gfx
extends RefCounted
## Cheap neon drawing helpers shared by the arena, enemies, shifts and UI.

static var antialias := true
static var glow_enabled := true
## The bright "meadow" look: no neon glow, soft dark outlines instead (set by the arena when its theme asks for it).
static var candy := false


## Draws `draw_call` a few times, nudged in four directions, in a dark colour: a cheap outline for the bright look.
static func outline_pass(canvas: CanvasItem, draw_call: Callable) -> void:
	for offset: Vector2 in [Vector2(2.5, 1.0), Vector2(-2.5, 1.0), Vector2(0.0, 3.5), Vector2(0.0, -2.0)]:
		canvas.draw_set_transform(offset, 0.0, Vector2.ONE)
		draw_call.call()
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func glowing() -> bool:
	return glow_enabled and not candy


static func glow_circle(canvas: CanvasItem, pos: Vector2, radius: float, color: Color, strength: float = 0.28) -> void:
	if glowing():
		canvas.draw_circle(pos, radius * 2.1, Color(color, strength * 0.45))
		canvas.draw_circle(pos, radius * 1.5, Color(color, strength))
	elif candy:
		canvas.draw_circle(pos + Vector2(0, 1.5), radius + 3.0, Color(0.03, 0.1, 0.18, 0.7 * color.a))
	canvas.draw_circle(pos, radius, color)


static func glow_rect(canvas: CanvasItem, rect: Rect2, color: Color, strength: float = 0.25) -> void:
	if glowing():
		canvas.draw_rect(rect.grow(5.0), Color(color, strength * 0.45))
		canvas.draw_rect(rect.grow(2.5), Color(color, strength))
	elif candy:
		canvas.draw_rect(rect.grow(3.0), Color(0.03, 0.1, 0.18, 0.7 * color.a))
	canvas.draw_rect(rect, color)


static func polyline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float, glow: bool = true) -> void:
	if points.size() < 2:
		return
	if glow and glowing():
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
