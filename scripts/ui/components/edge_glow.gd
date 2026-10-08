class_name EdgeGlow
extends Control
## Soft coloured vignette along the screen edges. Pulses during a SHIFT warning.

var color := DS.PRIMARY
var intensity := 0.0:
	set(v):
		if absf(v - intensity) > 0.004:
			intensity = v
			queue_redraw()

const DEPTH := 150.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if intensity <= 0.01:
		return
	var s := size
	var strong := Color(color, intensity)
	var clear := Color(color, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, DEPTH), Vector2(0, DEPTH)]), PackedColorArray([strong, strong, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y - DEPTH), Vector2(0, s.y - DEPTH)]), PackedColorArray([strong, strong, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(0, s.y), Vector2(DEPTH, s.y), Vector2(DEPTH, 0)]), PackedColorArray([strong, strong, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(s.x - DEPTH, s.y), Vector2(s.x - DEPTH, 0)]), PackedColorArray([strong, strong, clear, clear]))
