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
## A small gold star on the lower right of the ring.
var show_star := false


func _init(badge_size: float = 92.0) -> void:
	custom_minimum_size = Vector2(badge_size, badge_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 8.0
	draw_circle(center + Vector2(0, 3), radius + 7.0, Color(0.2, 0.1, 0.0, 0.22))
	draw_circle(center, radius + 6.0, Color.WHITE)
	draw_circle(center, radius - 3.0, Color("#fff4d8"))
	draw_arc(center, radius - 1.0, 0.0, TAU, 40, Color("#cfe9f9"), 7.0, true)
	if progress > 0.001:
		draw_arc(center, radius - 1.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 40, DS.GREEN, 7.0, true)
	var font := DS.display_font()
	var text := str(level)
	var font_size := 38 if level < 100 else 28
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-width * 0.5, font_size * 0.5 - 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, DS.TEXT_DARK)
	var lv_width := font.get_string_size("LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, center + Vector2(-lv_width * 0.5, -font_size * 0.42 - 2.0), "LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DS.MUTED_DARK)
	if show_star:
		var at := center + Vector2.from_angle(PI * 0.25) * (radius + 2.0)
		draw_circle(at, 13.0, Color(DS.INK, 0.95))
		draw_circle(at, 10.0, DS.GOLD)
		Gfx.star(self, at, 8.0, 3.2, 5, -PI * 0.5, DS.INK)
