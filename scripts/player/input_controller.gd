class_name InputController
extends Node
## Translates keyboard, swipes and on-screen controls into gameplay requests.
## Touch handling is done here (not in Controls) so multi-touch works reliably.

signal direction_requested(dir: Vector2i)
signal ability_requested(slot: int)
## A tap on a tile of the skill bar (the skill's id).
signal skill_requested(id: StringName)
signal special_requested
signal pause_requested

const SWIPE_THRESHOLD := 18.0
const FLICK_THRESHOLD := 11.0
const FLICK_SPEED := 900.0
## Required ratio between the main and the other axis, so a diagonal wobble is not misread.
const AXIS_BIAS := 1.3

var enabled := true
var swipe_enabled := true
var controls: TouchControls

var _touches: Dictionary = {}


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_action(&"pause"):
		pause_requested.emit()
		return
	if not enabled:
		return
	if event is InputEventKey:
		_handle_key(event)
	elif event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)


func reset() -> void:
	_touches.clear()


func _handle_key(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return
	if event.is_action(&"move_up"):
		direction_requested.emit(Vector2i.UP)
	elif event.is_action(&"move_down"):
		direction_requested.emit(Vector2i.DOWN)
	elif event.is_action(&"move_left"):
		direction_requested.emit(Vector2i.LEFT)
	elif event.is_action(&"move_right"):
		direction_requested.emit(Vector2i.RIGHT)
	elif event.is_action(&"ability_1"):
		ability_requested.emit(0)
	elif event.is_action(&"ability_2"):
		ability_requested.emit(1)
	elif event.is_action(&"special"):
		special_requested.emit()


func _handle_touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		_finish_bar_touch(event)
		_touches.erase(event.index)
		return
	var hit := controls.hit_test(event.position) if controls != null else {}
	match hit.get("type", ""):
		"bar":
			# A touch that starts on the skill bar is a tap or a scroll, never a steering swipe. When every tile is
			# visible a tap acts at once; when the bar scrolls, the tap waits for the finger to lift (so a scroll does
			# not use a skill by accident).
			var id: StringName = hit["id"]
			if id != &"" and controls.bar.fits():
				skill_requested.emit(id)
				controls.bar.press(id)
				_touches[event.index] = {"mode": "button"}
			else:
				_touches[event.index] = {"mode": "bar", "start": event.position, "last": event.position, "moved": false, "id": id}
		"special":
			special_requested.emit()
			_touches[event.index] = {"mode": "button"}
		"dpad":
			var dir: Vector2i = hit["dir"]
			if dir != Vector2i.ZERO:
				_emit_pad_direction(dir)
			_touches[event.index] = {"mode": "dpad", "dir": dir}
		_:
			if swipe_enabled:
				_touches[event.index] = {"mode": "swipe", "anchor": event.position}
				if controls != null:
					controls.begin_trail(event.position)


func _handle_drag(event: InputEventScreenDrag) -> void:
	var touch: Dictionary = _touches.get(event.index, {})
	match touch.get("mode", ""):
		"bar":
			var from: Vector2 = touch["last"]
			if not touch["moved"] and absf(event.position.x - float(touch["start"].x)) > SkillBar.TAP_SLOP:
				touch["moved"] = true
			if touch["moved"] and controls != null:
				controls.bar.scroll_by(from.x - event.position.x)
			touch["last"] = event.position
		"swipe":
			if controls != null:
				controls.add_trail_point(event.position)
			var delta: Vector2 = event.position - touch["anchor"]
			var major := maxf(absf(delta.x), absf(delta.y))
			var minor := minf(absf(delta.x), absf(delta.y))
			var threshold := FLICK_THRESHOLD if event.velocity.length() > FLICK_SPEED else SWIPE_THRESHOLD
			if major >= threshold and (major >= minor * AXIS_BIAS or major >= threshold * 2.5):
				direction_requested.emit(_dominant_direction(delta))
				touch["anchor"] = event.position
		"dpad":
			var hit := controls.hit_test(event.position) if controls != null else {}
			if hit.get("type", "") == "dpad":
				var dir: Vector2i = hit["dir"]
				if dir != Vector2i.ZERO and dir != touch["dir"]:
					touch["dir"] = dir
					_emit_pad_direction(dir)


## The finger left the screen: a bar touch that never turned into a scroll was a tap on a tile.
func _finish_bar_touch(event: InputEventScreenTouch) -> void:
	var touch: Dictionary = _touches.get(event.index, {})
	if touch.get("mode", "") != "bar" or touch["moved"] or controls == null:
		return
	var id: StringName = touch["id"]
	var last: Vector2 = touch["last"]  # where the finger was last seen (a lift-off event may carry no position)
	if id != &"" and controls.bar.contains(last) and controls.bar.skill_at(controls.bar.index_at(last)) == id:
		skill_requested.emit(id)
		controls.bar.press(id)


func _emit_pad_direction(dir: Vector2i) -> void:
	if controls != null:
		controls.press_feedback("dir%d_%d" % [dir.x, dir.y])
	direction_requested.emit(dir)


static func _dominant_direction(delta: Vector2) -> Vector2i:
	if absf(delta.x) > absf(delta.y):
		return Vector2i.RIGHT if delta.x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if delta.y > 0.0 else Vector2i.UP
