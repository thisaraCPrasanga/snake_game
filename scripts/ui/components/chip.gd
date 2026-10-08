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
var text_color := DS.TEXT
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
	custom_minimum_size = Vector2(width + 36.0 + (34.0 if icon != &"" else 0.0), 46.0)


func _draw() -> void:
	draw_style_box(Skins.box(color, Skins.Kind.PILL, 22), Rect2(Vector2.ZERO, size))
	var x := 18.0
	if icon != &"":
		UIIcons.draw(self, icon, Vector2(x + 12.0, size.y * 0.5), 26.0, color)
		x += 34.0
	var font := DS.display_font()
	var baseline := size.y * 0.5 + font_size * 0.35
	draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
