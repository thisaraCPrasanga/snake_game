class_name MapThumb
extends Control
## Miniature of an arena shape for the world picker.

var map_id := "neon_city":
	set(v):
		map_id = v
		queue_redraw()
var color := DS.PRIMARY:
	set(v):
		color = v
		queue_redraw()


func _init(thumb_size: Vector2 = Vector2(104, 134)) -> void:
	custom_minimum_size = thumb_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var map := ArenaMap.load_map(map_id)
	var scale_factor := minf(size.x / Config.ARENA_SIZE.x, size.y / Config.ARENA_SIZE.y)
	var origin := (size - Config.ARENA_SIZE * scale_factor) * 0.5
	draw_set_transform(origin, 0.0, Vector2(scale_factor, scale_factor))
	for rect in map.floor_rects:
		draw_rect(rect, Color(color, 0.22))
	for cell in map.solid_cells:
		draw_rect(Rect2(Vector2(cell) * Config.CELL, Vector2(Config.CELL, Config.CELL)), Color(color, 0.7))
	draw_multiline(map.border_lines, Color(color, 0.25), 9.0)
	draw_multiline(map.border_lines, color, 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
