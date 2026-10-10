class_name Chip
extends Control
## Small glass pill with an optional icon and text (coins, level, requirements...).

var text := "":
	set(v):
		text = v
		_update_size()
		queue_redraw()
var color := DS.PRIMARY:
	set(v):
		color = v
		queue_redraw()
var icon: StringName = &""
## Optional small tag at the right end of the pill (for example the "1.5x" reward multiplier).
var tag := "":
	set(v):
		tag = v
		_update_size()
		queue_redraw()
var text_color := DS.TEXT_DARK
var font_size := DS.FONT_SMALL + 4


func _init(label_text: String = "", chip_color: Color = DS.PRIMARY, icon_name: StringName = &"") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon = icon_name
	color = chip_color
	text = label_text
	size_flags_horizontal = Control.SIZE_SHRINK_END


func _update_size() -> void:
	var font := DS.display_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var tag_width := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 20.0 if tag != "" else 0.0
	custom_minimum_size = Vector2(width + 36.0 + (34.0 if icon != &"" else 0.0) + (tag_width + 6.0 if tag != "" else 0.0), 46.0)


func _draw() -> void:
	draw_style_box(Skins.box(color, Skins.Kind.PILL, 22), Rect2(Vector2.ZERO, size))
	var x := 18.0
	if icon != &"":
		UIIcons.draw(self, icon, Vector2(x + 12.0, size.y * 0.5), 26.0, color)
		x += 34.0
	var font := DS.display_font()
	var baseline := size.y * 0.5 + font_size * 0.35
	draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
	if tag != "":
		var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var tag_width := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 20.0
		var pill := Rect2(Vector2(x + text_width + 8.0, size.y * 0.5 - 14.0), Vector2(tag_width, 28.0))
		draw_style_box(Skins.box(color, Skins.Kind.INSET, 14), pill)
		draw_string(font, Vector2(pill.position.x + 10.0, size.y * 0.5 + 5.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(text_color, 0.95))
