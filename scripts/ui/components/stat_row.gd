class_name StatRow
extends Control
## "SPEED  ★★★★☆" rating row used on the snake collection screen.

var title := ""
var rating := 3:
	set(v):
		rating = v
		queue_redraw()
var color := DS.PRIMARY


func _init(stat_name: String = "", stars: int = 3, accent: Color = DS.PRIMARY) -> void:
	title = stat_name
	rating = stars
	color = accent
	custom_minimum_size = Vector2(0, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _draw() -> void:
	draw_string(DS.display_font(), Vector2(0, size.y * 0.5 + 8.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, DS.FONT_SMALL, DS.TEXT_DARK)
	for i in 5:
		var center := Vector2(size.x - 24.0 - (4 - i) * 38.0, size.y * 0.5)
		UIIcons.draw(self, &"star" if i < rating else &"star_empty", center, 30.0, color.darkened(0.12) if i < rating else Color("#e3cfa0"))
