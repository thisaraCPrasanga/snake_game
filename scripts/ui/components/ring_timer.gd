class_name RingTimer
extends Control
## Circular progress with a number in the middle (continue countdown, ad countdown).

var fraction := 0.0:
	set(v):
		fraction = clampf(v, 0.0, 1.0)
		queue_redraw()
var text := "":
	set(v):
		text = v
		queue_redraw()
var color := DS.PRIMARY:
	set(v):
		color = v
		queue_redraw()


func _init(ring_size: float = 120.0) -> void:
	custom_minimum_size = Vector2(ring_size, ring_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 10.0
	draw_circle(center, radius + 8.0, Color(color, 0.10))
	draw_circle(center, radius - 6.0, Color(0.03, 0.04, 0.12, 0.9))
	draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 10.0, true)
	if fraction > 0.001:
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * fraction, 48, color, 10.0, true)
	var font := DS.display_font()
	var font_size := int(radius * 0.9)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-width * 0.5, font_size * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, DS.TEXT)
