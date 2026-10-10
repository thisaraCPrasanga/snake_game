class_name SnakePreview
extends Control
## Animated preview of a snake / skin / trail / arena theme for the selection screens.

enum Kind { SNAKE, SKIN, TRAIL, THEME }

var kind := Kind.SKIN
var body_a := Config.CYAN
var body_b := Color("#2a5bff")
var head_color := Color.WHITE
var glow := Config.CYAN
var pattern := "plain"
var alpha := 1.0
var trail_kind := "none"
var trail_color := Color.WHITE
var theme_def: Dictionary = {}
var locked := false
var spotlight := false
var _wiggle := 0.0
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(200, 110)


func show_skin(skin: Dictionary) -> void:
	kind = Kind.SKIN
	body_a = GameData.color_of(skin, "body_a")
	body_b = GameData.color_of(skin, "body_b")
	head_color = GameData.color_of(skin, "head")
	glow = GameData.color_of(skin, "glow")
	pattern = str(skin.get("pattern", "plain"))
	alpha = 0.8 if pattern == "faded" else 1.0


func show_snake(snake: Dictionary) -> void:
	kind = Kind.SNAKE
	var color := GameData.color_of(snake, "color")
	body_a = color
	body_b = color.darkened(0.55)
	head_color = color.lightened(0.7)
	glow = color
	pattern = "faded" if snake.get("id", "") == "ghost" else "plain"
	alpha = 0.75 if pattern == "faded" else 1.0


func show_trail(trail: Dictionary) -> void:
	kind = Kind.TRAIL
	trail_kind = str(trail.get("kind", "none"))
	trail_color = GameData.color_of(trail, "color")
	show_skin(GameData.by_id("skins", "cyber"))
	kind = Kind.TRAIL


func show_theme(definition: Dictionary) -> void:
	kind = Kind.THEME
	theme_def = definition
	show_skin(GameData.by_id("skins", Save.equipped("skin")))
	kind = Kind.THEME


func boop() -> void:
	_wiggle = 1.0
	Audio.play(&"boop", randf_range(0.9, 1.3))


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_wiggle = maxf(0.0, _wiggle - delta * 0.9)
		_time += delta * (1.0 + _wiggle * 2.5)
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if spotlight:
		for i in 5:
			draw_circle(size * 0.5, size.y * (0.62 - i * 0.1), Color(glow, (0.025 + 0.012 * i) * (0.4 if locked else 1.0)))
	if kind == Kind.THEME:
		_draw_theme(rect)
	var count := 16
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var glows := PackedColorArray()
	var width := clampf(size.y * 0.17, 10.0, 26.0)
	var left := size.x * (0.22 if kind == Kind.TRAIL else 0.1)
	var right := size.x * 0.9
	for i in count:
		var t := float(i) / (count - 1)
		var x := lerpf(left, right, t)
		var wave := sin(t * TAU * 1.2 - _time * 3.0 + 0.5)
		var y := size.y * 0.5 + wave * size.y * ((0.2 + 0.16 * _wiggle) if kind != Kind.THEME else 0.12)
		points.append(Vector2(x, y))
		var c := body_b.lerp(body_a, t)
		c.a = alpha * (0.35 if locked else 1.0)
		colors.append(c)
		glows.append(Color(glow, 0.09 * alpha))
	if kind == Kind.TRAIL:
		_draw_trail(points[0], width)
	draw_polyline_colors(points, glows, width * 2.2)
	draw_polyline_colors(points, glows, width * 1.6)
	draw_polyline_colors(points, colors, width, true)
	for i in range(1, count - 1):
		draw_circle(points[i], width * 0.5, colors[i])
		match pattern:
			"stars":
				if i % 3 == 0:
					draw_circle(points[i], 2.0, Color(1, 1, 1, 0.6 + 0.4 * sin(_time * 6.0 + i)))
			"plates":
				if i % 2 == 0:
					draw_rect(Rect2(points[i] - Vector2(width * 0.2, width * 0.2), Vector2(width * 0.4, width * 0.4)), Color(Config.CYAN, 0.9))
			"bands":
				if i % 3 == 0:
					draw_circle(points[i], width * 0.38, Color(1.0, 0.82, 0.3, 0.9))
			"helix":
				var perp := (points[i + 1] - points[i - 1]).normalized().orthogonal()
				var swing := sin(i * 0.9 - _time * 4.0) * width * 0.3
				draw_circle(points[i] + perp * swing, 2.6, Config.MAGENTA)
				draw_circle(points[i] - perp * swing, 2.6, Config.CYAN)
	var head := points[count - 1]
	var forward := (head - points[count - 2]).normalized()
	var side := forward.orthogonal()
	draw_circle(head, width * 0.62, Color(head_color, alpha * (0.35 if locked else 1.0)))
	draw_circle(head + forward * 4.0 + side * 5.0, 3.0, Color(0.02, 0.03, 0.1))
	draw_circle(head + forward * 4.0 - side * 5.0, 3.0, Color(0.02, 0.03, 0.1))


func _draw_theme(rect: Rect2) -> void:
	var top := GameData.color_of(theme_def, "bg_top")
	var bottom := GameData.color_of(theme_def, "bg_bottom")
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), PackedColorArray([top, top, bottom, bottom]))
	var grid := GameData.color_of(theme_def, "grid")
	for i in range(1, 8):
		draw_line(Vector2(rect.size.x * i / 8.0, 0), Vector2(rect.size.x * i / 8.0, rect.size.y), Color(grid, 0.6), 1.0)
	for i in range(1, 4):
		draw_line(Vector2(0, rect.size.y * i / 4.0), Vector2(rect.size.x, rect.size.y * i / 4.0), Color(grid, 0.6), 1.0)
	draw_rect(rect.grow(-2.0), GameData.color_of(theme_def, "border"), false, 3.0)


func _draw_trail(tail: Vector2, _width: float) -> void:
	if trail_kind == "none":
		draw_string(DS.display_font(), Vector2(4, size.y * 0.5 + 8), "NO TRAIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, DS.MUTED_DARK)
		return
	for i in 14:
		var t := float(i) / 14.0
		var pos := tail + Vector2(-t * size.x * 0.2 - 6.0, sin(_time * 3.0 + t * 6.0) * size.y * 0.2 + sin(i * 12.9898) * 6.0)
		var color := trail_color
		match trail_kind:
			"rainbow": color = Gfx.hue_color(_time * 0.8 + t)
			"fire": color = Color(1.0, lerpf(0.8, 0.2, t), 0.1)
			"glitch": color = trail_color if i % 2 == 0 else Config.CYAN
		color.a = (1.0 - t) * 0.9
		draw_rect(Rect2(pos - Vector2(3, 3), Vector2(6, 6) * (1.2 - t * 0.5)), color)
