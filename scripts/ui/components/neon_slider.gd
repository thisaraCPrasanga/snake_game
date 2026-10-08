class_name NeonSlider
extends Control
## Touch-friendly drag slider (0..1) drawn with glow, replacing the default HSlider.

signal value_changed(value: float)

var value := 0.5:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var color := DS.PRIMARY
var _dragging := false
var _moved := false
var _press_x := 0.0


func _init(initial: float = 0.5, accent: Color = DS.PRIMARY) -> void:
	color = accent
	value = initial
	custom_minimum_size = Vector2(320, 56)
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _gui_input(event: InputEvent) -> void:
	# The value changes on a deliberate drag or a clean tap, never on the first touch, so a finger that starts
	# a page scroll on top of the slider does not nudge it (TouchScroll cancels it with a far-away release).
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_moved = false
			_press_x = event.position.x
		else:
			if _dragging and not _moved and Rect2(Vector2.ZERO, size).has_point(event.position):
				_set_from_x(event.position.x)
			_dragging = false
		queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		if event.position.x < -4000.0:
			return  # the cancel signal sent by TouchScroll when a page scroll takes over
		if _moved or absf(event.position.x - _press_x) > 8.0:
			_moved = true
			_set_from_x(event.position.x)
	elif event.is_action_pressed(&"ui_left"):
		_apply(value - 0.1)
	elif event.is_action_pressed(&"ui_right"):
		_apply(value + 0.1)


func _set_from_x(x: float) -> void:
	var margin := 22.0
	_apply((x - margin) / maxf(1.0, size.x - margin * 2.0))


func _apply(new_value: float) -> void:
	var snapped_value := snappedf(clampf(new_value, 0.0, 1.0), 0.05)
	if not is_equal_approx(snapped_value, value):
		value = snapped_value
		UIKit.vibrate(5)
		value_changed.emit(value)


func _draw() -> void:
	var margin := 22.0
	var y := size.y * 0.5
	var track := Rect2(margin, y - 7.0, size.x - margin * 2.0, 14.0)
	var rail := StyleBoxFlat.new()
	rail.bg_color = DS.INSET
	rail.set_corner_radius_all(7)
	draw_style_box(rail, track)
	var fill := Rect2(track.position, Vector2(maxf(track.size.y, track.size.x * value), track.size.y))
	var bar := StyleBoxFlat.new()
	bar.bg_color = color
	bar.set_corner_radius_all(7)
	draw_style_box(bar, fill)
	var knob := Vector2(track.position.x + track.size.x * value, y)
	var radius := 18.0 if _dragging else 15.0
	draw_circle(knob + Vector2(0, 2), radius, Color(0, 0, 0, 0.22))
	draw_circle(knob, radius, Color.WHITE)
	draw_circle(knob, radius - 6.0, color)
	if _dragging:
		var text := "%d%%" % int(round(value * 100.0))
		var font := DS.display_font()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26.0
		var bubble := Rect2(knob + Vector2(-width * 0.5, -58.0), Vector2(width, 36.0))
		draw_style_box(Skins.box(color, Skins.Kind.HOVER, 18), bubble)
		draw_string(font, bubble.position + Vector2(13.0, 25.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, DS.INK)
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35), false, 2.0)
