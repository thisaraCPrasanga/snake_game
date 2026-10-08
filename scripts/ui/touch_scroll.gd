class_name TouchScroll
extends Node
## Finger-drag scrolling for a ScrollContainer that works even when the drag starts on a button, toggle or slider.
##
## Godot hands a touch to the control under the finger, so a swipe that starts on a control never reaches the
## scroll area (hard to scroll screens that are mostly controls). This node watches the raw input first:
##  * a mostly-vertical drag past a small dead zone scrolls the page, with momentum after release;
##  * the control that was under the finger is cancelled (released far outside itself) so it does not fire;
##  * a mostly-horizontal drag is left alone so sliders keep working.
## Attach with `TouchScroll.attach(scroll_container)`.

const DEADZONE := 12.0
const STOP_SPEED := 30.0
const FLING_MIN := 160.0
const FRICTION := 4.2
const CANCEL_META := &"touch_scroll_cancel"

var _scroll: ScrollContainer
var _pressing := false
var _scrolling := false
var _decided := false
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _last_time := 0
var _offset := 0.0
var _velocity := 0.0
var _coasting := false


static func attach(scroll: ScrollContainer) -> TouchScroll:
	var touch := TouchScroll.new()
	touch._scroll = scroll
	# Our own drag handling replaces the built-in one, so the two never fight.
	scroll.scroll_deadzone = 1000000
	scroll.add_child(touch)
	return touch


func _input(event: InputEvent) -> void:
	if _scroll == null or event.has_meta(CANCEL_META):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		elif _pressing:
			if _scrolling:
				get_viewport().set_input_as_handled()
				_release()
			_pressing = false
			_scrolling = false
	elif event is InputEventMouseMotion and _pressing:
		_drag(event.position)


func _press(position: Vector2) -> void:
	_pressing = false
	_scrolling = false
	_decided = false
	_coasting = false
	if not _scroll.is_visible_in_tree() or Ads.is_busy():
		return
	if not _scroll.get_global_rect().has_point(position):
		return
	_pressing = true
	_start = position
	_last = position
	_last_time = Time.get_ticks_msec()
	_velocity = 0.0


func _drag(position: Vector2) -> void:
	if not _decided:
		var travelled := position - _start
		if travelled.length() < DEADZONE:
			return
		_decided = true
		if absf(travelled.y) > absf(travelled.x) * 1.15 and _max_scroll() > 0.0:
			_scrolling = true
			_offset = float(_scroll.scroll_vertical)
			_last = position
			_last_time = Time.get_ticks_msec()
			_cancel_controls()
		else:
			_pressing = false  # a sideways drag belongs to the control (slider)
			return
	if not _scrolling:
		return
	get_viewport().set_input_as_handled()
	var now := Time.get_ticks_msec()
	var seconds := maxf(0.001, (now - _last_time) / 1000.0)
	var moved := position.y - _last.y
	_offset = clampf(_offset - moved, 0.0, _max_scroll())
	_scroll.scroll_vertical = int(round(_offset))
	_velocity = lerpf(_velocity, -moved / seconds, 0.45)
	_last = position
	_last_time = now


func _release() -> void:
	# A finger that rested before lifting should not fling.
	if Time.get_ticks_msec() - _last_time > 90 or absf(_velocity) < FLING_MIN:
		_velocity = 0.0
		return
	_coasting = true


func _process(delta: float) -> void:
	if not _coasting:
		return
	if _scroll == null or not _scroll.is_visible_in_tree():
		_coasting = false
		return
	_offset = clampf(_offset + _velocity * delta, 0.0, _max_scroll())
	_scroll.scroll_vertical = int(round(_offset))
	_velocity *= exp(-FRICTION * delta)
	if absf(_velocity) < STOP_SPEED or _offset <= 0.0 or _offset >= _max_scroll():
		_coasting = false


func _max_scroll() -> float:
	var bar := _scroll.get_v_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


## Releases whatever control is holding the press, far outside itself, so it does not count as a tap.
func _cancel_controls() -> void:
	var far := Vector2(-9000.0, -9000.0)
	var motion := InputEventMouseMotion.new()
	motion.position = far
	motion.global_position = far
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.set_meta(CANCEL_META, true)
	Input.parse_input_event(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = far
	release.global_position = far
	release.set_meta(CANCEL_META, true)
	Input.parse_input_event(release)
