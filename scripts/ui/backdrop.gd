class_name Backdrop
extends Control
## Animated themed background used behind menus and gameplay.

var dim := 1.0:
	set(v):
		dim = v
		queue_redraw()

## Calm mode for menus: soft violet gradient, big pastel blobs, bubbles and tiny stars.
var calm := false:
	set(v):
		calm = v
		queue_redraw()

## The bright candy sky (menus, and the meadow arena). Other worlds keep their own dark look.
var candy := false:
	set(v):
		candy = v
		queue_redraw()

var show_snake := false:
	set(v):
		show_snake = v
		queue_redraw()

var _theme: Dictionary = {}
var _top := Color("#0a0a26")
var _bottom := Color("#030310")
var _grid := Color("#1a2660")
var _decor := "skyline"
var _decor_color := Color("#1a1a55")
var _accent := Config.CYAN
var _hill_back := Color("#7edc5c")
var _hill_front := Color("#58c83e")
var _time := 0.0
var _buildings: Array[Vector3] = []
var _motes: Array[Vector4] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var x := 0.0
	while x < 1.0:
		var w := rng.randf_range(0.04, 0.09)
		_buildings.append(Vector3(x, w, rng.randf_range(0.04, 0.22)))
		x += w + rng.randf_range(0.0, 0.01)
	for i in 46:
		_motes.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.4, 1.0), rng.randf_range(1.5, 4.0)))
	set_theme_def(GameData.by_id("themes", Save.equipped("theme")))


func set_theme_def(theme_def: Dictionary) -> void:
	_theme = theme_def
	_top = GameData.color_of(theme_def, "bg_top")
	_bottom = GameData.color_of(theme_def, "bg_bottom")
	_grid = GameData.color_of(theme_def, "grid")
	_decor = str(theme_def.get("decor", "skyline"))
	_decor_color = GameData.color_of(theme_def, "decor_color")
	_hill_back = GameData.color_of(theme_def, "hill_back", Color("#7edc5c"))
	_hill_front = GameData.color_of(theme_def, "hill_front", Color("#58c83e"))
	_accent = GameData.color_of(theme_def, "border")
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var s := size
	if s.x < 1.0:
		return
	if candy:
		_draw_candy(s)
		return
	if calm:
		_draw_calm(s)
		return
	var top := _top.darkened(1.0 - dim)
	var bottom := _bottom.darkened(1.0 - dim)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bottom, bottom]))
	var horizon := s.y * 0.66
	_draw_decor(s, horizon)
	_draw_floor(s, horizon)
	if show_snake:
		_draw_menu_snake(s)


## The still parts of the candy sky (gradient, sun glow, rays, hills) are drawn ONCE into a smaller texture: far less
## for the phone's GPU to fill every frame. Only the clouds and twinkles move.
class SkyPainter extends Node2D:
	var backdrop: Backdrop
	var canvas_size := Vector2.ONE

	func _draw() -> void:
		backdrop._paint_sky(self, canvas_size)


const SKY_BAKE_SCALE := 1.0
var _sky_viewport: SubViewport
var _sky_texture: Texture2D
var _sky_key := ""


func _ensure_sky(s: Vector2) -> void:
	var key := "%s|%s|%s|%s|%s" % [s.round(), _top.to_html(), _bottom.to_html(), _hill_back.to_html(), _hill_front.to_html()]
	if key == _sky_key and _sky_texture != null:
		return
	_sky_key = key
	if _sky_viewport != null:
		_sky_viewport.queue_free()
	_sky_viewport = SubViewport.new()
	_sky_viewport.size = Vector2i((s * SKY_BAKE_SCALE).ceil())
	_sky_viewport.disable_3d = true
	_sky_viewport.msaa_2d = Viewport.MSAA_4X
	_sky_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := SkyPainter.new()
	painter.backdrop = self
	painter.canvas_size = s
	_sky_viewport.add_child(painter)
	add_child(_sky_viewport)
	_sky_viewport.canvas_transform = Transform2D(Vector2(SKY_BAKE_SCALE, 0.0), Vector2(0.0, SKY_BAKE_SCALE), Vector2.ZERO)
	_sky_texture = _sky_viewport.get_texture()


func _paint_sky(canvas: CanvasItem, s: Vector2) -> void:
	var top := _top
	var bottom := _bottom
	canvas.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bottom, bottom]))
	for ring in 5:
		canvas.draw_circle(Vector2(s.x * 0.82, s.y * 0.12), s.x * (0.5 - ring * 0.08), Color(1.0, 0.95, 0.6, 0.05))
	for ray in 6:
		var angle := 1.9 + ray * 0.28
		var from := Vector2(s.x * 0.82, s.y * 0.12)
		var left := from + Vector2.from_angle(angle - 0.06) * s.y
		var right := from + Vector2.from_angle(angle + 0.06) * s.y
		canvas.draw_colored_polygon(PackedVector2Array([from, left, right]), Color(1, 1, 1, 0.045))
	canvas.draw_circle(Vector2(s.x * 0.15, s.y * 1.12), s.x * 0.55, _hill_back)
	canvas.draw_circle(Vector2(s.x * 0.88, s.y * 1.16), s.x * 0.62, _hill_back)
	canvas.draw_circle(Vector2(s.x * 0.5, s.y * 1.25), s.x * 0.8, _hill_front)


func _draw_candy(s: Vector2) -> void:
	_ensure_sky(s)
	draw_texture_rect(_sky_texture, Rect2(Vector2.ZERO, s), false)
	for i in 6:
		var m: Vector4 = _motes[i]
		var speed := 6.0 + m.w * 3.0
		var x := fposmod(m.x * s.x * 1.4 + _time * speed, s.x * 1.5) - s.x * 0.25
		var y := s.y * (0.05 + 0.2 * m.y)
		_draw_cloud(Vector2(x, y), 40.0 + 30.0 * m.z, 0.55 + 0.2 * m.z)
	for i in 8:
		var m: Vector4 = _motes[10 + i]
		var pulse := 0.5 + 0.5 * sin(_time * 1.6 + m.x * 12.0)
		Gfx.star(self, Vector2(m.x * s.x, m.y * s.y * 0.6), 5.0 + 5.0 * pulse, 2.0, 4, _time * 0.3 + m.x, Color(1, 1, 1, 0.35 + 0.45 * pulse))


func _draw_calm(s: Vector2) -> void:
	var top := Color("#241b66")
	var bottom := Color("#0f0b2b")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bottom, bottom]))
	# slow drifting pastel blobs
	var blobs := [
		[Vector2(0.12, 0.16), 0.46, DS.PRIMARY, 0.07, 0.0],
		[Vector2(0.92, 0.52), 0.52, DS.ACCENT, 0.07, 2.0],
		[Vector2(0.25, 0.96), 0.55, DS.PRIMARY, 0.05, 4.0],
	]
	for blob: Array in blobs:
		var drift := Vector2(sin(_time * 0.12 + float(blob[4])), cos(_time * 0.1 + float(blob[4]))) * 14.0
		draw_circle(Vector2(s.x * blob[0].x, s.y * blob[0].y) + drift, s.x * float(blob[1]), Color(blob[2], float(blob[3])))
	# twinkling stars
	for m in _motes:
		if m.z < 0.72:
			continue
		var twinkle := 0.5 + 0.5 * sin(_time * m.w + m.x * 20.0)
		var star := Vector2(m.x * s.x, m.y * s.y * 0.75)
		draw_circle(star, 1.5 + 1.8 * twinkle, Color(1, 1, 1, 0.25 + 0.5 * twinkle))
	var star_colors: Array[Color] = [DS.PRIMARY, DS.ACCENT, DS.GOLD]
	for i in 8:
		var seed_value := float(i)
		var pos := Vector2(s.x * (0.08 + 0.84 * fposmod(seed_value * 0.37 + 0.13, 1.0)), s.y * (0.06 + 0.7 * fposmod(seed_value * 0.61 + 0.2, 1.0)))
		pos.y += sin(_time * 0.5 + seed_value) * 9.0
		var pulse := 0.5 + 0.5 * sin(_time * 1.3 + seed_value * 1.7)
		Gfx.star(self, pos, 8.0 + 6.0 * pulse, 3.2, 4, _time * 0.35 + seed_value, Color(star_colors[i % 3], 0.30 + 0.25 * pulse))
	if show_snake:
		_draw_calm_snake(s)
	# floating bubbles
	for m in _motes:
		var drift_y := fposmod(m.y - _time * 0.02 * m.z, 1.0)
		var pos := Vector2(m.x * s.x + sin(_time * 0.6 + m.y * 20.0) * 14.0, drift_y * s.y)
		var radius := 6.0 + m.w * 4.0
		draw_circle(pos, radius, Color(1, 1, 1, 0.05))
		draw_arc(pos, radius * 0.62, PI * 1.15, PI * 1.55, 6, Color(1, 1, 1, 0.35), 2.0, true)


func _draw_cloud(at: Vector2, scale_size: float, alpha: float) -> void:
	var white := Color(1, 1, 1, alpha)
	draw_circle(at + Vector2(-scale_size * 0.55, 0), scale_size * 0.42, white)
	draw_circle(at + Vector2(0, -scale_size * 0.22), scale_size * 0.58, white)
	draw_circle(at + Vector2(scale_size * 0.6, 0), scale_size * 0.45, white)
	draw_rect(Rect2(at + Vector2(-scale_size * 0.55, 0), Vector2(scale_size * 1.15, scale_size * 0.42)), white)
	draw_circle(at + Vector2(-scale_size * 0.55, scale_size * 0.21), scale_size * 0.21, white)
	draw_circle(at + Vector2(scale_size * 0.6, scale_size * 0.21), scale_size * 0.24, white)


## A big, soft, sleepy snake gliding behind the menu (flat shapes, no glow).
func _draw_calm_snake(s: Vector2) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var count := 40
	for i in count:
		var t := _time * 0.32 - i * 0.05
		points.append(Vector2(s.x * (0.5 + 0.46 * sin(t * 1.25 + 0.6)), s.y * (0.52 + 0.30 * sin(t * 0.83 + 1.7) + 0.06 * sin(t * 3.1))))
		colors.append(Color(DS.PRIMARY, (1.0 - float(i) / (count - 1)) * 0.16))
	draw_polyline_colors(points, colors, 34.0, true)
	var head := points[0]
	draw_circle(head, 26.0, Color(DS.PRIMARY, 0.2))
	for side in [-1.0, 1.0]:
		draw_circle(head + Vector2(8.0 * side, -6.0), 6.0, Color(1, 1, 1, 0.5))
		draw_circle(head + Vector2(9.0 * side, -5.0), 3.0, Color(DS.INK, 0.6))


## Big, faint, glowing snake slithering across the menu background, plus drifting energy motes.
func _draw_menu_snake(s: Vector2) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var glows := PackedColorArray()
	var count := 46
	for i in count:
		var t := _time * 0.32 - i * 0.05
		var pos := Vector2(s.x * (0.5 + 0.46 * sin(t * 1.25 + 0.6)), s.y * (0.52 + 0.30 * sin(t * 0.83 + 1.7) + 0.06 * sin(t * 3.1)))
		points.append(pos)
		var along := float(i) / (count - 1)
		colors.append(Color(_accent, (1.0 - along) * 0.30))
		glows.append(Color(_accent, (1.0 - along) * 0.08))
	draw_polyline_colors(points, glows, 64.0)
	draw_polyline_colors(points, colors, 30.0, true)
	draw_circle(points[0], 24.0, Color(_accent, 0.32))
	draw_circle(points[0] + Vector2(6, -5), 4.0, Color(1, 1, 1, 0.55))
	# Soft floating bubbles with a glossy highlight.
	for m in _motes:
		var drift := fposmod(m.y - _time * 0.02 * m.z, 1.0)
		var pos := Vector2(m.x * s.x + sin(_time * 0.6 + m.y * 20.0) * 14.0, drift * s.y)
		var radius := 5.0 + m.w * 4.0
		draw_circle(pos, radius, Color(_accent, 0.07))
		draw_arc(pos, radius, 0.0, TAU, 14, Color(_accent, 0.35), 1.5, true)
		draw_arc(pos, radius * 0.62, PI * 1.15, PI * 1.55, 6, Color(1, 1, 1, 0.55), 2.0, true)


func _draw_floor(s: Vector2, horizon: float) -> void:
	var alpha := 0.55 * dim
	var vanish := Vector2(s.x * 0.5, horizon)
	for i in range(-12, 13):
		draw_line(vanish, Vector2(s.x * 0.5 + i * s.x * 0.14, s.y), Color(_grid, alpha), 1.5)
	var scroll := fposmod(_time * 0.25, 1.0)
	for k in 10:
		var f := (k + scroll) / 10.0
		var y := horizon + (s.y - horizon) * f * f
		draw_line(Vector2(0, y), Vector2(s.x, y), Color(_grid, alpha * (0.3 + f)), 1.5)
	draw_line(Vector2(0, horizon), Vector2(s.x, horizon), Color(_accent, 0.5 * dim), 2.0)


func _draw_decor(s: Vector2, horizon: float) -> void:
	match _decor:
		"skyline":
			for b in _buildings:
				var bx := b.x * s.x
				var bw := b.y * s.x
				var bh := b.z * s.y
				draw_rect(Rect2(bx, horizon - bh, bw, bh), Color(_decor_color, 0.9 * dim))
				draw_rect(Rect2(bx, horizon - bh, bw, 2), Color(_accent, 0.35 * dim))
				var rows := int(bh / 26.0)
				for r in rows:
					if (int(bx) + r * 7) % 3 == 0:
						draw_rect(Rect2(bx + 6 + (r % 3) * 10, horizon - bh + 10 + r * 24, 5, 8), Color(Config.MAGENTA if r % 2 == 0 else _accent, 0.6 * dim))
		"stars", "snow", "embers", "blobs", "rain":
			for m in _motes:
				var speed := 0.0
				var pos := Vector2(m.x * s.x, m.y * s.y)
				var color := _decor_color
				match _decor:
					"stars":
						color.a = (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * m.w + m.x * 20.0))) * dim
					"snow":
						speed = 30.0 * m.z
						pos.y = fposmod(pos.y + _time * speed, s.y)
						pos.x += sin(_time * 0.7 + m.y * 9.0) * 14.0
						color.a = 0.7 * dim
					"rain":
						speed = 160.0 * m.z
						pos.y = fposmod(pos.y + _time * speed, s.y)
						color.a = 0.5 * m.z * dim
						draw_line(pos, pos + Vector2(0, 14.0 * m.z), color, 2.0)
						continue
					"embers":
						speed = -45.0 * m.z
						pos.y = fposmod(pos.y + _time * speed, s.y)
						pos.x += sin(_time * 1.3 + m.y * 9.0) * 10.0
						color.a = 0.8 * m.z * dim
					"blobs":
						pos.y = fposmod(pos.y - _time * 10.0 * m.z, s.y)
						color.a = 0.25 * dim
				draw_circle(pos, m.w * (3.0 if _decor == "blobs" else 1.0), color)
