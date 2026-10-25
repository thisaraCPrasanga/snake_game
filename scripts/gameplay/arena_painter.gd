class_name ArenaPainter
extends Node2D
## Paints the arena's unchanging parts: soft checkered grass, flowers and grass tufts, the rounded outer fence, and the
## obstacle blocks: dark cobblestones inside red-and-white "caution tape" frames with stop marks. Obstacles are the
## harmful things in the arena, so they use the danger look (see the visual language notes in gfx.gd): red, white, dark
## outline, never the friendly blue gems or fence colours. It is drawn ONCE into a big texture (see ArenaView.bake_static),
## so the game only has to draw one picture each frame and the edges stay smooth.

var map: ArenaMap
var floor_color := Color("#8fd46b")
var tile_color := Color("#7cc65b")
var fence_color := Color("#e08a36")
var accent_green := Color("#4fae3d")

const FENCE_WIDTH := 13.0


func _draw() -> void:
	if map == null:
		return
	_draw_floor()
	_draw_decor()
	_draw_stones()
	_draw_fence()
	_draw_obstacle_frames()


func _draw_floor() -> void:
	for rect in map.floor_rects:
		draw_rect(rect.grow(0.6), floor_color)
	var cell := float(Config.CELL)
	for y in Config.ROWS:
		for x in Config.COLS:
			if (x + y) % 2 == 1 and map.is_floor(Vector2i(x, y)):
				draw_rect(Rect2(Vector2(x, y) * cell, Vector2(cell, cell)).grow(0.6), tile_color)
	# a soft shade under the fence, so the grass looks sunk into the frame
	draw_multiline(map.border_lines, Color(0.05, 0.25, 0.05, 0.14), FENCE_WIDTH + 14.0)
	draw_multiline(map.border_lines, Color(0.05, 0.25, 0.05, 0.12), FENCE_WIDTH + 7.0)


func _draw_decor() -> void:
	var cell := float(Config.CELL)
	for y in Config.ROWS:
		for x in Config.COLS:
			if not map.is_floor(Vector2i(x, y)) or Vector2i(x, y) == Config.START_CELL:
				continue
			var mix := (x * 73 + y * 151 + x * y * 17) % 29
			var corner := Vector2(x, y) * cell
			if mix == 3:
				_flower(corner + Vector2(8.0 + (x * 5) % 14, 9.0 + (y * 7) % 14))
			elif mix == 11 or mix == 20:
				_tuft(corner + Vector2(7.0 + (x * 3) % 16, 22.0 + (y * 5) % 7))


func _flower(at: Vector2) -> void:
	for petal in 5:
		draw_circle(at + Vector2.from_angle(petal * TAU / 5.0 - 1.57) * 3.6, 2.9, Color(1, 1, 1, 0.97))
	draw_circle(at, 2.5, Color("#ffc93d"))
	draw_circle(at + Vector2(-0.6, -0.7), 1.0, Color("#fff0a8"))


func _tuft(at: Vector2) -> void:
	var dark := accent_green.darkened(0.25)
	for blade in [[-5.0, -9.0], [0.0, -12.0], [5.0, -9.0]]:
		var tip := at + Vector2(blade[0], blade[1])
		draw_colored_polygon(PackedVector2Array([at + Vector2(-2.0, 0.0), tip, at + Vector2(2.0, 0.0)]), dark)
	draw_circle(at, 2.2, dark)


func _draw_stones() -> void:
	var cell := float(Config.CELL)
	var solid := {}
	for c in map.solid_cells:
		solid[c] = true
	for c in map.solid_cells:
		var rect := Rect2(Vector2(c) * cell, Vector2(cell, cell))
		draw_rect(rect.grow(0.6), Color("#4a3a38"))
		var tone := ((c.x * 31 + c.y * 17) % 5) * 0.025
		var inner := rect.grow(-2.6)
		draw_colored_polygon(IconBadge.rounded_points(inner.grow(1.0), 10.0), Color("#3b2d2c"))
		draw_colored_polygon(IconBadge.rounded_points(inner, 9.5), Color("#8a7a74").lightened(tone))
		draw_colored_polygon(IconBadge.rounded_points(Rect2(inner.position + Vector2(2.5, 2.0), inner.size * Vector2(0.62, 0.42)), 4.0), Color(1, 1, 1, 0.14))
		draw_arc(inner.get_center() + Vector2(0, 1.0), inner.size.x * 0.42, 0.35, 2.7, 10, Color(0.2, 0.1, 0.1, 0.3), 2.0, true)
	# a red stop mark where four stones meet (the old blue gems looked like something to collect)
	for c in map.solid_cells:
		var right := Vector2i(c.x + 1, c.y)
		var below := Vector2i(c.x, c.y + 1)
		var diagonal := Vector2i(c.x + 1, c.y + 1)
		if solid.has(right) and solid.has(below) and solid.has(diagonal):
			var at := Vector2(c.x + 1, c.y + 1) * cell
			draw_circle(at, 9.0, Gfx.DANGER_OUTLINE)
			draw_circle(at, 7.0, Gfx.DANGER_RED)
			draw_line(at + Vector2(-3.4, -3.4), at + Vector2(3.4, 3.4), Gfx.DANGER_LIGHT, 2.6, true)
			draw_line(at + Vector2(3.4, -3.4), at + Vector2(-3.4, 3.4), Gfx.DANGER_LIGHT, 2.6, true)


func _draw_fence() -> void:
	var dark := fence_color.darkened(0.45)
	var light := fence_color.lightened(0.5)
	var lines := map.outer_border_lines
	draw_multiline(lines, Color(0.25, 0.12, 0.03, 0.35), FENCE_WIDTH + 4.0)
	draw_multiline(lines, dark, FENCE_WIDTH)
	draw_multiline(lines, fence_color, FENCE_WIDTH - 4.0)
	draw_multiline(lines, Color(light, 0.85), 3.0)
	for point in _corner_points(lines):
		draw_circle(point, FENCE_WIDTH * 0.5, dark)
	for point in _corner_points(lines):
		draw_circle(point, FENCE_WIDTH * 0.5 - 2.0, fence_color)
		draw_circle(point + Vector2(-1.0, -1.2), 2.0, Color(light, 0.8))


## The frame round every obstacle block: red and white "caution tape" with a dark outline. It marks exactly the cell
## edges the snake can not cross, in the one colour family that always means "harmful".
func _draw_obstacle_frames() -> void:
	var lines := map.solid_border_lines
	if lines.is_empty():
		return
	var width := FENCE_WIDTH - 1.0
	draw_multiline(lines, Color(Gfx.DANGER_OUTLINE, 0.9), width + 5.0)
	draw_multiline(lines, Gfx.DANGER_RED, width)
	for k in range(0, lines.size() - 1, 2):
		draw_dashed_line(lines[k], lines[k + 1], Gfx.DANGER_LIGHT, width * 0.52, 8.0, false)
	var corners := _corner_points(lines)
	for point in corners:
		draw_circle(point, width * 0.5 + 2.5, Gfx.DANGER_OUTLINE)
	for point in corners:
		draw_circle(point, width * 0.5, Gfx.DANGER_RED)
		draw_circle(point, width * 0.22, Gfx.DANGER_LIGHT)


## Points where a line of edges turns, ends or branches (not along straight runs): round caps go there.
func _corner_points(lines: PackedVector2Array) -> Array[Vector2]:
	var joints := {}
	for k in range(0, lines.size() - 1, 2):
		var a := lines[k]
		var b := lines[k + 1]
		var direction := (b - a).normalized()
		_add_joint(joints, a, direction)
		_add_joint(joints, b, -direction)
	var corners: Array[Vector2] = []
	for key: Vector2i in joints:
		var directions: Array = joints[key]
		var straight: bool = directions.size() == 2 and (directions[0] as Vector2).dot(directions[1] as Vector2) < -0.99
		if not straight:
			corners.append(Vector2(key))
	return corners


func _add_joint(joints: Dictionary, point: Vector2, direction: Vector2) -> void:
	var key := Vector2i(point.round())
	if not joints.has(key):
		joints[key] = []
	joints[key].append(direction)
