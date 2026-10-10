class_name ToggleSwitch
extends Control
## Animated pill switch.

signal toggled(on: bool)

var value := false:
	set(v):
		value = v
		_animate()
var color := DS.SUCCESS
var _knob := 0.0
var _armed := false


func _init(initial: bool = false, accent: Color = DS.SUCCESS) -> void:
	color = accent
	value = initial
	_knob = 1.0 if initial else 0.0
	custom_minimum_size = Vector2(112, DS.TOUCH_MIN)
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_SHRINK_END
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _gui_input(event: InputEvent) -> void:
	# Pointer: toggles when the finger is lifted on the switch, so starting a page scroll on it does nothing.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_armed = true
			accept_event()
			return
		var tapped := _armed and Rect2(Vector2.ZERO, size).has_point(event.position)
		_armed = false
		if tapped:
			accept_event()
			Audio.play(&"click")
			set_value_and_emit(not value)
		return
	var clicked: bool = event.is_action_pressed(&"ui_accept")
	if clicked:
		accept_event()
		Audio.play(&"click")
		set_value_and_emit(not value)


func set_value_and_emit(on: bool) -> void:
	value = on
	toggled.emit(on)


func _animate() -> void:
	if not is_inside_tree():
		_knob = 1.0 if value else 0.0
		return
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		_knob = v
		queue_redraw(), _knob, 1.0 if value else 0.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var track := Rect2(Vector2(0, (size.y - 44.0) * 0.5), Vector2(size.x, 44.0))
	var fill := DS.INSET.lerp(color, clampf(_knob, 0.0, 1.0))
	var shape := StyleBoxFlat.new()
	shape.bg_color = fill
	shape.set_corner_radius_all(22)
	draw_style_box(shape, track)
	var pad := 5.0
	var radius := track.size.y * 0.5 - pad
	var x := lerpf(track.position.x + pad + radius, track.end.x - pad - radius, _knob)
	var center := Vector2(x, track.get_center().y)
	var travel := sin(clampf(_knob, 0.0, 1.0) * PI)
	draw_set_transform(center, 0.0, Vector2(1.0 + 0.3 * travel, 1.0 - 0.12 * travel))
	draw_circle(Vector2(0, 2), radius, Color(0, 0, 0, 0.18))
	draw_circle(Vector2.ZERO, radius, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.5), false, 2.0)
