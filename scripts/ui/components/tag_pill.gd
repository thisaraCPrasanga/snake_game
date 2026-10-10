class_name TagPill
extends Control
## Tiny rounded label ("NEW", "FREE") or, with no text, a small notification dot.

var text := ""
var color := DS.ACCENT
var text_color := Color.WHITE
var _style: StyleBoxFlat


func _init(label_text: String = "", fill: Color = DS.ACCENT) -> void:
	text = label_text
	color = fill
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if text == "":
		custom_minimum_size = Vector2(20, 20)
	else:
		var width := DS.display_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		custom_minimum_size = Vector2(width + 24.0, 28.0)
	size = custom_minimum_size
	_style = StyleBoxFlat.new()
	_style.bg_color = color
	_style.set_corner_radius_all(14)
	_style.border_color = Color(DS.INK, 0.55)
	_style.set_border_width_all(2)


func _draw() -> void:
	if text == "":
		draw_circle(size * 0.5, size.x * 0.5, Color(DS.INK, 0.9))
		draw_circle(size * 0.5, size.x * 0.5 - 3.0, color)
		return
	draw_style_box(_style, Rect2(Vector2.ZERO, size))
	var font := DS.display_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, Vector2((size.x - width) * 0.5, size.y * 0.5 + 5.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, text_color)
