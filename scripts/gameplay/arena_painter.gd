class_name ArenaPainter
extends Node2D
## Paints the arena's unchanging parts: soft checkered grass, flowers and grass tufts, cobblestone blocks with blue gems
## and the rounded wooden fence. It is drawn ONCE into a big texture (see ArenaView.bake_static), so the game only
## has to draw one picture each frame and the edges stay smooth.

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
		draw_rect(rect.grow(0.6), Color("#6b5b4c"))
		var tone := ((c.x * 31 + c.y * 17) % 5) * 0.025
		var inner := rect.grow(-2.6)
		draw_colored_polygon(IconBadge.rounded_points(inner.grow(1.0), 10.0), Color("#5a4b3e"))
		draw_colored_polygon(IconBadge.rounded_points(inner, 9.5), Color("#a39384").lightened(tone))
		draw_colored_polygon(IconBadge.rounded_points(Rect2(inner.position + Vector2(2.5, 2.0), inner.size * Vector2(0.62, 0.42)), 4.0), Color(1, 1, 1, 0.16))
		draw_arc(inner.get_center() + Vector2(0, 1.0), inner.size.x * 0.42, 0.35, 2.7, 10, Color(0.25, 0.18, 0.12, 0.22), 2.0, true)
	# blue gems where four stones meet
	for c in map.solid_cells:
		var right := Vector2i(c.x + 1, c.y)
		var below := Vector2i(c.x, c.y + 1)
		var diagonal := Vector2i(c.x + 1, c.y + 1)
		if solid.has(right) and solid.has(below) and solid.has(diagonal):
			var at := Vector2(c.x + 1, c.y + 1) * cell
			var gem := PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)])
			draw_colored_polygon(gem, Color("#2e7fd6"))
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(4, 0), at + Vector2(0, 5), at + Vector2(-4, 0)]), Color("#5fd0ff"))
			draw_circle(at + Vector2(-1.2, -1.6), 1.3, Color(1, 1, 1, 0.9))


func _draw_fence() -> void:
	var dark := fence_color.darkened(0.45)
	var light := fence_color.lightened(0.5)
	draw_multiline(map.border_lines, Color(0.25, 0.12, 0.03, 0.35), FENCE_WIDTH + 4.0)
	draw_multiline(map.border_lines, dark, FENCE_WIDTH)
	draw_multiline(map.border_lines, fence_color, FENCE_WIDTH - 4.0)
	draw_multiline(map.border_lines, Color(light, 0.85), 3.0)
	# round the corners: a disc where the fence turns, ends or branches (not along straight runs)
	var joints := {}
	for k in range(0, map.border_lines.size() - 1, 2):
		var a := map.border_lines[k]
		var b := map.border_lines[k + 1]
		var direction := (b - a).normalized()
		_add_joint(joints, a, direction)
		_add_joint(joints, b, -direction)
	var corners: Array[Vector2] = []
	for key: Vector2i in joints:
		var directions: Array = joints[key]
		var straight: bool = directions.size() == 2 and (directions[0] as Vector2).dot(directions[1] as Vector2) < -0.99
		if not straight:
			corners.append(Vector2(key))
	for point in corners:
		draw_circle(point, FENCE_WIDTH * 0.5, dark)
	for point in corners:
		draw_circle(point, FENCE_WIDTH * 0.5 - 2.0, fence_color)
		draw_circle(point + Vector2(-1.0, -1.2), 2.0, Color(light, 0.8))


func _add_joint(joints: Dictionary, point: Vector2, direction: Vector2) -> void:
	var key := Vector2i(point.round())
	if not joints.has(key):
		joints[key] = []
	joints[key].append(direction)
