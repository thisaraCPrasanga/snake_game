class_name PageDots
extends Control
## Row of dots showing the current page; dimmed dots mark locked entries.

var count := 1:
	set(v):
		count = v
		queue_redraw()
var current := 0:
	set(v):
		current = v
		queue_redraw()
var locked: Array[bool] = []
var color := DS.PRIMARY


func _init() -> void:
	custom_minimum_size = Vector2(0, 28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var spacing := 30.0
	var start := size.x * 0.5 - (count - 1) * spacing * 0.5
	for i in count:
		var center := Vector2(start + i * spacing, size.y * 0.5)
		var is_locked := i < locked.size() and locked[i]
		if i == current:
			draw_circle(center, 11.0, Color(color, 0.25))
			draw_circle(center, 7.0, color)
		else:
			draw_circle(center, 5.0, Color(DS.MUTED, 0.35 if is_locked else 0.9))
