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
		# one warm gold for every snake with a dark outline (gold alone is only about 2:1 on the cream card), and a firm
		# brown outline for the empty stars (3:1 or better)
		if i < rating:
			UIIcons.draw(self, &"star", center, 36.0, DS.INK)
			UIIcons.draw(self, &"star", center, 28.0, Color("#ffb52e"))
		else:
			UIIcons.draw(self, &"star_empty", center, 30.0, Color("#8f6d3d"))
