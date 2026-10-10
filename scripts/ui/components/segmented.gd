class_name Segmented
extends Control
## Segmented selector: a glass pill with a highlighted option.

signal selected_changed(index: int)

var options: Array[String] = []
var selected := 0:
	set(v):
		selected = v
		queue_redraw()
var color := DS.PRIMARY
var _armed := false


func _init(labels: Array[String] = [], current: int = 0, accent: Color = DS.PRIMARY) -> void:
	options = labels
	selected = current
	color = accent
	custom_minimum_size = Vector2(maxf(300.0, labels.size() * 128.0), DS.TOUCH_MIN)
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Chooses when the finger is lifted on the control, so a page scroll that starts here does not change it.
		if event.pressed:
			_armed = true
		else:
			var inside := Rect2(Vector2.ZERO, size).has_point(event.position)
			if _armed and inside:
				_choose(clampi(int(event.position.x / (size.x / options.size())), 0, options.size() - 1))
			_armed = false
	elif event.is_action_pressed(&"ui_left"):
		_choose(maxi(0, selected - 1))
	elif event.is_action_pressed(&"ui_right"):
		_choose(mini(options.size() - 1, selected + 1))


func _choose(index: int) -> void:
	if index == selected:
		return
	selected = index
	Audio.play(&"click")
	selected_changed.emit(index)


func _draw() -> void:
	draw_style_box(Skins.box(color, Skins.Kind.INSET, 22), Rect2(Vector2.ZERO, size))
	if options.is_empty():
		return
	var width := size.x / options.size()
	var font := DS.display_font()
	for i in options.size():
		var rect := Rect2(i * width + 4.0, 4.0, width - 8.0, size.y - 8.0)
		var active := i == selected
		if active:
			draw_style_box(Skins.box(color, Skins.Kind.HOVER, 18), rect)
		var text := options[i]
		var font_size := 21 if text.length() < 10 else 17
		var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var text_at := Vector2(rect.position.x + (rect.size.x - text_width) * 0.5, size.y * 0.5 + font_size * 0.35)
		if active:
			draw_string_outline(font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, color.darkened(0.6))
		draw_string(font, text_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE if active else DS.MUTED_DARK)
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.4), false, 2.0)
