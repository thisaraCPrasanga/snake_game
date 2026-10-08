extends Node
## Simulated finger gestures on the Settings screen: scrolling must work from any control without triggering it.

var _main: Control
var _failed := false


func _check(ok: bool, label: String) -> void:
	print(("  ok: " if ok else "  FAIL: ") + label)
	if not ok:
		_failed = true


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Canvas coordinates -> window coordinates (the project scales its canvas to the window).
func _w(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * p


func _mouse(pos: Vector2, pressed: bool) -> void:
	pos = _w(pos)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(e)


func _move(pos: Vector2, from: Vector2) -> void:
	pos = _w(pos)
	from = _w(from)
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = pos - from
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)


## Drag from `start` by `delta` in small steps, one per frame, then lift the finger.
func _drag(start: Vector2, delta: Vector2, steps: int = 12, hold: bool = false) -> void:
	_mouse(start, true)
	await _frames(1)
	var last := start
	for i in range(1, steps + 1):
		var p := start + delta * (float(i) / steps)
		_move(p, last)
		last = p
		await _frames(1)
	if not hold:
		_mouse(last, false)
		await _frames(1)


func _find(node: Node, type: Variant, found: Array) -> void:
	if is_instance_of(node, type):
		found.append(node)
	for child in node.get_children():
		_find(child, type, found)


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _run() -> void:
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	await _frames(20)
	_main.go(&"settings", {})
	await _frames(70)
	var scrolls: Array = []
	_find(_main, ScrollContainer, scrolls)
	var scroll: ScrollContainer = scrolls[0]
	var toggles: Array = []
	_find(_main, ToggleSwitch, toggles)
	var sliders: Array = []
	_find(_main, NeonSlider, sliders)
	var buttons: Array = []
	_find(scroll, Button, buttons)
	var rect := scroll.get_global_rect()
	_check(scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page, "settings page is taller than the screen")

	var toggle: ToggleSwitch = null
	for t: ToggleSwitch in toggles:
		if rect.encloses(t.get_global_rect()):
			toggle = t
			break
	var slider: NeonSlider = null
	for s: NeonSlider in sliders:
		if rect.encloses(s.get_global_rect()):
			slider = s
			break
	_check(toggle != null and slider != null, "found a toggle and a slider on screen")

	# A) swipe up starting on a toggle: page scrolls, toggle unchanged
	var before: bool = toggle.value
	scroll.scroll_vertical = 0
	await _drag(_centre(toggle), Vector2(0, -260))
	_check(scroll.scroll_vertical > 150, "swipe starting on a toggle scrolls the page (%d)" % scroll.scroll_vertical)
	_check(toggle.value == before, "...and does not flip the toggle")
	await _frames(90)
	var after_coast := scroll.scroll_vertical

	# B) momentum: a fast flick keeps moving after release
	scroll.scroll_vertical = 0
	await _frames(2)
	_mouse(Vector2(360, 900), true)
	await _frames(1)
	var y := 900.0
	for i in 6:
		_move(Vector2(360, y - 40.0), Vector2(360, y))
		y -= 40.0
		await _frames(1)
	_mouse(Vector2(360, y), false)
	var at_release := scroll.scroll_vertical
	await _frames(40)
	_check(scroll.scroll_vertical > at_release + 20, "a flick keeps gliding after release (%d -> %d)" % [at_release, scroll.scroll_vertical])

	# C) a plain tap still toggles
	scroll.scroll_vertical = 0
	await _frames(3)
	toggle = null
	for t: ToggleSwitch in toggles:
		if scroll.get_global_rect().encloses(t.get_global_rect()):
			toggle = t
			break
	before = toggle.value
	_mouse(_centre(toggle), true)
	await _frames(2)
	_mouse(_centre(toggle), false)
	await _frames(2)
	_check(toggle.value != before, "a tap toggles it")
	toggle.set_value_and_emit(before)  # leave the (test) save as it was

	# D) horizontal drag on a slider changes it; vertical drag on a slider scrolls without changing it
	slider = sliders[0]
	scroll.ensure_control_visible(slider)
	await _frames(4)
	var v0: float = slider.value
	var c := _centre(slider)
	var track_x := slider.get_global_rect().position.x + 22.0
	var track_w := slider.size.x - 44.0
	var target := 0.9 if v0 < 0.6 else 0.1
	var start_x := track_x + track_w * v0
	await _drag(Vector2(start_x, c.y), Vector2(track_w * (target - v0), 0))
	_check(absf(slider.value - v0) > 0.2, "dragging a slider sideways changes it (%.2f -> %.2f)" % [v0, slider.value])
	var v1: float = slider.value
	scroll.ensure_control_visible(slider)
	await _frames(4)
	var s_before := scroll.scroll_vertical
	var up := scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page - s_before > 200.0
	c = _centre(slider)
	await _drag(c, Vector2(0, -220 if up else 220))
	_check(absi(scroll.scroll_vertical - s_before) > 100, "dragging vertically from a slider scrolls the page (%d -> %d)" % [s_before, scroll.scroll_vertical])
	_check(is_equal_approx(slider.value, v1), "...without moving the slider")
	await _frames(100)

	# E) swipe starting on a button must not press it; a tap must
	var button: Button = null
	for i in range(buttons.size() - 1, -1, -1):
		if not buttons[i].disabled and buttons[i].size.x > 150.0:
			button = buttons[i]
			break
	_check(button != null, "found a button to test")
	scroll.ensure_control_visible(button)
	await _frames(4)
	var count := {"n": 0}
	button.pressed.connect(func() -> void: count["n"] += 1)
	var s_btn := scroll.scroll_vertical
	await _drag(_centre(button), Vector2(0, -200 if s_btn < 200 else 200))
	_check(count["n"] == 0, "swipe starting on a button does not press it")
	_check(scroll.scroll_vertical != s_btn, "...but it scrolls the page (%d -> %d)" % [s_btn, scroll.scroll_vertical])
	await _frames(100)
	scroll.ensure_control_visible(button)
	await _frames(4)
	_mouse(_centre(button), true)
	await _frames(2)
	_mouse(_centre(button), false)
	await _frames(2)
	_check(count["n"] == 1, "tapping the button still presses it")
	print("SCROLL RESULT: ", "FAIL" if _failed else "OK")
	get_tree().quit()
