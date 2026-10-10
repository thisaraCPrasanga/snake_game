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


## Rounds off the corners of a path (Chaikin corner cutting). Each pass cuts every corner a quarter of the way along both
## segments, so a sharp 90 degree turn becomes a smooth curve like a real snake bending. The first and last points stay
## where they are (the head and the tail tip). `colors` (optional, one per point) is smoothed along with the path.
static func smooth_path(points: PackedVector2Array, colors: PackedColorArray = PackedColorArray(), passes: int = 3) -> Array:
	var has_colors := colors.size() == points.size()
	for _pass in passes:
		var count := points.size()
		if count < 3:
			break
		var out_points := PackedVector2Array()
		var out_colors := PackedColorArray()
		out_points.append(points[0])
		if has_colors:
			out_colors.append(colors[0])
		for i in count - 1:
			var a := points[i]
			var b := points[i + 1]
			if i > 0:
				out_points.append(a.lerp(b, 0.25))
				if has_colors:
					out_colors.append(colors[i].lerp(colors[i + 1], 0.25))
			if i < count - 2:
				out_points.append(a.lerp(b, 0.75))
				if has_colors:
					out_colors.append(colors[i].lerp(colors[i + 1], 0.75))
		out_points.append(points[count - 1])
		if has_colors:
			out_colors.append(colors[count - 1])
		points = out_points
		colors = out_colors
	return [points, colors]


const OUTLINE := Color(0.03, 0.1, 0.2, 0.8)


static func half_disc(center: Vector2, radius: float, start_angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		points.append(center + Vector2.from_angle(start_angle + PI * i / 12.0) * radius)
	return points


## Rounds a closed shape (every corner cut a quarter of the way along both sides, `passes` times).
static func smooth_closed(points: PackedVector2Array, passes: int = 3) -> PackedVector2Array:
	for _pass in passes:
		var out := PackedVector2Array()
		var count := points.size()
		for i in count:
			var a := points[i]
			var b := points[(i + 1) % count]
			out.append(a.lerp(b, 0.25))
			out.append(a.lerp(b, 0.75))
		points = out
	return points


## A soft, rounded star (cute: no sharp points) with an optional dark outline.
static func rounded_star(canvas: CanvasItem, pos: Vector2, outer: float, inner: float, tips: int, rotation: float, color: Color, outline: bool = true) -> void:
	var points := PackedVector2Array()
	for i in tips * 2:
		points.append(pos + Vector2.from_angle(rotation + i * PI / tips) * (outer if i % 2 == 0 else inner))
	points = smooth_closed(points, 3)
	if outline:
		var ring := points.duplicate()
		ring.append(points[0])
		canvas.draw_polyline(ring, OUTLINE, 6.0, true)
	canvas.draw_colored_polygon(points, color)


## Two friendly eyes (white, with a pupil looking `look`) for orbs and little creatures.
static func cute_eyes(canvas: CanvasItem, center: Vector2, spread: float, radius: float, look: Vector2 = Vector2.ZERO) -> void:
	for side: float in [-1.0, 1.0]:
		var eye := center + Vector2(side * spread, 0.0)
		canvas.draw_circle(eye, radius, Color.WHITE)
		canvas.draw_circle(eye + look * radius * 0.35, radius * 0.58, Color(0.08, 0.05, 0.16))
		canvas.draw_circle(eye + look * radius * 0.35 + Vector2(-radius * 0.2, -radius * 0.25), radius * 0.2, Color.WHITE)


## A snake-like creature in the same smooth, cute style as the player's snake: dark outline, solid body in `tint`,
## soft belly shade and shine, a rounded half-circle tail and a round head with big eyes. `points[0]` is the head.
static func snake_figure(canvas: CanvasItem, points: PackedVector2Array, tint: Color, width: float, forward: Vector2, time: float, angry: bool = false) -> void:
	if points.size() < 2:
		return
	var radius := width * 0.5
	var head := points[0]
	var tip := points[points.size() - 1]
	var tail_direction := (tip - points[maxi(0, points.size() - 4)]).normalized()
	if tail_direction == Vector2.ZERO:
		tail_direction = -forward
	var tail_angle := tail_direction.angle() - PI * 0.5
	var outline := Color(OUTLINE, OUTLINE.a * tint.a)
	canvas.draw_polyline(points, outline, width + 8.0, true)
	canvas.draw_colored_polygon(half_disc(tip, radius + 4.0, tail_angle), outline)
	canvas.draw_circle(head, radius * 1.22 + 3.0, outline)
	canvas.draw_polyline(points, tint, width, true)
	canvas.draw_colored_polygon(half_disc(tip, radius, tail_angle), tint)
	var shine := PackedVector2Array()
	var shade := PackedVector2Array()
	for point in points:
		shine.append(point + Vector2(-width * 0.13, -width * 0.19))
		shade.append(point + Vector2(width * 0.1, width * 0.2))
	canvas.draw_polyline(shade, Color(0.0, 0.1, 0.4, 0.2 * tint.a), width * 0.34, true)
	canvas.draw_polyline(shine, Color(1, 1, 1, 0.42 * tint.a), width * 0.26, true)
	canvas.draw_circle(head, radius * 1.22, tint)
	canvas.draw_circle(head + Vector2(-radius * 0.45, -radius * 0.55), radius * 0.45, Color(1, 1, 1, 0.3 * tint.a))
	var side := forward.orthogonal()
	for s: float in [-1.0, 1.0]:
		canvas.draw_circle(head - forward * radius * 0.1 + side * radius * 0.95 * s, radius * 0.24, Color(1.0, 0.55, 0.75, 0.5 * tint.a))
	var blink := fposmod(time + head.x * 0.01, 3.6) < 0.12
	var dark := Color(0.08, 0.05, 0.16)
	for s: float in [-1.0, 1.0]:
		var eye := head + forward * radius * 0.35 + side * radius * 0.52 * s
		if blink:
			canvas.draw_line(eye - side * radius * 0.3, eye + side * radius * 0.3, dark, 2.0, true)
			continue
		canvas.draw_circle(eye, radius * 0.4, Color.WHITE)
		canvas.draw_circle(eye + forward * radius * 0.14, radius * 0.24, dark)
		canvas.draw_circle(eye + forward * radius * 0.14 + Vector2(-radius * 0.07, -radius * 0.09), radius * 0.08, Color.WHITE)
		if angry:
			var brow_from := eye - side * radius * 0.4 * s + forward * radius * 0.5
			var brow_to := eye + side * radius * 0.42 * s + forward * radius * 0.28
			canvas.draw_line(brow_from, brow_to, dark, 2.4, true)


## Points of a snake-like body in pixel space, honouring interpolation.
static func body_points(body: SnakeBody, t: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in body.cells.size():
		points.append(Config.cell_center(body.visual_pos(i, t)))
	if Gfx.candy and points.size() > 2:
		return smooth_path(points, PackedColorArray(), 2)[0]
	return points


static func star(canvas: CanvasItem, pos: Vector2, outer: float, inner: float, points: int, rotation: float, color: Color) -> void:
	var poly := PackedVector2Array()
	for i in points * 2:
		var radius := outer if i % 2 == 0 else inner
		poly.append(pos + Vector2.from_angle(rotation + i * PI / points) * radius)
	canvas.draw_colored_polygon(poly, color)
