class_name NeonBar
extends Control
## Flat neon progress bar drawn directly (cheaper and sharper than ProgressBar styling).

var value := 0.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if not is_equal_approx(v, value):
			value = v
			queue_redraw()
var fill_color := Config.CYAN:
	set(c):
		fill_color = c
		queue_redraw()
var back_color := Color(1, 1, 1, 0.08)
var segments := 0


func _init(color: Color = Config.CYAN, bar_height: float = 16.0) -> void:
	fill_color = color
	custom_minimum_size = Vector2(40, bar_height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var rounding := int(minf(rect.size.y * 0.5, 12.0))
	var rail := StyleBoxFlat.new()
	rail.bg_color = DS.INSET
	rail.set_corner_radius_all(rounding)
	draw_style_box(rail, rect)
	var fill := Rect2(rect.position, Vector2(rect.size.x * value, rect.size.y))
	if fill.size.x > 0.5:
		fill.size.x = maxf(fill.size.x, minf(rect.size.y, rect.size.x))
		var bar := StyleBoxFlat.new()
		bar.bg_color = fill_color
		bar.set_corner_radius_all(rounding)
		draw_style_box(bar, fill)
	if segments > 1:
		for i in range(1, segments):
			var x := rect.size.x * i / segments
			draw_line(Vector2(x, 2), Vector2(x, rect.size.y - 2), Color(DS.BG, 0.7), 2.0)
