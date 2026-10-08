class_name LevelBadge
extends Control
## Circular level indicator: XP ring + level number.

var level := 1:
	set(v):
		level = v
		queue_redraw()
var progress := 0.0:
	set(v):
		progress = clampf(v, 0.0, 1.0)
		queue_redraw()
var color := DS.SECONDARY


func _init(badge_size: float = 92.0) -> void:
	custom_minimum_size = Vector2(badge_size, badge_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 8.0
	draw_circle(center, radius + 6.0, Color(color, 0.12))
	draw_circle(center, radius - 4.0, Color(0.03, 0.04, 0.12, 0.9))
	draw_arc(center, radius, 0.0, TAU, 40, Color(1, 1, 1, 0.12), 8.0, true)
	if progress > 0.001:
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 40, color, 8.0, true)
	var font := DS.display_font()
	var text := str(level)
	var font_size := 38 if level < 100 else 28
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-width * 0.5, font_size * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, DS.TEXT)
	var lv_width := font.get_string_size("LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, center + Vector2(-lv_width * 0.5, -font_size * 0.42), "LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DS.MUTED)
