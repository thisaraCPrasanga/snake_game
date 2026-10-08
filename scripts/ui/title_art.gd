class_name TitleArt
extends Control
## Bouncy sticker-style SNAKE//SHIFT logo. Letters float gently; tap it and they ripple.


var _time := 0.0
var _wave := -1.0
var _stars: Array[Vector3] = []


func _init() -> void:
	custom_minimum_size = Vector2(640, 196)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 9:
		_stars.append(Vector3(randf(), randf(), randf_range(0.0, TAU)))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_wave = 0.0
		Audio.play(&"boop", randf_range(1.0, 1.3))
		UIKit.vibrate(10)
		BurstFx.play(self, event.position, DS.ACCENT, 14)


func _process(delta: float) -> void:
	_time += delta
	if _wave >= 0.0:
		_wave += delta
		if _wave > 1.6:
			_wave = -1.0
	queue_redraw()


func _draw() -> void:
	_draw_line_of_text("SNAKE", 90.0, 0, 108)
	_draw_line_of_text("//SHIFT", 188.0, 5, 108)
	for star in _stars:
		var twinkle := 0.5 + 0.5 * sin(_time * 2.5 + star.z)
		Gfx.star(self, Vector2(star.x * size.x, star.y * size.y), 3.0 + 7.0 * twinkle, 1.5, 4, _time + star.z, Color(1, 1, 1, 0.25 + 0.6 * twinkle))


func _draw_line_of_text(text: String, baseline: float, color_offset: int, font_size: int) -> void:
	var font := DS.display_font()
	var total := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x := (size.x - total) * 0.5
	for i in text.length():
		var letter := text[i]
		var advance := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var bob := sin(_time * 2.4 + i * 0.6 + color_offset) * 4.0
		var ripple := 0.0
		var spin := 0.0
		if _wave >= 0.0:
			var local := _wave - (i + color_offset * 0.4) * 0.07
			if local > 0.0:
				ripple = -34.0 * sin(local * 13.0) * exp(-local * 3.2)
				spin = 0.18 * sin(local * 11.0) * exp(-local * 3.0)
		var color := DS.PRIMARY if color_offset == 0 else DS.ACCENT
		var origin := Vector2(x + advance * 0.5, baseline + bob + ripple)
		draw_set_transform(origin, spin, Vector2.ONE)
		var at := Vector2(-advance * 0.5, 0.0)
		draw_string_outline(font, at + Vector2(0, 7), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 22, Color(0.10, 0.05, 0.22, 0.95))
		draw_string_outline(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 20, Color(color.darkened(0.45), 1.0))
		draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color.lightened(0.15))
		draw_string(font, at + Vector2(0, -3), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		x += advance
