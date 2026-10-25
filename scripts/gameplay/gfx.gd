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
## `danger` is the look of everything that can hurt the player: a dark red outline, a pulsing red ring round the head
## (see the visual language notes at the end of this file).
static func snake_figure(canvas: CanvasItem, points: PackedVector2Array, tint: Color, width: float, forward: Vector2, time: float, angry: bool = false, danger: bool = false) -> void:
	if points.size() < 2:
		return
	var radius := width * 0.5
	var head := points[0]
	var tip := points[points.size() - 1]
	var tail_direction := (tip - points[maxi(0, points.size() - 4)]).normalized()
	if tail_direction == Vector2.ZERO:
		tail_direction = -forward
	var tail_angle := tail_direction.angle() - PI * 0.5
	var outline := Color(DANGER_OUTLINE if danger else OUTLINE, OUTLINE.a * tint.a)
	var rim := 5.0 if danger else 4.0
	canvas.draw_polyline(points, outline, width + rim * 2.0, true)
	canvas.draw_colored_polygon(half_disc(tip, radius + rim, tail_angle), outline)
	canvas.draw_circle(head, radius * 1.22 + rim - 1.0, outline)
	if danger:
		var beat := 0.5 + 0.5 * sin(time * 7.0)
		canvas.draw_arc(head, radius * 1.22 + 7.0 + beat * 3.0, 0.0, TAU, 24, Color(DANGER_RED, (0.75 - 0.4 * beat) * tint.a), 2.5, true)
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


# --- Visual language ----------------------------------------------------------------------------------------------
# Everything that can HURT the player is angular or spiky, red/orange, has a very dark red outline, wears hazard stripes,
# a skull or a warning sign, and angry eyebrows when it is a creature. Everything HELPFUL is round and soft, glossy,
# smiling, with a pale halo and a twinkling sparkle. Colour is never the only clue: the silhouette and the animation
# say it too. All shapes are plain polygons (no shaders, no extra viewports) so low-end phones stay smooth.

const DANGER_RED := Color("#e5332a")
const DANGER_ORANGE := Color("#ff8a1f")
const DANGER_OUTLINE := Color(0.22, 0.03, 0.05, 0.95)
const DANGER_LIGHT := Color("#fff3e8")
const TOXIN_PURPLE := Color("#7b2fb8")
const TOXIN_LIGHT := Color("#b56cf0")

static var _stripe_cache: Dictionary = {}
static var _splat_points := PackedVector2Array()


## The white diagonal stripes of a hazard block of `size` x `size`, as polygons relative to the block's corner
## (worked out once per size, then reused every frame).
static func stripe_polygons(size: float, band: float = 8.0) -> Array:
	var key := int(size * 10.0)
	if _stripe_cache.has(key):
		return _stripe_cache[key]
	var square := PackedVector2Array([Vector2.ZERO, Vector2(size, 0.0), Vector2(size, size), Vector2(0.0, size)])
	var result: Array = []
	var start := band
	while start < size * 2.0:
		var end := start + band
		var far := size
		var strip := PackedVector2Array([Vector2(start + far, -far), Vector2(end + far, -far), Vector2(-far, end + far), Vector2(-far, start + far)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(square, strip):
			result.append(piece)
		start += band * 2.0
	_stripe_cache[key] = result
	return result


## A lethal red block with white hazard stripes and a dark outline (roadblocks, moving walls).
static func striped_block(canvas: CanvasItem, rect: Rect2, alpha: float = 1.0) -> void:
	canvas.draw_rect(rect.grow(2.5), Color(DANGER_OUTLINE, DANGER_OUTLINE.a * alpha))
	canvas.draw_rect(rect, Color(DANGER_RED, alpha))
	canvas.draw_set_transform(rect.position)
	for piece: PackedVector2Array in stripe_polygons(rect.size.x):
		canvas.draw_colored_polygon(piece, Color(DANGER_LIGHT, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_rect(rect, Color(DANGER_OUTLINE, alpha), false, 2.0)


## "This cell is about to become dangerous": a pulsing red targeting frame (four corner brackets, cheap to draw even for a
## 20-cell laser line), a faint red wash and (when `with_sign` is true) the warning triangle. Harmless to touch until the
## frame turns into the real thing.
static func warning_cell(canvas: CanvasItem, rect: Rect2, pulse: float, with_sign: bool = true) -> void:
	canvas.draw_rect(rect, Color(DANGER_RED, 0.10 + 0.16 * pulse))
	var line := Color(DANGER_RED, 0.7 + 0.3 * pulse)
	var dark := Color(DANGER_OUTLINE, 0.65)
	var reach := minf(rect.size.x, rect.size.y) * 0.34
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var origin := rect.position + rect.size * corner
		var step_x := Vector2(-reach if corner.x > 0.5 else reach, 0.0)
		var step_y := Vector2(0.0, -reach if corner.y > 0.5 else reach)
		var bracket := PackedVector2Array([origin + step_x, origin, origin + step_y])
		canvas.draw_polyline(bracket, dark, 5.5)
		canvas.draw_polyline(bracket, line, 3.0)
	if with_sign:
		warning_triangle(canvas, rect.get_center(), minf(rect.size.x, rect.size.y) * 0.34, 0.8 + 0.2 * pulse)


## A warning triangle with an exclamation mark (orange, so it never looks like a pick-up).
static func warning_triangle(canvas: CanvasItem, center: Vector2, size: float, alpha: float = 1.0) -> void:
	var apex := Vector2(0.0, -size * 0.95)
	var left := Vector2(-size * 1.05, size * 0.75)
	var right := Vector2(size * 1.05, size * 0.75)
	canvas.draw_colored_polygon(PackedVector2Array([center + apex * 1.32 + Vector2(0, -1), center + left * 1.32, center + right * 1.32]), Color(DANGER_OUTLINE, alpha))
	canvas.draw_colored_polygon(PackedVector2Array([center + apex, center + left, center + right]), Color(DANGER_ORANGE, alpha))
	canvas.draw_line(center + Vector2(0, -size * 0.38), center + Vector2(0, size * 0.18), Color(DANGER_OUTLINE, alpha), size * 0.28, true)
	canvas.draw_circle(center + Vector2(0, size * 0.48), size * 0.17, Color(DANGER_OUTLINE, alpha))


## A sea-mine: dark spiked ball with a blinking red light. Sharp spikes, nothing round and friendly about it.
static func mine(canvas: CanvasItem, center: Vector2, radius: float, time: float, alpha: float = 1.0) -> void:
	var spikes := PackedVector2Array()
	for i in 16:
		var angle := i * PI / 8.0 + time * 0.4
		spikes.append(center + Vector2.from_angle(angle) * (radius * 1.5 if i % 2 == 0 else radius * 0.95))
	canvas.draw_colored_polygon(spikes, Color(0.16, 0.05, 0.12, alpha))
	canvas.draw_circle(center, radius * 1.02, Color(DANGER_OUTLINE, alpha))
	canvas.draw_circle(center, radius * 0.88, Color(0.34, 0.16, 0.30, alpha))
	canvas.draw_circle(center + Vector2(-radius * 0.3, -radius * 0.34), radius * 0.2, Color(1, 1, 1, 0.55 * alpha))
	var blink := 0.5 + 0.5 * sin(time * 9.0)
	canvas.draw_circle(center, radius * 0.42, Color(DANGER_RED.lerp(Color.WHITE, blink * 0.5), alpha))
	canvas.draw_arc(center, radius * 1.5, 0.0, TAU, 20, Color(DANGER_RED, (0.25 + 0.4 * blink) * alpha), 2.0, true)


## A small skull: the one picture everybody understands as poison.
static func skull(canvas: CanvasItem, center: Vector2, radius: float, alpha: float = 1.0) -> void:
	var bone := Color(1.0, 0.97, 0.9, alpha)
	var dark := Color(DANGER_OUTLINE, alpha)
	var jaw := Rect2(center + Vector2(-radius * 0.55, radius * 0.3), Vector2(radius * 1.1, radius * 0.95))
	canvas.draw_circle(center + Vector2(0, -radius * 0.1), radius + 1.8, dark)
	canvas.draw_rect(jaw.grow(1.6), dark)
	canvas.draw_circle(center + Vector2(0, -radius * 0.1), radius, bone)
	canvas.draw_rect(jaw, bone)
	canvas.draw_circle(center + Vector2(-radius * 0.42, -radius * 0.1), radius * 0.28, dark)
	canvas.draw_circle(center + Vector2(radius * 0.42, -radius * 0.1), radius * 0.28, dark)
	canvas.draw_line(center + Vector2(0, radius * 0.55), center + Vector2(0, radius * 1.05), dark, 1.4)


## A jagged, bubbling toxic puddle with a skull. The SPIKY outline and the skull mark it as harmful; the purple keeps
## it away from the green and pink pick-ups.
static func toxin_splat(canvas: CanvasItem, center: Vector2, time: float, alpha: float = 1.0) -> void:
	if _splat_points.is_empty():
		for i in 14:
			_splat_points.append(Vector2.from_angle(i * TAU / 14.0) * (16.0 if i % 2 == 0 else 11.5 + float((i * 7) % 3)))
	canvas.draw_set_transform(center)
	canvas.draw_colored_polygon(_scaled(_splat_points, 1.16), Color(DANGER_OUTLINE, alpha))
	canvas.draw_colored_polygon(_splat_points, Color(TOXIN_PURPLE, alpha))
	canvas.draw_colored_polygon(_scaled(_splat_points, 0.62), Color(TOXIN_LIGHT, 0.55 * alpha))
	canvas.draw_set_transform(Vector2.ZERO)
	var bob := sin(time * 4.0 + center.x) * 1.5
	canvas.draw_circle(center + Vector2(-9.0, -7.0 + bob), 2.4, Color(1, 0.85, 1, 0.7 * alpha))
	canvas.draw_circle(center + Vector2(9.0, 6.0 - bob), 1.8, Color(1, 0.85, 1, 0.7 * alpha))
	skull(canvas, center + Vector2(0, -1), 6.0, alpha)


static func _scaled(points: PackedVector2Array, factor: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(point * factor)
	return out


## A twinkling four-pointed sparkle. Only helpful things have these.
static func sparkle(canvas: CanvasItem, pos: Vector2, size: float, color: Color, spin: float = 0.0) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(pos + Vector2.from_angle(spin + i * PI / 4.0) * (size if i % 2 == 0 else size * 0.28))
	canvas.draw_colored_polygon(points, color)


## The pale round halo behind a pick-up.
static func halo(canvas: CanvasItem, center: Vector2, radius: float, pulse: float) -> void:
	canvas.draw_circle(center, radius, Color(1, 1, 1, 0.14 + 0.1 * pulse))


## The golden boss-charge orb: a coin with a star. `call_out` adds pulsing rings (used while the player needs one).
static func charge_orb(canvas: CanvasItem, center: Vector2, radius: float, color: Color, time: float, call_out: bool = false) -> void:
	if call_out:
		var beat := 0.5 + 0.5 * sin(time * 6.0)
		canvas.draw_arc(center, radius + 9.0 + beat * 5.0, 0.0, TAU, 28, Color("#ffd75e", 0.9 - 0.45 * beat), 3.5, true)
		canvas.draw_arc(center, radius + 15.0 + beat * 6.0, 0.0, TAU, 28, Color("#ffd75e", 0.5 - 0.35 * beat), 2.5, true)
	canvas.draw_circle(center, radius + 4.0, OUTLINE)
	canvas.draw_circle(center, radius + 1.5, Color("#fff0a0"))
	canvas.draw_circle(center, radius - 1.5, color)
	rounded_star(canvas, center, radius * 0.62, radius * 0.34, 5, -PI * 0.5, Color.WHITE, false)
	canvas.draw_circle(center + Vector2(-radius * 0.45, -radius * 0.5), radius * 0.2, Color(1, 1, 1, 0.7))
	sparkle(canvas, center + Vector2(radius * 0.95, -radius * 0.95), 4.5 + 2.0 * sin(time * 7.0), Color(1, 1, 1, 0.95), time)


## A spiky virus: round body with stalks and red knobs all round and angry eyes. A spiky outline, unlike the soft rounded
## star of the rare pick-up it used to be confused with.
static func virus(canvas: CanvasItem, center: Vector2, radius: float, tint: Color, time: float) -> void:
	var spin := time * 0.9
	for i in 10:
		var dir := Vector2.from_angle(spin + i * TAU / 10.0)
		canvas.draw_line(center + dir * radius * 0.7, center + dir * (radius + 6.0), DANGER_OUTLINE, 5.0, true)
		canvas.draw_circle(center + dir * (radius + 6.0), 3.6, DANGER_OUTLINE)
	for i in 10:
		var dir := Vector2.from_angle(spin + i * TAU / 10.0)
		canvas.draw_line(center + dir * radius * 0.7, center + dir * (radius + 5.0), tint.darkened(0.15), 2.6, true)
		canvas.draw_circle(center + dir * (radius + 6.0), 2.2, DANGER_RED)
	canvas.draw_circle(center, radius + 3.0, DANGER_OUTLINE)
	canvas.draw_circle(center, radius, tint)
	canvas.draw_circle(center + Vector2(-radius * 0.35, -radius * 0.4), radius * 0.3, Color(1, 1, 1, 0.3))
	var dark := Color(0.08, 0.05, 0.16)
	for side: float in [-1.0, 1.0]:
		var eye := center + Vector2(side * radius * 0.42, -radius * 0.08)
		canvas.draw_circle(eye, radius * 0.27, Color.WHITE)
		canvas.draw_circle(eye + Vector2(0, radius * 0.06), radius * 0.15, dark)
		canvas.draw_line(eye + Vector2(-side * radius * 0.3, -radius * 0.42), eye + Vector2(side * radius * 0.3, -radius * 0.22), dark, 2.4, true)
	canvas.draw_line(center + Vector2(-radius * 0.3, radius * 0.45), center + Vector2(radius * 0.3, radius * 0.45), dark, 2.2, true)
