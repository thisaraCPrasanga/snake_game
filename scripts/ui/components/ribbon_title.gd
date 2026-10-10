class_name RibbonTitle
extends Control
## Red ribbon with folded tails and a white outlined title: the heading of every sub-screen.

var text := "":
	set(v):
		text = v
		queue_redraw()
var font_size := 30


func _init(title_text: String = "") -> void:
	text = title_text
	custom_minimum_size = Vector2(0, 68)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var font := DS.display_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var tail := 30.0
	var body_width := minf(size.x - 2.0 * tail, width + 70.0)
	var body_x := (size.x - body_width) * 0.5
	var top := 4.0
	var height := size.y - 14.0
	var red_top := Color("#ff7a7a")
	var red_bottom := Color("#e0334c")
	var red_dark := Color("#a82137")
	# the two folded tails, drawn first so the body covers their inner ends
	for side: float in [-1.0, 1.0]:
		var edge: float = body_x if side < 0.0 else body_x + body_width
		var outer: float = edge + side * tail
		var tail_points := PackedVector2Array([
			Vector2(edge, top + 10.0), Vector2(outer, top + 10.0), Vector2(outer - side * 14.0, top + 10.0 + height * 0.5), Vector2(outer, top + 10.0 + height), Vector2(edge, top + 10.0 + height)])
		draw_colored_polygon(tail_points, red_dark.lightened(0.1))
		draw_colored_polygon(PackedVector2Array([Vector2(edge, top + height), Vector2(edge + side * 14.0, top + height + 10.0), Vector2(edge + side * 14.0, top + height)]), red_dark.darkened(0.35))
	draw_colored_polygon(IconBadge.rounded_points(Rect2(Vector2(body_x, top + 5.0), Vector2(body_width, height)), 12.0), red_dark)
	IconBadge.draw_gradient_box(self, Rect2(Vector2(body_x, top), Vector2(body_width, height)), 12.0, red_top, red_bottom)
	draw_colored_polygon(IconBadge.rounded_points(Rect2(Vector2(body_x + 8.0, top + 4.0), Vector2(body_width - 16.0, height * 0.32)), 8.0), Color(1, 1, 1, 0.2))
	var at := Vector2((size.x - width) * 0.5, top + height * 0.5 + font_size * 0.35)
	draw_string_outline(font, at + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 9, Color("#8c1c2c"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
